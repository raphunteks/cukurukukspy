--[[
  LW_Hub.lua v2 — Last Warzone (place 93424865142343) feature hub, Delta executor.
  UI: light neobrutalism, mobile first (phone / tablet / desktop layouts), draggable, minimizable.

  Tabs and features
    Farm     Auto farm koin, Gerbang terbaik otomatis, Lompat ke garis finish
    Tempur   Kill aura (fokus rintangan dulu), ESP zombie, God mode, Tembus rintangan
    Upgrade  Auto upgrade pintar (kenaikan stat per koin), Auto klaim hadiah, Redeem kode promo
    Server   Server hop (sepi / ping rendah / acak), auto hop saat lag, Anti-AFK
    Info     kemampuan executor, status config, unload

  NOTHING in CFG has been verified on this game build. Generic guesses are marked HEURISTIC; values only
  the game can tell (remote names, argument shapes, folder paths, prices) are nil and the feature that
  needs them stays LOCKED and says what is missing. Fill them from LW_Dump and LW_RemoteSpy output.

  Path fields take a function that returns the Instance, e.g.
    remote = function() return game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Upgrade") end
  Each is resolved once with a 3 s timeout (and retried after 15 s if it was missing).
]]

-- Forward-declare Logic so CFG.Coins.get can call Logic.parseMoney safely
local Logic = {}

-- Live server snapshot populated from Remotes.GetState, ProfileBootstrap, & BuyUpgrade / Claim returns
local LWServer = {}
local function getLWRemote(name)
  local rs = game:GetService("ReplicatedStorage")
  local rem = rs:FindFirstChild("Remotes") or rs:WaitForChild("Remotes", 3)
  return rem and (rem:FindFirstChild(name) or rem:WaitForChild(name, 3)) or nil
end
local function campaignWorld() return workspace:FindFirstChild("CampaignWorld") or workspace:WaitForChild("CampaignWorld", 3) end
local function buyUpgradeRemote() return getLWRemote("BuyUpgrade") end
local function claimChestRemote() return getLWRemote("ClaimLobbyChest") end
local function claimGroupRemote() return getLWRemote("ClaimGroupGems") end
local function levelCompletedRemote() return getLWRemote("LevelCompleted") end
local function readHudMoney(nodeName)
  local lp = game:GetService("Players").LocalPlayer
  local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
  local hud = pg and pg:FindFirstChild("CampaignHUD")
  local wal = hud and hud:FindFirstChild("Wallet")
  local box = wal and wal:FindFirstChild(nodeName)
  local lbl = box and box:FindFirstChild("Value")
  if lbl and lbl:IsA("TextLabel") then
    return lbl.Text
  end
  return nil
end
local function setHudMoney(nodeName, num)
  if type(num) ~= "number" then return end
  local lp = game:GetService("Players").LocalPlayer
  local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
  local hud = pg and pg:FindFirstChild("CampaignHUD")
  local wal = hud and hud:FindFirstChild("Wallet")
  local box = wal and wal:FindFirstChild(nodeName)
  local lbl = box and box:FindFirstChild("Value")
  if lbl and lbl:IsA("TextLabel") then
    local txt
    if num >= 1e9 then txt = string.format("%.1fB", num / 1e9)
    elseif num >= 1e6 then txt = string.format("%.1fM", num / 1e6)
    elseif num >= 1e3 then txt = string.format("%.1fK", num / 1e3)
    else txt = tostring(math.floor(num)) end
    pcall(function() lbl.Text = txt end)
  end
end
local function syncLWProfile()
  -- 1. Primary: verified ReplicatedStorage.Remotes.GetState (authoritative integer coins, costs, levels, chestReadyAt)
  local okG, state = pcall(function()
    local r = getLWRemote("GetState")
    return r and r:IsA("RemoteFunction") and r:InvokeServer() or nil
  end)
  if okG and type(state) == "table" and type(state.coins) == "number" then
    for k, v in pairs(state) do LWServer[k] = v end
    LWServer._lastSync = os.clock()
    setHudMoney("Coins", LWServer.coins)
    if type(LWServer.diamonds) == "number" then setHudMoney("Diamonds", LWServer.diamonds) end
    return true, LWServer
  end
  -- 2. Fallback: ReplicatedFirst.ProfileBootstrap.requestProfile
  local ok, prof = pcall(function()
    local rf = game:GetService("ReplicatedFirst")
    local pb = rf:FindFirstChild("ProfileBootstrap") or rf:WaitForChild("ProfileBootstrap", 3)
    if not pb then return nil end
    local mod = require(pb)
    return type(mod) == "table" and type(mod.requestProfile) == "function" and mod.requestProfile() or nil
  end)
  if ok and type(prof) == "table" and type(prof.coins) == "number" then
    for k, v in pairs(prof) do LWServer[k] = v end
    LWServer._lastSync = os.clock()
    return true, LWServer
  end
  return false, nil
end

local getSquadRoot -- forward-declared for live squad & ESP helpers
local Squad = {
  arenaHalf = 10.5, arenaTrack = nil,
  liveDpsEst = 0,
  barrelTrack = setmetatable({}, { __mode = "k" }),
}

local CFG = {
  Zombie = {
    container = campaignWorld,
    namePatterns = { "enemygroup_", "boss" },
    excludePatterns = { "soldier_", "lobbyplayer_" },
    espRange = 350,
  },
  Coin = {
    container = campaignWorld,
    namePatterns = { "coindrop" },
    radius = 500, perTick = 8, interval = 0.1,
    allowTeleport = false,
  },
  Coins = {
    -- Authoritative server coins from Remotes.GetState / BuyUpgrade (never overwritten by stale HUD text!)
    get = function()
      local hudTxt = readHudMoney("Coins")
      local hudVal = hudTxt and Logic.parseMoney(hudTxt) or nil
      if hudVal and LWServer.coins ~= nil and math.abs(hudVal - LWServer.coins) > math.max(50, hudVal * 0.08) then
        if os.clock() - (LWServer._lastSync or 0) >= 3 then
          LWServer._lastSync = os.clock()
          task.spawn(syncLWProfile)
        end
      end
      return LWServer.coins ~= nil and LWServer.coins or hudVal
    end,
  },
  Gate = {
    container = campaignWorld, aheadMax = 140, groupDepth = 10, approach = 45,
    forward = Vector3.new(0, 0, 1), -- Verified from dump: Lobby Z=-26.25 -> Start Z=+1.7 -> Track Z=+74.9..+199.3
  },
  Troops = {
    -- Realtime in-run squad count (falls back to lobby start squad 1 + bonusSoldiers + permanentSoldier)
    get = function()
      if Squad.getLive then
        local live = Squad.getLive()
        if live and live > 0 then return live end
      end
      return type(LWServer.bonusSoldiers) == "number" and (1 + LWServer.bonusSoldiers + (LWServer.permanentSoldier and 1 or 0)) or nil
    end,
    assumed = 10,
  },
  KillAura = {
    mode = nil,                 -- "remote" (needs remote + buildArgs) or "void" (network ownership)
    remote = nil,               -- function → the gun's RemoteEvent/RemoteFunction (from spy log)
    buildArgs = nil,            -- function(targetModel, humanoidOrNil, rootPart, kind) → {args...}; kind = "zombie"|"obstacle"
    range = 70, interval = 0.15, perTick = 6,
  },
  God = {
    blockRemotes = {},          -- remote NAMES the client fires when it takes damage (from spy log)
    healLoop = true,            -- local refill: only works if damage is applied client-side
    touchShield = false,        -- EXPERIMENTAL: also stops touch pickups and gates
  },
  Upgrade = {
    interval = 1.0,
    mode = "smart",             -- "smart" = best stat gain per coin, "rotate" = take turns
    items = {
      -- 3 Coin upgrades verified on live Last Warzone (maxLevel from Data.GameConfig: 50 / 50 / 500)
      { label = "Damage",    remote = buyUpgradeRemote, args = { "Damage", 0 },   button = nil, cost = function() return LWServer.damageCost end,   level = function() return LWServer.damageLevel end,   maxLevel = function() return 50 end,  costLabel = nil, weight = 1.0 },
      { label = "Fire Rate", remote = buyUpgradeRemote, args = { "FireRate", 0 }, button = nil, cost = function() return LWServer.fireRateCost end, level = function() return LWServer.fireRateLevel end, maxLevel = function() return 50 end,  costLabel = nil, weight = 1.0 },
      { label = "Revenue",   remote = buyUpgradeRemote, args = { "Revenue", 0 },  button = nil, cost = function() return LWServer.revenueCost end,  level = function() return LWServer.revenueLevel end,  maxLevel = function() return 500 end, costLabel = nil, weight = 0.8 },
    },
  },
  Obstacle = {
    container = campaignWorld,
    namePatterns = { "barrel", "lanedividerwall" },
    passMode = "ghost",         -- "ghost" = obstacles lose collision locally, "noclip" = own character loses collision
    range = 120,
  },
  Finish = {
    part = nil,                 -- function → finish part/model (from tree.txt)
    namePatterns = { "finish", "goal", "endzone", "end_line" }, -- HEURISTIC
    offset = Vector3.new(0, 4, 0),
    useTouch = true,            -- also fire TouchInterest on the finish part if it has one
    autoInterval = 20,          -- seconds between automatic jumps when the toggle is on
  },
  Claim = {
    interval = 60,
    items = {
      -- Verified from SimpleSpy: ClaimLobbyChest requires LWServer.chestReadyAt timestamp token!
      { label = "Lobby Chest", remote = claimChestRemote, args = function()
        if type(LWServer.chestReadyAt) ~= "number" then syncLWProfile() end
        if type(LWServer.chestReadyAt) ~= "number" or os.time() < LWServer.chestReadyAt then return nil end
        return { LWServer.chestReadyAt }
      end },
      { label = "Group Gems",  remote = claimGroupRemote, args = {} },
    },
    codes = {},                 -- promo codes (tidak ada remote kode promo di GameClient)
    codeRemote = nil,
    codeArgs = nil,
  },
  Hop = {
    mode = "sepi",              -- "sepi" (fewest players), "ping" (lowest listed ping), "acak" (random non-full)
    lagPing = 350,              -- ms: above this counts as lag
    lagSeconds = 10,            -- lag must last this long before auto hop
    reexecUrl = "https://raw.githubusercontent.com/raphunteks/cukurukukspy/main/lw/LW_Hub.lua",
  },
  Autopilot = {
    method = "cframe",          -- "cframe" = smooth sideways slide, "move" = Humanoid:Move sideways input
    combatMode = "shoot_dodge", -- "shoot_dodge" = TEMBAK & HINDARI | "dodge_only" = HINDARI SAJA
    barrelMode = "smart",       -- "smart" = PINTAR (cek DPS/HP) | "shoot" = TEMBAK BARREL | "dodge" = HINDARI BARREL
    shootRange = 115,           -- studs ahead to align & shoot zombies/barrels
    dodgeDist = 18,             -- studs ahead to switch from shooting to dodging sideways
    lookahead = 80,             -- studs scanned ahead for obstacles and coins
    dodgeMargin = 2.5,          -- extra clearance beside an obstacle
    laneStep = 1.5,             -- sideways sampling resolution (studs)
    halfWidth = 13.0,           -- Verified from Data.GameConfig: ROAD_HALF_W(4.5) * SCALE(3) = 13.5 minus 0.5 rail
    maxSpeed = 30,              -- sideways studs per second
    coinAhead = 50,
    autoKill = true,            -- run kill aura automatically while targets are in range
    stuckSeconds = 20,          -- no forward progress this long → toast + Discord
  },
  Stage = {
    mode = "lanjut",            -- after a stage: "lanjut" (Next first) or "ulang" (Retry first, farm the same stage)
    idleBeforeStart = 4,        -- seconds standing still in the lobby before pressing Start
    homeAfter = 15,             -- seconds stuck on a screen with only Home/Back before pressing it
    clickCooldown = 2.5,
    -- Exact buttons win over keyword matching. Fill with a function → GuiButton, or use the REKAM buttons in
    -- the Farm tab (they are saved in the profile).
    startButton = nil,
    nextButton = function()
      local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
      local h = pg and pg:FindFirstChild("CampaignHUD")
      local ro = h and h:FindFirstChild("ResultOverlay")
      local vc = ro and ro:FindFirstChild("VictoryPanelCanvas")
      local vp = vc and vc:FindFirstChild("VictoryPanel")
      return vp and vp:FindFirstChild("NextBtn") or nil
    end,
    retryButton = function()
      local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
      local h = pg and pg:FindFirstChild("CampaignHUD")
      local ro = h and h:FindFirstChild("ResultOverlay")
      local rc = ro and ro:FindFirstChild("RetryCanvas")
      local fc = rc and rc:FindFirstChild("FailCard")
      local rg = fc and fc:FindFirstChild("RetryGroup")
      return rg and rg:FindFirstChild("ContinueBtn") or nil
    end,
    startRemote = nil, startArgs = nil,
    startPad = function()
      local cw = campaignWorld()
      local ls = cw and cw:FindFirstChild("LobbyStart")
      return ls and ls:FindFirstChild("Base") or nil
    end,
    keywords = {
      start = { "play", "start", "mulai", "battle", "fight", "go", "begin", "deploy", "berangkat" },
      next  = { "next", "continue", "lanjut", "lanjutkan", "claim", "collect", "ambil", "ok", "okay", "done",
                "selesai", "proceed", "tap to continue", "victory" },
      retry = { "retry", "again", "restart", "ulang", "ulangi", "replay", "try again" },
      home  = { "home", "lobby", "back", "kembali", "menu" },
    },
    -- never press a button whose text or name has one of these (purchases, ads)
    exclude = { "robux", "buy", "beli", "purchase", "shop", "toko", "store", "gamepass", "premium", "vip",
                "watch", "tonton", "iklan", "ad", "ads", "skip", "revive", "trade", "gift", "hadiah robux" },
  },
  AntiAFK = {
    interval = 60,              -- seconds without real input before a virtual nudge
    rejoinOnKick = true,        -- rejoin the same place if the client is kicked anyway (best effort)
  },
  Discord = {
    enabled = true,
    webhook = "",
    username = "LastWar Notifier",
    -- "Soldier with helmet silhouette", freesvg.org #188137, Public Domain (CC0). If Discord rejects it the
    -- message is resent without an avatar.
    avatar = "https://freesvg.org/img/1593433720viking-warrior-silhouette-freesvg.org.png",
    mention = "",               -- e.g. "<@123456789>" added to important events (death, kick, stuck)
    reportMinutes = 15,
    coinStep = 10000,           -- one message per this many coins gained (needs Coins.get)
    events = {
      start = true, unload = true, report = true, coinStep = true, upgrade = false, death = true,
      finish = true, stage = true, claim = true, codes = true, hop = true, lag = true,
      disconnect = true, stuck = true, error = false, playerJoin = false, autoStage = true, afk = true,
      profile = false,
    },
    serverEvents = {
      { remote = levelCompletedRemote, label = "Stage selesai" },
    },
  },
}

---------------------------------------------------------------------------------------------------
--@@LOGIC_BEGIN  (pure functions, no Roblox API — tested standalone)
-- Logic forward-declared above CFG so CFG getters can use Logic.parseMoney

function Logic.parseGate(text)
  if type(text) ~= "string" then return nil end
  local s = string.gsub(text, "%s+", "")
  s = string.gsub(s, "×", "x")
  s = string.gsub(s, "÷", "/")
  local sign, digits = string.match(s, "^([%+%-xX%*/])(%d+%.?%d*)$")
  if not sign then return nil end
  local n = tonumber(digits)
  if not n or n > 1000000 then return nil end
  if sign == "+" then return "add", n
  elseif sign == "-" then return "sub", n
  elseif sign == "/" then return "div", n
  else return "mul", n end
end

function Logic.applyGate(op, n, count)
  if op == "add" then return count + n
  elseif op == "sub" then return math.max(count - n, 0)
  elseif op == "mul" then return math.floor(count * n + 0.5)
  elseif op == "div" then
    if n <= 0 then return count end
    return math.floor(count / n)
  end
  return count
end

function Logic.nearestRow(items, aheadMax, groupDepth)
  local minF
  for _, it in ipairs(items) do
    if it.forward > 0 and it.forward <= aheadMax and (not minF or it.forward < minF) then minF = it.forward end
  end
  local row = {}
  if not minF then return row end
  for _, it in ipairs(items) do
    if it.forward > 0 and it.forward - minF <= groupDepth then table.insert(row, it) end
  end
  return row
end

function Logic.pickBest(row, count)
  local best, bestVal
  for _, it in ipairs(row) do
    local v = Logic.applyGate(it.op, it.n, count)
    if not bestVal or v > bestVal then best, bestVal = it, v end
  end
  return best, bestVal
end

function Logic.matchesAny(lname, patterns)
  for _, p in ipairs(patterns) do
    if string.find(lname, p, 1, true) then return true end
  end
  return false
end

-- "1.5K" → 1500, "$250" → 250, "1,250" → 1250, "10.000" → 10000 (dot thousands), "Cost: 3M" → 3000000
local SUFFIX = { k = 1e3, m = 1e6, b = 1e9, t = 1e12 }
local function isDotThousands(tok)
  local rest = string.match(tok, "^%d%d?%d?(.*)$")
  if not rest or rest == "" then return false end
  while rest ~= "" do
    local nxt = string.match(rest, "^%.%d%d%d(.*)$")
    if not nxt then return false end
    rest = nxt
  end
  return true
end
-- suffix must touch the number and must not start a word ("500 Koin" stays 500, "500Koin" too)
function Logic.parseMoney(text)
  if type(text) ~= "string" then return nil end
  local s = string.gsub(text, ",", "")
  local start, stop, tok = string.find(s, "(%d[%d%.]*)")
  if not start then return nil end
  if string.sub(tok, -1) == "." then tok = string.sub(tok, 1, -2) end
  local nextc = string.sub(s, stop + 1, stop + 1)
  local after = string.sub(s, stop + 2, stop + 2)
  local mult = 1
  if nextc ~= "" and SUFFIX[string.lower(nextc)] and not string.match(after, "%a") then
    mult = SUFFIX[string.lower(nextc)]
  end
  local v
  if mult == 1 and isDotThousands(tok) then
    v = tonumber((string.gsub(tok, "%.", "")))
  else
    v = tonumber(tok)
  end
  if not v then return nil end
  return v * mult
end

-- items: { {label, cost = number|nil, weight = number, ready = bool, maxed = bool} }
-- returns the item with the highest weight/cost that is affordable (balance nil = unknown, assume yes)
function Logic.chooseUpgrade(items, balance)
  local best, bestScore
  for _, it in ipairs(items) do
    if it.ready and not it.maxed and type(it.cost) == "number" and it.cost > 0 then
      if balance == nil or it.cost <= balance then
        local score = (it.weight or 1) / it.cost
        if not bestScore or score > bestScore then best, bestScore = it, score end
      end
    end
  end
  return best, bestScore
end

-- servers: { {id, playing, maxPlayers, ping?} }; returns one id or nil
function Logic.pickServer(servers, currentJobId, mode, rand)
  local pool = {}
  for _, sv in ipairs(servers) do
    if type(sv) == "table" and sv.id and sv.id ~= currentJobId
      and type(sv.playing) == "number" and type(sv.maxPlayers) == "number" and sv.playing < sv.maxPlayers then
      table.insert(pool, sv)
    end
  end
  if #pool == 0 then return nil end
  if mode == "acak" then
    local r = rand or math.random
    return pool[r(1, #pool)].id
  end
  local best
  for _, sv in ipairs(pool) do
    if mode == "ping" then
      local p = type(sv.ping) == "number" and sv.ping or math.huge
      local bp = best and (type(best.ping) == "number" and best.ping or math.huge)
      if not best or p < bp then best = sv end
    else
      if not best or sv.playing < best.playing then best = sv end
    end
  end
  return best and best.id
end

-- responsive layout: viewport size → class and panel size
function Logic.layoutFor(w, h)
  if w >= 1100 and h >= 650 then return "desktop", 460, math.min(580, h - 80) end
  if w >= 700 then return "tablet", 420, math.min(540, h - 60) end
  return "phone", math.max(260, math.min(w - 20, 380)), math.max(240, math.min(h - 70, 460))
end

function Logic.clamp(v, lo, hi)
  if hi < lo then return lo end
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function Logic.stepToward(cur, target, maxStep)
  local d = target - cur
  if math.abs(d) <= maxStep then return target end
  return cur + (d > 0 and maxStep or -maxStep)
end

-- Sideways decision for the autopilot. All positions are track coordinates (studs along the
-- "right" axis). o = { center, halfWidth, step, margin, current, gateTarget?, obstacles = {{x, half}},
-- coins = {{x, forward}} }. Returns target x and the reason.
function Logic.chooseLane(o)
  local lo, hi = o.center - o.halfWidth, o.center + o.halfWidth
  local function blocked(x)
    for _, ob in ipairs(o.obstacles) do
      if math.abs(x - ob.x) < ob.half + o.margin then return true end
    end
    return false
  end
  local function nearestFree(to)
    local best, bestD
    local x = lo
    while x <= hi + 1e-6 do
      if not blocked(x) then
        local d = math.abs(x - to)
        -- tie: prefer the lane closer to the track center
        if not bestD or d < bestD - 1e-6 or (math.abs(d - bestD) <= 1e-6 and math.abs(x - o.center) < math.abs(best - o.center)) then
          best, bestD = x, d
        end
      end
      x += o.step
    end
    return best
  end
  local cur = Logic.clamp(o.current, lo, hi)
  if o.gateTarget then
    local g = Logic.clamp(o.gateTarget, lo, hi)
    if not blocked(g) then return g, "gate" end
    local f = nearestFree(g)
    if f then return f, "gate+dodge" end
    return g, "blocked"
  end
  if blocked(cur) then
    local f = nearestFree(cur)
    if f then return f, "dodge" end
    return cur, "blocked"
  end
  if o.shootTarget then
    local sx = Logic.clamp(o.shootTarget.x, lo, hi)
    if not blocked(sx) then
      return sx, o.shootTarget.kind == "barrel" and "shoot_barrel" or "shoot_zombie"
    end
  end
  local bestCoin
  for _, c in ipairs(o.coins) do
    local x = Logic.clamp(c.x, lo, hi)
    if not blocked(x) and (not bestCoin or c.forward < bestCoin.forward) then bestCoin = { x = x, forward = c.forward } end
  end
  if bestCoin then return bestCoin.x, "coin" end
  return cur, "hold"
end
-- "PlayButton" → {"play","button"}, "Try  Again!" → {"try","again"}
function Logic.tokenize(text)
  if type(text) ~= "string" then return {} end
  local s = string.gsub(text, "(%l)(%u)", "%1 %2")
  s = string.gsub(s, "(%a)(%d)", "%1 %2")
  s = string.gsub(s, "(%d)(%a)", "%1 %2")
  s = string.lower(s)
  s = string.gsub(s, "[^%w']+", " ")
  local words = {}
  for w in string.gmatch(s, "%S+") do table.insert(words, w) end
  return words
end

-- whole-word / whole-phrase match against a list of keywords
function Logic.hasKeyword(words, keywords)
  if #words == 0 then return nil end
  local joined = " " .. table.concat(words, " ") .. " "
  for _, k in ipairs(keywords) do
    if string.find(joined, " " .. k .. " ", 1, true) then return k end
  end
  return nil
end

-- texts: list of strings (button text, child labels, name). Returns category, keyword or nil.
local STAGE_ORDER = { "retry", "next", "start", "home" }
function Logic.classifyButton(texts, keywords, exclude)
  local words = {}
  for _, t in ipairs(texts) do
    for _, w in ipairs(Logic.tokenize(t)) do table.insert(words, w) end
  end
  if Logic.hasKeyword(words, exclude) then return nil end
  for _, cat in ipairs(STAGE_ORDER) do
    local k = keywords[cat] and Logic.hasKeyword(words, keywords[cat])
    if k then return cat, k end
  end
  return nil
end

-- found: set of categories visible now; returns the category to press after a stage
function Logic.pickResultAction(found, mode)
  local order = (mode == "ulang") and { "retry", "next" } or { "next", "retry" }
  for _, cat in ipairs(order) do
    if found[cat] then return cat end
  end
  return nil
end

-- profile schema validation: kind ∈ number | boolean | string | string? | strings | boolmap
function Logic.validValue(kind, v)
  if kind == "number" then return type(v) == "number" and v == v and v > -1e9 and v < 1e9 end
  if kind == "boolean" then return type(v) == "boolean" end
  if kind == "string" then return type(v) == "string" and #v <= 500 end
  if kind == "string?" then return v == nil or (type(v) == "string" and #v <= 500) end
  if kind == "strings" then
    if type(v) ~= "table" or #v > 100 then return false end
    for k, x in pairs(v) do
      if type(k) ~= "number" or type(x) ~= "string" or #x > 100 then return false end
    end
    return true
  end
  if kind == "boolmap" then
    if type(v) ~= "table" then return false end
    for k, x in pairs(v) do
      if type(k) ~= "string" or type(x) ~= "boolean" then return false end
    end
    return true
  end
  return false
end

function Logic.getPath(t, path)
  local cur = t
  for key in string.gmatch(path, "[^%.]+") do
    if type(cur) ~= "table" then return nil end
    cur = cur[key]
  end
  return cur
end

function Logic.setPath(t, path, value)
  local keys = {}
  for key in string.gmatch(path, "[^%.]+") do table.insert(keys, key) end
  local cur = t
  for i = 1, #keys - 1 do
    if type(cur[keys[i]]) ~= "table" then return false end
    cur = cur[keys[i]]
  end
  cur[keys[#keys]] = value
  return true
end

-- copies only schema-listed, valid values; keys missing from the file keep their current value.
-- returns applied, rejected counts
function Logic.applyProfile(target, saved, schema)
  local applied, rejected = 0, 0
  for _, entry in ipairs(schema) do
    local path, kind = entry[1], entry[2]
    local v = Logic.getPath(saved, path)
    if v ~= nil then
      if not Logic.validValue(kind, v) then
        rejected += 1
      elseif kind == "boolmap" then
        local cur = Logic.getPath(target, path)
        if type(cur) == "table" then
          for k, x in pairs(v) do if cur[k] ~= nil then cur[k] = x end end
          applied += 1
        else
          rejected += 1
        end
      elseif Logic.setPath(target, path, v) then
        applied += 1
      else
        rejected += 1
      end
    end
  end
  return applied, rejected
end

function Logic.safeProfileName(name)
  if type(name) ~= "string" then return nil end
  local s = string.gsub(name, "[^%w_%-]", "")
  if #s == 0 or #s > 32 then return nil end
  return s
end
--@@LOGIC_END
---------------------------------------------------------------------------------------------------

if getgenv().__LW_HUB then pcall(getgenv().__LW_HUB.destroy) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

local cap = {
  firetouch      = typeof(firetouchinterest) == "function",
  fireprompt     = typeof(fireproximityprompt) == "function",
  hookmetamethod = typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function",
  newcclosure    = typeof(newcclosure) == "function",
  getconnections = typeof(getconnections) == "function",
  firesignal     = typeof(firesignal) == "function",
  isnetworkowner = typeof(isnetworkowner) == "function",
  gethui         = typeof(gethui) == "function",
  queueteleport  = typeof(queue_on_teleport) == "function" or (typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function"),
}
local queueOnTeleport = typeof(queue_on_teleport) == "function" and queue_on_teleport
  or (typeof(syn) == "table" and syn.queue_on_teleport) or nil

local hubAlive = true
local State = {
  God = false, Farm = false, Upgrade = false, ESP = true, Aura = false, Gate = false, AntiAFK = true,
  Obstacle = false, Finish = false, Claim = false, AutoHop = false,
  Autopilot = true, AutoStage = false,
}
local conns = {}
local function track(c) table.insert(conns, c) return c end
local errOnce = {}
local notifyRef
local function report(feature, err)
  if errOnce[feature] then return end
  errOnce[feature] = true
  warn("[LW_Hub] " .. feature .. " error: " .. tostring(err))
  if notifyRef then notifyRef("error", "Error fitur: " .. feature, "```" .. string.sub(tostring(err), 1, 900) .. "```", "bad") end
end
local toast -- set by the UI

---------------------------------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------------------------------
local resolved = {}
local function resolve(fn)
  if fn == nil then return nil end
  if typeof(fn) == "Instance" then return fn end
  if type(fn) ~= "function" then return nil end
  local cached = resolved[fn]
  if cached then
    if cached.inst and cached.inst.Parent then return cached.inst end
    if not cached.inst and os.clock() - cached.at < 15 then return nil end
  end
  local result, done = nil, false
  task.spawn(function()
    local ok, v = pcall(fn)
    if ok and typeof(v) == "Instance" then result = v end
    done = true
  end)
  local t0 = os.clock()
  while not done and os.clock() - t0 < 3 do task.wait() end
  resolved[fn] = { inst = result, at = os.clock() }
  return result
end

local function character()
  local ch = LocalPlayer.Character
  if not ch then return nil end
  local hum = ch:FindFirstChildOfClass("Humanoid")
  local root = ch:FindFirstChild("HumanoidRootPart") or (hum and hum.RootPart)
  if not hum or not root or hum.Health <= 0 then return ch, nil, nil end
  return ch, hum, root
end

local function rootOf(model)
  if model:IsA("BasePart") then return model end
  return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function finite(v) return v == v and v ~= math.huge and v ~= -math.huge end
local function sane(pos)
  return pos and finite(pos.X) and finite(pos.Y) and finite(pos.Z) and pos.Magnitude < 1e6
end

local function readNumber(fn)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn)
  if ok and type(v) == "number" and finite(v) and v >= 0 then return v end
  if ok and type(v) == "string" then return Logic.parseMoney(v) end
  return nil
end

local function fireRemote(r, args)
  args = args or {}
  if r:IsA("RemoteFunction") then
    task.spawn(function() pcall(r.InvokeServer, r, table.unpack(args)) end)
  elseif r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then
    r:FireServer(table.unpack(args))
  end
end

local function fireButton(btn)
  if cap.getconnections then
    for _, sig in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down" }) do
      local fired = false
      local ok, list = pcall(getconnections, btn[sig])
      if ok and list then
        for _, cn in ipairs(list) do
          if pcall(function() cn:Fire() end) then fired = true end
        end
      end
      if fired then return true end
    end
  end
  if cap.firesignal then return (pcall(firesignal, btn.MouseButton1Click)) end
  return false
end

local function touch(root, part)
  if cap.firetouch and part:FindFirstChildOfClass("TouchTransmitter") then
    pcall(firetouchinterest, root, part, 0)
    pcall(firetouchinterest, root, part, 1)
    return true
  end
  return false
end

---------------------------------------------------------------------------------------------------
-- Discord webhook (queue, rate limit, retry; Discord allows about 5 messages per 2 s per webhook)
---------------------------------------------------------------------------------------------------
local httpRequest = (typeof(request) == "function" and request)
  or (typeof(http_request) == "function" and http_request)
  or (typeof(syn) == "table" and syn.request)
  or (typeof(http) == "table" and http.request)
  or (typeof(fluxus) == "table" and fluxus.request)
  or nil
cap.httprequest = httpRequest ~= nil

local Discord = { queue = {}, sent = 0, failed = 0, lastError = nil, avatarBroken = false, cooldown = {} }
local Stats = { startTime = os.clock(), upgrades = 0, claims = 0, finishes = 0, hops = 0, auraShots = 0,
  deaths = 0, startCoins = nil, lastCoinStep = nil, stageStarts = 0, stageNext = 0, stageRetry = 0, afkNudges = 0 }
local sendNowRef
local DISCORD_COLORS = {
  info = 0x5CE1E6, good = 0x7BD389, warn = 0xFFD23F, bad = 0xFF6961, money = 0xFFB000,
}

local function playerTag()
  return string.format("%s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name)
end

local function discordReady()
  local d = CFG.Discord
  if not d.enabled then return false, "nonaktif" end
  if not httpRequest then return false, "executor tidak punya request()" end
  if type(d.webhook) ~= "string" or not string.match(d.webhook, "^https://[%w%.]*discord%.com/api/webhooks/%d+/[%w%-_]+$") then
    return false, "URL webhook tidak valid"
  end
  return true
end

local function discordPost(payload)
  local ok, res = pcall(httpRequest, {
    Url = CFG.Discord.webhook .. "?wait=true",
    Method = "POST",
    Headers = { ["Content-Type"] = "application/json" },
    Body = HttpService:JSONEncode(payload),
  })
  if not ok then return false, nil, tostring(res) end
  local code = type(res) == "table" and (res.StatusCode or res.status_code or res.Status) or nil
  local bodyText = type(res) == "table" and (res.Body or res.body) or nil
  return code ~= nil and code >= 200 and code < 300, code, bodyText
end

-- event = key in CFG.Discord.events; level = info|good|warn|bad|money
local function notify(event, title, description, level, fields, opts)
  opts = opts or {}
  if not hubAlive then return end
  if not opts.force and CFG.Discord.events[event] == false then return end
  if not discordReady() then return end
  local cd = opts.cooldown or 0
  local now = os.clock()
  if cd > 0 and Discord.cooldown[event] and now - Discord.cooldown[event] < cd then return end
  Discord.cooldown[event] = now
  local content = nil
  if opts.important and CFG.Discord.mention ~= "" then content = CFG.Discord.mention end
  local embed = {
    title = title,
    description = description,
    color = DISCORD_COLORS[level or "info"] or DISCORD_COLORS.info,
    fields = fields,
    footer = { text = string.format("%s · place %d v%d · server %s", playerTag(), game.PlaceId, game.PlaceVersion, string.sub(game.JobId, 1, 8)) },
    timestamp = DateTime.now():ToIsoDate(),
  }
  local msg = { content = content, embeds = { embed } }
  if opts.now then
    local ok = sendNowRef(msg)
    if ok then Discord.sent += 1 else Discord.failed += 1 end
    return ok
  end
  table.insert(Discord.queue, msg)
  while #Discord.queue > 30 do table.remove(Discord.queue, 1) end
end

notifyRef = notify

local function buildPayload(msg)
  local payload = { username = CFG.Discord.username, content = msg.content, embeds = msg.embeds }
  if not Discord.avatarBroken and type(CFG.Discord.avatar) == "string" and CFG.Discord.avatar ~= "" then
    payload.avatar_url = CFG.Discord.avatar
  end
  return payload
end

local function sendNow(msg)
  local ok, code, body = discordPost(buildPayload(msg))
  if not ok and code == 400 and not Discord.avatarBroken and body and string.find(string.lower(body), "avatar", 1, true) then
    Discord.avatarBroken = true
    ok, code, body = discordPost(buildPayload(msg))
  end
  if not ok then Discord.lastError = string.format("HTTP %s %s", tostring(code), string.sub(tostring(body or ""), 1, 80)) end
  return ok, code, body
end
sendNowRef = sendNow

task.spawn(function()
  while true do
    if not hubAlive then break end
    local msg = table.remove(Discord.queue, 1)
    if msg then
      local ok, code, body = sendNow(msg)
      if ok then
        Discord.sent += 1
        Discord.lastError = nil
      elseif code == 429 then
        local wait = 2
        local okJ, data = pcall(HttpService.JSONDecode, HttpService, body or "")
        if okJ and type(data) == "table" and type(data.retry_after) == "number" then wait = data.retry_after + 0.2 end
        table.insert(Discord.queue, 1, msg)
        task.wait(math.min(wait, 30))
      else
        Discord.failed += 1
        Discord.lastError = string.format("HTTP %s %s", tostring(code), string.sub(tostring(body or ""), 1, 80))
      end
      task.wait(1.2)
    else
      task.wait(0.5)
    end
  end
end)

---------------------------------------------------------------------------------------------------
-- registries
---------------------------------------------------------------------------------------------------
local zombies, coins, gateLabels, obstacles = {}, {}, {}, {}
local zombieRoot, coinRoot, gateRoot, obstacleRoot

local function isZombieModel(model, hum)
  if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then return false end
  if LocalPlayer.Character and model:IsDescendantOf(LocalPlayer.Character) then return false end
  if zombieRoot and not model:IsDescendantOf(zombieRoot) then return false end
  local lname = string.lower(model.Name)
  if #CFG.Zombie.excludePatterns > 0 and Logic.matchesAny(lname, CFG.Zombie.excludePatterns) then return false end
  if #CFG.Zombie.namePatterns > 0 then return Logic.matchesAny(lname, CFG.Zombie.namePatterns) end
  return hum ~= nil
end

local function considerZombie(inst)
  if inst:IsA("Humanoid") and inst.Parent and isZombieModel(inst.Parent, inst) then
    zombies[inst.Parent] = inst
  end
end

local function considerCoin(inst)
  if not (inst:IsA("BasePart") or inst:IsA("Model")) then return end
  if coinRoot and not inst:IsDescendantOf(coinRoot) then return end
  if Logic.matchesAny(string.lower(inst.Name), CFG.Coin.namePatterns) then
    local parentModel = inst.Parent and inst.Parent:IsA("Model") and inst.Parent
    if parentModel and coins[parentModel] then return end
    coins[inst] = true
  end
end

local function considerGate(inst)
  if inst:IsA("TextLabel") and (not gateRoot or inst:IsDescendantOf(gateRoot))
    and (inst:FindFirstAncestorWhichIsA("SurfaceGui") or inst:FindFirstAncestorWhichIsA("BillboardGui")) then
    local ok, text = pcall(function() return inst.Text end)
    if ok and Logic.parseGate(text) then gateLabels[inst] = true end
    track(inst:GetPropertyChangedSignal("Text"):Connect(function()
      if Logic.parseGate(inst.Text) then gateLabels[inst] = true else gateLabels[inst] = nil end
    end))
  end
end

local function considerObstacle(inst)
  if not (inst:IsA("BasePart") or inst:IsA("Model")) then return end
  if obstacleRoot and not inst:IsDescendantOf(obstacleRoot) then return end
  if #CFG.Obstacle.namePatterns > 0 then
    if not Logic.matchesAny(string.lower(inst.Name), CFG.Obstacle.namePatterns) then return end
    local parentModel = inst.Parent and inst.Parent:IsA("Model") and inst.Parent
    if parentModel and obstacles[parentModel] then return end
  elseif obstacleRoot and inst.Parent ~= obstacleRoot then
    return
  end
  if LocalPlayer.Character and inst:IsDescendantOf(LocalPlayer.Character) then return end
  obstacles[inst] = true
end

local function buildRegistries()
  zombieRoot = resolve(CFG.Zombie.container)
  coinRoot = resolve(CFG.Coin.container)
  gateRoot = resolve(CFG.Gate.container)
  obstacleRoot = resolve(CFG.Obstacle.container)
  for i, inst in ipairs(workspace:GetDescendants()) do
    considerZombie(inst)
    considerCoin(inst)
    considerGate(inst)
    considerObstacle(inst)
    if i % 4000 == 0 then task.wait() end
  end
  track(workspace.DescendantAdded:Connect(function(inst)
    considerZombie(inst)
    considerCoin(inst)
    considerGate(inst)
    considerObstacle(inst)
  end))
  track(workspace.DescendantRemoving:Connect(function(inst)
    zombies[inst] = nil
    coins[inst] = nil
    gateLabels[inst] = nil
    obstacles[inst] = nil
  end))
end

local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

---------------------------------------------------------------------------------------------------
-- God mode
---------------------------------------------------------------------------------------------------
local blockSet = {}
for _, name in ipairs(CFG.God.blockRemotes) do blockSet[name] = true end

if cap.hookmetamethod and next(blockSet) then
  local wrap = cap.newcclosure and newcclosure or function(f) return f end
  local oldNamecall
  oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
    if hubAlive and State.God and typeof(self) == "Instance" and blockSet[self.Name] then
      local m = getnamecallmethod()
      if m == "FireServer" or m == "InvokeServer" then return nil end
    end
    return oldNamecall(self, ...)
  end))
end

local shieldOriginal = setmetatable({}, { __mode = "k" })
local function applyShield(on)
  local ch = LocalPlayer.Character
  if not ch then return end
  for _, p in ipairs(ch:GetDescendants()) do
    if p:IsA("BasePart") then
      if on then
        if shieldOriginal[p] == nil then shieldOriginal[p] = p.CanTouch end
        p.CanTouch = false
      elseif shieldOriginal[p] ~= nil then
        p.CanTouch = shieldOriginal[p]
        shieldOriginal[p] = nil
      end
    end
  end
end

local function tickGod()
  local _, hum = character()
  if not hum then return end
  if CFG.God.healLoop and hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
  if CFG.God.touchShield then applyShield(true) end
end

local function godStatus()
  local parts = {}
  if next(blockSet) then
    table.insert(parts, cap.hookmetamethod and ("blok remote: " .. table.concat(CFG.God.blockRemotes, ",")) or "hookmetamethod tidak ada")
  else
    table.insert(parts, "blockRemotes kosong (isi dari spy)")
  end
  if CFG.God.healLoop then table.insert(parts, "heal lokal") end
  if CFG.God.touchShield then table.insert(parts, "touch shield") end
  return table.concat(parts, " · ")
end

---------------------------------------------------------------------------------------------------
-- Auto farm koin
---------------------------------------------------------------------------------------------------
local function coinTouchPart(obj)
  if obj:IsA("BasePart") and obj:FindFirstChildOfClass("TouchTransmitter") then return obj end
  for _, d in ipairs(obj:GetDescendants()) do
    if d:IsA("TouchTransmitter") and d.Parent:IsA("BasePart") then return d.Parent end
  end
  return obj:IsA("BasePart") and obj or nil
end

local function tickFarm()
  local _, _, root = character()
  if not root then return end
  local list = {}
  for obj in pairs(coins) do
    if obj.Parent then
      local part = rootOf(obj)
      if part and sane(part.Position) then
        local d = (part.Position - root.Position).Magnitude
        if d <= CFG.Coin.radius then table.insert(list, { obj = obj, part = part, d = d }) end
      end
    else
      coins[obj] = nil
    end
  end
  table.sort(list, function(a, b) return a.d < b.d end)
  for i = 1, math.min(#list, CFG.Coin.perTick) do
    local c = list[i]
    local prompt = c.obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    local tpart = coinTouchPart(c.obj)
    if prompt and cap.fireprompt then
      pcall(fireproximityprompt, prompt)
    elseif tpart and touch(root, tpart) then
      -- touched
    elseif CFG.Coin.allowTeleport then
      root.CFrame = CFrame.new(c.part.Position + Vector3.new(0, 2, 0))
      break
    end
  end
end

local function farmStatus()
  local how = {}
  if cap.firetouch then table.insert(how, "touch") end
  if cap.fireprompt then table.insert(how, "prompt") end
  if CFG.Coin.allowTeleport then table.insert(how, "teleport") end
  return string.format("%d koin · pola %s · %s", count(coins), table.concat(CFG.Coin.namePatterns, ","),
    #how > 0 and table.concat(how, "+") or "TIDAK ADA METODE")
end

---------------------------------------------------------------------------------------------------
-- Auto upgrade pintar
---------------------------------------------------------------------------------------------------
local lastUpgradeInfo = "belum jalan"
local rotateIndex = 0

local function itemReady(item) return item.remote ~= nil or item.button ~= nil end

local function itemCost(item)
  local v = readNumber(item.cost)
  if v then return v end
  local lbl = resolve(item.costLabel) or (item.button and resolve(item.button))
  if lbl and (lbl:IsA("TextLabel") or lbl:IsA("TextButton")) then
    return Logic.parseMoney(lbl.Text)
  end
  return nil
end

local function itemMaxed(item)
  if type(item.maxLevel) ~= "function" or type(item.level) ~= "function" then return false end
  local lv, mx = readNumber(item.level), readNumber(item.maxLevel)
  return lv ~= nil and mx ~= nil and lv >= mx
end

local function buyItem(item)
  if item.remote then
    local r = resolve(item.remote)
    if not r then
      lastUpgradeInfo = item.label .. ": remote tidak ketemu"
      report("Upgrade:" .. item.label, "remote not found")
      return false
    end
    local args = item.args or {}
    if r:IsA("RemoteFunction") then
      local callOk, resOk, msg, data = pcall(r.InvokeServer, r, table.unpack(args))
      if not callOk then
        lastUpgradeInfo = item.label .. " error: " .. tostring(resOk)
        report("Upgrade:" .. item.label, resOk)
        return false
      end
      if type(data) == "table" then
        for k, v in pairs(data) do LWServer[k] = v end
        if type(LWServer.coins) == "number" then setHudMoney("Coins", LWServer.coins) end
        if type(LWServer.diamonds) == "number" then setHudMoney("Diamonds", LWServer.diamonds) end
      end
      if resOk ~= true then
        lastUpgradeInfo = string.format("%s ditolak: %s", item.label, tostring(msg or "koin kurang"))
        return false
      end
      return true
    end
    fireRemote(r, args)
    return true
  elseif item.button then
    local b = resolve(item.button)
    if not b then lastUpgradeInfo = item.label .. ": tombol tidak ketemu" return false end
    return fireButton(b)
  end
  return false
end

local function tickUpgrade()
  local view = {}
  for _, item in ipairs(CFG.Upgrade.items) do
    if itemReady(item) then
      table.insert(view, { label = item.label, src = item, ready = true, weight = item.weight or 1,
        cost = itemCost(item), maxed = itemMaxed(item) })
    end
  end
  if #view == 0 then return end
  local balance = readNumber(CFG.Coins.get)
  if CFG.Upgrade.mode == "smart" then
    local best, score = Logic.chooseUpgrade(view, balance)
    if best then
      if buyItem(best.src) then
        Stats.upgrades += 1
        lastUpgradeInfo = string.format("beli %s (harga %s, skor %.4f)", best.label, tostring(best.cost), score)
        notify("upgrade", "Upgrade dibeli", string.format("**%s** · harga %s · skor %.4f", best.label, tostring(best.cost), score), "good")
      end
      return
    end
    local anyCost = false
    for _, v in ipairs(view) do
      if v.cost then anyCost = true break end
    end
    if anyCost then
      -- Refresh saldo & harga live dari server tiap 4 detik via GetState, lalu pilih ulang optimal!
      local now = os.clock()
      if now - (LWServer._lastProbe or 0) >= 4 then
        LWServer._lastProbe = now
        if syncLWProfile() then
          local freshView = {}
          for _, item in ipairs(CFG.Upgrade.items) do
            if itemReady(item) then
              table.insert(freshView, { label = item.label, src = item, ready = true, weight = item.weight or 1,
                cost = itemCost(item), maxed = itemMaxed(item) })
            end
          end
          local best2, score2 = Logic.chooseUpgrade(freshView, readNumber(CFG.Coins.get))
          if best2 then
            if buyItem(best2.src) then
              Stats.upgrades += 1
              lastUpgradeInfo = string.format("beli %s (harga %s, skor %.4f)", best2.label, tostring(best2.cost), score2)
              notify("upgrade", "Upgrade dibeli", string.format("**%s** · harga %s · skor %.4f", best2.label, tostring(best2.cost), score2), "good")
            end
            return
          end
        end
      end
      local minCost
      for _, v in ipairs(view) do
        if not v.maxed and type(v.cost) == "number" and (not minCost or v.cost < minCost) then minCost = v.cost end
      end
      lastUpgradeInfo = string.format("nunggu koin (%s / min %s)", tostring(LWServer.coins or "?"), tostring(minCost or "?"))
      return
    end
    -- Belum sinkron harga: sync dulu via GetState, JANGAN spam rotate buta tiap 1 detik!
    if os.clock() - (LWServer._lastProbe or 0) >= 3 then
      LWServer._lastProbe = os.clock()
      syncLWProfile()
    end
    lastUpgradeInfo = "menunggu sync harga (GetState)..."
    return
  end
  rotateIndex = rotateIndex % #view + 1
  if buyItem(view[rotateIndex].src) then
    Stats.upgrades += 1
    if CFG.Upgrade.mode ~= "smart" then lastUpgradeInfo = "giliran: " .. view[rotateIndex].label end
    notify("upgrade", "Upgrade dibeli", "**" .. view[rotateIndex].label .. "** (mode giliran)", "good")
  end
end

local function upgradeStatus()
  local ok, missing = {}, {}
  for _, item in ipairs(CFG.Upgrade.items) do table.insert(itemReady(item) and ok or missing, item.label) end
  if #ok == 0 then return "LOCKED: isi remote+args atau button per item dari spy" end
  local bal = LWServer.coins ~= nil and LWServer.coins or readNumber(CFG.Coins.get)
  return string.format("mode %s · %s · koin %s%s", CFG.Upgrade.mode, lastUpgradeInfo,
    bal ~= nil and tostring(bal) or "?", #missing > 0 and (" · belum: " .. table.concat(missing, ",")) or "")
end

---------------------------------------------------------------------------------------------------
-- ESP zombie
---------------------------------------------------------------------------------------------------
local espFolder = Instance.new("Folder")
espFolder.Name = "LW_ESP"
local espItems = {}
local MAX_HIGHLIGHTS = 25

local function clearEsp(model)
  local e = espItems[model]
  if not e then return end
  if e.bb then e.bb:Destroy() end
  if e.hl then e.hl:Destroy() end
  espItems[model] = nil
end
local function clearAllEsp() for m in pairs(espItems) do clearEsp(m) end end

local function modelCenter(obj)
  if not obj then return nil end
  if obj:IsA("BasePart") then return obj.Position end
  local ok, cf = pcall(obj.GetBoundingBox, obj)
  if ok and cf and sane(cf.Position) then return cf.Position end
  local r = rootOf(obj)
  return r and r.Position or nil
end

-- Live squad, arena width & barrel DPS/TTK helpers (packed in Squad table to save top-level locals)
function Squad.getStart()
  local bonus = type(LWServer.bonusSoldiers) == "number" and LWServer.bonusSoldiers or 0
  local perm = LWServer.permanentSoldier and 1 or 0
  return 1 + bonus + perm
end

function Squad.isSoldierModel(ch, sqRootPos)
  if not ch:IsA("Model") then return false, 1 end
  if ch == LocalPlayer.Character or Players:GetPlayerFromCharacter(ch) then return false, 1 end
  local ln = string.lower(ch.Name)
  if string.find(ln, "lobbyplayer", 1, true) or string.find(ln, "enemy", 1, true)
    or string.find(ln, "boss", 1, true) or string.find(ln, "barrel", 1, true)
    or string.find(ln, "gate", 1, true) or string.find(ln, "coin", 1, true)
    or string.find(ln, "env_", 1, true) or string.find(ln, "lobbystart", 1, true) then
    return false, 1
  end
  local tierStr = string.match(ch.Name, "^Soldier_T(%d+)")
  local tierAttr = ch:GetAttribute("Tier")
  local isExplicit = tierStr ~= nil or ch:GetAttribute("PlayerAvatar") == true or type(tierAttr) == "number"
    or string.find(ln, "soldier", 1, true) ~= nil or string.find(ln, "follower", 1, true) ~= nil
    or string.find(ln, "troop", 1, true) ~= nil or string.find(ln, "recruit", 1, true) ~= nil
  local r = rootOf(ch)
  if not (r and sane(r.Position) and r.Position.Y > -20) then return false, 1 end
  if not isExplicit then
    -- Fallback: player-avatar clone clustered near Soldier_T1 during a run
    if not (sqRootPos and (r.Position - sqRootPos).Magnitude <= 28) then return false, 1 end
    if not (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildOfClass("Humanoid")) then return false, 1 end
  end
  local tier = tonumber(tierAttr) or tonumber(tierStr) or 1
  if not tier or tier ~= tier then tier = 1 end
  if tier < 1 then tier = 1 elseif tier > 6 then tier = 6 end
  return true, tier
end

function Squad.getLive()
  local cw = campaignWorld()
  local sqRoot
  if getSquadRoot then _, _, sqRoot = getSquadRoot() end
  local sqPos = (sqRoot and sane(sqRoot.Position)) and sqRoot.Position or nil
  local onTrack = sqPos ~= nil and sqPos.Z > 0.5
  local startSq = Squad.getStart()
  if not onTrack then return startSq, startSq, 1, 1.0 end

  local total, models = 0, 0
  local minX, maxX = nil, nil
  local seen = {}
  local function scanContainer(container)
    if not container then return end
    for _, ch in ipairs(container:GetChildren()) do
      if ch:IsA("Model") and not seen[ch] then
        local okS, tier = Squad.isSoldierModel(ch, sqPos)
        if okS then
          seen[ch] = true
          -- Data.GameConfig.SOLDIER_MERGE_BASE = 3 (T1=1, T2=3, T3=9, T4=27)
          total += math.floor(3 ^ (tier - 1) + 0.5)
          models += 1
          local r = rootOf(ch)
          if r and sane(r.Position) then
            local x = r.Position.X
            if not minX or x < minX then minX = x end
            if not maxX or x > maxX then maxX = x end
          end
        end
      elseif ch:IsA("Folder") then
        local fln = string.lower(ch.Name)
        if string.find(fln, "soldier", 1, true) or string.find(fln, "squad", 1, true)
          or string.find(fln, "follower", 1, true) or string.find(fln, "unit", 1, true) then
          scanContainer(ch)
        end
      end
    end
  end
  scanContainer(cw)

  local spreadHalf = (minX and maxX) and math.clamp((maxX - minX) * 0.5, 0.8, 6.5) or 1.0
  return (total > 0 and total or startSq), startSq, models, spreadHalf
end

function Squad.getArenaHalfWidth()
  local cw = campaignWorld()
  local tr = cw and cw:FindFirstChild("Track")
  if tr and Squad.arenaTrack == tr then return Squad.arenaHalf end
  local bestHalf = CFG.Autopilot.halfWidth or 10.5
  if tr then
    for _, d in ipairs(tr:GetDescendants()) do
      if d:IsA("BasePart") and sane(d.Position) and math.abs(d.Position.Y) < 4 then
        local sz = d.Size
        -- Verified from Track.env_04_Winter: road Chunk_2/Chunk_3 have size.X=33.2, size.Z>=40
        if sz.X >= 18 and sz.X <= 42 and sz.Z >= 40 and math.abs(d.Position.X) < 5 then
          -- Full playable width up to ROAD_HALF_W*SCALE (13.5) minus thin 0.5-stud rail so squad can go mentok kiri/kanan!
          bestHalf = math.clamp(math.min(sz.X * 0.5 - 2.0, 13.0), 10.5, 13.0)
          Squad.arenaTrack = tr
          Squad.arenaHalf = bestHalf
          return bestHalf
        end
      end
    end
  end
  return bestHalf
end

function Squad.getDPS()
  local live, startSq, models, spreadHalf = Squad.getLive()
  local perSoldier = (type(LWServer.soldierDps) == "number" and LWServer.soldierDps > 0) and LWServer.soldierDps or 10
  local baseDps = live * perSoldier
  local effDps = math.max(baseDps, Squad.liveDpsEst or 0)
  return effDps, live, perSoldier, startSq, spreadHalf, models
end

function Squad.fmtCompact(n)
  if type(n) ~= "number" or n ~= n or math.abs(n) == math.huge then return "?" end
  if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
  if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
  return string.format("%.0f", n)
end

function Squad.getBarrelHP(obj)
  if not obj then return nil, nil end
  local lb = obj:FindFirstChild("LabelBoard")
  local sg = lb and lb:FindFirstChild("LabelSG")
  local tl = (sg and sg:FindFirstChild("Text")) or obj:FindFirstChildWhichIsA("TextLabel", true)
  if tl and tl:IsA("TextLabel") and tl.Text ~= "" then
    return Logic.parseMoney(tl.Text), tl.Text
  end
  return nil, nil
end

function Squad.sampleBarrelDPS(obj, hp)
  if not (obj and type(hp) == "number" and hp > 0) then return end
  local now = os.clock()
  local prev = Squad.barrelTrack[obj]
  if prev then
    local dt = now - prev.t
    local dhp = prev.hp - hp
    if dhp <= 0 then
      -- Refresh timestamp while untouched so first shot isn't diluted by idle approach time
      prev.hp, prev.t = hp, now
    elseif dt >= 0.18 and dt <= 2.5 and dhp > 1 then
      local instDps = dhp / dt
      if instDps > 5 and instDps < 1e7 then
        Squad.liveDpsEst = (Squad.liveDpsEst > 0) and (Squad.liveDpsEst * 0.65 + instDps * 0.35) or instDps
      end
      prev.hp, prev.t = hp, now
    elseif dt > 2.5 then
      prev.hp, prev.t = hp, now
    end
  else
    Squad.barrelTrack[obj] = { hp = hp, t = now }
  end
end

function Squad.canBreakBarrel(hp, distForward, totalDPS, dodgeDist)
  if type(hp) ~= "number" or hp <= 0 then return true, 0 end
  -- Data.GameConfig: SCALE=3, MOVER_SPEED=4 (12 studs/s), FOCUS_DISTANCE=20 (60 studs shoot range)
  local effDist = math.min(distForward, 64)
  local windowSec = math.max(0.1, (effDist - (dodgeDist or 18)) / 12)
  local maxDmg = totalDPS * windowSec * 0.85
  return hp <= maxDmg, maxDmg
end

local function tickESP()
  local _, _, sqRoot = getSquadRoot()
  local origin = (sqRoot and sane(sqRoot.Position)) and sqRoot.Position
    or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or Vector3.zero)
  local list = {}
  local seenModels = {}

  -- 1. Active Zombies / Enemies (filter out pooled models parked at Y <= -20)
  for model, hum in pairs(zombies) do
    if model.Parent and hum.Parent and hum.Health > 0 then
      local part = rootOf(model)
      local pos = modelCenter(model) or (part and part.Position)
      if part and pos and sane(pos) and pos.Y > -20 then
        local d = (pos - origin).Magnitude
        if d <= CFG.Zombie.espRange then
          seenModels[model] = true
          local isBoss = string.find(string.lower(model.Name), "boss", 1, true) ~= nil or hum.MaxHealth >= 2500
          local shortName = string.gsub(model.Name, "^EnemyGroup_", "")
          shortName = string.gsub(shortName, "Enemy$", "")
          table.insert(list, { model = model, part = part, d = d, kind = isBoss and "boss" or "zombie",
            label = isBoss and "BOSS" or (shortName ~= "" and shortName or "Zombie"), hp = hum.Health })
        else
          clearEsp(model)
        end
      else
        clearEsp(model)
      end
    else
      clearEsp(model)
      if not model.Parent then zombies[model] = nil end
    end
  end

  -- 2. Active Barrels (Y > -20)
  for obj in pairs(obstacles) do
    if obj.Parent and not seenModels[obj] and string.find(string.lower(obj.Name), "barrel", 1, true) then
      local part = rootOf(obj)
      local pos = modelCenter(obj) or (part and part.Position)
      if part and pos and sane(pos) and pos.Y > -20 then
        local d = (pos - origin).Magnitude
        if d <= CFG.Zombie.espRange then
          seenModels[obj] = true
          table.insert(list, { model = obj, part = part, d = d, kind = "barrel", label = "BARREL" })
        else
          clearEsp(obj)
        end
      else
        clearEsp(obj)
      end
    end
  end

  -- Clean up any despawned ESP items
  for m in pairs(espItems) do
    if not seenModels[m] then clearEsp(m) end
  end

  table.sort(list, function(a, b)
    if (a.kind == "boss") ~= (b.kind == "boss") then return a.kind == "boss" end
    return a.d < b.d
  end)
  local espDps = Squad.getDPS()
  for i, z in ipairs(list) do
    local e = espItems[z.model]
    if not e then
      e = {}
      local bb = Instance.new("BillboardGui")
      bb.Size = UDim2.new(0, 150, 0, 38)
      bb.StudsOffset = Vector3.new(0, 4.2, 0)
      bb.AlwaysOnTop = true
      bb.LightInfluence = 0
      local label = Instance.new("TextLabel")
      label.Size = UDim2.new(1, 0, 1, 0)
      label.BackgroundTransparency = 1
      label.Font = Enum.Font.GothamBlack
      label.TextSize = 13
      label.TextStrokeColor3 = Color3.new(0, 0, 0)
      label.TextStrokeTransparency = 0.15
      label.Parent = bb
      bb.Parent = espFolder
      e.bb, e.label = bb, label
      espItems[z.model] = e
    end
    e.bb.Adornee = z.part
    local col
    if z.kind == "barrel" then
      local bhp, btxt = Squad.getBarrelHP(z.model)
      local okBreak = Squad.canBreakBarrel(bhp, z.d, espDps, CFG.Autopilot.dodgeDist or 18)
      col = okBreak and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 120, 60)
      local tag = btxt and (" " .. btxt .. (okBreak and " [OK]" or " [SKIP]")) or ""
      e.label.Text = string.format("BARREL%s\n%.0f stud", tag, z.d)
    elseif z.kind == "boss" then
      col = Color3.fromRGB(255, 70, 210)
      e.label.Text = string.format("BOSS\n%.0f stud", z.d)
    else
      col = (z.d <= 20) and Color3.fromRGB(255, 60, 60)
        or ((z.d <= 55) and Color3.fromRGB(255, 145, 50) or Color3.fromRGB(255, 230, 90))
      e.label.Text = string.format("%s\n%.0f stud", z.label, z.d)
    end
    e.label.TextColor3 = col
    if i <= MAX_HIGHLIGHTS then
      if not e.hl then
        local hl = Instance.new("Highlight")
        hl.FillTransparency = 0.62
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = z.model
        hl.Parent = espFolder
        e.hl = hl
      end
      e.hl.FillColor = col
    elseif e.hl then
      e.hl:Destroy()
      e.hl = nil
    end
  end
end

local function espStatus()
  local how = (zombieRoot or #CFG.Zombie.namePatterns > 0) and "filter CFG"
    or "HEURISTIC: semua humanoid non-player (pasukan sendiri bisa ikut)"
  return string.format("%d target · %s", count(zombies), how)
end

---------------------------------------------------------------------------------------------------
-- Rintangan: tembus + daftar target untuk kill aura
---------------------------------------------------------------------------------------------------
local ghosted = setmetatable({}, { __mode = "k" }) -- [BasePart] = original CanCollide
local noclipOriginal = setmetatable({}, { __mode = "k" })

local function obstacleParts(obj)
  if obj:IsA("BasePart") then return { obj } end
  local list = {}
  for _, d in ipairs(obj:GetDescendants()) do if d:IsA("BasePart") then table.insert(list, d) end end
  return list
end

local function restoreGhost()
  for p, orig in pairs(ghosted) do
    if p.Parent then p.CanCollide = orig end
    ghosted[p] = nil
  end
end

local function restoreNoclip()
  for p, orig in pairs(noclipOriginal) do
    if p.Parent then p.CanCollide = orig end
    noclipOriginal[p] = nil
  end
end

local function tickObstacle()
  local ch, _, root = character()
  if not root then return end
  if CFG.Obstacle.passMode == "noclip" then
    for _, p in ipairs(ch:GetDescendants()) do
      if p:IsA("BasePart") and p.CanCollide then
        if noclipOriginal[p] == nil then noclipOriginal[p] = true end
        p.CanCollide = false
      end
    end
    return
  end
  for obj in pairs(obstacles) do
    if obj.Parent then
      local rp = rootOf(obj)
      if rp and sane(rp.Position) and (rp.Position - root.Position).Magnitude <= CFG.Obstacle.range then
        for _, p in ipairs(obstacleParts(obj)) do
          if ghosted[p] == nil then ghosted[p] = p.CanCollide end
          p.CanCollide = false
        end
      end
    else
      obstacles[obj] = nil
    end
  end
end

-- noclip has to be re-applied every physics step or the character collides again
track(RunService.Stepped:Connect(function()
  if State.Obstacle and CFG.Obstacle.passMode == "noclip" then
    local ch = LocalPlayer.Character
    if not ch then return end
    for _, p in ipairs(ch:GetDescendants()) do
      if p:IsA("BasePart") and p.CanCollide then
        if noclipOriginal[p] == nil then noclipOriginal[p] = true end
        p.CanCollide = false
      end
    end
  end
end))

local function obstacleStatus()
  local src = obstacleRoot and "folder CFG" or ("HEURISTIC nama: " .. table.concat(CFG.Obstacle.namePatterns, ","))
  return string.format("%d rintangan · mode %s · %s", count(obstacles), CFG.Obstacle.passMode, src)
end

---------------------------------------------------------------------------------------------------
-- Kill aura (rintangan dulu kalau toggle "Fokus rintangan" nyala)
---------------------------------------------------------------------------------------------------
local AuraOpts = { focusObstacle = true }

local function auraTargets(range, maxN)
  local _, _, root = character()
  if not root then return {} end
  local obs, zs = {}, {}
  if AuraOpts.focusObstacle then
    for obj in pairs(obstacles) do
      if obj.Parent then
        local part = rootOf(obj)
        if part and sane(part.Position) then
          local d = (part.Position - root.Position).Magnitude
          if d <= range then
            local hum = obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") or nil
            table.insert(obs, { model = obj, hum = hum, part = part, d = d, kind = "obstacle" })
          end
        end
      end
    end
  end
  for model, hum in pairs(zombies) do
    if model.Parent and hum.Parent and hum.Health > 0 then
      local part = rootOf(model)
      if part and sane(part.Position) then
        local d = (part.Position - root.Position).Magnitude
        if d <= range then table.insert(zs, { model = model, hum = hum, part = part, d = d, kind = "zombie" }) end
      end
    end
  end
  table.sort(obs, function(a, b) return a.d < b.d end)
  table.sort(zs, function(a, b) return a.d < b.d end)
  local out = {}
  for _, t in ipairs(obs) do if #out < maxN then table.insert(out, t) end end
  for _, t in ipairs(zs) do if #out < maxN then table.insert(out, t) end end
  return out
end

local function auraReady()
  local k = CFG.KillAura
  if k.mode == "remote" then
    if not k.remote then return false, "LOCKED: KillAura.remote kosong" end
    if type(k.buildArgs) ~= "function" then return false, "LOCKED: KillAura.buildArgs kosong" end
    return true, "mode remote"
  elseif k.mode == "void" then
    if not cap.isnetworkowner then return false, "LOCKED: isnetworkowner tidak ada" end
    return true, "mode void (zombie yang fisiknya dipegang client)"
  end
  return false, 'LOCKED: set KillAura.mode = "remote" atau "void"'
end

local voidCount = 0
local function tickAura()
  if not auraReady() then return end
  local k = CFG.KillAura
  local targets = auraTargets(k.range, k.perTick)
  if k.mode == "remote" then
    local r = resolve(k.remote)
    if not r then report("KillAura", "remote not found") return end
    for _, t in ipairs(targets) do
      local okArgs, args = pcall(k.buildArgs, t.model, t.hum, t.part, t.kind)
      if okArgs and type(args) == "table" then fireRemote(r, args) Stats.auraShots += 1
      elseif not okArgs then report("KillAura.buildArgs", args) end
    end
  else
    local fallY = workspace.FallenPartsDestroyHeight - 100
    for _, t in ipairs(targets) do
      if t.kind == "zombie" then
        local okOwner, owner = pcall(isnetworkowner, t.part)
        if okOwner and owner then
          local p = t.part.Position
          t.part.CFrame = CFrame.new(p.X, fallY, p.Z)
          voidCount += 1
        end
      end
    end
  end
end

local function auraStatus()
  local _, msg = auraReady()
  if CFG.KillAura.mode == "void" then msg = msg .. " · dilempar " .. voidCount end
  if AuraOpts.focusObstacle then msg = msg .. " · rintangan dulu" end
  return msg
end

---------------------------------------------------------------------------------------------------
-- Gerbang terbaik otomatis
---------------------------------------------------------------------------------------------------
local lastGateInfo = "belum ada gerbang di depan"

local function gatePart(label)
  local sg = label:FindFirstAncestorWhichIsA("SurfaceGui") or label:FindFirstAncestorWhichIsA("BillboardGui")
  if sg and sg.Adornee and sg.Adornee:IsA("BasePart") then return sg.Adornee end
  local part = label:FindFirstAncestorWhichIsA("BasePart")
  if part then return part end
  local model = label:FindFirstAncestorWhichIsA("Model")
  return model and rootOf(model) or nil
end

local function troopCount()
  local v = readNumber(CFG.Troops.get)
  if v then return v, true end
  return CFG.Troops.assumed, false
end

local function runDirection(root, hum)
  if typeof(CFG.Gate.forward) == "Vector3" then
    return Vector3.new(CFG.Gate.forward.X, 0, CFG.Gate.forward.Z).Unit
  end
  local md = (hum and hum.MoveDirection) or Vector3.zero
  local v = (md.Magnitude > 0.1) and md or root.CFrame.LookVector
  v = Vector3.new(v.X, 0, v.Z)
  if v.Magnitude < 1e-3 then return nil end
  return v.Unit
end

-- nearest row of gates ahead and the best one in it; items carry x = track coordinate along `right`
local function bestGateAhead(root, fwd, right)
  local items = {}
  for label in pairs(gateLabels) do
    if label.Parent then
      local op, n = Logic.parseGate(label.Text)
      local part = op and gatePart(label)
      if part and sane(part.Position) and part.Position.Y > -20 then
        local rel = part.Position - root.Position
        table.insert(items, { op = op, n = n, part = part, text = label.Text, forward = rel:Dot(fwd),
          lateral = rel:Dot(right), x = part.Position:Dot(right) })
      end
    else
      gateLabels[label] = nil
    end
  end
  local row = Logic.nearestRow(items, CFG.Gate.aheadMax, CFG.Gate.groupDepth)
  if #row == 0 then return nil end
  local uniq, seen = {}, {}
  for _, it in ipairs(row) do
    if not seen[it.part] then seen[it.part] = true table.insert(uniq, it) end
  end
  local cnt, real = troopCount()
  local best, value = Logic.pickBest(uniq, cnt)
  if not best then return nil end
  return best, value, cnt, real, uniq
end

local function tickGate()
  if State.Autopilot then lastGateInfo = "dikendalikan autopilot" return end
  local _, hum, root = character()
  if not root then return end
  local fwd = runDirection(root, hum)
  if not fwd then return end
  local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
  local best, value, cnt, real = bestGateAhead(root, fwd, right)
  if not best then lastGateInfo = "belum ada gerbang di depan" return end
  lastGateInfo = string.format("pilih %s → %d (pasukan %s%d) · %.0f stud", best.text, value, real and "" or "asumsi ", cnt, best.forward)
  if best.forward <= CFG.Gate.approach and math.abs(best.lateral) > 1 then
    root.CFrame = root.CFrame + right * best.lateral
  end
end

local function gateStatus()
  local _, real = troopCount()
  return string.format("%d label · %s%s", count(gateLabels), lastGateInfo, real and "" or " · Troops.get kosong")
end

---------------------------------------------------------------------------------------------------
-- Autopilot: setir kanan/kiri (gerbang terbaik > hindari rintangan > ambil koin) + deteksi auto kill
---------------------------------------------------------------------------------------------------
local AP = {
  center = 0, halfWidth = CFG.Autopilot.halfWidth or 14, target = nil, reason = "belum jalan",
  fwd = Vector3.new(0, 0, 1), right = Vector3.new(-1, 0, 0), threats = 0, autoKillActive = false,
  obsCount = 0, coinCount = 0, gateText = nil,
  everMoved = false, lastMovingAt = os.clock(), stopNotified = false,
  lastZ = nil, steerDir = 0,
  commitUntil = 0, commitTarget = nil, commitReason = nil,
  skippedBarrel = nil, liveSquad = 1, startSquad = 1, totalDPS = 10,
}

-- Native Last Warzone runner helpers: locate active on-track Soldier (skipping pooled Y <= -20!)
getSquadRoot = function()
  local cw = workspace:FindFirstChild("CampaignWorld")
  if cw then
    local bestM, bestH, bestR, bestScore = nil, nil, nil, -math.huge
    for _, ch in ipairs(cw:GetChildren()) do
      if ch:IsA("Model") then
        local isSol = string.match(ch.Name, "^Soldier_T%d+") ~= nil or ch:GetAttribute("PlayerAvatar") == true
        if isSol then
          local r = rootOf(ch)
          if r and sane(r.Position) and r.Position.Y > -20 then
            -- Strongly prefer active on-track soldiers (Z > 0.5) over lobby/pooled models
            local score = (r.Position.Z > 0.5 and 10000 or 0) + (ch:GetAttribute("PlayerAvatar") == true and 500 or 0) + r.Position.Z
            if score > bestScore then
              bestM, bestH, bestR, bestScore = ch, ch:FindFirstChildOfClass("Humanoid"), r, score
            end
          end
        end
      end
    end
    if bestR then return bestM, bestH, bestR end
  end
  return character()
end

local function setSteerDir(dir)
  if AP.steerDir == dir then return end
  local fired = false
  local rs = game:GetService("ReplicatedStorage")
  local cs = rs:FindFirstChild("CampaignSteer")
  local actL = cs and cs:FindFirstChild("MoveLeft")
  local actR = cs and cs:FindFirstChild("MoveRight")
  if actL and actR then
    local okL = pcall(function() actL:Fire(dir < 0) end)
    local okR = pcall(function() actR:Fire(dir > 0) end)
    if okL and okR then fired = true end
  end
  -- Always mirror with VirtualInputManager A/D so steering works even if InputAction:Fire is blocked or disabled on mobile/executor
  local okV, vimSvc = pcall(game.GetService, game, "VirtualInputManager")
  if okV and vimSvc then
    local okK = pcall(function()
      vimSvc:SendKeyEvent(dir < 0, Enum.KeyCode.A, false, game)
      vimSvc:SendKeyEvent(dir > 0, Enum.KeyCode.D, false, game)
    end)
    if okK then fired = true end
  end
  if fired or dir == 0 then
    AP.steerDir = dir
  end
end

local function isSquadRunning(root)
  if not root or not sane(root.Position) then return false, false end
  -- Verified from Shared.LobbyBounds: spawn=-26.25, railStop=-1.5, line=0, gate=15.9
  local z = root.Position.Z
  local dz = AP.lastZ and (z - AP.lastZ) or 0
  AP.lastZ = z
  local onTrack = z > 0.5
  local advancing = onTrack and (dz > 0.05)
  return onTrack, advancing
end

local function projectedHalf(obj, right)
  local cf, size
  if obj:IsA("BasePart") then
    cf, size = obj.CFrame, obj.Size
  else
    local ok, c, sz = pcall(obj.GetBoundingBox, obj)
    if not ok then return 2 end
    cf, size = c, sz
  end
  return (math.abs(right:Dot(cf.RightVector)) * size.X + math.abs(right:Dot(cf.UpVector)) * size.Y
    + math.abs(right:Dot(cf.LookVector)) * size.Z) / 2
end

local function apPlan()
  local _, hum, root = getSquadRoot()
  if not root then AP.target, AP.reason = nil, "squad belum siap" setSteerDir(0) return end
  local fwd = runDirection(root, hum) or Vector3.new(0, 0, 1)
  local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
  local onTrack, advancing = isSquadRunning(root)

  -- auto kill detection (ignore pooled enemies parked at Y < -20)
  local threats = 0
  for model, h in pairs(zombies) do
    if model.Parent and h.Parent and h.Health > 0 then
      local rp = rootOf(model)
      if rp and sane(rp.Position) and rp.Position.Y > -20 and (rp.Position - root.Position).Magnitude <= CFG.KillAura.range then threats += 1 end
    end
  end

  if advancing then
    AP.everMoved, AP.lastMovingAt, AP.stopNotified = true, os.clock(), false
  elseif onTrack and AP.everMoved and not AP.stopNotified and os.clock() - AP.lastMovingAt > CFG.Autopilot.stuckSeconds then
    AP.stopNotified = true
    toast("Autopilot: squad berhenti " .. CFG.Autopilot.stuckSeconds .. " dtk")
    notify("stuck", "Squad berhenti lari", string.format(
      "Tidak bergerak maju selama %d detik (stage selesai, layar hasil, atau macet). Keputusan terakhir: %s.",
      CFG.Autopilot.stuckSeconds, AP.reason), "warn", nil, { important = true, cooldown = 120 })
  end

  if not onTrack then
    AP.target, AP.reason = nil, "di lobby, menunggu masuk lintasan (Z > 0.5)"
    AP.commitTarget, AP.commitReason, AP.commitUntil = nil, nil, 0
    Squad.liveDpsEst = 0
    table.clear(Squad.barrelTrack)
    AP.threats, AP.autoKillActive = threats, CFG.Autopilot.autoKill and threats > 0
    setSteerDir(0)
    return
  end
  AP.fwd, AP.right = fwd, right
  local myX = root.Position:Dot(right)
  AP.center = 0 -- Track center is always X=0 in CampaignWorld
  AP.halfWidth = Squad.getArenaHalfWidth()

  local best, value, cnt, _, gateRow = bestGateAhead(root, fwd, right)
  local gateTarget, gateForward
  if best then
    AP.gateText = string.format("%s → %d", best.text, value)
    -- Only steer INTO a gate if it increases squad (e.g. +1, +2, x1.5, x2); ignore/avoid negative gates!
    if value >= (cnt or 1) and best.forward <= CFG.Gate.approach * 1.5 then
      gateTarget, gateForward = best.x, best.forward
    end
  else
    AP.gateText = nil
  end

  local obs = {}
  local bestBarrel, bestZombie, bestBoss
  local shootMode = CFG.Autopilot.combatMode ~= "dodge_only"
  local bMode = CFG.Autopilot.barrelMode or "smart"
  local dodgeDist = CFG.Autopilot.dodgeDist or 18
  local barrelDodgeDist = math.max(dodgeDist + 8, 26) -- only dodge skipped barrels when actually close, NOT behind +1/+2 gates!
  local shootRange = CFG.Autopilot.shootRange or 115
  local totalDPS, liveSq, _, startSq = Squad.getDPS()
  AP.liveSquad, AP.startSquad, AP.totalDPS = liveSq, startSq, totalDPS
  AP.skippedBarrel = nil
  -- Tight, realistic margin (1.6 studs) so squad can slide flush ("mentok kanan/kiri") to rails, LaneDividerWall & Gates
  local dynMargin = 1.6

  -- 1. Scan obstacles, LaneDividerWall (thin 0.4-stud divider), & barrels (depth-aware so behind-gate barrels don't block gates!)
  for obj in pairs(obstacles) do
    if obj.Parent then
      local lname = string.lower(obj.Name)
      local isDivider = string.find(lname, "lanedivider", 1, true) ~= nil
      local pos = modelCenter(obj)
      if pos and sane(pos) and pos.Y > -20 then
        local rel = pos - root.Position
        local f = rel:Dot(fwd)
        if isDivider then
          -- Thin lane divider (size.X=0.4): only keep center off the 0.4-stud blade itself, never block adjacent lanes!
          local fHalf = projectedHalf(obj, fwd)
          if (f + fHalf) >= -1 and (f - fHalf) <= 14 then
            table.insert(obs, { x = pos:Dot(right), half = math.max(0.25, projectedHalf(obj, right)), forward = math.max(0, f - fHalf) })
          end
        elseif f > 0 and f <= shootRange and math.abs(rel.Y) < 25 then
          local ox = pos:Dot(right)
          local isBarrel = string.find(lname, "barrel", 1, true) ~= nil
          local wantsBarrel = false
          if isBarrel then
            local bhp, btxt = Squad.getBarrelHP(obj)
            Squad.sampleBarrelDPS(obj, bhp)
            if shootMode and bMode ~= "dodge" and f > dodgeDist and f <= 85 then
              if bMode == "shoot" then
                wantsBarrel = true
              else
                local breakable = Squad.canBreakBarrel(bhp, f, totalDPS, dodgeDist)
                if breakable then
                  wantsBarrel = true
                elseif not AP.skippedBarrel or f < AP.skippedBarrel.forward then
                  AP.skippedBarrel = { hp = btxt or tostring(bhp or "?"), forward = f }
                end
              end
            end
          end
          if wantsBarrel then
            if not bestBarrel or f < bestBarrel.forward then
              bestBarrel = { x = ox, forward = f, kind = "barrel" }
            end
          elseif isBarrel then
            -- Only dodge skipped/close barrels when within barrelDodgeDist (26 st) AND not behind a closer +1/+2 gate!
            local behindGate = gateForward and (f > gateForward + 1)
            if f <= barrelDodgeDist and not behindGate then
              table.insert(obs, { x = ox, half = projectedHalf(obj, right), forward = f })
            end
          elseif (not State.Obstacle) and f <= CFG.Autopilot.lookahead then
            local behindGate = gateForward and (f > gateForward + 1)
            if not behindGate then
              table.insert(obs, { x = ox, half = projectedHalf(obj, right), forward = f })
            end
          end
        end
      end
    end
  end

  -- Treat negative gates in the approaching row as obstacles (keep least-bad gate open if all are negative)
  if gateRow then
    local baseCnt = cnt or 1
    local hasPos = (best ~= nil and value >= baseCnt)
    for _, g in ipairs(gateRow) do
      if g.forward <= 30 and Logic.applyGate(g.op, g.n, baseCnt) < baseCnt then
        if hasPos or g ~= best then
          table.insert(obs, { x = g.x, half = 3.5, forward = g.forward })
        end
      end
    end
  end

  -- 2. Scan active Zombies & Bosses: align to shoot in shootRange, dodge sideways when < dodgeDist!
  for model, h in pairs(zombies) do
    if model.Parent and h.Parent and h.Health > 0 then
      local pos = modelCenter(model)
      if pos and sane(pos) and pos.Y > -20 then
        local rel = pos - root.Position
        local f = rel:Dot(fwd)
        if f > 0 and f <= shootRange and math.abs(rel.Y) < 25 then
          local zx = pos:Dot(right)
          local isBoss = string.find(string.lower(model.Name), "boss", 1, true) ~= nil or h.MaxHealth >= 2500
          if f <= dodgeDist then
            -- Too close: dodge sideways (kiting) so squad doesn't collide!
            table.insert(obs, { x = zx, half = math.min(4.2, projectedHalf(model, right)) })
          elseif shootMode then
            if isBoss then
              if not bestBoss or f < bestBoss.forward then
                bestBoss = { x = zx, forward = f, kind = "boss" }
              end
            elseif not bestZombie or f < bestZombie.forward then
              bestZombie = { x = zx, forward = f, kind = "zombie" }
            end
          end
        end
      end
    end
  end

  -- Human-like target priority (Smart DPS + Arena aware):
  -- 1) Pressing Boss or Zombie wave (<= 36 studs) -> focus fire immediately to protect squad
  -- 2) Breakable Barrel within shooting range (<= 64 studs) -> grab weapon/squad upgrade
  -- 3) Boss ahead (<= 95 studs) -> melt Boss early
  -- 4) Nearest Zombie ahead, else farther breakable Barrel
  local shootTarget
  if bestBoss and bestBoss.forward <= 38 then
    shootTarget = bestBoss
  elseif bestZombie and bestZombie.forward <= 34 then
    shootTarget = bestZombie
  elseif bestBarrel and bestBarrel.forward <= 64 then
    shootTarget = bestBarrel
  elseif bestBoss and bestBoss.forward <= 95 then
    shootTarget = bestBoss
  elseif bestZombie then
    shootTarget = bestZombie
  else
    shootTarget = bestBarrel
  end
  AP.targetDist = shootTarget and math.floor(shootTarget.forward + 0.5) or nil

  local cs = {}
  for obj in pairs(coins) do
    if obj.Parent then
      local pos = modelCenter(obj)
      if pos and sane(pos) and pos.Y > -20 then
        local rel = pos - root.Position
        local f = rel:Dot(fwd)
        if f > 0 and f <= CFG.Autopilot.coinAhead and math.abs(rel.Y) < 25 then
          table.insert(cs, { x = pos:Dot(right), forward = f })
        end
      end
    end
  end

  local target, reason = Logic.chooseLane({
    center = AP.center, halfWidth = AP.halfWidth, step = CFG.Autopilot.laneStep, margin = dynMargin,
    current = myX, gateTarget = gateTarget, shootTarget = shootTarget, obstacles = obs, coins = cs,
  })
  if shootTarget and shootTarget.kind == "boss" and reason == "shoot_zombie" then
    reason = "shoot_boss"
  end

  -- Human-like target commitment (hysteresis): avoid robotic left/right twitching on non-emergency switches
  local nowT = os.clock()
  local isEmergency = (reason == "dodge" or reason == "blocked" or reason == "gate" or reason == "gate+dodge")
    or (bestZombie and bestZombie.forward <= 24) or (bestBoss and bestBoss.forward <= 24)
  if isEmergency then
    AP.commitTarget, AP.commitReason, AP.commitUntil = nil, nil, 0
  elseif AP.commitTarget and nowT < (AP.commitUntil or 0) then
    -- Check if committed lane is still clear of obstacles (using dynMargin!)
    local stillClear = true
    for _, ob in ipairs(obs) do
      if math.abs(AP.commitTarget - ob.x) < ob.half + dynMargin then
        stillClear = false
        break
      end
    end
    if stillClear then
      target, reason = AP.commitTarget, AP.commitReason or reason
    else
      AP.commitTarget, AP.commitReason, AP.commitUntil = target, reason, nowT + 0.24 + math.random() * 0.12
    end
  else
    if not AP.commitTarget or math.abs(target - AP.commitTarget) > 1.2 or reason ~= AP.commitReason then
      AP.commitTarget, AP.commitReason = target, reason
      AP.commitUntil = nowT + 0.24 + math.random() * 0.12
    end
  end

  AP.target, AP.reason = target, reason
  AP.obsCount, AP.coinCount = #obs, #cs
  if AuraOpts.focusObstacle then threats += #obs end
  AP.threats = threats
  AP.autoKillActive = CFG.Autopilot.autoKill and threats > 0
end

-- Native CampaignSteer steering loop (MoveLeft/MoveRight InputAction — smooth human deadzone!)
track(RunService.Heartbeat:Connect(function()
  if not (State.Autopilot and AP.target and AP.right) then
    setSteerDir(0)
    return
  end
  local _, _, root = getSquadRoot()
  if not root or not sane(root.Position) or root.Position.Z <= 0.5 then
    setSteerDir(0)
    return
  end
  local myRight = root.Position:Dot(AP.right)
  local dRight = AP.target - myRight
  -- Schmitt hysteresis (start > 0.65, stop <= 0.35): flush alignment ("mentok rata") with zero low-FPS oscillation
  local dead = (AP.steerDir ~= 0) and 0.35 or 0.65
  if math.abs(dRight) <= dead then
    setSteerDir(0)
  elseif dRight > 0 then
    setSteerDir(1) -- MoveRight
  else
    setSteerDir(-1) -- MoveLeft
  end
end))

local REASONS = {
  gate = "ke gerbang terbaik", ["gate+dodge"] = "ke gerbang, menghindar dulu",
  shoot_zombie = "bidik & tembak zombie", shoot_boss = "fokus tembak BOSS", shoot_barrel = "bidik & pecahkan barrel",
  dodge = "menghindari tabrakan", coin = "ambil koin", hold = "tetap di jalur", blocked = "semua jalur terhalang",
}
local function apStatus()
  local dps, liveSq, _, startSq = Squad.getDPS()
  local parts = { REASONS[AP.reason] or AP.reason }
  if AP.targetDist and (AP.reason == "shoot_zombie" or AP.reason == "shoot_boss" or AP.reason == "shoot_barrel") then
    parts[1] = parts[1] .. " (" .. AP.targetDist .. " stud)"
  end
  if AP.skippedBarrel then
    table.insert(parts, "skip barrel " .. tostring(AP.skippedBarrel.hp) .. " (DPS kurang)")
  end
  if AP.gateText then table.insert(parts, "gerbang " .. AP.gateText) end
  table.insert(parts, string.format("Prajurit %d (Awal %d) · DPS %s · ±%.1f st", liveSq, startSq, Squad.fmtCompact(dps), AP.halfWidth))
  return table.concat(parts, " · ")
end

---------------------------------------------------------------------------------------------------
-- Lompat ke garis finish
---------------------------------------------------------------------------------------------------
local finishCache
local function findFinish()
  local p = resolve(CFG.Finish.part)
  if p then return p, "CFG" end
  if finishCache and finishCache.Parent then return finishCache, "HEURISTIC" end
  local best, bestD
  local _, _, root = character()
  for _, d in ipairs(workspace:GetDescendants()) do
    if (d:IsA("BasePart") or d:IsA("Model")) and Logic.matchesAny(string.lower(d.Name), CFG.Finish.namePatterns) then
      local rp = rootOf(d)
      if rp and sane(rp.Position) then
        local dist = root and (rp.Position - root.Position).Magnitude or 0
        if not bestD or dist < bestD then best, bestD = d, dist end
      end
    end
  end
  finishCache = best
  return best, best and "HEURISTIC" or nil
end

local lastFinishInfo = "belum dipakai"
local function jumpToFinish()
  local ch, _, root = character()
  if not root then lastFinishInfo = "karakter belum siap" return false end
  local target, src = findFinish()
  if not target then lastFinishInfo = "finish tidak ketemu (isi Finish.part)" return false end
  local part = rootOf(target)
  if not part then lastFinishInfo = "finish tanpa part" return false end
  ch:PivotTo(CFrame.new(part.Position + CFG.Finish.offset))
  local touched = false
  if CFG.Finish.useTouch then
    touched = touch(root, part)
    if not touched then
      for _, d in ipairs(target:GetDescendants()) do
        if d:IsA("BasePart") and touch(root, d) then touched = true break end
      end
    end
  end
  lastFinishInfo = string.format("ke %s (%s)%s", target.Name, src, touched and " + touch" or "")
  Stats.finishes += 1
  notify("finish", "Lompat ke finish", lastFinishInfo, "good", nil, { cooldown = 15 })
  return true
end

local nextFinish = 0
local function tickFinish()
  if os.clock() < nextFinish then return end
  nextFinish = os.clock() + CFG.Finish.autoInterval
  jumpToFinish()
end

local function finishStatus()
  local src = CFG.Finish.part and "Finish.part dari CFG" or ("HEURISTIC nama: " .. table.concat(CFG.Finish.namePatterns, ","))
  return lastFinishInfo .. " · " .. src
end

---------------------------------------------------------------------------------------------------
-- Auto klaim hadiah + kode promo
---------------------------------------------------------------------------------------------------
local claimLast = {}
local lastClaimInfo = "belum jalan"
local function tickClaim()
  local now = os.clock()
  for _, item in ipairs(CFG.Claim.items) do
    if item.remote and now - (claimLast[item] or -math.huge) >= CFG.Claim.interval then
      local r = resolve(item.remote)
      if r then
        local args = item.args or {}
        if type(args) == "function" then
          local okA, resA = pcall(args)
          if not okA or type(resA) ~= "table" then
            claimLast[item] = now
            lastClaimInfo = item.label .. ": belum siap (cooldown)"
            continue
          end
          args = resA
        end
        claimLast[item] = now
        if r:IsA("RemoteFunction") then
          local ok, res1, res2, res3 = pcall(r.InvokeServer, r, table.unpack(args))
          if ok then
            if type(res2) == "table" then
              for k, v in pairs(res2) do LWServer[k] = v end
              if type(LWServer.coins) == "number" then setHudMoney("Coins", LWServer.coins) end
              if type(LWServer.diamonds) == "number" then setHudMoney("Diamonds", LWServer.diamonds) end
            end
            local claimed = (res1 == "OK") or (res1 == true) or (type(res1) == "number" and res1 > 0)
            if claimed then
              Stats.claims += 1
              local extraTxt = (type(res3) == "number" and res3 > 1) and (" x" .. tostring(res3)) or ""
              lastClaimInfo = "klaim " .. item.label .. " (+" .. tostring(res1) .. extraTxt .. ") " .. os.date("%H:%M:%S")
              notify("claim", "Hadiah diklaim", "**" .. item.label .. "** (+" .. tostring(res1) .. extraTxt .. ")", "money")
            else
              lastClaimInfo = item.label .. ": " .. tostring(res1 or "cooldown")
            end
          else
            report("Claim:" .. item.label, res1)
          end
        else
          fireRemote(r, args)
          Stats.claims += 1
          lastClaimInfo = "klaim " .. item.label .. " " .. os.date("%H:%M:%S")
          notify("claim", "Hadiah diklaim", "**" .. item.label .. "**", "money")
        end
      end
    end
  end
end

local function redeemCodes()
  if #CFG.Claim.codes == 0 then return "daftar kode kosong" end
  local r = resolve(CFG.Claim.codeRemote)
  if not r then return "LOCKED: Claim.codeRemote kosong" end
  local sent = 0
  for _, code in ipairs(CFG.Claim.codes) do
    local args = { code }
    if type(CFG.Claim.codeArgs) == "function" then
      local ok, a = pcall(CFG.Claim.codeArgs, code)
      if ok and type(a) == "table" then args = a end
    end
    fireRemote(r, args)
    sent += 1
    task.wait(1.2)
  end
  notify("codes", "Kode promo dikirim", string.format("%d kode: `%s`", sent, table.concat(CFG.Claim.codes, ", ")), "money")
  return "dikirim " .. sent .. " kode"
end

local function claimStatus()
  local ready = 0
  for _, item in ipairs(CFG.Claim.items) do if item.remote then ready += 1 end end
  if ready == 0 then return "LOCKED: isi Claim.items[].remote dari spy" end
  return string.format("%d hadiah · tiap %ds · %s", ready, CFG.Claim.interval, lastClaimInfo)
end

---------------------------------------------------------------------------------------------------
-- Server hop
---------------------------------------------------------------------------------------------------
local function currentPing()
  local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end)
  if ok and type(p) == "number" and p > 0 then return p * 1000 end
  local ok2, v = pcall(function()
    return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
  end)
  if ok2 and type(v) == "number" then return v end
  return nil
end

local function fetchServers(maxPages)
  local all, cursor = {}, nil
  for _ = 1, maxPages do
    local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
      .. (cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or "")
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if not ok or type(body) ~= "string" then return all, "HttpGet gagal: " .. tostring(body) end
    local okJ, data = pcall(HttpService.JSONDecode, HttpService, body)
    if not okJ or type(data) ~= "table" or type(data.data) ~= "table" then return all, "respons tidak terbaca" end
    for _, sv in ipairs(data.data) do table.insert(all, sv) end
    cursor = data.nextPageCursor
    if not cursor then break end
  end
  return all, nil
end

local hopBusy, lastHopInfo = false, "belum dipakai"
local function serverHop(mode, reason)
  if hopBusy then return end
  hopBusy = true
  lastHopInfo = "ambil daftar server…"
  local servers, err = fetchServers(3)
  local id = Logic.pickServer(servers, game.JobId, mode or CFG.Hop.mode)
  if not id then
    lastHopInfo = err or ("tidak ada server lain yang belum penuh (" .. #servers .. " dicek)")
    hopBusy = false
    if toast then toast(lastHopInfo) end
    return
  end
  if CFG.Hop.reexecUrl and queueOnTeleport then
    pcall(queueOnTeleport, 'loadstring(game:HttpGet("' .. CFG.Hop.reexecUrl .. '"))()')
  end
  lastHopInfo = "teleport ke " .. string.sub(id, 1, 8) .. "…"
  if toast then toast("Server hop: " .. (mode or CFG.Hop.mode)) end
  Stats.hops += 1
  local ping = currentPing()
  notify("hop", "Server hop", string.format("Alasan: **%s** · tujuan: %s", reason or "manual", mode or CFG.Hop.mode), "warn", {
    { name = "Dari server", value = "`" .. string.sub(game.JobId, 1, 8) .. "`", inline = true },
    { name = "Ke server", value = "`" .. string.sub(id, 1, 8) .. "`", inline = true },
    { name = "Ping sekarang", value = ping and string.format("%.0f ms", ping) or "?", inline = true },
  }, { now = true })
  local ok, e = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, id, LocalPlayer)
  if not ok then lastHopInfo = "teleport gagal: " .. tostring(e) end
  task.delay(10, function() hopBusy = false end)
end

local function rejoin()
  pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, LocalPlayer)
end

local lagSince
local function tickAutoHop()
  local p = currentPing()
  if p and p > CFG.Hop.lagPing then
    lagSince = lagSince or os.clock()
    if os.clock() - lagSince >= CFG.Hop.lagSeconds then
      lagSince = nil
      serverHop(nil, string.format("lag > %d ms selama %d dtk", CFG.Hop.lagPing, CFG.Hop.lagSeconds))
    end
  else
    lagSince = nil
  end
end

local function hopStatus()
  local p = currentPing()
  return string.format("ping %s ms · batas %d ms/%ds · %s", p and string.format("%.0f", p) or "?",
    CFG.Hop.lagPing, CFG.Hop.lagSeconds, lastHopInfo)
end

---------------------------------------------------------------------------------------------------
-- Anti-AFK berlapis
--   L1 matikan koneksi Players.LocalPlayer.Idled milik game/Roblox (getconnections)
--   L2 saat Idled tetap terpicu: VirtualUser klik kanan + tombol tahan/lepas
--   L3 tiap AntiAFK.interval detik tanpa input asli: dorongan virtual (VirtualUser + VirtualInputManager)
--   L4 kalau tetap ter-kick: rejoin place yang sama (best effort)
---------------------------------------------------------------------------------------------------
local AFK = { idledFired = 0, disabledConns = 0, lastNudge = nil, lastRealInput = os.clock(), layers = {} }
local VirtualUser do local ok, v = pcall(function() return game:GetService("VirtualUser") end) VirtualUser = ok and v or nil end
local VIM do local ok, v = pcall(function() return game:GetService("VirtualInputManager") end) VIM = ok and v or nil end

local function disableIdledConnections()
  if not cap.getconnections then return 0 end
  local n = 0
  local ok, list = pcall(getconnections, LocalPlayer.Idled)
  if ok and list then
    for _, cn in ipairs(list) do
      local fn = nil
      pcall(function() fn = cn.Function end)
      if fn ~= AFK.ownHandler then
        if pcall(function() cn:Disable() end) then n += 1 end
      end
    end
  end
  return n
end

local function afkNudge(reason)
  local did = {}
  -- Non-invasive nudge: avoid VirtualUser:CaptureController() & VIM:SendMouseMoveEvent() which hijack touch/mouse walk!
  if VirtualUser then
    if pcall(function()
      local cf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new()
      VirtualUser:Button2Down(Vector2.new(0, 0), cf)
      task.wait(0.05)
      VirtualUser:Button2Up(Vector2.new(0, 0), cf)
    end) then table.insert(did, "VirtualUser") end
  end
  Stats.afkNudges += 1
  AFK.lastNudge = os.clock()
  AFK.lastWhat = (#did > 0 and table.concat(did, "+") or "L1-only") .. " (" .. reason .. ")"
end

AFK.ownHandler = function(idleTime)
  AFK.idledFired += 1
  if State.AntiAFK then afkNudge(string.format("Idled %.0fs", tonumber(idleTime) or 0)) end
end
track(LocalPlayer.Idled:Connect(AFK.ownHandler))

track(UserInputService.InputBegan:Connect(function(input)
  local t = input.UserInputType
  if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1
    or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.Gamepad1 then
    AFK.lastRealInput = os.clock()
  end
end))

task.spawn(function()
  while hubAlive do
    if State.AntiAFK then
      -- L1 again every loop: game scripts can connect to Idled later
      local n = disableIdledConnections()
      if n > 0 then AFK.disabledConns += n end
      local quiet = os.clock() - math.max(AFK.lastRealInput, AFK.lastNudge or 0)
      if quiet >= CFG.AntiAFK.interval then afkNudge("rutin") end
    end
    task.wait(10)
  end
end)

local function afkStatus()
  local layers = {
    (cap.getconnections and "L1 ✓" or "L1 ✗"),
    (VirtualUser and "L2 ✓" or "L2 ✗"),
    ((VirtualUser or VIM) and "L3 ✓" or "L3 ✗"),
    (CFG.AntiAFK.rejoinOnKick and "L4 ✓" or "L4 off"),
  }
  return string.format("%s · Idled %dx · dorongan %d · koneksi dimatikan %d · terakhir %s",
    table.concat(layers, " "), AFK.idledFired, Stats.afkNudges, AFK.disabledConns,
    AFK.lastNudge and (string.format("%.0fs lalu ", os.clock() - AFK.lastNudge) .. (AFK.lastWhat or "")) or "belum")
end

---------------------------------------------------------------------------------------------------
-- Auto stage: mulai, lanjut, ulang
---------------------------------------------------------------------------------------------------
local Stage = {
  phase = "?", lastClick = 0, lastAction = "belum ada", attempts = setmetatable({}, { __mode = "k" }),
  recorded = { start = nil, next = nil, retry = nil }, -- path tables from REKAM, saved in profiles
  recordTarget = nil, recordUntil = 0, stillSince = os.clock(), onlyHomeSince = nil,
}
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GuiService = game:GetService("GuiService")
local hubGuiRef -- set when the hub ScreenGui exists, so its own buttons are never pressed

local function pathFromPlayerGui(inst)
  local names, cur = {}, inst
  while cur and cur ~= PlayerGui do
    table.insert(names, 1, cur.Name)
    cur = cur.Parent
  end
  if cur ~= PlayerGui then return nil end
  return names
end

local function instFromPath(names)
  if type(names) ~= "table" then return nil end
  local cur = PlayerGui
  for _, n in ipairs(names) do
    if type(n) ~= "string" then return nil end
    cur = cur:FindFirstChild(n)
    if not cur then return nil end
  end
  return cur
end

local function isShown(obj)
  if not obj:IsA("GuiObject") or not obj.Visible then return false end
  local okI, interactable = pcall(function() return obj.Interactable end)
  if okI and interactable == false then return false end
  local cur = obj.Parent
  while cur and cur ~= PlayerGui do
    if cur:IsA("GuiObject") and not cur.Visible then return false end
    if cur:IsA("LayerCollector") and not cur.Enabled then return false end
    cur = cur.Parent
  end
  if cur ~= PlayerGui then return false end
  local size, pos = obj.AbsoluteSize, obj.AbsolutePosition
  local cam = workspace.CurrentCamera
  local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
  if size.X < 6 or size.Y < 6 then return false end
  local cx, cy = pos.X + size.X / 2, pos.Y + size.Y / 2
  return cx >= 0 and cy >= -60 and cx <= vp.X and cy <= vp.Y
end

local function buttonTexts(btn)
  local texts = { btn.Name }
  if btn:IsA("TextButton") then table.insert(texts, btn.Text) end
  for _, d in ipairs(btn:GetDescendants()) do
    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then table.insert(texts, d.Text) end
  end
  return texts
end

local function vimClick(btn)
  if not VIM then return false end
  local size, pos = btn.AbsoluteSize, btn.AbsolutePosition
  local x, y = pos.X + size.X / 2, pos.Y + size.Y / 2
  local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
  if not (sg and sg.IgnoreGuiInset) then
    local okInset, inset = pcall(function() return GuiService:GetGuiInset() end)
    if okInset then y += inset.Y end
  end
  return pcall(function()
    VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(0.05)
    VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
  end)
end

-- alternate between firing the button's own signals and a virtual click at its centre
local function pressButton(btn)
  local n = (Stage.attempts[btn] or 0) + 1
  Stage.attempts[btn] = n
  local useSignal = (cap.getconnections or cap.firesignal) and (n % 2 == 1)
  if useSignal and fireButton(btn) then return "sinyal" end
  if vimClick(btn) then return "klik virtual" end
  if fireButton(btn) then return "sinyal" end
  return nil
end

local function configuredButton(kind)
  local b = resolve(CFG.Stage[kind .. "Button"])
  if b and b:IsA("GuiButton") and isShown(b) then return b end
  local r = instFromPath(Stage.recorded[kind])
  if r and r:IsA("GuiButton") and isShown(r) then return r end
  return nil
end

local function scanButtons()
  local found = {}
  for _, kind in ipairs({ "start", "next", "retry" }) do
    local b = configuredButton(kind)
    if b then found[kind] = { btn = b, why = "tombol tersimpan" } end
  end
  for _, d in ipairs(PlayerGui:GetDescendants()) do
    if d:IsA("GuiButton") and not (hubGuiRef and d:IsDescendantOf(hubGuiRef)) and isShown(d) then
      local cat, kw = Logic.classifyButton(buttonTexts(d), CFG.Stage.keywords, CFG.Stage.exclude)
      if cat and not found[cat] then found[cat] = { btn = d, why = "kata '" .. kw .. "'" } end
    end
  end
  return found
end

local function isRunning()
  local _, hum, root = getSquadRoot()
  if not root then return false, hum end
  return root.Position.Z > 2.5 or (hum and hum.MoveDirection.Magnitude > 0.1) or false, hum
end

local STAGE_WORD = { start = "MULAI", next = "LANJUT", retry = "ULANG", home = "KEMBALI" }
local function doPress(kind, entry)
  local how = pressButton(entry.btn)
  Stage.lastClick = os.clock()
  local label = STAGE_WORD[kind] or kind
  if how then
    Stage.lastAction = string.format("%s · %s · %s · %s", label, entry.btn.Name, entry.why, how)
    if kind == "start" then Stats.stageStarts += 1 elseif kind == "next" then Stats.stageNext += 1
    elseif kind == "retry" then Stats.stageRetry += 1 end
    if toast then toast("Auto stage: " .. label) end
    notify("autoStage", "Auto stage: " .. label, string.format("Tombol `%s` (%s, %s). Total mulai %d · lanjut %d · ulang %d",
      entry.btn.Name, entry.why, how, Stats.stageStarts, Stats.stageNext, Stats.stageRetry), "good", nil, { cooldown = 5 })
  else
    Stage.lastAction = label .. " · gagal menekan " .. entry.btn.Name .. " (executor tanpa getconnections/VIM)"
  end
end

local function tickStage()
  local running, hum = isRunning()
  local now = os.clock()
  if running then Stage.stillSince = now end
  if hum == nil or (hum and hum.Health <= 0) then Stage.phase = "mati / respawn" return end
  local found = scanButtons()
  local resultKind = Logic.pickResultAction(found, CFG.Stage.mode)
  if resultKind then Stage.phase = "layar hasil"
  elseif found.start then Stage.phase = "lobby"
  elseif running then Stage.phase = "lari"
  else Stage.phase = "diam" end
  if now - Stage.lastClick < CFG.Stage.clickCooldown then return end

  if resultKind then
    Stage.onlyHomeSince = nil
    doPress(resultKind, found[resultKind])
    return
  end
  local still = now - Stage.stillSince
  if found.start then
    Stage.onlyHomeSince = nil
    if still >= CFG.Stage.idleBeforeStart then doPress("start", found.start) end
    return
  end
  if not running and still >= CFG.Stage.idleBeforeStart then
    local r = resolve(CFG.Stage.startRemote)
    if r then
      fireRemote(r, CFG.Stage.startArgs)
      Stage.lastClick = now
      Stats.stageStarts += 1
      Stage.lastAction = "MULAI · remote " .. r.Name
      return
    end
    local pad = resolve(CFG.Stage.startPad)
    if pad then
      local part = rootOf(pad)
      local ch, _, root = character()
      if part and root then
        if not touch(root, part) then ch:PivotTo(CFrame.new(part.Position + Vector3.new(0, 3, 0))) end
        Stage.lastClick = now
        Stats.stageStarts += 1
        Stage.lastAction = "MULAI · pad " .. pad.Name
        return
      end
    end
  end
  if found.home and not running then
    Stage.onlyHomeSince = Stage.onlyHomeSince or now
    if now - Stage.onlyHomeSince >= CFG.Stage.homeAfter then
      Stage.onlyHomeSince = nil
      doPress("home", found.home)
    end
  else
    Stage.onlyHomeSince = nil
  end
end

-- REKAM: the next tap on a game button becomes the exact start/next/retry button
local function guiObjectsAt(x, y)
  local out, seen = {}, {}
  local okInset, inset = pcall(function() return GuiService:GetGuiInset() end)
  local dy = okInset and inset.Y or 0
  for _, py in ipairs({ y, y - dy, y + dy }) do
    local ok, list = pcall(function() return PlayerGui:GetGuiObjectsAtPosition(x, py) end)
    if ok and list then
      for _, o in ipairs(list) do if not seen[o] then seen[o] = true table.insert(out, o) end end
    end
  end
  return out
end

track(UserInputService.InputBegan:Connect(function(input)
  if not Stage.recordTarget then return end
  if os.clock() > Stage.recordUntil then
    Stage.recordTarget = nil
    if toast then toast("Rekam dibatalkan (waktu habis)") end
    return
  end
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
  for _, o in ipairs(guiObjectsAt(input.Position.X, input.Position.Y)) do
    local btn = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
    if btn and not (hubGuiRef and btn:IsDescendantOf(hubGuiRef)) then
      local path = pathFromPlayerGui(btn)
      if path then
        local kind = Stage.recordTarget
        Stage.recorded[kind] = path
        Stage.recordTarget = nil
        if toast then toast("Tersimpan " .. STAGE_WORD[kind] .. " = " .. table.concat(path, "/")) end
        return
      end
    end
  end
end))

local function startRecord(kind)
  Stage.recordTarget = kind
  Stage.recordUntil = os.clock() + 15
  return "Tap tombol " .. STAGE_WORD[kind] .. " di game dalam 15 detik"
end

local function stageStatus()
  local rec = {}
  for _, k in ipairs({ "start", "next", "retry" }) do
    if Stage.recorded[k] or CFG.Stage[k .. "Button"] then table.insert(rec, STAGE_WORD[k]) end
  end
  return string.format("fase %s · mode %s · %s · tersimpan: %s · mulai %d lanjut %d ulang %d%s",
    Stage.phase, CFG.Stage.mode, Stage.lastAction, #rec > 0 and table.concat(rec, ",") or "-",
    Stats.stageStarts, Stats.stageNext, Stats.stageRetry,
    Stage.recordTarget and (" · MEREKAM " .. STAGE_WORD[Stage.recordTarget]) or "")
end

---------------------------------------------------------------------------------------------------
-- Discord monitors: death, kick, lag, coins, periodic report, server events, player join
---------------------------------------------------------------------------------------------------
local function fmtDuration(sec)
  sec = math.floor(sec)
  return string.format("%dj %02dm %02dd", sec // 3600, (sec % 3600) // 60, sec % 60)
end

local function buildReport(title)
  local elapsed = os.clock() - Stats.startTime
  local coinsNow = readNumber(CFG.Coins.get)
  local gained = (coinsNow and Stats.startCoins) and (coinsNow - Stats.startCoins) or nil
  local perHour = (gained and elapsed > 60) and (gained / elapsed * 3600) or nil
  local troops, realTroops = troopCount()
  local ping = currentPing()
  local on = {}
  for k, v in pairs(State) do if v then table.insert(on, k) end end
  table.sort(on)
  local fields = {
    { name = "Durasi sesi", value = fmtDuration(elapsed), inline = true },
    { name = "Koin sekarang", value = coinsNow and tostring(coinsNow) or "? (Coins.get kosong)", inline = true },
    { name = "Koin didapat", value = gained and tostring(gained) or "?", inline = true },
    { name = "Koin/jam", value = perHour and string.format("%.0f", perHour) or "?", inline = true },
    { name = "Pasukan", value = realTroops and tostring(troops) or "? (Troops.get kosong)", inline = true },
    { name = "Ping", value = ping and string.format("%.0f ms", ping) or "?", inline = true },
    { name = "Upgrade / klaim / finish", value = string.format("%d / %d / %d", Stats.upgrades, Stats.claims, Stats.finishes), inline = true },
    { name = "Tembakan aura / mati / hop", value = string.format("%d / %d / %d", Stats.auraShots, Stats.deaths, Stats.hops), inline = true },
    { name = "Terdeteksi", value = string.format("%d zombie · %d koin · %d rintangan", count(zombies), count(coins), count(obstacles)), inline = true },
    { name = "Fitur aktif", value = #on > 0 and table.concat(on, ", ") or "-", inline = false },
  }
  return title, fields
end

local function sendReport(title, opts)
  local t, fields = buildReport(title or "Laporan berkala")
  return notify("report", t, "Autopilot: " .. apStatus(), "info", fields, opts)
end

-- death
local function watchCharacter(ch)
  local hum = ch:WaitForChild("Humanoid", 10)
  if not hum then return end
  track(hum.Died:Connect(function()
    Stats.deaths += 1
    notify("death", "Karakter mati", string.format("Mati ke-%d di sesi ini. Autopilot: %s", Stats.deaths, AP.reason), "bad",
      nil, { important = true, cooldown = 5 })
  end))
end
if LocalPlayer.Character then task.spawn(watchCharacter, LocalPlayer.Character) end
track(LocalPlayer.CharacterAdded:Connect(watchCharacter))

-- kick / disconnect (the client keeps running long enough to post)
pcall(function()
  local GuiService = game:GetService("GuiService")
  track(GuiService.ErrorMessageChanged:Connect(function()
    local msg = GuiService:GetErrorMessage()
    if msg and msg ~= "" then
      local _, fields = buildReport("")
      notify("disconnect", "Terputus dari server", "```" .. string.sub(msg, 1, 900) .. "```", "bad", fields,
        { important = true, now = true, cooldown = 30 })
      if State.AntiAFK and CFG.AntiAFK.rejoinOnKick and not AFK.rejoining then
        AFK.rejoining = true
        notify("afk", "Rejoin otomatis", "Ter-kick, mencoba masuk lagi ke place yang sama dalam 5 detik.", "warn", nil, { now = true })
        if CFG.Hop.reexecUrl and queueOnTeleport then
          pcall(queueOnTeleport, 'loadstring(game:HttpGet("' .. CFG.Hop.reexecUrl .. '"))()')
        end
        task.delay(5, function()
          for _ = 1, 3 do
            local okT = pcall(TeleportService.Teleport, TeleportService, game.PlaceId, LocalPlayer)
            if okT then break end
            task.wait(10)
          end
        end)
      end
    end
  end))
end)

-- server → client events from CFG.Discord.serverEvents
task.spawn(function()
  for _, ev in ipairs(CFG.Discord.serverEvents) do
    local r = resolve(ev.remote)
    if r and (r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent")) then
      track(r.OnClientEvent:Connect(function(...)
        local parts = {}
        for i = 1, math.min(select("#", ...), 6) do
          local v = select(i, ...)
          local t = typeof(v)
          table.insert(parts, (t == "string" or t == "number" or t == "boolean") and tostring(v) or ("<" .. t .. ">"))
        end
        notify("stage", ev.label or r.Name, #parts > 0 and ("`" .. table.concat(parts, ", ") .. "`") or nil, "good", nil, { cooldown = 3 })
      end))
    elseif ev.remote then
      report("Discord.serverEvents:" .. tostring(ev.label), "remote not found")
    end
  end
end)

-- player join
track(Players.PlayerAdded:Connect(function(plr)
  notify("playerJoin", "Pemain masuk", string.format("%s (@%s) · total %d", plr.DisplayName, plr.Name, #Players:GetPlayers()), "info")
end))

-- coins, lag, periodic report
task.spawn(function()
  local lastReport = os.clock()
  local lagStart
  while hubAlive do
    local coinsNow = readNumber(CFG.Coins.get)
    if coinsNow then
      Stats.startCoins = Stats.startCoins or coinsNow
      Stats.lastCoinStep = Stats.lastCoinStep or coinsNow
      local step = CFG.Discord.coinStep
      if step and step > 0 and coinsNow - Stats.lastCoinStep >= step then
        local steps = math.floor((coinsNow - Stats.lastCoinStep) / step)
        Stats.lastCoinStep += steps * step
        notify("coinStep", "Koin bertambah", string.format("Sekarang **%s** koin (+%s sejak hub dibuka)",
          tostring(coinsNow), tostring(coinsNow - Stats.startCoins)), "money")
      end
    end
    local ping = currentPing()
    if ping and ping > CFG.Hop.lagPing then
      lagStart = lagStart or os.clock()
      if os.clock() - lagStart >= CFG.Hop.lagSeconds then
        notify("lag", "Lag terdeteksi", string.format("Ping %.0f ms selama ≥ %d detik%s", ping, CFG.Hop.lagSeconds,
          State.AutoHop and " · auto hop aktif" or ""), "warn", nil, { cooldown = 300 })
      end
    else
      lagStart = nil
    end
    if CFG.Discord.reportMinutes and CFG.Discord.reportMinutes > 0 and os.clock() - lastReport >= CFG.Discord.reportMinutes * 60 then
      lastReport = os.clock()
      sendReport()
    end
    task.wait(5)
  end
end)

local function discordStatus()
  local ready, why = discordReady()
  return string.format("%s · terkirim %d · gagal %d · antre %d%s%s", ready and "siap" or ("tidak siap: " .. why),
    Discord.sent, Discord.failed, #Discord.queue, Discord.avatarBroken and " · avatar ditolak, kirim tanpa avatar" or "",
    Discord.lastError and (" · error: " .. Discord.lastError) or "")
end

---------------------------------------------------------------------------------------------------
-- scheduler
---------------------------------------------------------------------------------------------------
local schedule = {
  { key = "God",      interval = 0.1,                   fn = tickGod },
  { key = "Farm",     interval = CFG.Coin.interval,     fn = tickFarm },
  { key = "Upgrade",  interval = CFG.Upgrade.interval,  fn = tickUpgrade },
  { key = "ESP",      interval = 0.2,                   fn = tickESP },
  { key = "Aura",     interval = CFG.KillAura.interval, fn = tickAura },
  { key = "Gate",     interval = 0.05,                  fn = tickGate },
  { key = "Obstacle", interval = 0.2,                   fn = tickObstacle },
  { key = "Finish",   interval = 1,                     fn = tickFinish },
  { key = "Claim",    interval = 5,                     fn = tickClaim },
  { key = "AutoHop",  interval = 1,                     fn = tickAutoHop },
  { key = "Autopilot", interval = 0.1,                  fn = apPlan },
  { key = "AutoStage", interval = 1,                    fn = tickStage },
}
local nextRun, busy = {}, {}
track(RunService.Heartbeat:Connect(function()
  local now = os.clock()
  for _, job in ipairs(schedule) do
    local on = State[job.key] or (job.key == "Aura" and State.Autopilot and AP.autoKillActive)
    if on and not busy[job.key] and now >= (nextRun[job.key] or 0) then
      nextRun[job.key] = now + job.interval
      busy[job.key] = true
      task.spawn(function()
        local ok, err = pcall(job.fn)
        if not ok then report(job.key, err) end
        busy[job.key] = false
      end)
    end
  end
end))

track(LocalPlayer.CharacterAdded:Connect(function()
  table.clear(shieldOriginal)
  table.clear(noclipOriginal)
  if State.God and CFG.God.touchShield then task.wait(1) applyShield(true) end
end))

---------------------------------------------------------------------------------------------------
-- UI: light neobrutalism, mobile first
-- Wrapped in _mountUI() so the top-level chunk stays well below Luau's 200 local register limit.
---------------------------------------------------------------------------------------------------
local function _mountUI()
local T = {
  bg      = Color3.fromRGB(255, 248, 231),
  card    = Color3.fromRGB(255, 255, 255),
  ink     = Color3.fromRGB(17, 17, 17),
  muted   = Color3.fromRGB(85, 85, 85),
  yellow  = Color3.fromRGB(255, 210, 63),
  pink    = Color3.fromRGB(255, 122, 172),
  cyan    = Color3.fromRGB(92, 225, 230),
  green   = Color3.fromRGB(123, 211, 137),
  red     = Color3.fromRGB(255, 105, 97),
  off     = Color3.fromRGB(226, 222, 210),
  border  = 2,
  shadow  = 4,
}
local FONT_BOLD = Enum.Font.GothamBlack
local FONT = Enum.Font.GothamBold

local function new(class, props, children)
  local o = Instance.new(class)
  for k, v in pairs(props or {}) do o[k] = v end
  for _, c in ipairs(children or {}) do c.Parent = o end
  return o
end
local function stroke(w) return new("UIStroke", { Thickness = w or T.border, Color = T.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r or 6) }) end

-- box with hard offset shadow; returns wrapper (for layout) and body (for content)
local function brutalBox(parent, size, color, shadow, order)
  shadow = shadow or T.shadow
  local wrap = new("Frame", { Size = size, BackgroundTransparency = 1, LayoutOrder = order or 0, Parent = parent })
  new("Frame", {
    Name = "Shadow", Size = UDim2.new(1, -shadow, 1, -shadow), Position = UDim2.fromOffset(shadow, shadow),
    BackgroundColor3 = T.ink, BorderSizePixel = 0, Parent = wrap,
  }, { corner() })
  local body = new("Frame", {
    Name = "Body", Size = UDim2.new(1, -shadow, 1, -shadow), BackgroundColor3 = color or T.card,
    BorderSizePixel = 0, Parent = wrap,
  }, { corner(), stroke() })
  return wrap, body
end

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

local gui = new("ScreenGui", { Name = "LW_Hub", ResetOnSpawn = false, IgnoreGuiInset = true,
  ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
gui.Parent = guiParent()
espFolder.Parent = gui
hubGuiRef = gui

local camera = workspace.CurrentCamera
local function viewport() return camera and camera.ViewportSize or Vector2.new(800, 600) end

-- main window
local win = new("Frame", { Name = "Window", BackgroundTransparency = 1, Parent = gui })
local winShadow = new("Frame", { BackgroundColor3 = T.ink, BorderSizePixel = 0, Parent = win }, { corner(8) })
local body = new("Frame", { BackgroundColor3 = T.bg, BorderSizePixel = 0, ClipsDescendants = true, Parent = win },
  { corner(8), stroke(3) })

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.yellow, BorderSizePixel = 0, Parent = body })
new("Frame", { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = T.ink, BorderSizePixel = 0, Parent = header })
local titleLbl = new("TextLabel", {
  Size = UDim2.new(1, -110, 1, -3), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
  Font = FONT_BOLD, TextSize = 16, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
  Text = "LAST WARZONE", Parent = header,
})

local function headerButton(text, color, xFromRight)
  local wrap, b = brutalBox(header, UDim2.fromOffset(36, 32), color, 3)
  wrap.Position = UDim2.new(1, -xFromRight, 0.5, -17)
  local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_BOLD,
    TextSize = 16, TextColor3 = T.ink, Text = text, Parent = b })
  return btn
end
local minBtn = headerButton("–", T.card, 92)
local closeBtn = headerButton("×", T.red, 50)

-- live squad & DPS telemetry strip (visible across all tabs — Awal & Saat Ini realtime)
local squadBar = new("Frame", {
  Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 44),
  BackgroundColor3 = T.card, BorderSizePixel = 0, Parent = body,
})
new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = T.ink, BorderSizePixel = 0, Parent = squadBar })
local squadLbl = new("TextLabel", {
  Size = UDim2.new(1, -16, 1, -2), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
  Font = FONT_BOLD, TextSize = 11, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
  TextTruncate = Enum.TextTruncate.AtEnd, Text = "Prajurit: 1 (Awal 1) · DPS 10 · Lobby", Parent = squadBar,
})

-- tab bar
local tabBar = new("ScrollingFrame", {
  Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 74), BackgroundTransparency = 1,
  BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
  AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = body,
})
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
  SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar })

local pageHolder = new("Frame", { Size = UDim2.new(1, -16, 1, -150), Position = UDim2.fromOffset(8, 120),
  BackgroundTransparency = 1, Parent = body })

-- toast bar at the bottom
local toastLbl = new("TextLabel", {
  Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 1, -27), BackgroundTransparency = 1,
  Font = FONT, TextSize = 11, TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left,
  TextTruncate = Enum.TextTruncate.AtEnd, Text = "siap", Parent = body,
})
toast = function(msg)
  toastLbl.Text = msg
  toastLbl.TextColor3 = T.ink
  task.delay(3, function() if toastLbl.Parent and toastLbl.Text == msg then toastLbl.TextColor3 = T.muted end end)
end

local pages, tabButtons, activeTab = {}, {}, nil
local function setTab(name)
  activeTab = name
  for n, pg in pairs(pages) do pg.Visible = (n == name) end
  for n, tb in pairs(tabButtons) do
    tb.body.BackgroundColor3 = (n == name) and tb.color or T.card
  end
end

local tabOrder = 0
local function makePage(name, color)
  tabOrder += 1
  local wrap, b = brutalBox(tabBar, UDim2.fromOffset(84, 36), T.card, 3, tabOrder)
  local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_BOLD,
    TextSize = 12, TextColor3 = T.ink, Text = string.upper(name), Parent = b })
  tabButtons[name] = { body = b, color = color, wrap = wrap }
  btn.Activated:Connect(function() setTab(name) end)

  local page = new("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
    ScrollBarImageColor3 = T.ink, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    Visible = false, Parent = pageHolder,
  })
  new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
  new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), Parent = page })
  pages[name] = page
  return page
end

local statusFns = {}
local refreshers = {} -- redraw every control after a profile load
local function refreshAll() for _, f in ipairs(refreshers) do pcall(f) end end
local function refreshStatusNow()
  for _, s in ipairs(statusFns) do
    local sf = s.label and s.label.Parent and s.label:FindFirstAncestorWhichIsA("ScrollingFrame")
    if sf and sf.Visible then
      local ok, text = pcall(s.fn)
      if ok then s.label.Text = text end
    end
  end
end
local function rowOrder(page) page:SetAttribute("n", (page:GetAttribute("n") or 0) + 1) return page:GetAttribute("n") end

local function addToggle(page, key, labelText, statusFn, onChange)
  local wrap, card = brutalBox(page, UDim2.new(1, 0, 0, 64), T.card, T.shadow, rowOrder(page))
  new("TextLabel", {
    Size = UDim2.new(1, -86, 0, 20), Position = UDim2.fromOffset(12, 8), BackgroundTransparency = 1,
    Font = FONT_BOLD, TextSize = 13, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
    Text = labelText, Parent = card,
  })
  local status = new("TextLabel", {
    Size = UDim2.new(1, -86, 0, 28), Position = UDim2.fromOffset(12, 29), BackgroundTransparency = 1,
    Font = FONT, TextSize = 10, TextColor3 = T.muted, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = card,
  })
  -- switch
  local sw = new("TextButton", {
    Size = UDim2.fromOffset(56, 30), Position = UDim2.new(1, -68, 0.5, -15), BackgroundColor3 = T.off,
    AutoButtonColor = false, Text = "", Parent = card,
  }, { corner(15), stroke() })
  local knob = new("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(4, 4),
    BackgroundColor3 = T.card, BorderSizePixel = 0, Parent = sw }, { corner(11), stroke() })
  local function paint()
    local on = State[key]
    sw.BackgroundColor3 = on and T.green or T.off
    knob.Position = on and UDim2.fromOffset(30, 4) or UDim2.fromOffset(4, 4)
  end
  paint()
  sw.Activated:Connect(function()
    State[key] = not State[key]
    paint()
    if onChange then onChange(State[key]) end
    toast(labelText .. (State[key] and " ON" or " OFF"))
  end)
  if statusFn then table.insert(statusFns, { label = status, fn = statusFn }) end
  table.insert(refreshers, paint)
  return paint
end

local function addOption(page, labelText, getter, onTap)
  local wrap, card = brutalBox(page, UDim2.new(1, 0, 0, 44), T.card, 3, rowOrder(page))
  new("TextLabel", { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
    Font = FONT_BOLD, TextSize = 12, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
    Text = labelText, Parent = card })
  local _, chip = brutalBox(card, UDim2.fromOffset(130, 32), T.cyan, 3)
  chip.Parent.Position = UDim2.new(1, -138, 0.5, -17)
  local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_BOLD,
    TextSize = 11, TextColor3 = T.ink, Text = getter(), Parent = chip })
  btn.Activated:Connect(function()
    onTap()
    btn.Text = getter()
    toast(labelText .. ": " .. getter())
  end)
  table.insert(refreshers, function() btn.Text = getter() end)
end

local function addButtons(page, list)
  local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = rowOrder(page), Parent = page })
  new("UIGridLayout", { CellSize = UDim2.new(1 / #list, -6, 0, 40), CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
  for i, def in ipairs(list) do
    local wrap, b = brutalBox(holder, UDim2.fromOffset(10, 40), def.color or T.yellow, 3, i)
    local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_BOLD,
      TextSize = 11, TextWrapped = true, TextColor3 = T.ink, Text = def.text, Parent = b })
    btn.Activated:Connect(function()
      task.spawn(function()
        local ok, msg = pcall(def.fn)
        toast(ok and (msg and tostring(msg) or (def.text .. " ✓")) or ("error: " .. tostring(msg)))
        refreshStatusNow()
      end)
    end)
  end
end

local function addNote(page, text)
  -- no offset shadow here: AutomaticSize and the scale-sized shadow would depend on each other
  local card = new("Frame", { Size = UDim2.new(1, -3, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = T.yellow, BorderSizePixel = 0, LayoutOrder = rowOrder(page), Parent = page }, { corner(), stroke() })
  new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8), Parent = card })
  local lbl = new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, Font = FONT, TextSize = 10, TextWrapped = true, TextColor3 = T.ink,
    TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = card })
  return lbl
end

-- switch bound to any getter/setter (used for settings that are not in State)
local function addSwitch(page, labelText, get, set, statusFn, height)
  height = height or 44
  local _, card = brutalBox(page, UDim2.new(1, 0, 0, height), T.card, 3, rowOrder(page))
  new("TextLabel", {
    Size = UDim2.new(1, -86, 0, statusFn and 18 or height - 4), Position = UDim2.fromOffset(12, statusFn and 6 or 0),
    BackgroundTransparency = 1, Font = FONT_BOLD, TextSize = 12, TextColor3 = T.ink,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = labelText, Parent = card,
  })
  local status
  if statusFn then
    status = new("TextLabel", {
      Size = UDim2.new(1, -86, 0, height - 30), Position = UDim2.fromOffset(12, 25), BackgroundTransparency = 1,
      Font = FONT, TextSize = 10, TextColor3 = T.muted, TextWrapped = true,
      TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = card,
    })
    table.insert(statusFns, { label = status, fn = statusFn })
  end
  local sw = new("TextButton", {
    Size = UDim2.fromOffset(50, 26), Position = UDim2.new(1, -62, 0.5, -15), BackgroundColor3 = T.off,
    AutoButtonColor = false, Text = "", Parent = card,
  }, { corner(13), stroke() })
  local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(4, 4),
    BackgroundColor3 = T.card, BorderSizePixel = 0, Parent = sw }, { corner(9), stroke() })
  local function paint()
    local on = get()
    sw.BackgroundColor3 = on and T.green or T.off
    knob.Position = on and UDim2.fromOffset(28, 4) or UDim2.fromOffset(4, 4)
  end
  paint()
  sw.Activated:Connect(function()
    set(not get())
    paint()
    toast(labelText .. (get() and " ON" or " OFF"))
  end)
  table.insert(refreshers, paint)
end

local function addTextbox(page, labelText, get, set, placeholder)
  local _, card = brutalBox(page, UDim2.new(1, 0, 0, 66), T.card, 3, rowOrder(page))
  new("TextLabel", { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1,
    Font = FONT_BOLD, TextSize = 12, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
    Text = labelText, Parent = card })
  local box = new("TextBox", {
    Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 28), BackgroundColor3 = T.bg,
    Font = Enum.Font.Code, TextSize = 11, TextColor3 = T.ink, PlaceholderText = placeholder or "",
    PlaceholderColor3 = T.muted, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd, Text = get() or "", Parent = card,
  }, { corner(4), stroke(), new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
  box.FocusLost:Connect(function()
    set(box.Text)
    box.Text = get() or ""
    toast(labelText .. " disimpan")
  end)
  table.insert(refreshers, function() box.Text = get() or "" end)
end

local Profile = {} -- methods are filled in after the window exists

-- pages
local pFarm = makePage("Farm", T.yellow)
local pFight = makePage("Tempur", T.pink)
local pUp = makePage("Upgrade", T.green)
local pSrv = makePage("Server", T.cyan)
local pSet = makePage("Settings", T.pink)
local pInfo = makePage("Info", T.off)

addToggle(pFarm, "Autopilot", "Autopilot pintar (Tembak & Hindari)", apStatus, function(on) if not on then AP.target = nil setSteerDir(0) end end)
addOption(pFarm, "Mode tempur", function() return CFG.Autopilot.combatMode == "dodge_only" and "HINDARI SAJA" or "TEMBAK & HINDARI" end,
  function() CFG.Autopilot.combatMode = (CFG.Autopilot.combatMode == "dodge_only") and "shoot_dodge" or "dodge_only" end)
addOption(pFarm, "Mode barrel", function()
  local m = CFG.Autopilot.barrelMode
  return m == "dodge" and "HINDARI BARREL" or (m == "shoot" and "TEMBAK BARREL" or "PINTAR (DPS)")
end, function()
  local m = CFG.Autopilot.barrelMode
  CFG.Autopilot.barrelMode = (m == "smart") and "shoot" or ((m == "shoot") and "dodge" or "smart")
end)
addToggle(pFarm, "AutoStage", "Auto mulai / lanjut / ulang stage", stageStatus)
addOption(pFarm, "Setelah stage", function() return CFG.Stage.mode == "ulang" and "ULANG DULU" or "LANJUT DULU" end,
  function() CFG.Stage.mode = (CFG.Stage.mode == "ulang") and "lanjut" or "ulang" end)
addButtons(pFarm, {
  { text = "REKAM MULAI", color = T.yellow, fn = function() return startRecord("start") end },
  { text = "REKAM LANJUT", color = T.green, fn = function() return startRecord("next") end },
  { text = "REKAM ULANG", color = T.pink, fn = function() return startRecord("retry") end },
})
addButtons(pFarm, {
  { text = "HAPUS REKAMAN", color = T.off, fn = function()
    Stage.recorded = { start = nil, next = nil, retry = nil }
    return "rekaman tombol dihapus, kembali ke pencarian kata"
  end },
})
addToggle(pFarm, "Farm", "Auto farm koin", farmStatus)
addToggle(pFarm, "Gate", "Gerbang terbaik otomatis", gateStatus)
addToggle(pFarm, "Finish", "Auto lompat ke finish", finishStatus)
addButtons(pFarm, { { text = "LOMPAT KE FINISH", color = T.yellow, fn = function() jumpToFinish() return lastFinishInfo end } })

addToggle(pFight, "Aura", "Kill aura", auraStatus)
addOption(pFight, "Fokus rintangan dulu", function() return AuraOpts.focusObstacle and "YA" or "TIDAK" end,
  function() AuraOpts.focusObstacle = not AuraOpts.focusObstacle end)
addToggle(pFight, "ESP", "ESP zombie", espStatus, function(on) if not on then clearAllEsp() end end)
addToggle(pFight, "God", "God mode", godStatus, function(on) if not on and CFG.God.touchShield then applyShield(false) end end)
addToggle(pFight, "Obstacle", "Tembus rintangan", obstacleStatus, function(on)
  if not on then restoreGhost() restoreNoclip() end
end)
addOption(pFight, "Mode tembus", function() return CFG.Obstacle.passMode == "ghost" and "GHOST RINTANGAN" or "NOCLIP KARAKTER" end,
  function()
    restoreGhost() restoreNoclip()
    CFG.Obstacle.passMode = (CFG.Obstacle.passMode == "ghost") and "noclip" or "ghost"
  end)

addToggle(pUp, "Upgrade", "Auto upgrade pintar", upgradeStatus)
addOption(pUp, "Mode upgrade", function() return CFG.Upgrade.mode == "smart" and "PINTAR" or "GILIRAN" end,
  function() CFG.Upgrade.mode = (CFG.Upgrade.mode == "smart") and "rotate" or "smart" end)
addButtons(pUp, {
  { text = "+DMG", color = T.pink, fn = function()
    local ok = buyItem(CFG.Upgrade.items[1])
    return ok and ("DMG Lv" .. tostring(LWServer.damageLevel or "?") .. " · Koin " .. tostring(LWServer.coins or "?")) or lastUpgradeInfo
  end },
  { text = "+RATE", color = T.yellow, fn = function()
    local ok = buyItem(CFG.Upgrade.items[2])
    return ok and ("RATE Lv" .. tostring(LWServer.fireRateLevel or "?") .. " · Koin " .. tostring(LWServer.coins or "?")) or lastUpgradeInfo
  end },
  { text = "+REV", color = T.green, fn = function()
    local ok = buyItem(CFG.Upgrade.items[3])
    return ok and ("REV Lv" .. tostring(LWServer.revenueLevel or "?") .. " · Koin " .. tostring(LWServer.coins or "?")) or lastUpgradeInfo
  end },
  { text = "+PRAJURIT", color = T.cyan, fn = function()
    -- Verified from SimpleSpy: BuyUpgrade:InvokeServer("BonusSoldier", 2) (costs 2 Diamonds/Gems!)
    local ok = buyItem({ label = "Prajurit", remote = buyUpgradeRemote, args = { "BonusSoldier", 2 } })
    return ok and ("Prajurit +" .. tostring(LWServer.bonusSoldiers or "?") .. "/4 · Gem " .. tostring(LWServer.diamonds or "?")) or lastUpgradeInfo
  end },
})
addButtons(pUp, {
  { text = "SYNC KOIN", color = T.yellow, fn = function()
    local ok = syncLWProfile()
    return ok and ("Sinkron OK · Koin " .. tostring(LWServer.coins)) or "Gagal sync GetState"
  end },
  { text = "BUKA CHEST", color = T.green, fn = function()
    -- Verified from SimpleSpy: ClaimLobbyChest:InvokeServer(LWServer.chestReadyAt) -> returns (coinsReward, profileTable, tierMult)
    if type(LWServer.chestReadyAt) ~= "number" then syncLWProfile() end
    local r = claimChestRemote()
    if r and type(LWServer.chestReadyAt) == "number" then
      local rem = LWServer.chestReadyAt - os.time()
      if rem > 0 then return "Chest cooldown: " .. fmtDuration(rem) end
      local ok, rew, prof, mult = pcall(r.InvokeServer, r, LWServer.chestReadyAt)
      if not ok then return "Chest error: " .. tostring(rew) end
      if type(prof) == "table" then
        for k, v in pairs(prof) do LWServer[k] = v end
        if type(LWServer.coins) == "number" then setHudMoney("Coins", LWServer.coins) end
        if type(LWServer.diamonds) == "number" then setHudMoney("Diamonds", LWServer.diamonds) end
      end
      if type(rew) == "number" and rew > 0 then
        return string.format("Chest +%d koin (x%s) · Koin %s", rew, tostring(mult or 1), tostring(LWServer.coins or "?"))
      end
    end
    -- Fallback: lobby ProximityPrompt
    local cw = campaignWorld()
    local tr = cw and cw:FindFirstChild("Track")
    local ls = tr and tr:FindFirstChild("LobbyScenery")
    local fc = ls and ls:FindFirstChild("FreeChest")
    local pr = fc and fc:FindFirstChildWhichIsA("ProximityPrompt", true)
    if pr and cap.fireprompt then
      pcall(fireproximityprompt, pr)
      task.wait(0.4)
      syncLWProfile()
      return "Prompt Peti Gratis dipicu · Koin " .. tostring(LWServer.coins or "?")
    end
    return "Chest belum siap"
  end },
  { text = "3 GEM LOBBY", color = T.cyan, fn = function()
    local cw = campaignWorld()
    local tr = cw and cw:FindFirstChild("Track")
    local ls = tr and tr:FindFirstChild("LobbyScenery")
    local pg = ls and ls:FindFirstChild("PinkGemPile")
    local pr = pg and pg:FindFirstChildWhichIsA("ProximityPrompt", true)
    if pr and cap.fireprompt then
      pcall(fireproximityprompt, pr)
      task.wait(0.4)
      syncLWProfile()
      return "Prompt 3 Permata dipicu · Gem " .. tostring(LWServer.diamonds or readHudMoney("Diamonds") or "?")
    end
    return "Prompt PinkGemPile tidak tersedia"
  end },
  { text = "GEM GRUP", color = T.pink, fn = function()
    local r = claimGroupRemote()
    if not r then return "ClaimGroupGems tidak ketemu" end
    local ok, st, prof = pcall(r.InvokeServer, r)
    if not ok then return "GroupGems error: " .. tostring(st) end
    if type(prof) == "table" then for k, v in pairs(prof) do LWServer[k] = v end end
    return "GroupGems: " .. tostring(st)
  end },
})
do
  local _, liveCard = brutalBox(pUp, UDim2.new(1, 0, 0, 68), T.card, 3, rowOrder(pUp))
  local liveLbl = new("TextLabel", {
    Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1,
    Font = FONT, TextSize = 11, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
    Text = "Menyinkronkan stat server...", Parent = liveCard,
  })
  table.insert(statusFns, { label = liveLbl, fn = function()
    local hudKoin = readHudMoney("Coins")
    local hudGem = readHudMoney("Diamonds")
    local koinShow = LWServer.coins and (tostring(LWServer.coins) .. (hudKoin and (" (HUD " .. hudKoin .. ")") or "")) or (hudKoin or "?")
    local gemShow = hudGem or tostring(LWServer.diamonds or 0)
    local rank = LocalPlayer and LocalPlayer:GetAttribute("CampaignRank")
    if LWServer.coins == nil then
      return string.format("Koin %s · Gem %s · Rank %s\nTap SYNC KOIN atau +DMG/+RATE/+REV untuk baca harga upgrade.", koinShow, gemShow, tostring(rank or "?"))
    end
    local chestTxt = "—"
    if type(LWServer.chestReadyAt) == "number" and LWServer.chestReadyAt > 0 then
      local rem = LWServer.chestReadyAt - os.time()
      chestTxt = rem <= 0 and "SIAP KLAIM!" or fmtDuration(rem)
    end
    return string.format("Koin %s · Gem %s · %s (DPS %.1f · +%s/kill)\nLv %s/%s (Best %s · Rank #%s) · Prajurit+%s · Chest: %s\nCost: DMG %s | RATE %s | REV %s",
      koinShow, gemShow, tostring(LWServer.weaponName or "?"),
      tonumber(LWServer.soldierDps) or 0, tostring(LWServer.coinsPerKill or "?"),
      tostring(LWServer.level or "?"), tostring(LWServer.maxLevel or "?"), tostring(LWServer.personalBest or "?"), tostring(rank or "?"),
      tostring(LWServer.bonusSoldiers or 0), chestTxt,
      tostring(LWServer.damageCost or "?"), tostring(LWServer.fireRateCost or "?"), tostring(LWServer.revenueCost or "?"))
  end })
end
addToggle(pUp, "Claim", "Auto klaim hadiah", claimStatus)
addButtons(pUp, { { text = "REDEEM KODE", color = T.green, fn = redeemCodes } })

addToggle(pSrv, "AutoHop", "Auto hop saat lag", hopStatus)
addOption(pSrv, "Tujuan hop", function()
  return ({ sepi = "SERVER SEPI", ping = "PING RENDAH", acak = "ACAK" })[CFG.Hop.mode] or CFG.Hop.mode
end, function()
  CFG.Hop.mode = ({ sepi = "ping", ping = "acak", acak = "sepi" })[CFG.Hop.mode] or "sepi"
end)
addButtons(pSrv, {
  { text = "HOP SEKARANG", color = T.cyan, fn = function() serverHop(nil, "manual") return lastHopInfo end },
  { text = "REJOIN", color = T.yellow, fn = function() rejoin() return "rejoin…" end },
})
addToggle(pSrv, "AntiAFK", "Anti-AFK berlapis", afkStatus)
addSwitch(pSrv, "Rejoin kalau tetap ter-kick", function() return CFG.AntiAFK.rejoinOnKick end,
  function(v) CFG.AntiAFK.rejoinOnKick = v end)
addButtons(pSrv, {
  { text = "TES DORONGAN AFK", color = T.yellow, fn = function() afkNudge("tes manual") return AFK.lastWhat end },
  { text = "FPS BOOST", color = T.green, fn = function()
    local cw = campaignWorld()
    local tr = cw and cw:FindFirstChild("Track")
    local off = 0
    if tr then
      for _, d in ipairs(tr:GetDescendants()) do
        if d:IsA("ParticleEmitter") then d.Enabled = false off += 1 end
        if d.Name == "RoadMist" and d:IsA("BasePart") then d.Transparency = 1 off += 1 end
      end
    end
    return "FPS Boost aktif (" .. off .. " efek salju/kabut dimatikan)"
  end },
})

-- Settings: profil config (semua default OFF)
addNote(pSet, "PROFIL CONFIG: simpan/muat saklar fitur, mode, angka setelan, Discord, rekaman tombol stage, dan posisi panel ke file di workspace Delta (LastWarzone/profiles). Fungsi/path yang ditulis di kode CFG tidak ikut, tetap dari kode.")
addTextbox(pSet, "Nama profil", function() return Profile.name end, function(v)
  local n = Logic.safeProfileName(v)
  if n then Profile.name = n end
end, "huruf/angka/_/-, maks 32")
addOption(pSet, "Pilih profil tersimpan", function() return string.upper(Profile.name or "default") end, function()
  local list = Profile.list and Profile.list() or {}
  if #list == 0 then return end
  local idx = 0
  for i, n in ipairs(list) do if n == Profile.name then idx = i end end
  Profile.name = list[idx % #list + 1]
end)
addSwitch(pSet, "Simpan otomatis (tiap 30 dtk kalau berubah)", function() return Profile.meta and Profile.meta.autosave end,
  function(v) Profile.meta.autosave = v Profile.writeMeta() end)
addSwitch(pSet, "Muat otomatis saat hub dibuka", function() return Profile.meta and Profile.meta.autoload end,
  function(v) Profile.meta.autoload = v Profile.meta.profile = Profile.name Profile.writeMeta() end, function()
    return Profile.status and Profile.status() or ""
  end, 64)
addButtons(pSet, {
  { text = "SIMPAN", color = T.green, fn = function() return Profile.save() end },
  { text = "MUAT", color = T.cyan, fn = function() return Profile.load() end },
  { text = "HAPUS", color = T.red, fn = function() return Profile.delete() end },
})
addButtons(pSet, { { text = "EKSPOR KE CLIPBOARD", color = T.yellow, fn = function() return Profile.export() end } })
addTextbox(pSet, "Impor: tempel JSON profil lalu tap di luar kotak", function() return "" end, function(v)
  if v ~= "" and Profile.import then toast(Profile.import(v)) end
end, "{\"schema\":1, ...}")

-- Settings: Discord
addSwitch(pSet, "Notifikasi Discord", function() return CFG.Discord.enabled end,
  function(v) CFG.Discord.enabled = v end, discordStatus, 64)
addTextbox(pSet, "Webhook URL", function() return CFG.Discord.webhook end, function(v)
  v = string.gsub(v, "^%s+", "")
  v = string.gsub(v, "%s+$", "")
  CFG.Discord.webhook = v
end, "https://discord.com/api/webhooks/…")
addTextbox(pSet, "Nama bot", function() return CFG.Discord.username end, function(v)
  if v ~= "" then CFG.Discord.username = string.sub(v, 1, 80) end
end, "LastWar Notifier")
addTextbox(pSet, "Avatar bot (URL gambar PNG/JPG)", function() return CFG.Discord.avatar end, function(v)
  CFG.Discord.avatar = v
  Discord.avatarBroken = false
end, "kosongkan = avatar default Discord")
addTextbox(pSet, "Mention untuk event penting", function() return CFG.Discord.mention end, function(v)
  CFG.Discord.mention = v
end, "<@id_discord_kamu> atau kosong")
addOption(pSet, "Laporan berkala", function()
  local m = CFG.Discord.reportMinutes
  return (m and m > 0) and ("TIAP " .. m .. " MENIT") or "MATI"
end, function()
  local cycle = { [5] = 15, [15] = 30, [30] = 60, [60] = 0, [0] = 5 }
  CFG.Discord.reportMinutes = cycle[CFG.Discord.reportMinutes or 0] or 15
end)
addOption(pSet, "Kelipatan koin", function()
  local st = CFG.Discord.coinStep
  return (st and st > 0) and ("TIAP " .. st) or "MATI"
end, function()
  local cycle = { [1000] = 10000, [10000] = 100000, [100000] = 1000000, [1000000] = 0, [0] = 1000 }
  CFG.Discord.coinStep = cycle[CFG.Discord.coinStep or 0] or 10000
end)
addButtons(pSet, {
  { text = "TES KIRIM", color = T.pink, fn = function()
    local ok = notify("start", "Tes notifikasi", "Webhook " .. CFG.Discord.username .. " tersambung ✅", "good", nil, { force = true, now = true })
    if ok then return "tes terkirim" end
    local ready, why = discordReady()
    return ready and ("gagal: " .. tostring(Discord.lastError)) or ("tidak siap: " .. why)
  end },
  { text = "KIRIM LAPORAN", color = T.cyan, fn = function()
    local ok = sendReport("Laporan manual", { force = true, now = true })
    return ok and "laporan terkirim" or ("gagal: " .. tostring(Discord.lastError))
  end },
})
local EVENT_LABELS = {
  { "start", "Hub dibuka" }, { "unload", "Hub ditutup" }, { "report", "Laporan berkala" },
  { "coinStep", "Kelipatan koin" }, { "upgrade", "Tiap upgrade dibeli" }, { "death", "Karakter mati" },
  { "finish", "Lompat ke finish" }, { "stage", "Event stage dari server" }, { "claim", "Hadiah diklaim" },
  { "codes", "Kode promo dikirim" }, { "hop", "Server hop" }, { "lag", "Lag terdeteksi" },
  { "disconnect", "Terputus / kick" }, { "stuck", "Karakter berhenti lari" }, { "error", "Error fitur" },
  { "playerJoin", "Pemain masuk server" }, { "autoStage", "Auto stage menekan tombol" },
  { "afk", "Anti-AFK: kick & rejoin" }, { "profile", "Profil disimpan/dimuat" },
}
for _, e in ipairs(EVENT_LABELS) do
  local key = e[1]
  addSwitch(pSet, e[2], function() return CFG.Discord.events[key] end, function(v) CFG.Discord.events[key] = v end)
end

local capText = {}
for k, v in pairs(cap) do table.insert(capText, (v and "✓ " or "✗ ") .. k) end
table.sort(capText)
addNote(pInfo, string.format("PlaceId %d · GameId %d · PlaceVersion %d%s", game.PlaceId, game.GameId, game.PlaceVersion,
  game.PlaceId ~= 93424865142343 and "\n⚠ Ini bukan place Last Warzone (93424865142343)." or ""))
addNote(pInfo, "Executor: " .. table.concat(capText, "  "))
addNote(pInfo, "Semua nama remote/folder/harga di CFG belum diverifikasi di game ini. Fitur bertanda LOCKED butuh data dari LW_Dump dan LW_RemoteSpy. Pola nama bertanda HEURISTIC hanya tebakan umum.")
local unloadFn
addButtons(pInfo, { { text = "UNLOAD HUB", color = T.red, fn = function() unloadFn() end } })

setTab("Farm")

-- minimized bubble
local bubbleWrap, bubbleBody = brutalBox(gui, UDim2.fromOffset(58, 58), T.yellow, 4)
bubbleWrap.Visible = false
local bubbleBtn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_BOLD,
  TextSize = 16, TextColor3 = T.ink, Text = "LW", Parent = bubbleBody })

-- layout
local layoutClass = "phone"
local winSize = Vector2.new(360, 460)
local function clampToScreen(frame, size)
  local vp = viewport()
  local p = frame.Position
  frame.Position = UDim2.fromOffset(
    Logic.clamp(p.X.Offset, 4, vp.X - size.X - 4),
    Logic.clamp(p.Y.Offset, 4, vp.Y - size.Y - 4))
end

local function applyLayout(first)
  local vp = viewport()
  local cls, w, h = Logic.layoutFor(vp.X, vp.Y)
  layoutClass = cls
  winSize = Vector2.new(w, h)
  win.Size = UDim2.fromOffset(w + 5, h + 5)
  winShadow.Size = UDim2.fromOffset(w, h)
  winShadow.Position = UDim2.fromOffset(5, 5)
  body.Size = UDim2.fromOffset(w, h)
  for _, tb in pairs(tabButtons) do
    tb.wrap.Size = UDim2.fromOffset(cls == "phone" and 78 or 86, 36)
  end
  titleLbl.TextSize = cls == "phone" and 15 or 17
  if first then
    if cls == "phone" then
      win.Position = UDim2.fromOffset(math.floor((vp.X - w) / 2), math.floor(vp.Y - h - 20))
    else
      win.Position = UDim2.fromOffset(math.floor(vp.X - w - 30), math.floor((vp.Y - h) / 2))
    end
    bubbleWrap.Position = UDim2.fromOffset(12, math.floor(vp.Y * 0.35))
  end
  clampToScreen(win, Vector2.new(w + 5, h + 5))
  clampToScreen(bubbleWrap, Vector2.new(58, 58))
end
applyLayout(true)
if camera then track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function() applyLayout(false) end)) end

-- drag (mouse + touch); onTap fires when the press moved less than 8 px
local function makeDraggable(handle, target, sizeFn, onTap)
  local dragging, startInput, startPos, moved, activeInput = false, nil, nil, false, nil
  handle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging, startInput, startPos, moved, activeInput = true, input.Position, target.Position, false, input
    end
  end)
  track(UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == activeInput) then
      local d = input.Position - startInput
      if d.Magnitude > 8 then moved = true end
      if moved then
        local vp, s = viewport(), sizeFn()
        target.Position = UDim2.fromOffset(
          Logic.clamp(startPos.X.Offset + d.X, 4, vp.X - s.X - 4),
          Logic.clamp(startPos.Y.Offset + d.Y, 4, vp.Y - s.Y - 4))
      end
    end
  end))
  track(UserInputService.InputEnded:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input == activeInput) then
      dragging = false
      if not moved and onTap then onTap() end
    end
  end))
end
makeDraggable(header, win, function() return Vector2.new(winSize.X + 5, winSize.Y + 5) end)
makeDraggable(bubbleBtn, bubbleWrap, function() return Vector2.new(58, 58) end, function()
  bubbleWrap.Visible = false
  win.Visible = true
end)

minBtn.Activated:Connect(function()
  win.Visible = false
  bubbleWrap.Visible = true
end)

-- desktop shortcut: RightControl toggles the window
track(UserInputService.InputBegan:Connect(function(input, gp)
  if gp then return end
  if input.KeyCode == Enum.KeyCode.RightControl then
    if win.Visible then win.Visible = false bubbleWrap.Visible = true
    else win.Visible = true bubbleWrap.Visible = false end
  end
end))

---------------------------------------------------------------------------------------------------
-- Profil config (default OFF): LastWarzone/profiles/<nama>.json + LastWarzone/lw_meta.json
---------------------------------------------------------------------------------------------------
local PROFILE_DIR, META_FILE = "LastWarzone/profiles", "LastWarzone/lw_meta.json"
local PROFILE_SCHEMA = {
  { "Coin.radius", "number" }, { "Coin.perTick", "number" }, { "Coin.allowTeleport", "boolean" },
  { "Zombie.espRange", "number" }, { "Gate.aheadMax", "number" }, { "Gate.groupDepth", "number" },
  { "Gate.approach", "number" }, { "Troops.assumed", "number" },
  { "KillAura.mode", "string?" }, { "KillAura.range", "number" }, { "KillAura.interval", "number" },
  { "KillAura.perTick", "number" }, { "God.healLoop", "boolean" }, { "God.touchShield", "boolean" },
  { "Upgrade.mode", "string" }, { "Upgrade.interval", "number" },
  { "Obstacle.passMode", "string" }, { "Obstacle.range", "number" },
  { "Finish.autoInterval", "number" }, { "Finish.useTouch", "boolean" },
  { "Claim.interval", "number" }, { "Claim.codes", "strings" },
  { "Hop.mode", "string" }, { "Hop.lagPing", "number" }, { "Hop.lagSeconds", "number" }, { "Hop.reexecUrl", "string?" },
  { "Autopilot.method", "string" }, { "Autopilot.autoKill", "boolean" }, { "Autopilot.maxSpeed", "number" },
  { "Autopilot.lookahead", "number" }, { "Autopilot.dodgeMargin", "number" }, { "Autopilot.stuckSeconds", "number" },
  { "Stage.mode", "string" }, { "Stage.idleBeforeStart", "number" }, { "Stage.homeAfter", "number" },
  { "Stage.clickCooldown", "number" },
  { "AntiAFK.interval", "number" }, { "AntiAFK.rejoinOnKick", "boolean" },
  { "Discord.enabled", "boolean" }, { "Discord.webhook", "string" }, { "Discord.username", "string" },
  { "Discord.avatar", "string" }, { "Discord.mention", "string" }, { "Discord.reportMinutes", "number" },
  { "Discord.coinStep", "number" }, { "Discord.events", "boolmap" },
}
local ALLOWED_STRINGS = {
  ["KillAura.mode"] = { remote = true, void = true }, ["Upgrade.mode"] = { smart = true, rotate = true },
  ["Obstacle.passMode"] = { ghost = true, noclip = true }, ["Hop.mode"] = { sepi = true, ping = true, acak = true },
  ["Autopilot.method"] = { cframe = true, move = true }, ["Stage.mode"] = { lanjut = true, ulang = true },
}

local canFiles = typeof(writefile) == "function" and typeof(readfile) == "function"
local function fileExists(path)
  if typeof(isfile) == "function" then
    local ok, r = pcall(isfile, path)
    return ok and r == true
  end
  local ok = pcall(readfile, path)
  return ok
end
local function ensureDirs()
  if typeof(makefolder) ~= "function" then return end
  for _, d in ipairs({ "LastWarzone", PROFILE_DIR }) do
    local exists = typeof(isfolder) == "function" and select(2, pcall(isfolder, d)) == true
    if not exists then pcall(makefolder, d) end
  end
end

Profile.name = "default"
Profile.meta = { autosave = false, autoload = false, profile = "default" }
Profile.lastInfo = "belum dipakai"
Profile.lastSaved = nil

local function setCreate(t, path, value)
  local keys = {}
  for k in string.gmatch(path, "[^%.]+") do table.insert(keys, k) end
  local cur = t
  for i = 1, #keys - 1 do
    cur[keys[i]] = cur[keys[i]] or {}
    cur = cur[keys[i]]
  end
  cur[keys[#keys]] = value
end

local function snapshot()
  local data = { schema = 1, placeId = game.PlaceId, placeVersion = game.PlaceVersion,
    state = {}, cfg = {}, extra = {}, ui = {}, stage = {} }
  for k, v in pairs(State) do data.state[k] = v end
  for _, e in ipairs(PROFILE_SCHEMA) do
    local v = Logic.getPath(CFG, e[1])
    if v ~= nil then setCreate(data.cfg, e[1], v) end
  end
  data.extra.focusObstacle = AuraOpts.focusObstacle
  data.ui.win = { win.Position.X.Offset, win.Position.Y.Offset }
  data.ui.bubble = { bubbleWrap.Position.X.Offset, bubbleWrap.Position.Y.Offset }
  data.ui.minimized = not win.Visible
  data.ui.tab = activeTab
  data.stage.recorded = Stage.recorded
  return data
end

local function validPath(t)
  if type(t) ~= "table" or #t == 0 or #t > 40 then return false end
  for k, v in pairs(t) do
    if type(k) ~= "number" or type(v) ~= "string" or #v > 100 then return false end
  end
  return true
end

local function applySnapshot(data)
  if type(data) ~= "table" or data.schema ~= 1 then return "format profil tidak dikenali" end
  -- strings that drive behaviour must be one of the known values
  for path, allowed in pairs(ALLOWED_STRINGS) do
    local v = Logic.getPath(data.cfg or {}, path)
    if v ~= nil and not allowed[v] then setCreate(data.cfg, path, nil) end
  end
  local applied, rejected = Logic.applyProfile(CFG, data.cfg or {}, PROFILE_SCHEMA)
  local wasObstacle, wasESP, wasGod = State.Obstacle, State.ESP, State.God
  if type(data.state) == "table" then
    for k in pairs(State) do
      if type(data.state[k]) == "boolean" then State[k] = data.state[k] end
    end
  end
  if wasObstacle and not State.Obstacle then restoreGhost() restoreNoclip() end
  if wasESP and not State.ESP then clearAllEsp() end
  if wasGod and not State.God and CFG.God.touchShield then applyShield(false) end
  if not State.Autopilot then AP.target = nil end
  if type(data.extra) == "table" and type(data.extra.focusObstacle) == "boolean" then AuraOpts.focusObstacle = data.extra.focusObstacle end
  if type(data.stage) == "table" and type(data.stage.recorded) == "table" then
    for _, k in ipairs({ "start", "next", "retry" }) do
      local r = data.stage.recorded[k]
      Stage.recorded[k] = validPath(r) and r or nil
    end
  end
  if type(data.ui) == "table" then
    local vp = viewport()
    if type(data.ui.win) == "table" and type(data.ui.win[1]) == "number" and type(data.ui.win[2]) == "number" then
      win.Position = UDim2.fromOffset(Logic.clamp(data.ui.win[1], 4, vp.X - winSize.X - 9), Logic.clamp(data.ui.win[2], 4, vp.Y - winSize.Y - 9))
    end
    if type(data.ui.bubble) == "table" and type(data.ui.bubble[1]) == "number" and type(data.ui.bubble[2]) == "number" then
      bubbleWrap.Position = UDim2.fromOffset(Logic.clamp(data.ui.bubble[1], 4, vp.X - 62), Logic.clamp(data.ui.bubble[2], 4, vp.Y - 62))
    end
    if type(data.ui.minimized) == "boolean" then
      win.Visible = not data.ui.minimized
      bubbleWrap.Visible = data.ui.minimized
    end
    if type(data.ui.tab) == "string" and pages[data.ui.tab] then setTab(data.ui.tab) end
  end
  refreshAll()
  local warnVer = (type(data.placeVersion) == "number" and data.placeVersion ~= game.PlaceVersion)
    and string.format(" · disimpan di versi place %d, sekarang %d", data.placeVersion, game.PlaceVersion) or ""
  return string.format("dimuat: %d setelan%s%s", applied, rejected > 0 and (", " .. rejected .. " ditolak") or "", warnVer)
end

local function encode(data)
  local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
  return ok and json or nil
end

function Profile.writeMeta()
  if not canFiles then return end
  ensureDirs()
  local json = encode(Profile.meta)
  if json then pcall(writefile, META_FILE, json) end
end

function Profile.save()
  if not canFiles then return "executor tidak punya writefile/readfile" end
  ensureDirs()
  local data = snapshot()
  data.savedAt = os.time()
  local json = encode(data)
  if not json then return "gagal encode profil" end
  local path = PROFILE_DIR .. "/" .. Profile.name .. ".json"
  local ok, err = pcall(writefile, path, json)
  if not ok then return "gagal tulis: " .. tostring(err) end
  data.savedAt = nil
  Profile.lastSaved = encode(data)
  Profile.lastInfo = "disimpan " .. os.date("%H:%M:%S")
  if Profile.meta.autoload then Profile.meta.profile = Profile.name Profile.writeMeta() end
  notify("profile", "Profil disimpan", "`" .. Profile.name .. "`", "info", nil, { cooldown = 60 })
  return "profil '" .. Profile.name .. "' disimpan"
end

function Profile.load(name)
  name = name or Profile.name
  if not canFiles then return "executor tidak punya writefile/readfile" end
  local path = PROFILE_DIR .. "/" .. name .. ".json"
  if not fileExists(path) then return "profil '" .. name .. "' belum ada" end
  local okR, text = pcall(readfile, path)
  if not okR then return "gagal baca: " .. tostring(text) end
  local okJ, data = pcall(HttpService.JSONDecode, HttpService, text)
  if not okJ then return "file profil rusak (bukan JSON)" end
  Profile.name = name
  local msg = applySnapshot(data)
  local snap = snapshot()
  Profile.lastSaved = encode(snap)
  Profile.lastInfo = msg
  notify("profile", "Profil dimuat", "`" .. name .. "` · " .. msg, "info", nil, { cooldown = 30 })
  return msg
end

function Profile.delete()
  local path = PROFILE_DIR .. "/" .. Profile.name .. ".json"
  if not fileExists(path) then return "profil '" .. Profile.name .. "' tidak ada" end
  if typeof(delfile) ~= "function" then return "executor tidak punya delfile" end
  local ok = pcall(delfile, path)
  return ok and ("profil '" .. Profile.name .. "' dihapus") or "gagal hapus"
end

function Profile.list()
  local out = {}
  if typeof(listfiles) == "function" then
    local ok, files = pcall(listfiles, PROFILE_DIR)
    if ok and type(files) == "table" then
      for _, f in ipairs(files) do
        local n = string.match(f, "([^/\\]+)%.json$")
        if n and Logic.safeProfileName(n) then table.insert(out, n) end
      end
    end
  end
  table.sort(out)
  return out
end

function Profile.export()
  local json = encode(snapshot())
  if not json then return "gagal encode" end
  if typeof(setclipboard) == "function" and pcall(setclipboard, json) then return "profil disalin ke clipboard" end
  print(json)
  return "setclipboard tidak ada, JSON dicetak ke console"
end

function Profile.import(text)
  local okJ, data = pcall(HttpService.JSONDecode, HttpService, text)
  if not okJ then return "teks bukan JSON profil" end
  local msg = applySnapshot(data)
  Profile.lastInfo = "impor: " .. msg
  return msg .. " (tekan SIMPAN untuk menyimpan)"
end

function Profile.status()
  local exists = canFiles and fileExists(PROFILE_DIR .. "/" .. Profile.name .. ".json")
  return string.format("profil %s · file %s · simpan otomatis %s · muat otomatis %s · %s",
    Profile.name, exists and "ada" or "belum ada", Profile.meta.autosave and "ON" or "OFF",
    Profile.meta.autoload and ("ON (" .. tostring(Profile.meta.profile) .. ")") or "OFF", Profile.lastInfo)
end

-- read meta (defaults stay OFF when the file is missing or broken)
if canFiles and fileExists(META_FILE) then
  local okR, text = pcall(readfile, META_FILE)
  local okJ, m = false, nil
  if okR then okJ, m = pcall(HttpService.JSONDecode, HttpService, text) end
  if okJ and type(m) == "table" then
    if type(m.autosave) == "boolean" then Profile.meta.autosave = m.autosave end
    if type(m.autoload) == "boolean" then Profile.meta.autoload = m.autoload end
    local n = Logic.safeProfileName(m.profile)
    if n then Profile.meta.profile = n Profile.name = n end
  end
end
refreshAll()

task.spawn(function()
  if Profile.meta.autoload then
    task.wait(1)
    toast("muat profil " .. Profile.name .. ": " .. Profile.load(Profile.name))
  end
  while hubAlive do
    task.wait(30)
    if hubAlive and Profile.meta.autosave and canFiles then
      local current = encode(snapshot())
      if current and current ~= Profile.lastSaved then Profile.save() end
    end
  end
end)

task.spawn(function()
  while hubAlive do
    if win.Visible then
      pcall(function()
        local dps, liveSq, _, startSq = Squad.getDPS()
        local _, _, sqRoot = getSquadRoot()
        local phase = (sqRoot and sane(sqRoot.Position) and sqRoot.Position.Z > 0.5)
          and ("Lari Z" .. tostring(math.floor(sqRoot.Position.Z + 0.5))) or "Lobby"
        local lv = LWServer.level or LocalPlayer:GetAttribute("CampaignLevel") or "?"
        squadLbl.Text = string.format("Prajurit: %d (Awal %d) · DPS %s · ±%.1f · Lv %s · %s",
          liveSq, startSq, Squad.fmtCompact(dps), AP.halfWidth, tostring(lv), phase)
      end)
      for _, s in ipairs(statusFns) do
        local sf = s.label and s.label.Parent and s.label:FindFirstAncestorWhichIsA("ScrollingFrame")
        if (not sf) or sf.Visible then
          local ok, text = pcall(s.fn)
          s.label.Text = ok and text or ("status error: " .. tostring(text))
        end
      end
    end
    task.wait(0.5)
  end
end)

local function destroy()
  if hubAlive and Profile.meta.autosave and canFiles then pcall(Profile.save) end
  if hubAlive then
    pcall(function()
      local t, fields = buildReport("Hub ditutup")
      notify("unload", t, "Sesi selesai.", "info", fields, { now = true })
    end)
  end
  hubAlive = false
  setSteerDir(0)
  for k in pairs(State) do State[k] = false end
  applyShield(false)
  restoreGhost()
  restoreNoclip()
  clearAllEsp()
  for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
  table.clear(conns)
  gui:Destroy()
  getgenv().__LW_HUB = nil
end
unloadFn = destroy
closeBtn.Activated:Connect(destroy)
getgenv().__LW_HUB = { destroy = destroy, CFG = CFG, State = State, Logic = Logic }

task.spawn(syncLWProfile)
task.spawn(function()
  toast("scan map…")
  buildRegistries()
  toast(string.format("siap · %d zombie · %d koin · %d gerbang · %d rintangan",
    count(zombies), count(coins), count(gateLabels), count(obstacles)))
  local capOn = {}
  for k, v in pairs(cap) do if v then table.insert(capOn, k) end end
  table.sort(capOn)
  notify("start", "Hub dibuka", string.format("**%s** masuk Last Warzone.", playerTag()), "good", {
    { name = "Server", value = string.format("`%s` · %d pemain", string.sub(game.JobId, 1, 8), #Players:GetPlayers()), inline = true },
    { name = "Versi place", value = tostring(game.PlaceVersion), inline = true },
    { name = "Terdeteksi", value = string.format("%d zombie · %d koin · %d gerbang · %d rintangan",
      count(zombies), count(coins), count(gateLabels), count(obstacles)), inline = false },
    { name = "Executor", value = table.concat(capOn, ", "), inline = false },
  })
end)
end

_mountUI()
