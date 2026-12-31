--[[
  LW_RemoteSpy.lua — remote logger for Last Warzone, Delta executor.

  Captures, as ready-to-paste Luau snippets:
    client → server   RemoteEvent:FireServer, UnreliableRemoteEvent:FireServer, RemoteFunction:InvokeServer
                      (via __namecall hook, plus hookfunction for direct .FireServer(remote, ...) calls)
    server → client   RemoteEvent.OnClientEvent / UnreliableRemoteEvent.OnClientEvent (listener only,
                      the game's own handlers keep working)
  Not captured: OnClientInvoke (observing it means replacing the game's callback), server-internal calls.

  Usage: run it, then do the thing in-game (shoot, buy damage, pass a gate, pick a coin). Tap an entry
  to copy its snippet. "Save" writes LastWarzone/spy/log_<time>.lua. Calls made by executor scripts
  themselves (checkcaller) are skipped so the hub does not pollute the log.
]]

if getgenv().__LW_SPY then
  pcall(getgenv().__LW_SPY.destroy)
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local IGNORE = {
  -- remote names to drop entirely (fill after the first run if something floods the log)
}
local MAX_ENTRIES = 400
local MAX_UI_ROWS = 60

local cap = {
  hookmetamethod = typeof(hookmetamethod) == "function",
  hookfunction   = typeof(hookfunction) == "function",
  getnamecall    = typeof(getnamecallmethod) == "function",
  checkcaller    = typeof(checkcaller) == "function",
  newcclosure    = typeof(newcclosure) == "function",
  callingscript  = typeof(getcallingscript) == "function",
  setclipboard   = typeof(setclipboard) == "function",
  writefile      = typeof(writefile) == "function",
  makefolder     = typeof(makefolder) == "function",
  gethui         = typeof(gethui) == "function",
}

---------------------------------------------------------------------------------------------------
-- serializer: Luau value → Luau source
---------------------------------------------------------------------------------------------------
local function quote(s) return string.format("%q", s) end

local function pathOf(inst)
  if inst == game then return "game" end
  local chain, cur = {}, inst
  while cur and cur ~= game do table.insert(chain, 1, cur) cur = cur.Parent end
  if cur ~= game then
    return "nil --[[unparented " .. inst.ClassName .. " " .. quote(inst.Name) .. "]]"
  end
  local first = chain[1]
  local expr
  local ok, svc = pcall(game.GetService, game, first.ClassName)
  if ok and svc == first then
    expr = "game:GetService(" .. quote(first.ClassName) .. ")"
  else
    expr = "game:WaitForChild(" .. quote(first.Name) .. ")"
  end
  for i = 2, #chain do
    local node = chain[i]
    if node == LocalPlayer then
      expr = 'game:GetService("Players").LocalPlayer'
    elseif LocalPlayer and node == LocalPlayer.Character then
      expr = 'game:GetService("Players").LocalPlayer.Character'
    else
      expr = expr .. ":WaitForChild(" .. quote(node.Name) .. ")"
    end
  end
  return expr
end

local function num(n)
  if n ~= n then return "0/0" end
  if n == math.huge then return "math.huge" end
  if n == -math.huge then return "-math.huge" end
  if n == math.floor(n) and math.abs(n) < 2^53 then return string.format("%d", n) end
  return string.format("%.17g", n)
end

local serialize
local function serializeTable(t, depth, seen, indent)
  if seen[t] then return "{--[[cycle]]}" end
  if depth > 6 then return "{--[[depth limit]]}" end
  seen[t] = true
  local pad = string.rep("  ", indent + 1)
  local out = {}
  local n = #t
  for i = 1, n do table.insert(out, pad .. serialize(t[i], depth + 1, seen, indent + 1)) end
  local keys = {}
  for k in pairs(t) do
    if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then table.insert(keys, k) end
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, k in ipairs(keys) do
    local key
    if type(k) == "string" and string.match(k, "^[%a_][%w_]*$") then key = k
    else key = "[" .. serialize(k, depth + 1, seen, indent + 1) .. "]" end
    table.insert(out, pad .. key .. " = " .. serialize(t[k], depth + 1, seen, indent + 1))
  end
  seen[t] = nil
  if #out == 0 then return "{}" end
  return "{\n" .. table.concat(out, ",\n") .. "\n" .. string.rep("  ", indent) .. "}"
end

serialize = function(v, depth, seen, indent)
  depth, seen, indent = depth or 0, seen or {}, indent or 0
  local t = typeof(v)
  if t == "nil" then return "nil"
  elseif t == "boolean" then return tostring(v)
  elseif t == "number" then return num(v)
  elseif t == "string" then return quote(v)
  elseif t == "table" then return serializeTable(v, depth, seen, indent)
  elseif t == "Instance" then return pathOf(v)
  elseif t == "Vector3" then return "Vector3.new(" .. num(v.X) .. ", " .. num(v.Y) .. ", " .. num(v.Z) .. ")"
  elseif t == "Vector2" then return "Vector2.new(" .. num(v.X) .. ", " .. num(v.Y) .. ")"
  elseif t == "CFrame" then
    local c = { v:GetComponents() }
    for i = 1, #c do c[i] = num(c[i]) end
    return "CFrame.new(" .. table.concat(c, ", ") .. ")"
  elseif t == "Color3" then return "Color3.new(" .. num(v.R) .. ", " .. num(v.G) .. ", " .. num(v.B) .. ")"
  elseif t == "UDim" then return "UDim.new(" .. num(v.Scale) .. ", " .. num(v.Offset) .. ")"
  elseif t == "UDim2" then
    return "UDim2.new(" .. num(v.X.Scale) .. ", " .. num(v.X.Offset) .. ", " .. num(v.Y.Scale) .. ", " .. num(v.Y.Offset) .. ")"
  elseif t == "EnumItem" then return tostring(v)
  elseif t == "BrickColor" then return "BrickColor.new(" .. quote(v.Name) .. ")"
  elseif t == "buffer" then return "buffer.fromstring(" .. quote(buffer.tostring(v)) .. ")"
  else return "nil --[[" .. t .. ": " .. tostring(v) .. "]]" end
end

local function packArgs(...)
  return { n = select("#", ...), ... }
end

local function argsSource(packed)
  local parts = {}
  for i = 1, packed.n do parts[i] = serialize(packed[i], 0, {}, 1) end
  return table.concat(parts, ", ")
end

---------------------------------------------------------------------------------------------------
-- log store
---------------------------------------------------------------------------------------------------
local entries = {}
local paused = false
local ui -- forward
local lastKey, lastEntry

local function addEntry(direction, method, remote, packed, caller)
  if paused then return end
  if IGNORE[remote.Name] then return end
  local okPath, path = pcall(pathOf, remote)
  if not okPath then path = "nil --[[path error]]" end
  local okArgs, args = pcall(argsSource, packed)
  if not okArgs then args = "--[[serialize error: " .. tostring(args) .. "]]" end

  local snippet
  if direction == "C→S" then
    if method == "InvokeServer" then
      snippet = "local result = " .. path .. ":InvokeServer(" .. args .. ")"
    else
      snippet = path .. ":FireServer(" .. args .. ")"
    end
  else
    snippet = "-- server fired " .. remote.Name .. " to client with:\n-- (" .. args .. ")\n"
      .. path .. ".OnClientEvent:Connect(function(...) print(...) end)"
  end

  local key = direction .. snippet
  if key == lastKey and lastEntry then
    lastEntry.count += 1
    lastEntry.time = os.clock()
    if ui then ui.refresh() end
    return
  end
  local e = {
    direction = direction, method = method, name = remote.Name, class = remote.ClassName,
    snippet = snippet, caller = caller, count = 1, time = os.clock(), stamp = os.date("%H:%M:%S"),
  }
  table.insert(entries, 1, e)
  if #entries > MAX_ENTRIES then table.remove(entries) end
  lastKey, lastEntry = key, e
  if ui then ui.refresh() end
end

local function callerName()
  if not cap.callingscript then return nil end
  local ok, s = pcall(getcallingscript)
  if ok and typeof(s) == "Instance" then
    local okp, p = pcall(pathOf, s)
    return okp and p or s:GetFullName()
  end
  return nil
end

---------------------------------------------------------------------------------------------------
-- hooks
---------------------------------------------------------------------------------------------------
local wrap = cap.newcclosure and newcclosure or function(f) return f end
local isOurs = cap.checkcaller and checkcaller or function() return false end
local inHook = false
local hooks = {}
local spyClasses = { RemoteEvent = true, UnreliableRemoteEvent = true, RemoteFunction = true }

if cap.hookmetamethod and cap.getnamecall then
  local oldNamecall
  oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
    local method = getnamecallmethod()
    if (method == "FireServer" or method == "InvokeServer") and not inHook and not isOurs()
      and typeof(self) == "Instance" and spyClasses[self.ClassName] then
      inHook = true
      local packed = packArgs(...)
      local caller = callerName()
      task.spawn(addEntry, "C→S", method, self, packed, caller)
      inHook = false
    end
    return oldNamecall(self, ...)
  end))
  table.insert(hooks, "namecall")
else
  warn("[LW_Spy] hookmetamethod/getnamecallmethod missing: :FireServer calls are not captured")
end

if cap.hookfunction then
  local probes = {
    { Instance.new("RemoteEvent"), "FireServer" },
    { Instance.new("UnreliableRemoteEvent"), "FireServer" },
    { Instance.new("RemoteFunction"), "InvokeServer" },
  }
  for _, pr in ipairs(probes) do
    local obj, method = pr[1], pr[2]
    local okFn, fn = pcall(function() return obj[method] end)
    if okFn and fn then
      local old
      local okHook = pcall(function()
        old = hookfunction(fn, wrap(function(self, ...)
          if not inHook and not isOurs() and typeof(self) == "Instance" and spyClasses[self.ClassName] then
            inHook = true
            local packed = packArgs(...)
            local caller = callerName()
            task.spawn(addEntry, "C→S", method, self, packed, caller)
            inHook = false
          end
          return old(self, ...)
        end))
      end)
      if okHook then table.insert(hooks, "hookfunction:" .. obj.ClassName .. "." .. method) end
    end
  end
end

-- server → client listeners
local listenConns = {}
local listened = setmetatable({}, { __mode = "k" })
local function listen(inst)
  if listened[inst] then return end
  if inst.ClassName == "RemoteEvent" or inst.ClassName == "UnreliableRemoteEvent" then
    listened[inst] = true
    local ok, conn = pcall(function()
      return inst.OnClientEvent:Connect(function(...)
        addEntry("S→C", "OnClientEvent", inst, packArgs(...), nil)
      end)
    end)
    if ok then table.insert(listenConns, conn) end
  end
end
for _, d in ipairs(game:GetDescendants()) do listen(d) end
table.insert(listenConns, game.DescendantAdded:Connect(listen))

---------------------------------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------------------------------
local function guiParent()
  if cap.gethui then
    local ok, h = pcall(gethui)
    if ok and h then return h end
  end
  local ok, core = pcall(function() return game:GetService("CoreGui") end)
  if ok and core then
    local test = Instance.new("Folder")
    if pcall(function() test.Parent = core end) then test:Destroy() return core end
  end
  return LocalPlayer:WaitForChild("PlayerGui")
end

local function copy(text)
  if cap.setclipboard then
    pcall(setclipboard, text)
    return true
  end
  print(text)
  return false
end

local function allText()
  local out = { "-- Last Warzone remote spy log " .. os.date("%Y-%m-%d %H:%M:%S"), "" }
  for i = #entries, 1, -1 do
    local e = entries[i]
    table.insert(out, string.format("-- [%s] %s %s %s x%d%s", e.stamp, e.direction, e.class, e.name, e.count,
      e.caller and ("  caller=" .. e.caller) or ""))
    table.insert(out, e.snippet)
    table.insert(out, "")
  end
  return table.concat(out, "\n")
end

do
  local gui = Instance.new("ScreenGui")
  gui.Name = "LW_Spy"
  gui.ResetOnSpawn = false
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  gui.Parent = guiParent()

  local frame = Instance.new("Frame")
  frame.Size = UDim2.new(0, 360, 0, 300)
  frame.Position = UDim2.new(0, 20, 0.5, -150)
  frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
  frame.BorderSizePixel = 0
  frame.Active = true
  frame.Parent = gui
  Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

  local title = Instance.new("TextLabel")
  title.Size = UDim2.new(1, -10, 0, 26)
  title.Position = UDim2.new(0, 8, 0, 2)
  title.BackgroundTransparency = 1
  title.Font = Enum.Font.GothamBold
  title.TextSize = 14
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.TextColor3 = Color3.fromRGB(235, 235, 240)
  title.Text = "LW Remote Spy"
  title.Parent = frame

  local bar = Instance.new("Frame")
  bar.Size = UDim2.new(1, -12, 0, 28)
  bar.Position = UDim2.new(0, 6, 0, 30)
  bar.BackgroundTransparency = 1
  bar.Parent = frame
  local barLayout = Instance.new("UIListLayout", bar)
  barLayout.FillDirection = Enum.FillDirection.Horizontal
  barLayout.Padding = UDim.new(0, 4)

  local function button(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 64, 1, 0)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    b.TextColor3 = Color3.fromRGB(230, 230, 235)
    b.Font = Enum.Font.Gotham
    b.TextSize = 12
    b.Text = text
    b.AutoButtonColor = true
    b.Parent = bar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.Activated:Connect(function() cb(b) end)
    return b
  end

  local list = Instance.new("ScrollingFrame")
  list.Size = UDim2.new(1, -12, 1, -68)
  list.Position = UDim2.new(0, 6, 0, 62)
  list.BackgroundColor3 = Color3.fromRGB(14, 14, 17)
  list.BorderSizePixel = 0
  list.ScrollBarThickness = 6
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.Parent = frame
  local layout = Instance.new("UIListLayout", list)
  layout.Padding = UDim.new(0, 2)

  local status = title
  local function flash(msg)
    status.Text = "LW Remote Spy — " .. msg
    task.delay(2, function() if status.Parent then status.Text = "LW Remote Spy" end end)
  end

  button("Pause", function(b)
    paused = not paused
    b.Text = paused and "Resume" or "Pause"
  end)
  button("Copy all", function() flash(copy(allText()) and "copied" or "printed to console") end)
  button("Save", function()
    if not cap.writefile then flash("no writefile") return end
    if cap.makefolder then pcall(makefolder, "LastWarzone") pcall(makefolder, "LastWarzone/spy") end
    local name = "LastWarzone/spy/log_" .. os.date("%Y%m%d_%H%M%S") .. ".lua"
    local ok = pcall(writefile, name, allText())
    flash(ok and ("saved " .. name) or "save failed")
  end)
  button("Clear", function()
    table.clear(entries)
    lastKey, lastEntry = nil, nil
    ui.refresh()
  end)
  button("Hide", function() frame.Visible = false end)

  -- drag (mouse + touch)
  local dragging, dragStart, startPos
  title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging, dragStart, startPos = true, input.Position, frame.Position
    end
  end)
  local dragConn = UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
      local d = input.Position - dragStart
      frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
  end)
  local dragEnd = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging = false
    end
  end)

  -- reopen button
  local reopen = Instance.new("TextButton")
  reopen.Size = UDim2.new(0, 44, 0, 28)
  reopen.Position = UDim2.new(0, 6, 0, 6)
  reopen.Text = "SPY"
  reopen.Font = Enum.Font.GothamBold
  reopen.TextSize = 12
  reopen.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
  reopen.TextColor3 = Color3.fromRGB(230, 230, 235)
  reopen.Parent = gui
  reopen.Activated:Connect(function() frame.Visible = not frame.Visible end)

  local pending = false
  ui = {}
  function ui.refresh()
    if pending then return end
    pending = true
    task.defer(function()
      pending = false
      for _, ch in ipairs(list:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
      end
      for i = 1, math.min(#entries, MAX_UI_ROWS) do
        local e = entries[i]
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, -8, 0, 22)
        row.BackgroundColor3 = e.direction == "C→S" and Color3.fromRGB(30, 40, 55) or Color3.fromRGB(45, 35, 30)
        row.BorderSizePixel = 0
        row.Font = Enum.Font.Code
        row.TextSize = 12
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextColor3 = Color3.fromRGB(220, 220, 225)
        row.Text = string.format(" %s %s %s%s", e.stamp, e.direction, e.name, e.count > 1 and (" x" .. e.count) or "")
        row.LayoutOrder = i
        row.Parent = list
        row.Activated:Connect(function()
          local text = e.snippet
          if e.caller then text = "-- caller: " .. e.caller .. "\n" .. text end
          flash(copy(text) and ("copied " .. e.name) or "printed")
        end)
      end
    end)
  end

  getgenv().__LW_SPY = {
    entries = entries,
    allText = allText,
    serialize = serialize,
    pathOf = pathOf,
    destroy = function()
      paused = true
      for _, cn in ipairs(listenConns) do pcall(function() cn:Disconnect() end) end
      pcall(function() dragConn:Disconnect() dragEnd:Disconnect() end)
      gui:Destroy()
      -- hooks can't be removed safely; this run's hooks stay installed but log nothing (paused = true)
    end,
  }
end

print("[LW_Spy] active hooks: " .. (#hooks > 0 and table.concat(hooks, ", ") or "NONE"))
print("[LW_Spy] listening to OnClientEvent on " .. #listenConns - 1 .. " remotes")
