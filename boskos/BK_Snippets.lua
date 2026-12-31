--[[
  BK_Snippets.lua (v1.3) — Live data, GUI tree & screen watcher exporter for Simulator Bos Kos
  PlaceId: 80903798759215

  Saves ready-to-use files to executor workspace (AxaHub/BosKos_Snippets/, with flat fallback BK_Snippets_*):
    - BK_RemotesSnippet.lua   ready-to-paste Luau remote & ProximityPrompt snippets discovered live
    - BK_Profile.json         live LocalPlayer attributes, Plot Lots & JuraganKost buttons snapshot
    - BK_GameData.json        exported live data tables from ReplicatedStorage.Shared ModuleScripts
    - BK_SharedRemotes.json   dedicated Shared.Remotes + KostRequest:InvokeServer("State") snapshot
    - BK_GuiDump.txt          full PlayerGui.JuraganKost GUI tree (Name, Class, Visible, Text, Color, Pos/Size)
    - BK_Screen_<Name>.txt    auto-captured live GUI tree whenever PayScreen / CheckScreen / RepairScreen / KostPanel opens!
    - SUMMARY_BK.txt          concise summary of remotes, prompts, stats & saved paths (copied to clipboard)

  Runtime API via getgenv().BK_Snippets:
    BK.saveAll(), BK.dumpJuraganGui(), BK.watchScreens(), BK.stopWatch(), BK.printStats()
]]

local RS = game:GetService("ReplicatedStorage")
local HS = game:GetService("HttpService")
local Players = game:GetService("Players")
repeat task.wait() until Players.LocalPlayer
local LocalPlayer = Players.LocalPlayer

local OUT_DIR = "AxaHub/BosKos_Snippets"
local cap = {
  writefile    = typeof(writefile) == "function",
  makefolder   = typeof(makefolder) == "function",
  isfolder     = typeof(isfolder) == "function",
  setclipboard = typeof(setclipboard) == "function",
}

local function ensureDir(path)
  if not cap.makefolder then return end
  local acc = ""
  for part in string.gmatch(path, "[^/]+") do
    acc = (acc == "") and part or (acc .. "/" .. part)
    local exists = false
    if cap.isfolder then
      local ok, res = pcall(isfolder, acc)
      exists = ok and res == true
    end
    if not exists then pcall(makefolder, acc) end
  end
end

local function writeOut(name, text)
  if not cap.writefile then return false, "writefile tidak tersedia", nil end
  ensureDir(OUT_DIR)
  local full = OUT_DIR .. "/" .. name
  local ok, err = pcall(writefile, full, text)
  if ok then return true, nil, full end
  local flat = "BK_Snippets_" .. name
  local ok2, err2 = pcall(writefile, flat, text)
  if ok2 then return true, nil, flat end
  return false, tostring(err) .. " | " .. tostring(err2), nil
end

local function quote(s) return string.format("%q", tostring(s)) end

local function pathOf(inst)
  if not inst then return "nil" end
  if inst == game then return "game" end
  local chain, cur, guard = {}, inst, 0
  while cur and cur ~= game and guard < 64 do
    guard += 1
    table.insert(chain, 1, cur)
    cur = cur.Parent
  end
  if cur ~= game then return "nil" end
  local first = chain[1]
  local okSvc, svc = pcall(game.GetService, game, first.ClassName)
  local expr = (okSvc and svc == first)
    and ("game:GetService(" .. quote(first.ClassName) .. ")")
    or ("game:WaitForChild(" .. quote(first.Name) .. ")")
  for i = 2, #chain do
    local node = chain[i]
    if node == LocalPlayer then
      expr = 'game:GetService("Players").LocalPlayer'
    else
      expr = expr .. ":WaitForChild(" .. quote(node.Name) .. ")"
    end
  end
  return expr
end

local function safeJson(val)
  local seen = {}
  local function safeStr(x)
    local ok, s = pcall(tostring, x)
    return ok and s or "<err>"
  end
  local function sanitize(v, depth)
    if depth > 6 then return safeStr(v) end
    local tv = typeof(v)
    if tv == "string" or tv == "number" or tv == "boolean" then
      if tv == "number" and (v ~= v or math.abs(v) == math.huge) then return 0 end
      return v
    elseif tv == "table" then
      if seen[v] then return "<cycle>" end
      seen[v] = true
      local out, count = {}, 0
      pcall(function()
        for k, x in pairs(v) do
          count += 1
          if count > 400 then break end
          local tk = typeof(k)
          if tk == "string" or tk == "number" then
            local sv = sanitize(x, depth + 1)
            if sv ~= nil then out[safeStr(k)] = sv end
          end
        end
      end)
      seen[v] = nil
      return out
    elseif tv == "Vector3" then return { x = v.X, y = v.Y, z = v.Z }
    elseif tv == "Color3" then return { r = v.R, g = v.G, b = v.B }
    elseif tv == "function" then return nil
    else return safeStr(v) end
  end
  local ok, enc = pcall(function() return HS:JSONEncode(sanitize(val, 0)) end)
  return ok and enc or "{}"
end

local DATA_WORDS = {
  "data", "config", "item", "room", "kamar", "kos", "kost", "upgrade", "shop", "toko",
  "furni", "perabot", "quest", "misi", "reward", "hadiah", "staff", "npc", "tenant",
  "penyewa", "price", "harga", "level", "rebirth", "remote", "balance", "check",
  "applicant", "pass", "communit", "facilit", "court", "vehicle", "rule", "guide",
}
local function isDataModule(name)
  local lo = string.lower(name)
  for _, w in ipairs(DATA_WORDS) do
    if string.find(lo, w, 1, true) then return true end
  end
  return false
end

local BK = { profile = {}, remotes = {}, prompts = {}, savedPaths = {}, _watchConns = {}, _lastWatch = {} }
if getgenv and type(getgenv().BK_Snippets) == "table" and type(getgenv().BK_Snippets.stopWatch) == "function" then
  pcall(getgenv().BK_Snippets.stopWatch)
end

function BK.collectProfile()
  local prof = {
    placeId = game.PlaceId,
    placeVersion = game.PlaceVersion,
    capturedAt = os.date("!%Y-%m-%d %H:%M:%S UTC"),
    userId = LocalPlayer.UserId,
    name = LocalPlayer.Name,
    leaderstats = {},
    values = {},
    attributes = {},
  }
  local ls = LocalPlayer:FindFirstChild("leaderstats")
  if ls then
    for _, v in ipairs(ls:GetChildren()) do
      if v:IsA("ValueBase") then
        local ok, val = pcall(function() return v.Value end)
        if ok then prof.leaderstats[v.Name] = val end
      end
    end
  end
  for _, d in ipairs(LocalPlayer:GetDescendants()) do
    if d:IsA("ValueBase") and (not ls or not d:IsDescendantOf(ls)) then
      local ok, val = pcall(function() return d.Value end)
      if ok then prof.values[d:GetFullName()] = val end
    end
  end
  local okA, attrs = pcall(LocalPlayer.GetAttributes, LocalPlayer)
  if okA and type(attrs) == "table" then prof.attributes = attrs end

  -- Snapshot live Plot Lots (JSON Info) & People counts + JuraganKost GUI buttons
  prof.plotLots = {}
  prof.juraganGui = {}
  local plotName = prof.attributes and prof.attributes.Plot
  if type(plotName) == "string" then
    local plotsF = workspace:FindFirstChild("Plots")
    local myPlot = plotsF and plotsF:FindFirstChild(plotName)
    local lotsF = myPlot and myPlot:FindFirstChild("Lots")
    if lotsF then
      for _, lot in ipairs(lotsF:GetChildren()) do
        local infoRaw = lot:GetAttribute("Info")
        if type(infoRaw) == "string" then
          local okJ, dec = pcall(function() return HS:JSONDecode(infoRaw) end)
          prof.plotLots[lot.Name] = (okJ and dec) or infoRaw
        end
      end
    end
  end
  local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
  local jk = pg and pg:FindFirstChild("JuraganKost")
  if jk then
    local okG, gDesc = pcall(jk.GetDescendants, jk)
    if okG and type(gDesc) == "table" then
      for _, g in ipairs(gDesc) do
        if g:IsA("GuiButton") or g:IsA("ScreenGui") then
          local txt = ""
          if g:IsA("TextButton") then
            local okT, t = pcall(function() return g.Text end)
            if okT and type(t) == "string" then txt = t end
          end
          table.insert(prof.juraganGui, { class = g.ClassName, path = pathOf(g), text = txt, visible = g.Visible })
          if #prof.juraganGui >= 120 then break end
        end
      end
    end
  end
  BK.profile = prof
  return prof
end

function BK.collectRemotesAndPrompts()
  local rems, prompts = {}, {}
  local remCls = { RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true }
  for _, root in ipairs({ RS, workspace }) do
    local ok, desc = pcall(root.GetDescendants, root)
    if ok and type(desc) == "table" then
      for i, inst in ipairs(desc) do
        if i % 3000 == 0 then task.wait() end
        local okC, cls = pcall(function() return inst.ClassName end)
        if okC then
          if remCls[cls] then
            table.insert(rems, { name = inst.Name, class = cls, path = pathOf(inst) })
          elseif cls == "ProximityPrompt" then
            table.insert(prompts, {
              action = inst.ActionText, object = inst.ObjectText,
              hold = inst.HoldDuration, dist = inst.MaxActivationDistance, path = pathOf(inst),
            })
          end
        end
      end
    end
  end
  table.sort(rems, function(a, b) return a.path < b.path end)
  BK.remotes, BK.prompts = rems, prompts
  return rems, prompts
end

local function requireWithTimeout(modScript, timeoutSec)
  local done, okR, res = false, false, nil
  local co = task.spawn(function()
    okR, res = pcall(require, modScript)
    done = true
  end)
  local deadline = os.clock() + (timeoutSec or 0.35)
  while not done and os.clock() < deadline do task.wait(0.02) end
  if not done then
    pcall(task.cancel, co)
    return false, nil
  end
  return okR, res
end

function BK.collectGameData()
  local dump = {
    placeId = game.PlaceId,
    placeVersion = game.PlaceVersion,
    capturedAt = os.date("!%Y-%m-%d %H:%M:%S UTC"),
    modules = {},
    sharedRemotes = {},
    liveState = nil,
  }
  local shared = RS:FindFirstChild("Shared")
  local ok, desc = pcall(RS.GetDescendants, RS)
  if ok and type(desc) == "table" then
    local loaded = 0
    for _, inst in ipairs(desc) do
      if loaded >= 60 then break end
      local inShared = shared and inst:IsDescendantOf(shared)
      if inst:IsA("ModuleScript") and (inShared or isDataModule(inst.Name)) then
        local okR, mod = requireWithTimeout(inst, 0.35)
        if okR and type(mod) == "table" then
          local full = inst:GetFullName()
          dump.modules[full] = mod
          loaded += 1
          if inst.Name == "Remotes" and inShared then
            for rk, rv in pairs(mod) do
              dump.sharedRemotes[tostring(rk)] = {
                type = typeof(rv),
                val = (typeof(rv) == "Instance") and pathOf(rv) or tostring(rv),
              }
            end
          end
        end
      end
    end
  end
  -- Snapshot live state resmi lewat KostRequest:InvokeServer("State")
  local kr = RS:FindFirstChild("KostRequest")
  if kr and kr:IsA("RemoteFunction") then
    local okS, r1, r2 = pcall(function() return kr:InvokeServer("State") end)
    if okS then
      dump.liveState = (type(r2) == "table" and r2) or (type(r1) == "table" and r1) or nil
    end
  end
  return dump
end

local function buildSnippetText()
  local lines = {
    "--==================================================================",
    "-- Simulator Bos Kos — Live Remotes & Prompts Snippet",
    "-- PlaceId: " .. tostring(game.PlaceId) .. " | Ver: " .. tostring(game.PlaceVersion),
    "--==================================================================",
    "",
    "-- === REMOTES (" .. #BK.remotes .. ") ===",
  }
  for _, r in ipairs(BK.remotes) do
    local call = (r.class == "RemoteFunction") and ":InvokeServer()" or ":FireServer()"
    table.insert(lines, string.format("-- [%s] %s", r.class, r.name))
    table.insert(lines, r.path .. call)
  end
  table.insert(lines, "")
  table.insert(lines, "-- === PROXIMITY PROMPTS (" .. #BK.prompts .. ") ===")
  for i = 1, math.min(#BK.prompts, 80) do
    local p = BK.prompts[i]
    table.insert(lines, string.format("-- %s | %s (hold=%.1fs, dist=%.0f)", tostring(p.action), tostring(p.object), p.hold, p.dist))
    table.insert(lines, "fireproximityprompt(" .. p.path .. ")")
  end
  return table.concat(lines, "\n")
end

function BK.printStats()
  print("========== SIMULATOR BOS KOS LIVE PROFILE ==========")
  for k, v in pairs(BK.profile.leaderstats or {}) do
    print("  [leaderstats] " .. tostring(k) .. " = " .. tostring(v))
  end
  for k, v in pairs(BK.profile.attributes or {}) do
    print("  [attr] " .. tostring(k) .. " = " .. tostring(v))
  end
  print(string.format("  Remotes: %d | Prompts: %d", #BK.remotes, #BK.prompts))
  print("====================================================")
end

function BK.dumpGuiSubtree(root, maxLines, maxDepth)
  if not root then return "-- (root nil)" end
  local out, cnt, trunc = {}, 0, false
  maxLines = maxLines or 3500
  maxDepth = maxDepth or 14

  local function fmtColor(c)
    if typeof(c) ~= "Color3" then return "" end
    return string.format(" rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
  end

  local function walk(inst, depth)
    if trunc or depth > maxDepth then return end
    cnt += 1
    if cnt % 200 == 0 then task.wait() end
    if cnt > maxLines then trunc = true; return end
    local okC, cls, nm = pcall(function() return inst.ClassName, inst.Name end)
    if not okC then return end
    local info = string.rep("  ", depth) .. tostring(nm) .. " [" .. tostring(cls) .. "]"
    if inst:IsA("GuiObject") then
      local okV, vis = pcall(function() return inst.Visible end)
      if okV then info = info .. (vis and " vis=1" or " vis=0") end
      local okP, ap, as = pcall(function() return inst.AbsolutePosition, inst.AbsoluteSize end)
      if okP and ap and as then
        info = info .. string.format(" rect=(%.0f,%.0f %.0fx%.0f)", ap.X, ap.Y, as.X, as.Y)
      end
      local okBg, bg, tr = pcall(function() return inst.BackgroundColor3, inst.BackgroundTransparency end)
      if okBg and tr and tr < 0.99 then info = info .. fmtColor(bg) end
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
      local okT, txt = pcall(function() return inst.Text end)
      if okT and type(txt) == "string" and txt ~= "" then
        if #txt > 80 then txt = string.sub(txt, 1, 80) .. "..." end
        info = info .. " text=" .. quote(txt)
      end
    end
    local okA, attrs = pcall(inst.GetAttributes, inst)
    if okA and type(attrs) == "table" and next(attrs) ~= nil then
      local ap = {}
      for k, v in pairs(attrs) do table.insert(ap, tostring(k) .. "=" .. tostring(v)) end
      table.sort(ap)
      info = info .. " @{" .. table.concat(ap, ", ") .. "}"
    end
    table.insert(out, info)
    local okCh, kids = pcall(inst.GetChildren, inst)
    if okCh and type(kids) == "table" then
      for _, ch in ipairs(kids) do walk(ch, depth + 1) end
    end
  end

  table.insert(out, "-- GUI Dump: " .. pathOf(root) .. " | UTC: " .. os.date("!%Y-%m-%d %H:%M:%S"))
  walk(root, 0)
  if trunc then table.insert(out, "-- TRUNCATED at " .. tostring(maxLines) .. " lines") end
  return table.concat(out, "\n"), #out
end

function BK.dumpJuraganGui()
  local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
  local jk = pg and pg:FindFirstChild("JuraganKost")
  if not jk then return false, "PlayerGui.JuraganKost tidak ditemukan", nil, 0 end
  local txt, lineN = BK.dumpGuiSubtree(jk, 3500, 14)
  local ok, err, savedPath = writeOut("BK_GuiDump.txt", txt)
  return ok, err, savedPath, lineN
end

function BK.stopWatch()
  if type(BK._watchConns) == "table" then
    for _, c in ipairs(BK._watchConns) do pcall(function() c:Disconnect() end) end
    table.clear(BK._watchConns)
  end
end

-- Auto-capture live GUI tree saat PayScreen / CheckScreen / RepairScreen / KostPanel / Shop / Phone / Receipt muncul atau Visible=true!
function BK.watchScreens()
  BK.stopWatch()
  local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
  local jk = pg and pg:FindFirstChild("JuraganKost")
  local canvas = jk and jk:FindFirstChild("Canvas")
  local targetRoot = canvas or jk
  if not targetRoot then return false end

  local function isTargetScreen(nm)
    local lo = string.lower(tostring(nm or ""))
    return lo == "payscreen" or lo == "checkscreen" or lo == "repairscreen"
      or lo == "receipt" or lo == "kostpanel" or lo == "shop" or lo == "phone"
      or string.find(lo, "screen", 1, true) ~= nil or string.find(lo, "pay", 1, true) ~= nil
      or string.find(lo, "panel", 1, true) ~= nil
  end

  local function captureScreen(ch)
    if not ch or not ch.Parent then return end
    local nm = tostring(ch.Name or "Screen")
    local now = os.clock()
    if (now - (BK._lastWatch[nm] or 0)) < 1.5 then return end
    BK._lastWatch[nm] = now
    task.delay(0.35, function()
      if not ch or not ch.Parent then return end
      local safe = nm:gsub("[^%w_]", "_")
      local txt, ln = BK.dumpGuiSubtree(ch, 2000, 12)
      local ok, _, sp = writeOut("BK_Screen_" .. safe .. ".txt", txt)
      if ok then
        print(string.format("[BK_Snippets] Auto-captured %s (%d lines) -> %s", nm, ln, tostring(sp)))
      end
    end)
  end

  local function hookVisible(ch)
    if ch:IsA("GuiObject") and isTargetScreen(ch.Name) then
      table.insert(BK._watchConns, ch:GetPropertyChangedSignal("Visible"):Connect(function()
        if ch.Visible then captureScreen(ch) end
      end))
    end
  end

  for _, existing in ipairs(targetRoot:GetChildren()) do
    hookVisible(existing)
  end
  table.insert(BK._watchConns, targetRoot.ChildAdded:Connect(function(ch)
    if isTargetScreen(ch.Name) then
      captureScreen(ch)
      hookVisible(ch)
    end
  end))
  print("[BK_Snippets] Live Screen Watcher AKTIF di " .. pathOf(targetRoot) .. " (ChildAdded + Visible toggle)")
  return true
end

function BK.saveAll()
  BK.collectProfile()
  BK.collectRemotesAndPrompts()
  local gd = BK.collectGameData()
  local modCount = 0
  for _ in pairs(gd.modules) do modCount += 1 end

  local snipTxt = buildSnippetText()
  local ok1, err1, p1 = writeOut("BK_RemotesSnippet.lua", snipTxt)
  local ok2, err2, p2 = writeOut("BK_Profile.json", safeJson(BK.profile))
  local ok3, err3, p3 = writeOut("BK_GameData.json", safeJson(gd))
  local ok5, err5, p5 = writeOut("BK_SharedRemotes.json", safeJson({ sharedRemotes = gd.sharedRemotes, liveState = gd.liveState }))
  local ok6, err6, p6, guiLines = BK.dumpJuraganGui()

  local sumLines = {
    "=== SIMULATOR BOS KOS SNIPPETS SUMMARY (v1.3) ===",
    string.format("PlaceId: %s | Version: %s | UTC: %s", tostring(game.PlaceId), tostring(game.PlaceVersion), os.date("!%Y-%m-%d %H:%M:%S")),
    string.format("Remotes: %d | Prompts: %d | Data Modules: %d | LiveState: %s | GuiLines: %d", #BK.remotes, #BK.prompts, modCount, gd.liveState and "OK" or "nil", guiLines or 0),
    "Saved Files:",
    "  1. " .. (ok1 and p1 or ("GAGAL: " .. tostring(err1))),
    "  2. " .. (ok2 and p2 or ("GAGAL: " .. tostring(err2))),
    "  3. " .. (ok3 and p3 or ("GAGAL: " .. tostring(err3))),
    "  4. " .. (ok5 and p5 or ("GAGAL: " .. tostring(err5))),
    "  5. " .. (ok6 and p6 or ("GAGAL: " .. tostring(err6))),
    "",
    snipTxt,
  }
  local sumTxt = table.concat(sumLines, "\n")
  local ok4, err4, p4 = writeOut("SUMMARY_BK.txt", sumTxt)
  BK.savedPaths = { snippet = p1, profile = p2, gamedata = p3, sharedRemotes = p5, guiDump = p6, summary = p4 }

  if cap.setclipboard then pcall(setclipboard, sumTxt) end
  local msg = (ok1 and ok2 and ok3 and ok4 and ok5 and ok6)
    and string.format("[BK_Snippets v1.3] SAVED 6 file (%d remotes, %d modules, %d gui lines) -> %s", #BK.remotes, modCount, guiLines or 0, p4 or OUT_DIR)
    or ("[BK_Snippets v1.3] PARSIAL: " .. table.concat({ tostring(err1 or ""), tostring(err2 or ""), tostring(err3 or ""), tostring(err4 or ""), tostring(err5 or ""), tostring(err6 or "") }, " "))
  print(msg)
  return BK.savedPaths
end

if getgenv then getgenv().BK_Snippets = BK end
BK.saveAll()
BK.watchScreens()
BK.printStats()
