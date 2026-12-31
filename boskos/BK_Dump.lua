--[[
  BK_Dump.lua — Fast, safe recon dumper for Simulator Bos Kos / Juragan Kost Simulator
  PlaceId: 80903798759215

  Writes immediately (no blocking decompile loop!) to executor workspace:
    AxaHub/BosKos_Dump/remotes.txt     every RemoteEvent / RemoteFunction / UnreliableRemoteEvent /
                                       BindableEvent / BindableFunction with copy-paste paths
    AxaHub/BosKos_Dump/candidates.txt  kamar/kos/perabot, penyewa/NPC, uang/tagihan/sewa,
                                       sampah/repair, upgrade/toko/misi, ProximityPrompts,
                                       ClickDetectors, TouchTransmitters, leaderstats & GUI buttons
    AxaHub/BosKos_Dump/scripts.txt     client-visible LocalScript / ModuleScript inventory (paths only)
    AxaHub/BosKos_Dump/tree.txt        clean instance tree of safe game services
    AxaHub/BosKos_Dump/SUMMARY_BK.txt  ringkasan hasil scan (juga disalin ke clipboard)

  Auto-fallback to flat filenames (BK_Dump_*.txt) if subfolder writefile fails on the executor.
]]

local ROOT = "AxaHub/BosKos_Dump"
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
  if ok then return true, nil, fullPath end
  local flatPath = "BK_Dump_" .. name
  local ok2, err2 = pcall(writefile, flatPath, text)
  if ok2 then return true, nil, flatPath end
  return false, tostring(err) .. " | fallback: " .. tostring(err2), nil
end

---------------------------------------------------------------------------------------------------
-- lightweight on-screen progress toast (mobile-friendly, auto-removes after 10s)
---------------------------------------------------------------------------------------------------
local toastLbl
do
  local okGui, parentGui = pcall(function()
    local pg = LocalPlayer and (LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5))
    if pg then return pg end
    if typeof(gethui) == "function" then return gethui() end
    return game:GetService("CoreGui")
  end)
  if okGui and parentGui then
    local old = parentGui:FindFirstChild("BK_Dump_Toast")
    if old then pcall(function() old:Destroy() end) end
    local sg = Instance.new("ScreenGui")
    sg.Name = "BK_Dump_Toast"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 999
    sg.Parent = parentGui
    local box = Instance.new("TextLabel")
    box.Size = UDim2.new(0, 320, 0, 58)
    box.Position = UDim2.new(0.5, -160, 0, 18)
    box.BackgroundColor3 = Color3.fromRGB(18, 26, 36)
    box.BackgroundTransparency = 0.08
    box.TextColor3 = Color3.fromRGB(120, 240, 255)
    box.Font = Enum.Font.GothamBold
    box.TextSize = 13
    box.TextWrapped = true
    box.Text = "[BK_Dump] Memulai scan Simulator Bos Kos..."
    box.Parent = sg
    local cr = Instance.new("UICorner")
    cr.CornerRadius = UDim.new(0, 10)
    cr.Parent = box
    local st = Instance.new("UIStroke")
    st.Thickness = 2
    st.Color = Color3.fromRGB(56, 189, 248)
    st.Parent = box
    toastLbl = box
  end
end

local function setToast(msg)
  print("[BK_Dump] " .. msg)
  if toastLbl and toastLbl.Parent then
    toastLbl.Text = "[BK_Dump] " .. msg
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
    local p = inst.Parent
    local pPos = ""
    if p and p:IsA("BasePart") then
      pPos = string.format(" pos=(%.1f,%.1f,%.1f)", p.Position.X, p.Position.Y, p.Position.Z)
    elseif p and p:IsA("Attachment") and p.Parent and p.Parent:IsA("BasePart") then
      local wp = p.WorldPosition
      pPos = string.format(" pos=(%.1f,%.1f,%.1f)", wp.X, wp.Y, wp.Z)
    end
    s = s .. " action=" .. fmt(inst.ActionText) .. " object=" .. fmt(inst.ObjectText)
      .. string.format(" hold=%.1f dist=%.0f%s", inst.HoldDuration, inst.MaxActivationDistance, pPos)
  elseif inst:IsA("ClickDetector") then
    s = s .. string.format(" dist=%.0f", inst.MaxActivationDistance)
  end
  return s .. attrString(inst)
end

---------------------------------------------------------------------------------------------------
-- safe service list (never touches CoreGui / CorePackages)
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
-- pass 1: remotes, candidates, scripts (safe per-service traversal)
---------------------------------------------------------------------------------------------------
local remoteClasses = {
  RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true,
  BindableEvent = true, BindableFunction = true,
}
local remotes, scripts = {}, {}
local cand = {
  rooms = {}, money = {}, clean = {}, npcs = {},
  values = {}, buttons = {}, prompts = {}, clicks = {}, touch = {},
}

local function hasAny(s, list)
  for _, w in ipairs(list) do if string.find(s, w, 1, true) then return true end end
  return false
end

local ROOM_WORDS  = { "kamar", "kost", "kos", "room", "kasur", "bed", "meja", "kursi", "lemari", "pintu", "lantai", "bangun", "build", "slot", "plot", "perabot", "furni", "ac", "wifi" }
local MONEY_WORDS = { "uang", "duit", "cash", "money", "coin", "koin", "rp", "sewa", "rent", "tagih", "bayar", "pay", "gem", "diamond", "collect", "ambil", "klaim", "claim", "income", "kasir" }
local CLEAN_WORDS = { "sampah", "trash", "sapu", "pel", "clean", "bersih", "rusak", "repair", "perbaiki", "listrik", "air", "kotor", "makan", "lapar" }
local UI_WORDS    = { "upgrade", "toko", "shop", "beli", "buy", "rebirth", "misi", "quest", "hadiah", "reward", "daily", "harian", "code", "redeem", "gacha", "spin", "staff", "karyawan", "satpam", "sewa", "tagih", "kamar", "klaim", "claim", "bangun" }

local scanned = 0
local function scanInstance(inst)
  scanned += 1
  if scanned % 2500 == 0 then task.wait() end
  local okC, class, rawName = pcall(function() return inst.ClassName, inst.Name end)
  if not okC then return end
  if remoteClasses[class] then table.insert(remotes, inst) end
  if class == "LocalScript" or class == "ModuleScript" or class == "Script" then
    table.insert(scripts, inst)
  end
  local lname = string.lower(tostring(rawName or ""))
  if (inst:IsA("BasePart") or inst:IsA("Model")) and inst:IsDescendantOf(workspace) then
    if hasAny(lname, ROOM_WORDS) then table.insert(cand.rooms, inst) end
    if hasAny(lname, MONEY_WORDS) then table.insert(cand.money, inst) end
    if hasAny(lname, CLEAN_WORDS) then table.insert(cand.clean, inst) end
  end
  if inst:IsA("BasePart") and inst:FindFirstChildOfClass("TouchTransmitter") then
    table.insert(cand.touch, inst)
  end
  if inst:IsA("Humanoid") and inst.Parent and inst:IsDescendantOf(workspace)
    and not Players:GetPlayerFromCharacter(inst.Parent) then
    table.insert(cand.npcs, inst)
  end
  if inst:IsA("ValueBase") and LocalPlayer and inst:IsDescendantOf(LocalPlayer) then
    table.insert(cand.values, inst)
  end
  if inst:IsA("GuiButton") and LocalPlayer and inst:IsDescendantOf(LocalPlayer) then
    local txt = ""
    if inst:IsA("TextButton") then
      local okT, t = pcall(function() return inst.Text end)
      if okT and type(t) == "string" then txt = t end
    end
    if hasAny(lname, UI_WORDS) or hasAny(string.lower(txt), UI_WORDS)
      or (inst.Parent and hasAny(string.lower(inst.Parent.Name), UI_WORDS)) then
      table.insert(cand.buttons, inst)
    end
  end
  if inst:IsA("ProximityPrompt") then table.insert(cand.prompts, inst) end
  if inst:IsA("ClickDetector") then table.insert(cand.clicks, inst) end
end

for _, r in ipairs(roots) do
  local okD, list = pcall(function() return r[2]:GetDescendants() end)
  if okD and type(list) == "table" then
    for _, inst in ipairs(list) do scanInstance(inst) end
  end
end

-- Save remotes.txt IMMEDIATELY
local rOut = {
  "-- Simulator Bos Kos Remotes (" .. #remotes .. ") | PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion),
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
local cOut = { "-- Simulator Bos Kos Candidates | PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion), "" }
if LocalPlayer then
  table.insert(cOut, "==== LocalPlayer Attributes ====")
  table.insert(cOut, attrString(LocalPlayer) ~= "" and attrString(LocalPlayer) or "(none)")
  table.insert(cOut, "")
end
do
  local okRs, rs = pcall(game.GetService, game, "ReplicatedStorage")
  table.insert(cOut, "==== Workspace & ReplicatedStorage Root Attributes ====")
  table.insert(cOut, "Workspace: " .. (attrString(workspace) ~= "" and attrString(workspace) or "(none)"))
  table.insert(cOut, "ReplicatedStorage: " .. ((okRs and rs and attrString(rs) ~= "") and attrString(rs) or "(none)"))
  table.insert(cOut, "")
end
addSec(cOut, "ProximityPrompts (tagih / bersih / bangun / interaksi)", cand.prompts, function(i) return pathOf(i) .. extra(i) end)
addSec(cOut, "ClickDetectors", cand.clicks, function(i) return pathOf(i) .. extra(i) end)
addSec(cOut, "LocalPlayer ValueBase / leaderstats", cand.values, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "kamar / kos / perabot / plot", cand.rooms, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "uang / sewa / tagihan / kasir", cand.money, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "sampah / bersih / repair", cand.clean, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "NPC / penyewa / penghuni (Humanoid non-player)", cand.npcs, function(h)
  local m = h and h.Parent
  if not m then return "(despawned)" end
  return pathOf(m) .. string.format(" hp=%.0f/%.0f", h.Health, h.MaxHealth) .. attrString(m)
end)
addSec(cOut, "GUI buttons (upgrade / toko / misi / sewa)", cand.buttons, function(i) return pathOf(i) .. " [" .. i.ClassName .. "]" .. extra(i) end)
addSec(cOut, "parts with TouchTransmitter", cand.touch, function(i) return pathOf(i) .. extra(i) end)

local okC, errC, pathC = saveFile("candidates.txt", table.concat(cOut, "\n"))
setToast(okC and ("Saved " .. pathC) or ("Gagal candidates.txt: " .. tostring(errC)))

-- Save scripts.txt (inventory paths only — no decompile loop)
local sOut = { "-- Client-visible scripts inventory (" .. #scripts .. ") | PlaceId=" .. tostring(game.PlaceId), "" }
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
  local okLine, line = pcall(function()
    return string.rep("  ", depth) .. inst.Name .. " [" .. inst.ClassName .. "]" .. extra(inst)
  end)
  if not okLine then return end
  emit(line)
  local okCh, children = pcall(inst.GetChildren, inst)
  if not okCh or type(children) ~= "table" then return end
  local seen = {}
  for _, child in ipairs(children) do
    local okKey, nm, cls = pcall(function() return child.Name, child.ClassName end)
    if okKey then
      local key = nm .. "\0" .. cls
      local n = (seen[key] or 0) + 1
      seen[key] = n
      if n <= COLLAPSE_AFTER then walk(child, depth + 1) end
    end
  end
  for key, n in pairs(seen) do
    if n > COLLAPSE_AFTER then
      local name, class = string.match(key, "^(.*)%z(.*)$")
      emit(string.rep("  ", depth + 1) .. string.format("... +%d more %q [%s]", n - COLLAPSE_AFTER, name, class))
    end
  end
end

emit("-- Simulator Bos Kos tree | PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion))
for _, r in ipairs(roots) do
  emit("")
  emit("==== " .. r[1] .. " ====")
  walk(r[2], 0)
end
if truncated then emit("-- TRUNCATED at " .. MAX_LINES .. " lines") end

local okT, errT, pathT = saveFile("tree.txt", table.concat(lines, "\n"))

-- Save SUMMARY_BK.txt
local sumOut = {
  "=== SIMULATOR BOS KOS DUMP SUMMARY ===",
  string.format("PlaceId: %s | Version: %s | UTC: %s", tostring(game.PlaceId), tostring(game.PlaceVersion), os.date("!%Y-%m-%d %H:%M:%S")),
  string.format("Remotes: %d | Prompts: %d | ClickDetectors: %d | Touch: %d", #remotes, #cand.prompts, #cand.clicks, #cand.touch),
  string.format("Rooms: %d | Money: %d | Clean: %d | NPCs: %d | Values: %d | Buttons: %d", #cand.rooms, #cand.money, #cand.clean, #cand.npcs, #cand.values, #cand.buttons),
  string.format("Scripts inventory: %d | Tree lines: %d%s", #scripts, lineCount, truncated and " (TRUNCATED)" or ""),
  "Files: " .. table.concat({ pathR or "err", pathC or "err", pathS or "err", pathT or "err" }, " | "),
  "",
  "=== REMOTES LIST ===",
  remText,
}
local sumText = table.concat(sumOut, "\n")
local okSum, errSum, pathSum = saveFile("SUMMARY_BK.txt", sumText)

local errs = {}
if not okR then table.insert(errs, "remotes:" .. tostring(errR)) end
if not okC then table.insert(errs, "cand:" .. tostring(errC)) end
if not okS then table.insert(errs, "scripts:" .. tostring(errS)) end
if not okT then table.insert(errs, "tree:" .. tostring(errT)) end
if not okSum then table.insert(errs, "summary:" .. tostring(errSum)) end

local msg = (#errs == 0)
  and string.format("SELESAI! remotes=%d | prompts=%d | npcs=%d | tree=%d -> %s", #remotes, #cand.prompts, #cand.npcs, lineCount, pathSum or pathR or "OK")
  or ("SELESAI PARSIAL (" .. table.concat(errs, "; ") .. ")")
setToast(msg)

if cap.setclipboard then
  pcall(setclipboard, sumText)
  print("[BK_Dump] SUMMARY_BK.txt (termasuk semua remotes) sudah disalin ke clipboard!")
end

if toastLbl and toastLbl.Parent then
  task.delay(10, function()
    if toastLbl and toastLbl.Parent and toastLbl.Parent.Parent then
      pcall(function() toastLbl.Parent:Destroy() end)
    end
  end)
end
