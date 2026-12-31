--[[
  LW_Dump.lua v2 — Fast, safe recon dumper for Last Warzone (place 93424865142343).

  Writes immediately (no blocking decompile loop!) to executor workspace:
    LastWarzone/dump/remotes.txt      every RemoteEvent / RemoteFunction / UnreliableRemoteEvent /
                                      BindableEvent / BindableFunction with copy-paste paths
    LastWarzone/dump/candidates.txt   barrels/obstacles, zombies/troops, coins, gates (+N/xN),
                                      LocalPlayer values/attributes, upgrade/HUD buttons, prompts
    LastWarzone/dump/tree.txt         clean instance tree of safe game services
    LastWarzone/dump/scripts.txt      client-visible LocalScript / ModuleScript inventory (paths only)

  If subfolder writefile fails on an executor, automatically falls back to flat root filenames
  (LW_Dump_remotes.txt, LW_Dump_candidates.txt, LW_Dump_tree.txt, LW_Dump_scripts.txt).
]]

local ROOT = "LastWarzone/dump"
local MAX_LINES = 35000
local MAX_DEPTH = 30
local COLLAPSE_AFTER = 6

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

---------------------------------------------------------------------------------------------------
-- capability probe & safe file writer
---------------------------------------------------------------------------------------------------
local cap = {
  writefile    = typeof(writefile) == "function",
  makefolder   = typeof(makefolder) == "function",
  isfolder     = typeof(isfolder) == "function",
  isfile       = typeof(isfile) == "function",
  getnil       = typeof(getnilinstances) == "function",
  setclipboard = typeof(setclipboard) == "function",
}

local function ensureFolder(path)
  if not cap.makefolder then return false end
  local acc = ""
  for part in string.gmatch(path, "[^/]+") do
    acc = (acc == "") and part or (acc .. "/" .. part)
    local exists = false
    if cap.isfolder then
      local ok, res = pcall(isfolder, acc)
      exists = ok and res == true
    end
    if not exists then
      pcall(makefolder, acc)
    end
  end
  return true
end

local function saveFile(name, text)
  if not cap.writefile then return false, "writefile tidak tersedia di executor", nil end
  ensureFolder(ROOT)
  local fullPath = ROOT .. "/" .. name
  local ok, err = pcall(writefile, fullPath, text)
  if ok then
    return true, nil, fullPath
  end
  -- Fallback: flat filename at executor workspace root
  local flatPath = "LW_Dump_" .. name
  local ok2, err2 = pcall(writefile, flatPath, text)
  if ok2 then
    return true, nil, flatPath
  end
  return false, tostring(err) .. " | fallback: " .. tostring(err2), nil
end

---------------------------------------------------------------------------------------------------
-- lightweight on-screen progress toast (mobile-friendly, auto-removes after 10s)
---------------------------------------------------------------------------------------------------
local toastLbl
do
  local okGui, parentGui = pcall(function()
    if typeof(gethui) == "function" then return gethui() end
    return LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui") or game:GetService("CoreGui")
  end)
  if okGui and parentGui then
    local old = parentGui:FindFirstChild("LW_Dump_Toast")
    if old then pcall(function() old:Destroy() end) end
    local sg = Instance.new("ScreenGui")
    sg.Name = "LW_Dump_Toast"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 999
    sg.Parent = parentGui
    local box = Instance.new("TextLabel")
    box.Size = UDim2.new(0, 320, 0, 56)
    box.Position = UDim2.new(0.5, -160, 0, 18)
    box.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    box.BackgroundTransparency = 0.08
    box.TextColor3 = Color3.fromRGB(255, 226, 94)
    box.Font = Enum.Font.GothamBold
    box.TextSize = 13
    box.TextWrapped = true
    box.Text = "[LW_Dump v2] Memulai scan Last Warzone..."
    box.Parent = sg
    local cr = Instance.new("UICorner")
    cr.CornerRadius = UDim.new(0, 10)
    cr.Parent = box
    local st = Instance.new("UIStroke")
    st.Thickness = 2
    st.Color = Color3.fromRGB(255, 210, 63)
    st.Parent = box
    toastLbl = box
  end
end

local function setToast(msg)
  print("[LW_Dump] " .. msg)
  if toastLbl and toastLbl.Parent then
    toastLbl.Text = "[LW_Dump v2] " .. msg
  end
end

---------------------------------------------------------------------------------------------------
-- path & value formatters
---------------------------------------------------------------------------------------------------
local function quote(s) return string.format("%q", s) end

local function pathOf(inst)
  if not inst then return "nil" end
  if inst == game then return "game" end
  local chain = {}
  local cur = inst
  local guard = 0
  while cur and cur ~= game and guard < 64 do
    guard += 1
    table.insert(chain, 1, cur)
    cur = cur.Parent
  end
  if cur ~= game then
    return "nil --[[parent=nil, Name=" .. quote(tostring(inst.Name)) .. ", Class=" .. tostring(inst.ClassName) .. "]]"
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
    if #v > 120 then v = string.sub(v, 1, 120) .. "..." end
    return quote(v)
  elseif t == "Instance" then return pathOf(v)
  elseif t == "Vector3" then return string.format("Vector3.new(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z)
  elseif t == "Color3" then return string.format("Color3.new(%.2f, %.2f, %.2f)", v.R, v.G, v.B)
  elseif t == "CFrame" then
    local p = v.Position
    return string.format("CFrame.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)
  else
    return tostring(v)
  end
end

local function attrString(inst)
  if not inst then return "" end
  local ok, attrs = pcall(inst.GetAttributes, inst)
  if not ok or type(attrs) ~= "table" or next(attrs) == nil then return "" end
  local parts = {}
  for k, v in pairs(attrs) do table.insert(parts, tostring(k) .. "=" .. fmt(v)) end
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
  end
  return s .. attrString(inst)
end

---------------------------------------------------------------------------------------------------
-- safe service list (never touches CoreGui / CorePackages so it never errors or hangs!)
---------------------------------------------------------------------------------------------------
local roots = {}
local function addRoot(label, fn)
  local ok, inst = pcall(fn)
  if ok and inst then table.insert(roots, { label, inst }) end
end
addRoot("Workspace", function() return workspace end)
addRoot("ReplicatedStorage", function() return game:GetService("ReplicatedStorage") end)
addRoot("ReplicatedFirst", function() return game:GetService("ReplicatedFirst") end)
addRoot("StarterGui", function() return game:GetService("StarterGui") end)
addRoot("StarterPlayer", function() return game:GetService("StarterPlayer") end)
addRoot("StarterPack", function() return game:GetService("StarterPack") end)
addRoot("Lighting", function() return game:GetService("Lighting") end)
addRoot("Teams", function() return game:GetService("Teams") end)
addRoot("LocalPlayer", function() return LocalPlayer end)

setToast("Scan remotes & candidates di " .. #roots .. " service...")

---------------------------------------------------------------------------------------------------
-- pass 1: remotes, candidates, scripts (safe per-service traversal — NO game:GetDescendants() crash)
---------------------------------------------------------------------------------------------------
local remoteClasses = {
  RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true,
  BindableEvent = true, BindableFunction = true,
}
local remotes, scripts = {}, {}
local cand = {
  coins = {}, gates = {}, humanoids = {}, obstacles = {},
  finish = {}, values = {}, buttons = {}, prompts = {}, touch = {},
}

local GATE_TEXT = { "^%s*[%+%-]%s*%d+", "^%s*[xX×%*]%s*%d+", "^%s*[÷/]%s*%d+" }
local function isGateText(t)
  for _, p in ipairs(GATE_TEXT) do if string.match(t, p) then return true end end
  return false
end
local function hasAny(s, list)
  for _, w in ipairs(list) do if string.find(s, w, 1, true) then return true end end
  return false
end

local COIN_WORDS = { "coin", "cash", "money", "gold", "gem", "diamond", "drop", "pickup" }
local OBS_WORDS  = { "barrel", "drum", "tnt", "crate", "box", "obstacle", "barrier", "barricade", "destruct" }
local FIN_WORDS  = { "finish", "goal", "endzone", "end_line", "checker", "win" }
local UP_WORDS   = { "upgrade", "buy", "damage", "dmg", "fire", "rate", "revenue", "soldier", "troop", "army", "chest", "claim", "start", "play", "next", "retry", "level" }

local scanned = 0
local function scanInstance(inst)
  scanned += 1
  if scanned % 2500 == 0 then task.wait() end
  local okC, class = pcall(function() return inst.ClassName end)
  if not okC then return end
  if remoteClasses[class] then table.insert(remotes, inst) end
  if class == "LocalScript" or class == "ModuleScript" or class == "Script" then
    table.insert(scripts, inst)
  end
  local lname = string.lower(inst.Name)
  if inst:IsA("BasePart") or inst:IsA("Model") then
    if hasAny(lname, COIN_WORDS) then table.insert(cand.coins, inst) end
    if hasAny(lname, OBS_WORDS) and inst:IsDescendantOf(workspace) then table.insert(cand.obstacles, inst) end
    if hasAny(lname, FIN_WORDS) and inst:IsDescendantOf(workspace) then table.insert(cand.finish, inst) end
  end
  if inst:IsA("BasePart") and inst:FindFirstChildOfClass("TouchTransmitter") then
    table.insert(cand.touch, inst)
  end
  if inst:IsA("TextLabel") then
    local okT, t = pcall(function() return inst.Text end)
    if okT and type(t) == "string" and isGateText(t) and inst:IsDescendantOf(workspace) then
      table.insert(cand.gates, inst)
    end
  end
  if inst:IsA("Humanoid") and inst.Parent and inst:IsDescendantOf(workspace)
    and not Players:GetPlayerFromCharacter(inst.Parent) then
    table.insert(cand.humanoids, inst)
  end
  if inst:IsA("ValueBase") and LocalPlayer and inst:IsDescendantOf(LocalPlayer) then
    table.insert(cand.values, inst)
  end
  if inst:IsA("GuiButton") and LocalPlayer and inst:IsDescendantOf(LocalPlayer) then
    local txt = inst:IsA("TextButton") and (pcall(function() return inst.Text end) and inst.Text or "") or ""
    if hasAny(lname, UP_WORDS) or hasAny(string.lower(txt), UP_WORDS)
      or (inst.Parent and hasAny(string.lower(inst.Parent.Name), UP_WORDS)) then
      table.insert(cand.buttons, inst)
    end
  end
  if inst:IsA("ProximityPrompt") then table.insert(cand.prompts, inst) end
end

for _, r in ipairs(roots) do
  local okD, list = pcall(function() return r[2]:GetDescendants() end)
  if okD and type(list) == "table" then
    for _, inst in ipairs(list) do scanInstance(inst) end
  end
end

-- Save remotes.txt IMMEDIATELY
local rOut = {
  "-- Last Warzone Remotes (" .. #remotes .. ") | PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion),
  "-- Generated: " .. os.date("!%Y-%m-%d %H:%M:%S") .. " UTC",
  "",
}
table.sort(remotes, function(a, b) return pathOf(a) < pathOf(b) end)
for _, inst in ipairs(remotes) do
  table.insert(rOut, string.format("[%s] %s%s", inst.ClassName, inst.Name, attrString(inst)))
  table.insert(rOut, "  " .. pathOf(inst))
end
local remText = table.concat(rOut, "\n")
local okR, errR, pathR = saveFile("remotes.txt", remText)
setToast(okR and ("Saved " .. pathR .. " (" .. #remotes .. " remotes)") or ("Gagal remotes.txt: " .. tostring(errR)))

-- Save candidates.txt IMMEDIATELY
local function addSec(out, title, list, fn)
  table.insert(out, "==== " .. title .. " (" .. #list .. ") ====")
  local lim = math.min(#list, 250)
  for i = 1, lim do table.insert(out, fn(list[i])) end
  if #list > lim then table.insert(out, "... +" .. (#list - lim) .. " more") end
  table.insert(out, "")
end
local cOut = { "-- Last Warzone Candidates | PlaceId=" .. tostring(game.PlaceId), "" }
if LocalPlayer then
  table.insert(cOut, "==== LocalPlayer Attributes ====")
  table.insert(cOut, attrString(LocalPlayer) ~= "" and attrString(LocalPlayer) or "(none)")
  table.insert(cOut, "")
end
addSec(cOut, "obstacles / barrels / crates", cand.obstacles, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "finish / goal candidates", cand.finish, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "gate text labels (+N / -N / xN / /N)", cand.gates, function(i)
  local part = i:FindFirstAncestorWhichIsA("BasePart")
  local model = i:FindFirstAncestorWhichIsA("Model")
  return fmt(i.Text) .. " | label=" .. pathOf(i) .. " | part=" .. (part and pathOf(part) or "nil") .. " | model=" .. (model and pathOf(model) or "nil")
end)
addSec(cOut, "non-player humanoid models (zombies / troops)", cand.humanoids, function(h)
  local m = h and h.Parent
  if not m then return "(despawned)" end
  return pathOf(m) .. string.format(" hp=%.0f/%.0f", h.Health, h.MaxHealth) .. attrString(m)
end)
addSec(cOut, "coin / pickup candidates", cand.coins, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "LocalPlayer ValueBase objects", cand.values, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "upgrade / stage / chest GUI buttons", cand.buttons, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "parts with TouchTransmitter", cand.touch, function(i) return pathOf(i) end)
addSec(cOut, "ProximityPrompts", cand.prompts, function(i) return pathOf(i) .. extra(i) end)

local okC, errC, pathC = saveFile("candidates.txt", table.concat(cOut, "\n"))
setToast(okC and ("Saved " .. pathC) or ("Gagal candidates.txt: " .. tostring(errC)))

-- Save scripts.txt (inventory paths only — no slow/crashing decompile loop)
local sOut = { "-- Client-visible scripts inventory (" .. #scripts .. ")", "" }
table.sort(scripts, function(a, b) return pathOf(a) < pathOf(b) end)
for _, inst in ipairs(scripts) do
  table.insert(sOut, "[" .. inst.ClassName .. "] " .. pathOf(inst) .. attrString(inst))
end
local okS, errS, pathS = saveFile("scripts.txt", table.concat(sOut, "\n"))

-- Pass 2: tree.txt
local lines, lineCount, truncated, walked = {}, 0, false, 0
local function emit(s)
  if lineCount >= MAX_LINES then truncated = true return end
  lineCount += 1
  lines[lineCount] = s
end
local function walk(inst, depth)
  if truncated or depth > MAX_DEPTH then return end
  walked += 1
  if walked % 2000 == 0 then task.wait() end
  emit(string.rep("  ", depth) .. inst.Name .. " [" .. inst.ClassName .. "]" .. extra(inst))
  local okCh, children = pcall(inst.GetChildren, inst)
  if not okCh or type(children) ~= "table" then return end
  local seen = {}
  for _, child in ipairs(children) do
    local key = child.Name .. "\0" .. child.ClassName
    local n = (seen[key] or 0) + 1
    seen[key] = n
    if n <= COLLAPSE_AFTER then walk(child, depth + 1) end
  end
  for key, n in pairs(seen) do
    if n > COLLAPSE_AFTER then
      local name, class = string.match(key, "^(.*)%z(.*)$")
      emit(string.rep("  ", depth + 1) .. string.format("... +%d more %q [%s]", n - COLLAPSE_AFTER, name, class))
    end
  end
end

emit("-- Last Warzone tree | PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion))
for _, r in ipairs(roots) do
  emit("")
  emit("==== " .. r[1] .. " ====")
  walk(r[2], 0)
end
if truncated then emit("-- TRUNCATED at " .. MAX_LINES .. " lines") end

local okT, errT, pathT = saveFile("tree.txt", table.concat(lines, "\n"))
local errs = {}
if not okR then table.insert(errs, "remotes:" .. tostring(errR)) end
if not okC then table.insert(errs, "cand:" .. tostring(errC)) end
if not okS then table.insert(errs, "scripts:" .. tostring(errS)) end
if not okT then table.insert(errs, "tree:" .. tostring(errT)) end
local summary = (#errs == 0)
  and string.format("SELESAI! remotes=%d | obs=%d | gates=%d | mobs=%d | tree=%d -> %s",
    #remotes, #cand.obstacles, #cand.gates, #cand.humanoids, lineCount, pathR or "console")
  or ("SELESAI PARSIAL (gagal: " .. table.concat(errs, "; ") .. ")")
setToast(summary)

if cap.setclipboard then
  pcall(setclipboard, remText)
  print("[LW_Dump] remotes.txt juga sudah disalin ke clipboard!")
end

if toastLbl and toastLbl.Parent then
  task.delay(10, function()
    if toastLbl and toastLbl.Parent and toastLbl.Parent.Parent then
      pcall(function() toastLbl.Parent:Destroy() end)
    end
  end)
end
