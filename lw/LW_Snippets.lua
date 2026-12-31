--[[
  LW_Snippets.lua v2 — Verified Last Warzone (place 93424865142343) remote snippet toolkit + workspace saver.
  Automatically saves ready-to-use files to executor workspace (LastWarzone/snippets/):
    - LastWarzone/snippets/LW_RemotesSnippet.lua   ready-to-paste Luau remote & path snippets
    - LastWarzone/snippets/LW_Profile.json         live server profile snapshot (GetState / ProfileBootstrap)
    - LastWarzone/snippets/LW_GameData.json        exported live config tables (GameConfig, UpgradeMath, LobbyBounds, LevelCatalog)
    - LastWarzone/snippets/SUMMARY_LW.txt          readable summary of live stats & saved paths
  (Falls back to flat root filenames LW_Snippets_* if subfolder writefile fails.)

  Runtime API via getgenv().LW_Snippets:
    LW.sync(), LW.buy("Damage"|"FireRate"|"Revenue"|"BonusSoldier"),
    LW.claimChest(), LW.claimGroupGems(), LW.saveAll(), LW.printStats()
]]

local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local HS = game:GetService("HttpService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local OUT_DIR = "LastWarzone/snippets"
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
  local flat = "LW_Snippets_" .. name
  local ok2, err2 = pcall(writefile, flat, text)
  if ok2 then return true, nil, flat end
  return false, tostring(err) .. " | " .. tostring(err2), nil
end

local function safeJson(val)
  local function sanitize(v, depth)
    if depth > 6 then return tostring(v) end
    local tv = typeof(v)
    if tv == "string" or tv == "number" or tv == "boolean" then
      if tv == "number" and (v ~= v or v == math.huge or v == -math.huge) then return 0 end
      return v
    elseif tv == "table" then
      local out = {}
      local count = 0
      for k, x in pairs(v) do
        count += 1
        if count > 400 then break end
        local tk = typeof(k)
        if tk == "string" or tk == "number" then
          local sv = sanitize(x, depth + 1)
          if sv ~= nil then out[tostring(k)] = sv end
        end
      end
      return out
    elseif tv == "Vector3" then
      return { x = v.X, y = v.Y, z = v.Z }
    elseif tv == "Color3" then
      return { r = v.R, g = v.G, b = v.B }
    elseif tv == "function" then
      return nil
    else
      return tostring(v)
    end
  end
  local ok, enc = pcall(function() return HS:JSONEncode(sanitize(val, 0)) end)
  return ok and enc or "{}"
end

local function getRemote(name)
  local folder = RS:FindFirstChild("Remotes") or RS:WaitForChild("Remotes", 5)
  return folder and (folder:FindFirstChild(name) or folder:WaitForChild(name, 3)) or nil
end

local LW = {
  profile = {},
  savedPaths = {},
  UPGRADES = { "Damage", "FireRate", "Revenue", "BonusSoldier" },
}

local function mergeProfile(t)
  if type(t) ~= "table" then return end
  for k, v in pairs(t) do LW.profile[k] = v end
end

function LW.sync()
  local rem = getRemote("GetState")
  if rem and rem:IsA("RemoteFunction") then
    local okG, state = pcall(rem.InvokeServer, rem)
    if okG and type(state) == "table" and type(state.coins) == "number" then
      mergeProfile(state)
      print(string.format("[LW_Snippets] GetState OK | Coins=%s | Gems=%s | Lv=%s/%s | DMG=%s RATE=%s REV=%s SOLDIER=+%s",
        tostring(LW.profile.coins), tostring(LW.profile.diamonds), tostring(LW.profile.level), tostring(LW.profile.maxLevel),
        tostring(LW.profile.damageLevel), tostring(LW.profile.fireRateLevel), tostring(LW.profile.revenueLevel), tostring(LW.profile.bonusSoldiers)))
      return true, LW.profile
    end
  end
  local ok, prof = pcall(function()
    local pb = RF:FindFirstChild("ProfileBootstrap") or RF:WaitForChild("ProfileBootstrap", 5)
    if not pb then return nil end
    local mod = require(pb)
    return type(mod) == "table" and type(mod.requestProfile) == "function" and mod.requestProfile() or nil
  end)
  if ok and type(prof) == "table" then
    mergeProfile(prof)
    print(string.format("[LW_Snippets] Sync OK | Coins=%s | Gems=%s | Lv=%s/%s | DMG=%s RATE=%s REV=%s SOLDIER=+%s",
      tostring(LW.profile.coins), tostring(LW.profile.diamonds), tostring(LW.profile.level), tostring(LW.profile.maxLevel),
      tostring(LW.profile.damageLevel), tostring(LW.profile.fireRateLevel), tostring(LW.profile.revenueLevel), tostring(LW.profile.bonusSoldiers)))
    return true, LW.profile
  end
  warn("[LW_Snippets] Sync gagal (GetState & ProfileBootstrap tidak tersedia)")
  return false, nil
end

function LW.buy(statName, arg2)
  local rem = getRemote("BuyUpgrade")
  if not rem then warn("[LW_Snippets] BuyUpgrade remote tidak ditemukan") return false, "missing_remote" end
  local defaultArg2 = (statName == "BonusSoldier") and 2 or 0
  local ok, resOk, msg, data = pcall(rem.InvokeServer, rem, statName, arg2 ~= nil and arg2 or defaultArg2)
  if not ok then warn("[LW_Snippets] BuyUpgrade error:", resOk) return false, resOk end
  mergeProfile(data)
  print(string.format("[LW_Snippets] BuyUpgrade(%s, %s) => ok=%s msg=%s | Coins=%s Gems=%s",
    tostring(statName), tostring(arg2 ~= nil and arg2 or defaultArg2), tostring(resOk), tostring(msg),
    tostring(LW.profile.coins), tostring(LW.profile.diamonds)))
  return resOk == true, msg, LW.profile
end

function LW.claimChest(arg)
  local rem = getRemote("ClaimLobbyChest")
  if not rem then warn("[LW_Snippets] ClaimLobbyChest tidak ditemukan") return 0 end
  local token = arg or LW.profile.chestReadyAt
  if type(token) ~= "number" then
    LW.sync()
    token = LW.profile.chestReadyAt
  end
  if type(token) ~= "number" then warn("[LW_Snippets] chestReadyAt tidak tersedia") return 0 end
  local ok, reward, prof, mult = pcall(rem.InvokeServer, rem, token)
  if not ok then warn("[LW_Snippets] ClaimLobbyChest error:", reward) return 0 end
  mergeProfile(prof)
  print(string.format("[LW_Snippets] ClaimLobbyChest(%s) => +%s koin (x%s) | Coins=%s | NextReady=%s",
    tostring(token), tostring(reward), tostring(mult or 1), tostring(LW.profile.coins), tostring(LW.profile.chestReadyAt)))
  return reward, LW.profile, mult
end

function LW.claimGroupGems()
  local rem = getRemote("ClaimGroupGems")
  if not rem then warn("[LW_Snippets] ClaimGroupGems tidak ditemukan") return "MISSING" end
  local ok, status, prof = pcall(rem.InvokeServer, rem)
  if not ok then warn("[LW_Snippets] ClaimGroupGems error:", status) return "ERROR" end
  mergeProfile(prof)
  print(string.format("[LW_Snippets] ClaimGroupGems => status=%s | Gems=%s",
    tostring(status), tostring(LW.profile.diamonds)))
  return status, LW.profile
end

local function exportGameDataTables()
  local dataOut = {
    placeId = game.PlaceId,
    placeVersion = game.PlaceVersion,
    capturedAt = os.date("!%Y-%m-%d %H:%M:%S UTC"),
    localPlayerAttributes = LocalPlayer and LocalPlayer:GetAttributes() or {},
    modules = {},
  }
  local targets = {
    { "Data", "GameConfig" },
    { "Data", "LevelCatalog" },
    { "Shared", "LobbyBounds" },
    { "Shared", "RoadGemRules" },
    { "Shared", "StoreCatalog" },
    { "Shared", "UpgradeMath" },
  }
  for _, t in ipairs(targets) do
    local ok, val = pcall(function()
      local folder = RS:FindFirstChild(t[1])
      local mod = folder and folder:FindFirstChild(t[2])
      return mod and require(mod) or nil
    end)
    if ok and type(val) == "table" then
      dataOut.modules[t[1] .. "." .. t[2]] = val
    end
  end
  return dataOut
end

local function buildLuaSnippetText()
  local p = LW.profile
  return table.concat({
    "-- Last Warzone (PlaceId=" .. tostring(game.PlaceId) .. " Ver=" .. tostring(game.PlaceVersion) .. ") Verified Snippets",
    "-- Generated: " .. os.date("!%Y-%m-%d %H:%M:%S UTC"),
    string.format("-- Snapshot: Coins=%s | Gems=%s | Lv=%s/%s | DMG=%s(%s) | RATE=%s(%s) | REV=%s(%s) | SOLDIER=+%s",
      tostring(p.coins), tostring(p.diamonds), tostring(p.level), tostring(p.maxLevel),
      tostring(p.damageLevel), tostring(p.damageCost), tostring(p.fireRateLevel), tostring(p.fireRateCost),
      tostring(p.revenueLevel), tostring(p.revenueCost), tostring(p.bonusSoldiers)),
    "",
    'local RS = game:GetService("ReplicatedStorage")',
    'local Remotes = RS:WaitForChild("Remotes")',
    "",
    "-- 1. Baca state live dari server",
    'local state = Remotes:WaitForChild("GetState"):InvokeServer()',
    "",
    "-- 2. Beli 4 Upgrade Resmi (Damage / FireRate / Revenue / BonusSoldier)",
    'local okDmg, msgDmg, profDmg   = Remotes:WaitForChild("BuyUpgrade"):InvokeServer("Damage", 0)',
    'local okRate, msgRate, profR   = Remotes:WaitForChild("BuyUpgrade"):InvokeServer("FireRate", 0)',
    'local okRev, msgRev, profRev   = Remotes:WaitForChild("BuyUpgrade"):InvokeServer("Revenue", 0)',
    'local okSol, msgSol, profSol   = Remotes:WaitForChild("BuyUpgrade"):InvokeServer("BonusSoldier", 2)',
    "",
    "-- 3. Klaim Chest (wajib kirim state.chestReadyAt!) & Group Gems",
    'local chestReward, chestProf, chestMult = Remotes:WaitForChild("ClaimLobbyChest"):InvokeServer(state.chestReadyAt)',
    'local grpStatus, grpProf       = Remotes:WaitForChild("ClaimGroupGems"):InvokeServer()',
    "",
    "-- 4. Mulai Campaign Run (runId = lastRunId + 1, level = selectedLevel)",
    'Remotes:WaitForChild("BeginCampaignRun"):FireServer((state.lastRunId or 0) + 1, state.selectedLevel or state.level or 1)',
    "",
    "-- 4. Trigger ProximityPrompt Lobby (Peti Gratis & 3 Permata Gratis)",
    'local cw = workspace:WaitForChild("CampaignWorld")',
    'local ls = cw:WaitForChild("Track"):WaitForChild("LobbyScenery")',
    'local chestPrompt = ls:WaitForChild("FreeChest"):FindFirstChildWhichIsA("ProximityPrompt", true)',
    'local gemPrompt   = ls:WaitForChild("PinkGemPile"):FindFirstChildWhichIsA("ProximityPrompt", true)',
    'if fireproximityprompt and chestPrompt then fireproximityprompt(chestPrompt) end',
    'if fireproximityprompt and gemPrompt then fireproximityprompt(gemPrompt) end',
    "",
    "-- 5. Path UI HUD Realtime (Koin, Permata, Tombol Next/Retry)",
    'local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")',
    'local hud = pg:WaitForChild("CampaignHUD")',
    'local coinLbl = hud:WaitForChild("Wallet"):WaitForChild("Coins"):WaitForChild("Value")',
    'local gemLbl  = hud:WaitForChild("Wallet"):WaitForChild("Diamonds"):WaitForChild("Value")',
    'local nextBtn = hud:WaitForChild("ResultOverlay"):WaitForChild("VictoryPanelCanvas"):WaitForChild("VictoryPanel"):WaitForChild("NextBtn")',
    'local retryBtn = hud:WaitForChild("ResultOverlay"):WaitForChild("RetryCanvas"):WaitForChild("FailCard"):WaitForChild("RetryGroup"):WaitForChild("ContinueBtn")',
  }, "\n")
end

function LW.saveAll()
  local p = LW.profile
  local chestRem = type(p.chestReadyAt) == "number" and (p.chestReadyAt - os.time()) or nil
  local chestTxt = chestRem and (chestRem <= 0 and "SIAP KLAIM!" or (math.floor(chestRem / 60) .. "m " .. (chestRem % 60) .. "d")) or "?"
  local luaText = buildLuaSnippetText()
  local profJson = safeJson(p)
  local gameDataJson = safeJson(exportGameDataTables())

  local saved, failed = {}, {}
  local files = {
    { "LW_RemotesSnippet.lua", luaText },
    { "LW_Profile.json", profJson },
    { "LW_GameData.json", gameDataJson },
  }
  for _, f in ipairs(files) do
    local ok, err, outPath = writeOut(f[1], f[2])
    if ok then
      LW.savedPaths[f[1]] = outPath
      table.insert(saved, outPath .. " (" .. #f[2] .. "B)")
    else
      table.insert(failed, f[1] .. ": " .. tostring(err))
    end
  end

  local summary = table.concat({
    "========== LAST WARZONE SNIPPET SUMMARY ==========",
    "PlaceId: " .. tostring(game.PlaceId) .. " | Ver: " .. tostring(game.PlaceVersion) .. " | UTC: " .. os.date("!%Y-%m-%d %H:%M:%S"),
    string.format("Coins: %s | Diamonds: %s | Coins/Kill: %s | RevMult: %s",
      tostring(p.coins), tostring(p.diamonds), tostring(p.coinsPerKill), tostring(p.revenueMultiplier)),
    string.format("Weapon: %s (Tier %s) | Soldier DPS: %s | BonusSoldiers: +%s",
      tostring(p.weaponName), tostring(p.weaponTier), tostring(p.soldierDps), tostring(p.bonusSoldiers)),
    string.format("Level: %s / Max %s (Best %s, Won %s, Mode %s)",
      tostring(p.level), tostring(p.maxLevel), tostring(p.personalBest), tostring(p.levelsWon), tostring(p.mode)),
    string.format("Damage Lv%s (Cost %s) | FireRate Lv%s (Cost %s) | Revenue Lv%s (Cost %s)",
      tostring(p.damageLevel), tostring(p.damageCost), tostring(p.fireRateLevel), tostring(p.fireRateCost),
      tostring(p.revenueLevel), tostring(p.revenueCost)),
    string.format("Free Chest: %s | GroupGemsClaimed: %s", chestTxt, tostring(p.groupGemsClaimed)),
    "Saved files:",
    "  " .. (#saved > 0 and table.concat(saved, "\n  ") or "(none)"),
    #failed > 0 and ("Failed:\n  " .. table.concat(failed, "\n  ")) or "Status: ALL SAVED OK",
    "==================================================",
  }, "\n")

  local okSum, _, sumPath = writeOut("SUMMARY_LW.txt", summary)
  if okSum then LW.savedPaths["SUMMARY_LW.txt"] = sumPath end
  print(summary)
  if cap.setclipboard then
    pcall(setclipboard, luaText)
    print("[LW_Snippets] LW_RemotesSnippet.lua juga disalin ke clipboard!")
  end
  return #failed == 0, saved, failed
end

function LW.printStats(skipSync)
  if not skipSync and next(LW.profile) == nil then LW.sync() end
  LW.saveAll()
end

if typeof(getgenv) == "function" then
  getgenv().LW_Snippets = LW
end

LW.sync()
LW.saveAll()
return LW
