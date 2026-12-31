--[[
  LW_Dump.lua — recon dumper for Last Warzone (place 93424865142343), Delta executor.

  Writes to the executor workspace folder:
    LastWarzone/dump/tree.txt         instance tree (Workspace, ReplicatedStorage, ReplicatedFirst,
                                      StarterGui, StarterPlayer, LocalPlayer, Lighting, nil instances)
    LastWarzone/dump/remotes.txt      every RemoteEvent / RemoteFunction / UnreliableRemoteEvent /
                                      BindableEvent / BindableFunction with a ready-to-paste path
    LastWarzone/dump/candidates.txt   heuristic hits: coins, gates (+N / xN text), humanoid models,
                                      value objects, upgrade buttons, touch parts, proximity prompts
    LastWarzone/dump/scripts.txt      LocalScript / ModuleScript / client Script inventory
    LastWarzone/dump/src/*.lua        decompiled client source (only if the executor has decompile)

  Server-side code (ServerScriptService, ServerStorage, server Scripts' source) is never sent to the
  client, so no executor can dump it. What is visible from the client is exactly what this collects.
]]

local ROOT = "LastWarzone/dump"
local MAX_LINES = 60000          -- hard cap on tree.txt lines
local MAX_DEPTH = 40
local COLLAPSE_AFTER = 6         -- same Name+ClassName siblings beyond this are summarised
local DECOMPILE = true
local DECOMPILE_TIMEOUT = 8      -- seconds per script

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

---------------------------------------------------------------------------------------------------
-- capability probe
---------------------------------------------------------------------------------------------------
local cap = {
  writefile     = typeof(writefile) == "function",
  makefolder    = typeof(makefolder) == "function",
  isfolder      = typeof(isfolder) == "function",
  decompile     = typeof(decompile) == "function",
  getnil        = typeof(getnilinstances) == "function",
  getscripts    = typeof(getscripts) == "function",
  getloadedmod  = typeof(getloadedmodules) == "function",
  setclipboard  = typeof(setclipboard) == "function",
  gethiddenprop = typeof(gethiddenproperty) == "function",
}

local function ensureFolder(path)
  if not cap.makefolder then return end
  local acc = ""
  for part in string.gmatch(path, "[^/]+") do
    acc = (acc == "") and part or (acc .. "/" .. part)
    local exists = cap.isfolder and isfolder(acc)
    if not exists then pcall(makefolder, acc) end
  end
end

local function save(name, text)
  if not cap.writefile then return false, "writefile missing" end
  local ok, err = pcall(writefile, ROOT .. "/" .. name, text)
  return ok, err
end

---------------------------------------------------------------------------------------------------
-- paths and value formatting
---------------------------------------------------------------------------------------------------
local function quote(s) return string.format("%q", s) end

-- Ready-to-paste Luau expression that reaches `inst` from game.
local function pathOf(inst)
  if inst == game then return "game" end
  local chain = {}
  local cur = inst
  while cur and cur ~= game do
    table.insert(chain, 1, cur)
    cur = cur.Parent
  end
  if cur ~= game then
    return "nil --[[parent=nil, Name=" .. quote(inst.Name) .. ", Class=" .. inst.ClassName .. "]]"
  end
  local first = chain[1]
  local expr
  local okSvc, svc = pcall(game.GetService, game, first.ClassName)
  if okSvc and svc == first then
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

local function fmt(v)
  local t = typeof(v)
  if t == "string" then
    if #v > 120 then v = string.sub(v, 1, 120) .. "…" end
    return quote(v)
  elseif t == "Instance" then return pathOf(v)
  elseif t == "Vector3" then return string.format("Vector3.new(%.3f, %.3f, %.3f)", v.X, v.Y, v.Z)
  elseif t == "Color3" then return string.format("Color3.new(%.3f, %.3f, %.3f)", v.R, v.G, v.B)
  elseif t == "CFrame" then
    local p = v.Position
    return string.format("CFrame.new(%.3f, %.3f, %.3f)", p.X, p.Y, p.Z)
  elseif t == "EnumItem" then return tostring(v)
  else return tostring(v) end
end

local function attrString(inst)
  local ok, attrs = pcall(inst.GetAttributes, inst)
  if not ok or not attrs or next(attrs) == nil then return "" end
  local parts = {}
  for k, v in pairs(attrs) do table.insert(parts, k .. "=" .. fmt(v)) end
  table.sort(parts)
  return " @{" .. table.concat(parts, ", ") .. "}"
end

local function extra(inst)
  local s = ""
  if inst:IsA("ValueBase") then
    local ok, v = pcall(function() return inst.Value end)
    if ok then s = s .. " = " .. fmt(v) end
  elseif inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
    local ok, v = pcall(function() return inst.Text end)
    if ok and v ~= "" then s = s .. " text=" .. fmt(v) end
  elseif inst:IsA("Humanoid") then
    s = s .. string.format(" hp=%.1f/%.1f ws=%.1f", inst.Health, inst.MaxHealth, inst.WalkSpeed)
  elseif inst:IsA("BasePart") then
    s = s .. string.format(" pos=(%.1f, %.1f, %.1f) size=(%.1f, %.1f, %.1f)%s%s",
      inst.Position.X, inst.Position.Y, inst.Position.Z, inst.Size.X, inst.Size.Y, inst.Size.Z,
      inst.Anchored and " anchored" or "", inst.CanTouch and "" or " noTouch")
  elseif inst:IsA("ProximityPrompt") then
    s = s .. " action=" .. fmt(inst.ActionText) .. " object=" .. fmt(inst.ObjectText)
  elseif inst:IsA("Script") or inst:IsA("LocalScript") then
    local ok, rc = pcall(function() return inst.RunContext end)
    if ok then s = s .. " runContext=" .. tostring(rc) end
    s = s .. (inst.Enabled and "" or " disabled")
  end
  return s .. attrString(inst)
end

---------------------------------------------------------------------------------------------------
-- tree walk
---------------------------------------------------------------------------------------------------
local lines, lineCount, truncated = {}, 0, false
local function emit(s)
  if lineCount >= MAX_LINES then truncated = true return end
  lineCount += 1
  lines[lineCount] = s
end

local walked = 0
local function walk(inst, depth)
  if truncated or depth > MAX_DEPTH then return end
  walked += 1
  if walked % 2000 == 0 then task.wait() end
  emit(string.rep("  ", depth) .. inst.Name .. " [" .. inst.ClassName .. "]" .. extra(inst))
  local ok, children = pcall(inst.GetChildren, inst)
  if not ok then return end
  local seen = {}
  for _, child in ipairs(children) do
    local key = child.Name .. "\0" .. child.ClassName
    local n = (seen[key] or 0) + 1
    seen[key] = n
    if n <= COLLAPSE_AFTER then
      walk(child, depth + 1)
    end
  end
  for key, n in pairs(seen) do
    if n > COLLAPSE_AFTER then
      local name, class = string.match(key, "^(.*)%z(.*)$")
      emit(string.rep("  ", depth + 1) .. string.format("… +%d more %q [%s] (collapsed)", n - COLLAPSE_AFTER, name, class))
    end
  end
end

---------------------------------------------------------------------------------------------------
-- collection
---------------------------------------------------------------------------------------------------
local roots = {}
local function addRoot(label, inst) if inst then table.insert(roots, {label, inst}) end end
addRoot("Workspace", workspace)
addRoot("ReplicatedStorage", game:GetService("ReplicatedStorage"))
addRoot("ReplicatedFirst", game:GetService("ReplicatedFirst"))
addRoot("StarterGui", game:GetService("StarterGui"))
addRoot("StarterPlayer", game:GetService("StarterPlayer"))
addRoot("StarterPack", game:GetService("StarterPack"))
addRoot("Lighting", game:GetService("Lighting"))
addRoot("SoundService", game:GetService("SoundService"))
addRoot("Teams", game:GetService("Teams"))
addRoot("LocalPlayer", LocalPlayer)

print("[LW_Dump] capabilities:")
for k, v in pairs(cap) do print("  " .. k .. " = " .. tostring(v)) end
if not cap.writefile then
  warn("[LW_Dump] writefile is missing: output goes to the console only (very long).")
end
ensureFolder(ROOT)
ensureFolder(ROOT .. "/src")

emit("-- Last Warzone dump | PlaceId=" .. game.PlaceId .. " GameId=" .. game.GameId
  .. " PlaceVersion=" .. game.PlaceVersion .. " JobId=" .. game.JobId)
emit("-- generated " .. os.date("!%Y-%m-%d %H:%M:%S") .. " UTC")
for _, r in ipairs(roots) do
  emit("")
  emit("==== " .. r[1] .. " ====")
  walk(r[2], 0)
end
if cap.getnil then
  emit("")
  emit("==== nil-parented instances ====")
  local ok, list = pcall(getnilinstances)
  if ok and list then
    for _, inst in ipairs(list) do
      if typeof(inst) == "Instance" then
        emit(inst.Name .. " [" .. inst.ClassName .. "]" .. extra(inst))
      end
    end
  end
end
if truncated then emit("-- TRUNCATED at " .. MAX_LINES .. " lines") end

---------------------------------------------------------------------------------------------------
-- remotes, candidates, scripts — one pass over all descendants
---------------------------------------------------------------------------------------------------
local remoteClasses = {
  RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true,
  BindableEvent = true, BindableFunction = true,
}
local remotes, scripts = {}, {}
local cand = { coins = {}, gates = {}, humanoids = {}, values = {}, buttons = {}, prompts = {}, touch = {} }

local GATE_TEXT = { "^%s*[%+%-]%s*%d+%s*$", "^%s*[xX×%*]%s*%d+%s*$", "^%s*[÷/]%s*%d+%s*$" }
local function isGateText(t)
  for _, p in ipairs(GATE_TEXT) do if string.match(t, p) then return true end end
  return false
end
local UPGRADE_WORDS = { "upgrade", "buy", "damage", "dmg", "speed", "fire", "rate", "level", "lvl", "troop", "army", "unit", "gun", "weapon", "power", "rebirth", "prestige" }
local function hasUpgradeWord(s)
  s = string.lower(s)
  for _, w in ipairs(UPGRADE_WORDS) do if string.find(s, w, 1, true) then return true end end
  return false
end

local all = game:GetDescendants()
if cap.getnil then
  local ok, list = pcall(getnilinstances)
  if ok and list then for _, i in ipairs(list) do table.insert(all, i) end end
end

for idx, inst in ipairs(all) do
  if idx % 3000 == 0 then task.wait() end
  local okClass, class = pcall(function() return inst.ClassName end)
  if okClass then
    if remoteClasses[class] then
      table.insert(remotes, inst)
    end
    if class == "LocalScript" or class == "ModuleScript" or class == "Script" then
      table.insert(scripts, inst)
    end
    local lname = string.lower(inst.Name)
    if inst:IsA("BasePart") or inst:IsA("Model") then
      if string.find(lname, "coin", 1, true) or string.find(lname, "cash", 1, true)
        or string.find(lname, "money", 1, true) or string.find(lname, "gem", 1, true) then
        table.insert(cand.coins, inst)
      end
    end
    if inst:IsA("BasePart") and inst:FindFirstChildOfClass("TouchTransmitter") then
      table.insert(cand.touch, inst)
    end
    if inst:IsA("TextLabel") then
      local ok, t = pcall(function() return inst.Text end)
      if ok and isGateText(t) and inst:IsDescendantOf(workspace) then
        table.insert(cand.gates, inst)
      end
    end
    if inst:IsA("Humanoid") and inst.Parent and inst:IsDescendantOf(workspace)
      and not Players:GetPlayerFromCharacter(inst.Parent) then
      table.insert(cand.humanoids, inst)
    end
    if inst:IsA("ValueBase") and (LocalPlayer and inst:IsDescendantOf(LocalPlayer)) then
      table.insert(cand.values, inst)
    end
    if inst:IsA("GuiButton") and LocalPlayer and inst:IsDescendantOf(LocalPlayer) then
      local txt = ""
      if inst:IsA("TextButton") then txt = inst.Text end
      if hasUpgradeWord(inst.Name) or hasUpgradeWord(txt)
        or (inst.Parent and hasUpgradeWord(inst.Parent.Name)) then
        table.insert(cand.buttons, inst)
      end
    end
    if inst:IsA("ProximityPrompt") then
      table.insert(cand.prompts, inst)
    end
  end
end

-- remotes.txt
local r = { "-- Remotes / Bindables (" .. #remotes .. ")", "-- client→server: FireServer / InvokeServer.  server→client: OnClientEvent / OnClientInvoke", "" }
table.sort(remotes, function(a, b) return pathOf(a) < pathOf(b) end)
for _, inst in ipairs(remotes) do
  local p = pathOf(inst)
  table.insert(r, string.format("[%s] %s%s", inst.ClassName, inst.Name, attrString(inst)))
  table.insert(r, "    local remote = " .. p)
  if inst.ClassName == "RemoteEvent" or inst.ClassName == "UnreliableRemoteEvent" then
    table.insert(r, "    remote:FireServer(--[[args from LW_RemoteSpy log]])")
  elseif inst.ClassName == "RemoteFunction" then
    table.insert(r, "    local result = remote:InvokeServer(--[[args from LW_RemoteSpy log]])")
  elseif inst.ClassName == "BindableEvent" then
    table.insert(r, "    remote:Fire(--[[args]])  -- client-local only, never reaches the server")
  else
    table.insert(r, "    local result = remote:Invoke(--[[args]])  -- client-local only")
  end
  table.insert(r, "")
end

-- candidates.txt
local function section(out, title, list, fn)
  table.insert(out, "==== " .. title .. " (" .. #list .. ") ====")
  local limit = math.min(#list, 300)
  for i = 1, limit do table.insert(out, fn(list[i])) end
  if #list > limit then table.insert(out, "… +" .. (#list - limit) .. " more") end
  table.insert(out, "")
end
local c = { "-- Heuristic candidates. Names matched by keyword: confirm every hit in the tree before using it.", "" }
section(c, "coin-like parts/models", cand.coins, function(i) return pathOf(i) .. "  [" .. i.ClassName .. "]" .. extra(i) end)
section(c, "gate text labels (+N, -N, xN, /N) in Workspace", cand.gates, function(i)
  local part = i:FindFirstAncestorWhichIsA("BasePart")
  local model = i:FindFirstAncestorWhichIsA("Model")
  return fmt(i.Text) .. "  label=" .. pathOf(i)
    .. "\n      nearestPart=" .. (part and pathOf(part) or "none")
    .. "\n      nearestModel=" .. (model and pathOf(model) or "none")
end)
section(c, "non-player humanoid models (zombies? your troops?)", cand.humanoids, function(h)
  return pathOf(h.Parent) .. string.format("  hp=%.0f/%.0f", h.Health, h.MaxHealth) .. attrString(h.Parent)
end)
section(c, "value objects under LocalPlayer (coins, troops, levels?)", cand.values, function(i)
  return pathOf(i) .. "  [" .. i.ClassName .. "]" .. extra(i)
end)
section(c, "upgrade/buy-like GUI buttons", cand.buttons, function(i)
  return pathOf(i) .. "  [" .. i.ClassName .. "]" .. extra(i)
end)
section(c, "parts with TouchInterest", cand.touch, function(i) return pathOf(i) end)
section(c, "ProximityPrompts", cand.prompts, function(i) return pathOf(i) .. extra(i) end)

-- scripts.txt + decompile
local s = { "-- Client-visible scripts (" .. #scripts .. "). Server Script source is never replicated.", "" }
local srcSaved, srcFailed = 0, 0
local function safeFileName(p)
  p = string.gsub(p, 'game:GetService%("([^"]+)"%)', "%1")
  p = string.gsub(p, ':WaitForChild%("([^"]*)"%)', ".%1")
  p = string.gsub(p, "[^%w%._%-]", "_")
  if #p > 150 then p = string.sub(p, 1, 150) end
  return p
end
for idx, inst in ipairs(scripts) do
  local p = pathOf(inst)
  local line = "[" .. inst.ClassName .. "] " .. p .. extra(inst)
  if DECOMPILE and cap.decompile and cap.writefile and inst.ClassName ~= "Script" then
    local done, ok, src = false, false, nil
    task.spawn(function()
      ok, src = pcall(decompile, inst)
      done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < DECOMPILE_TIMEOUT do task.wait(0.05) end
    if done and ok and type(src) == "string" and #src > 0 then
      local fname = string.format("%04d_%s.lua", idx, safeFileName(p))
      if save("src/" .. fname, "-- " .. p .. "\n" .. src) then
        srcSaved += 1
        line = line .. "  -> src/" .. fname
      end
    else
      srcFailed += 1
      line = line .. (done and "  (decompile failed)" or "  (decompile timeout)")
    end
  elseif inst.ClassName == "Script" then
    line = line .. "  (server-context source not available on the client unless RunContext=Client)"
  end
  table.insert(s, line)
end

---------------------------------------------------------------------------------------------------
-- write
---------------------------------------------------------------------------------------------------
local results = {
  { "tree.txt", table.concat(lines, "\n") },
  { "remotes.txt", table.concat(r, "\n") },
  { "candidates.txt", table.concat(c, "\n") },
  { "scripts.txt", table.concat(s, "\n") },
}
for _, f in ipairs(results) do
  local ok, err = save(f[1], f[2])
  if ok then
    print("[LW_Dump] wrote " .. ROOT .. "/" .. f[1] .. " (" .. #f[2] .. " bytes)")
  else
    warn("[LW_Dump] could not write " .. f[1] .. ": " .. tostring(err))
    print(f[2])
  end
end
print(string.format("[LW_Dump] tree lines=%d%s remotes=%d scripts=%d decompiled=%d failed=%d",
  lineCount, truncated and " (truncated)" or "", #remotes, #scripts, srcSaved, srcFailed))
print(string.format("[LW_Dump] candidates: coins=%d gates=%d humanoids=%d values=%d buttons=%d prompts=%d touch=%d",
  #cand.coins, #cand.gates, #cand.humanoids, #cand.values, #cand.buttons, #cand.prompts, #cand.touch))
if cap.setclipboard then
  pcall(setclipboard, table.concat(r, "\n"))
  print("[LW_Dump] remotes.txt copied to clipboard")
end
