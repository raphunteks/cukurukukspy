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

local CFG = {
  Zombie = {
    container = nil,            -- function → folder holding zombies. nil = whole Workspace
    namePatterns = {},          -- lowercase substrings a zombie model name must contain, e.g. {"zombie"}
    excludePatterns = {},       -- lowercase substrings to skip (own troops), e.g. {"soldier","troop"}
    -- HEURISTIC when container and namePatterns are empty: every non-player humanoid model is a zombie
    espRange = 350,
  },
  Coin = {
    container = nil,
    namePatterns = { "coin" },  -- HEURISTIC
    radius = 500, perTick = 8, interval = 0.1,
    allowTeleport = false,
  },
  Coins = {
    get = nil,                  -- function → number: current coin balance (leaderstats value or GUI text)
  },
  Gate = {
    container = nil, aheadMax = 140, groupDepth = 10, approach = 45,
    forward = nil,              -- Vector3 of the track direction; nil = derive from movement/look
  },
  Troops = {
    get = nil,                  -- function → number: current army size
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
      -- remote (+ args) OR button. cost: function → number, or costLabel: function → TextLabel/TextButton
      -- whose text holds the price ("1.5K", "$250", "10.000"). weight = stat gain per level relative to
      -- the others (1 = default). maxLevel/level optional: function → number.
      { label = "Damage",     remote = nil, args = nil, button = nil, cost = nil, costLabel = nil, weight = 1 },
      { label = "Laju/Speed", remote = nil, args = nil, button = nil, cost = nil, costLabel = nil, weight = 1 },
      { label = "Fire rate",  remote = nil, args = nil, button = nil, cost = nil, costLabel = nil, weight = 1 },
    },
  },
  Obstacle = {
    container = nil,            -- function → folder with obstacles
    namePatterns = { "obstacle", "barrier", "barricade", "wall", "rock", "crate" }, -- HEURISTIC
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
      { label = "Hadiah harian", remote = nil, args = nil },
      { label = "Playtime",      remote = nil, args = nil },
    },
    codes = {},                 -- promo codes to try, e.g. {"RELEASE"} (from the game page / Discord)
    codeRemote = nil,           -- function → the redeem remote (from spy log while typing a code)
    codeArgs = nil,             -- function(code) → {args...}; nil = { code }
  },
  Hop = {
    mode = "sepi",              -- "sepi" (fewest players), "ping" (lowest listed ping), "acak" (random non-full)
    lagPing = 350,              -- ms: above this counts as lag
    lagSeconds = 10,            -- lag must last this long before auto hop
    reexecUrl = nil,            -- raw URL of this script: re-runs it after the hop via queue_on_teleport
  },
  Autopilot = {
    method = "cframe",          -- "cframe" = smooth sideways slide, "move" = Humanoid:Move sideways input
    lookahead = 80,             -- studs scanned ahead for obstacles and coins
    dodgeMargin = 2.5,          -- extra clearance beside an obstacle
    laneStep = 2,               -- sideways sampling resolution (studs)
    halfWidth = nil,            -- track half width; nil = learned from gate rows (starts at 12)
    maxSpeed = 30,              -- sideways studs per second
    coinAhead = 50,
    autoKill = true,            -- run kill aura automatically while targets are in range
    stuckSeconds = 20,          -- no forward progress this long → toast + Discord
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
      disconnect = true, stuck = true, error = false, playerJoin = false,
    },
    serverEvents = {
      -- server→client remotes worth a message, from the spy log (S→C entries), e.g.
      -- { remote = function() return game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("StageCleared") end, label = "Stage selesai" },
    },
  },
}

---------------------------------------------------------------------------------------------------
--@@LOGIC_BEGIN  (pure functions, no Roblox API — tested standalone)
local Logic = {}

function Logic.parseGate(text)
  if type(text) ~= "string" then return nil end
  local s = string.gsub(text, "%s+", "")
  s = string.gsub(s, "×", "x")
  s = string.gsub(s, "÷", "/")
  local sign, digits = string.match(s, "^([%+%-xX%*/])(%d+)$")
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
  elseif op == "mul" then return count * n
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
  local bestCoin
  for _, c in ipairs(o.coins) do
    local x = Logic.clamp(c.x, lo, hi)
    if not blocked(x) and (not bestCoin or c.forward < bestCoin.forward) then bestCoin = { x = x, forward = c.forward } end
  end
  if bestCoin then return bestCoin.x, "coin" end
  return cur, "hold"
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
  God = false, Farm = false, Upgrade = false, ESP = false, Aura = false, Gate = false, AntiAFK = true,
  Obstacle = false, Finish = false, Claim = false, AutoHop = false,
  Autopilot = true,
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
  deaths = 0, startCoins = nil, lastCoinStep = nil }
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
  if obstacleRoot then
    if inst.Parent ~= obstacleRoot then return end -- direct children of the configured folder
  else
    if not Logic.matchesAny(string.lower(inst.Name), CFG.Obstacle.namePatterns) then return end
    local parentModel = inst.Parent and inst.Parent:IsA("Model") and inst.Parent
    if parentModel and obstacles[parentModel] then return end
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
    if not r then report("Upgrade:" .. item.label, "remote not found") return false end
    fireRemote(r, item.args)
    return true
  elseif item.button then
    local b = resolve(item.button)
    return b and fireButton(b) or false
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
        notify("upgrade", "Upgrade dibeli", string.format("**%s** · harga %s · skor %.4f", best.label, tostring(best.cost), score), "good")
      end
      lastUpgradeInfo = string.format("beli %s (harga %s, skor %.4f)", best.label, tostring(best.cost), score)
      return
    end
    local anyCost = false
    for _, v in ipairs(view) do if v.cost then anyCost = true end end
    if anyCost then
      lastUpgradeInfo = "nunggu koin cukup" .. (balance and (" (saldo " .. balance .. ")") or "")
      return
    end
    lastUpgradeInfo = "harga tidak terbaca → giliran"
  end
  rotateIndex = rotateIndex % #view + 1
  if buyItem(view[rotateIndex].src) then
    Stats.upgrades += 1
    notify("upgrade", "Upgrade dibeli", "**" .. view[rotateIndex].label .. "** (mode giliran)", "good")
  end
  if CFG.Upgrade.mode ~= "smart" then lastUpgradeInfo = "giliran: " .. view[rotateIndex].label end
end

local function upgradeStatus()
  local ok, missing = {}, {}
  for _, item in ipairs(CFG.Upgrade.items) do table.insert(itemReady(item) and ok or missing, item.label) end
  if #ok == 0 then return "LOCKED: isi remote+args atau button per item dari spy" end
  local bal = readNumber(CFG.Coins.get)
  return string.format("mode %s · %s · saldo %s%s", CFG.Upgrade.mode, lastUpgradeInfo,
    bal and tostring(bal) or "? (Coins.get kosong)", #missing > 0 and (" · belum: " .. table.concat(missing, ",")) or "")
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

local function tickESP()
  local _, _, root = character()
  local origin = root and root.Position or workspace.CurrentCamera.CFrame.Position
  local list = {}
  for model, hum in pairs(zombies) do
    if model.Parent and hum.Parent and hum.Health > 0 then
      local part = rootOf(model)
      if part and sane(part.Position) then
        local d = (part.Position - origin).Magnitude
        if d <= CFG.Zombie.espRange then table.insert(list, { model = model, hum = hum, part = part, d = d })
        else clearEsp(model) end
      end
    else
      clearEsp(model)
      if not model.Parent then zombies[model] = nil end
    end
  end
  table.sort(list, function(a, b) return a.d < b.d end)
  for i, z in ipairs(list) do
    local e = espItems[z.model]
    if not e then
      e = {}
      local bb = Instance.new("BillboardGui")
      bb.Size = UDim2.new(0, 140, 0, 34)
      bb.StudsOffset = Vector3.new(0, 3.5, 0)
      bb.AlwaysOnTop = true
      bb.LightInfluence = 0
      local label = Instance.new("TextLabel")
      label.Size = UDim2.new(1, 0, 1, 0)
      label.BackgroundTransparency = 1
      label.Font = Enum.Font.GothamBold
      label.TextSize = 12
      label.TextColor3 = Color3.fromRGB(255, 80, 80)
      label.TextStrokeTransparency = 0.3
      label.Parent = bb
      bb.Parent = espFolder
      e.bb, e.label = bb, label
      espItems[z.model] = e
    end
    e.bb.Adornee = z.part
    e.label.Text = string.format("%s\n%.0f HP | %.0fm", z.model.Name, z.hum.Health, z.d)
    if i <= MAX_HIGHLIGHTS then
      if not e.hl then
        local hl = Instance.new("Highlight")
        hl.FillColor = Color3.fromRGB(255, 40, 40)
        hl.FillTransparency = 0.6
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = z.model
        hl.Parent = espFolder
        e.hl = hl
      end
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
  local md = hum.MoveDirection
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
      if part and sane(part.Position) then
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
  center = nil, halfWidth = CFG.Autopilot.halfWidth or 12, target = nil, reason = "belum jalan",
  fwd = nil, right = nil, threats = 0, autoKillActive = false, obsCount = 0, coinCount = 0, gateText = nil,
  everMoved = false, lastMovingAt = os.clock(), stopNotified = false,
}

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
  local _, hum, root = character()
  if not root then AP.target, AP.reason = nil, "karakter belum siap" return end
  local fwd = runDirection(root, hum)
  if not fwd then return end
  local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
  local moving = root.AssemblyLinearVelocity:Dot(fwd) > 3 or hum.MoveDirection.Magnitude > 0.1

  -- auto kill detection runs even while standing (zombies can come to you)
  local threats = 0
  for model, h in pairs(zombies) do
    if model.Parent and h.Parent and h.Health > 0 then
      local rp = rootOf(model)
      if rp and sane(rp.Position) and (rp.Position - root.Position).Magnitude <= CFG.KillAura.range then threats += 1 end
    end
  end

  -- stop detection: was running, now not running for stuckSeconds
  if moving then
    AP.everMoved, AP.lastMovingAt, AP.stopNotified = true, os.clock(), false
  elseif AP.everMoved and not AP.stopNotified and os.clock() - AP.lastMovingAt > CFG.Autopilot.stuckSeconds then
    AP.stopNotified = true
    toast("Autopilot: karakter berhenti " .. CFG.Autopilot.stuckSeconds .. " dtk")
    notify("stuck", "Karakter berhenti lari", string.format(
      "Tidak bergerak maju selama %d detik (stage selesai, layar hasil, atau macet). Keputusan terakhir: %s.",
      CFG.Autopilot.stuckSeconds, AP.reason), "warn", nil, { important = true, cooldown = 120 })
  end

  if not moving then
    AP.target, AP.reason = nil, "diam, menunggu karakter lari"
    AP.threats, AP.autoKillActive = threats, CFG.Autopilot.autoKill and threats > 0
    return
  end
  AP.fwd, AP.right = fwd, right
  local myX = root.Position:Dot(right)
  AP.center = AP.center or myX

  local best, value, _, _, row = bestGateAhead(root, fwd, right)
  local gateTarget
  if best then
    local sum, minX, maxX = 0, math.huge, -math.huge
    for _, g in ipairs(row) do
      sum += g.x
      minX = math.min(minX, g.x)
      maxX = math.max(maxX, g.x)
    end
    AP.center = sum / #row
    if not CFG.Autopilot.halfWidth then
      local need = math.max(maxX - AP.center, AP.center - minX) + 3
      if need > AP.halfWidth then AP.halfWidth = need end
    end
    AP.gateText = string.format("%s → %d", best.text, value)
    -- commit to the gate only when it is close; before that, coins and dodging decide
    if best.forward <= CFG.Gate.approach * 1.5 then gateTarget = best.x end
  else
    AP.gateText = nil
  end

  local obs = {}
  if not State.Obstacle then -- when passing through obstacles there is nothing to dodge
    for obj in pairs(obstacles) do
      if obj.Parent then
        local rp = rootOf(obj)
        if rp and sane(rp.Position) then
          local rel = rp.Position - root.Position
          local f = rel:Dot(fwd)
          if f > 0 and f <= CFG.Autopilot.lookahead and math.abs(rel.Y) < 25 then
            table.insert(obs, { x = rp.Position:Dot(right), half = projectedHalf(obj, right) })
          end
        end
      end
    end
  end
  local cs = {}
  for obj in pairs(coins) do
    if obj.Parent then
      local rp = rootOf(obj)
      if rp and sane(rp.Position) then
        local rel = rp.Position - root.Position
        local f = rel:Dot(fwd)
        if f > 0 and f <= CFG.Autopilot.coinAhead and math.abs(rel.Y) < 25 then
          table.insert(cs, { x = rp.Position:Dot(right), forward = f })
        end
      end
    end
  end

  local target, reason = Logic.chooseLane({
    center = AP.center, halfWidth = AP.halfWidth, step = CFG.Autopilot.laneStep, margin = CFG.Autopilot.dodgeMargin,
    current = myX, gateTarget = gateTarget, obstacles = obs, coins = cs,
  })
  AP.target, AP.reason = target, reason
  AP.obsCount, AP.coinCount = #obs, #cs
  if AuraOpts.focusObstacle then threats += #obs end
  AP.threats = threats
  AP.autoKillActive = CFG.Autopilot.autoKill and threats > 0
end

-- movement is applied every frame for a smooth slide; planning runs at 10 Hz in the scheduler
track(RunService.Heartbeat:Connect(function(dt)
  if not (State.Autopilot and AP.target and AP.right) then return end
  local _, hum, root = character()
  if not root then return end
  local myX = root.Position:Dot(AP.right)
  local nx = Logic.stepToward(myX, AP.target, CFG.Autopilot.maxSpeed * dt)
  local dx = nx - myX
  if math.abs(dx) < 0.05 then return end
  if CFG.Autopilot.method == "move" then
    hum:Move((AP.right * (dx > 0 and 1 or -1) + AP.fwd).Unit, false)
  else
    root.CFrame = root.CFrame + AP.right * dx
  end
end))

local REASONS = { gate = "ke gerbang terbaik", ["gate+dodge"] = "ke gerbang, menghindar dulu", dodge = "menghindari rintangan",
  coin = "ambil koin", hold = "tetap di jalur", blocked = "semua jalur terhalang" }
local function apStatus()
  local parts = { REASONS[AP.reason] or AP.reason }
  if AP.gateText then table.insert(parts, "gerbang " .. AP.gateText) end
  table.insert(parts, string.format("rintangan %d · koin %d · lebar ±%.0f", AP.obsCount, AP.coinCount, AP.halfWidth))
  if CFG.Autopilot.autoKill then
    local ready = auraReady()
    table.insert(parts, AP.autoKillActive and (ready and ("AUTO KILL " .. AP.threats .. " target") or "ada target, kill aura LOCKED")
      or "auto kill siaga")
  end
  if State.Obstacle then table.insert(parts, "tembus rintangan aktif") end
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
        fireRemote(r, item.args)
        claimLast[item] = now
        Stats.claims += 1
        lastClaimInfo = "klaim " .. item.label .. " " .. os.date("%H:%M:%S")
        notify("claim", "Hadiah diklaim", "**" .. item.label .. "**", "money")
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
-- Anti-AFK
---------------------------------------------------------------------------------------------------
track(LocalPlayer.Idled:Connect(function()
  if not State.AntiAFK then return end
  local ok, vu = pcall(function() return game:GetService("VirtualUser") end)
  if ok and vu then
    pcall(function()
      vu:CaptureController()
      vu:ClickButton2(Vector2.new())
    end)
  end
end))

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
---------------------------------------------------------------------------------------------------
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

-- tab bar
local tabBar = new("ScrollingFrame", {
  Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 52), BackgroundTransparency = 1,
  BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
  AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = body,
})
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
  SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar })

local pageHolder = new("Frame", { Size = UDim2.new(1, -16, 1, -128), Position = UDim2.fromOffset(8, 98),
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
end

-- pages
local pFarm = makePage("Farm", T.yellow)
local pFight = makePage("Tempur", T.pink)
local pUp = makePage("Upgrade", T.green)
local pSrv = makePage("Server", T.cyan)
local pSet = makePage("Settings", T.pink)
local pInfo = makePage("Info", T.off)

addToggle(pFarm, "Autopilot", "Autopilot pintar", apStatus, function(on) if not on then AP.target = nil end end)
addOption(pFarm, "Metode setir", function() return CFG.Autopilot.method == "cframe" and "GESER HALUS" or "INPUT GERAK" end,
  function() CFG.Autopilot.method = (CFG.Autopilot.method == "cframe") and "move" or "cframe" end)
addOption(pFarm, "Auto kill otomatis", function() return CFG.Autopilot.autoKill and "YA" or "TIDAK" end,
  function() CFG.Autopilot.autoKill = not CFG.Autopilot.autoKill end)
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
addToggle(pSrv, "AntiAFK", "Anti-AFK", function() return "klik virtual saat Roblox deteksi idle" end)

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
  { "playerJoin", "Pemain masuk server" },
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

task.spawn(function()
  while hubAlive do
    if win.Visible then
      for _, s in ipairs(statusFns) do
        if s.label:FindFirstAncestorWhichIsA("ScrollingFrame").Visible then
          local ok, text = pcall(s.fn)
          s.label.Text = ok and text or ("status error: " .. tostring(text))
        end
      end
    end
    task.wait(0.5)
  end
end)

local function destroy()
  if hubAlive then
    pcall(function()
      local t, fields = buildReport("Hub ditutup")
      notify("unload", t, "Sesi selesai.", "info", fields, { now = true })
    end)
  end
  hubAlive = false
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
