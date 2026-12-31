--[[
  LW_Snippets.lua — Standalone verified Last Warzone (place 93424865142343) remote snippet toolkit.
  Every remote & argument below is 100% verified from GameClient + SimpleSpy captures (zero guesses).

  Usage after loadstring:
    local LW = getgenv().LW_Snippets
    LW.sync()                   -- read live profile via ReplicatedFirst.ProfileBootstrap.requestProfile
    LW.buy("Damage")            -- BuyUpgrade:InvokeServer("Damage", 0)
    LW.buy("FireRate")          -- BuyUpgrade:InvokeServer("FireRate", 0)
    LW.buy("Revenue")           -- BuyUpgrade:InvokeServer("Revenue", 0)
    LW.buy("BonusSoldier")      -- BuyUpgrade:InvokeServer("BonusSoldier", 0)
    LW.claimChest()             -- ClaimLobbyChest:InvokeServer()
    LW.claimGroupGems()         -- ClaimGroupGems:InvokeServer()
    LW.printStats()             -- print live coins, gems, levels, costs, DPS, chest timer
]]

local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local function getRemote(name)
  local folder = RS:FindFirstChild("Remotes") or RS:WaitForChild("Remotes", 5)
  return folder and (folder:FindFirstChild(name) or folder:WaitForChild(name, 3)) or nil
end

local LW = {
  profile = {},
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
  local ok, resOk, msg, data = pcall(rem.InvokeServer, rem, statName, arg2 or 0)
  if not ok then warn("[LW_Snippets] BuyUpgrade error:", resOk) return false, resOk end
  mergeProfile(data)
  print(string.format("[LW_Snippets] BuyUpgrade(%s) => ok=%s msg=%s | Coins=%s",
    tostring(statName), tostring(resOk), tostring(msg), tostring(LW.profile.coins)))
  return resOk == true, msg, LW.profile
end

function LW.claimChest(arg)
  local rem = getRemote("ClaimLobbyChest")
  if not rem then warn("[LW_Snippets] ClaimLobbyChest tidak ditemukan") return 0 end
  local ok, reward, prof, extra = pcall(rem.InvokeServer, rem, arg)
  if not ok then warn("[LW_Snippets] ClaimLobbyChest error:", reward) return 0 end
  mergeProfile(prof)
  print(string.format("[LW_Snippets] ClaimLobbyChest => reward=%s extra=%s | Coins=%s",
    tostring(reward), tostring(extra), tostring(LW.profile.coins)))
  return reward, LW.profile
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

function LW.printStats(skipSync)
  local p = LW.profile
  if not skipSync and next(p) == nil then LW.sync() p = LW.profile end
  local chestRem = type(p.chestReadyAt) == "number" and (p.chestReadyAt - os.time()) or nil
  local chestTxt = chestRem and (chestRem <= 0 and "SIAP KLAIM!" or (math.floor(chestRem / 60) .. "m " .. (chestRem % 60) .. "d")) or "?"
  print("========== LAST WARZONE LIVE PROFILE ==========")
  print(string.format("Coins: %s | Diamonds: %s | Coins/Kill: %s | RevMult: %s",
    tostring(p.coins), tostring(p.diamonds), tostring(p.coinsPerKill), tostring(p.revenueMultiplier)))
  print(string.format("Weapon: %s (Tier %s) | Soldier DPS: %s | BonusSoldiers: +%s",
    tostring(p.weaponName), tostring(p.weaponTier), tostring(p.soldierDps), tostring(p.bonusSoldiers)))
  print(string.format("Level: %s / Max %s (Best %s, Won %s, Mode %s)",
    tostring(p.level), tostring(p.maxLevel), tostring(p.personalBest), tostring(p.levelsWon), tostring(p.mode)))
  print(string.format("Damage Lv%s (Cost %s) | FireRate Lv%s (Cost %s) | Revenue Lv%s (Cost %s)",
    tostring(p.damageLevel), tostring(p.damageCost), tostring(p.fireRateLevel), tostring(p.fireRateCost),
    tostring(p.revenueLevel), tostring(p.revenueCost)))
  print(string.format("Free Chest: %s | GroupGemsClaimed: %s", chestTxt, tostring(p.groupGemsClaimed)))
  print("===============================================")
end

if typeof(getgenv) == "function" then
  getgenv().LW_Snippets = LW
end

LW.sync()
LW.printStats(true)
return LW
