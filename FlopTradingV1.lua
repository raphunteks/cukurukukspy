--==========================================================
--  FlopTradingAI_Standalone.lua (FIXED v2)
--  Standalone Glassmorphism FLOP Trading Terminal
--  + Quant OU/SGD Online Learning + 9Router AI (3-Combo Fallback)
--  + Discord Webhook Reporter ("Trading Notifier")
--
--  CATATAN KEAMANAN: Jangan upload file berisi Webhook URL / API Key
--  aktif ke repository GitHub publik.
--==========================================================

local S = {
	Players           = game:GetService("Players"),
	RunService        = game:GetService("RunService"),
	TweenService      = game:GetService("TweenService"),
	HttpService       = game:GetService("HttpService"),
	UserInputService  = game:GetService("UserInputService"),
	StarterGui        = game:GetService("StarterGui"),
	Lighting          = game:GetService("Lighting"),
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	CoreGui           = game:GetService("CoreGui"),
}
S.LocalPlayer = S.Players.LocalPlayer or S.Players.PlayerAdded:Wait()

local STORAGE_FOLDER = "AxaHub"
local CONFIG_FILE    = STORAGE_FOLDER .. "/FlopAI_Config.json"
local MEMORY_FILE    = STORAGE_FOLDER .. "/FlopAI_Memory.json"

local C = {
	baseUrl        = "https://9router.dentsweb.my.id/v1",
	apiKey         = "",
	models         = { "axyz-combos", "hermes-combos", "bemfkgumi-combos" },
	webhookUrl     = "https://discord.com/api/webhooks/1456139721053966370/Z1Zhp9hh2fDGUB5DRAkb02LkO93-LZp5kjA3Dc_CZdlP6SKm0vvfFrO1VEMLXM7TaR7G",
	webhookName    = "Trading Notifier",
	webhookEnabled = true,
	webhookOnTrade = true,
	webhookOnAi    = true,
	webhookOnNews  = true,
	autoAiOnTick   = false,
	autoTrade      = false,
	trailingTp     = true,
	skipValas      = true,
	orderRp        = 5000,
	minConfidence  = 72,
	takeProfitPct  = 6,
	stopLossPct    = 4,
	maxPositions   = 3,
	glassBlur      = 8,
	glassAlpha     = 0.14,
}

local FALLBACK_ASET = {
	{ id = "GRNG", nama = "Gorengan Coin",      jenis = "Kripto", dasar = 1500,  vol = 0.045,  tarik = 0.01,  sifat = "liar" },
	{ id = "KRDS", nama = "Kardus Token",       jenis = "Kripto", dasar = 820,   vol = 0.025,  tarik = 0.015, sifat = "sedang" },
	{ id = "RCH",  nama = "Receh",              jenis = "Kripto", dasar = 12,    vol = 0.012,  tarik = 0.03,  sifat = "stabil" },
	{ id = "SNDL", nama = "Sandal Swap",        jenis = "Kripto", dasar = 340,   vol = 0.05,   tarik = 0.01,  sifat = "liar" },
	{ id = "ANGK", nama = "AngkotCoin",         jenis = "Kripto", dasar = 4200,  vol = 0.03,   tarik = 0.015, sifat = "sedang" },
	{ id = "IJAH", nama = "Warung Bu Ijah",     jenis = "Saham",  dasar = 2500,  vol = 0.01,   tarik = 0.02,  sifat = "stabil" },
	{ id = "JALI", nama = "Bengkel Bang Jali",  jenis = "Saham",  dasar = 1800,  vol = 0.015,  tarik = 0.02,  sifat = "sedang" },
	{ id = "LELE", nama = "Ternak Lele Sultan", jenis = "Saham",  dasar = 900,   vol = 0.02,   tarik = 0.02,  sifat = "sedang" },
	{ id = "MCKU", nama = "MCK Umum Tbk",       jenis = "Saham",  dasar = 650,   vol = 0.008,  tarik = 0.03,  sifat = "stabil" },
	{ id = "TRMN", nama = "Terminal Jaya",      jenis = "Saham",  dasar = 3100,  vol = 0.035,  tarik = 0.012, sifat = "liar" },
	{ id = "HTDG", nama = "Liberty Hotdog Inc.",jenis = "Global", dasar = 4200,  vol = 0.018,  tarik = 0.02,  sifat = "sedang" },
	{ id = "YCHT", nama = "Bay Yacht Club",     jenis = "Global", dasar = 12500, vol = 0.032,  tarik = 0.012, sifat = "liar" },
	{ id = "RAMN", nama = "Sakura Ramen Co.",   jenis = "Global", dasar = 2800,  vol = 0.009,  tarik = 0.025, sifat = "stabil" },
	{ id = "NEKO", nama = "Neko Robotics",      jenis = "Global", dasar = 7600,  vol = 0.04,   tarik = 0.01,  sifat = "liar" },
	{ id = "CRVN", nama = "Desert Caravan Co.", jenis = "Global", dasar = 3300,  vol = 0.01,   tarik = 0.025, sifat = "stabil" },
	{ id = "DUNE", nama = "Golden Dune Towers", jenis = "Global", dasar = 9800,  vol = 0.02,   tarik = 0.018, sifat = "sedang" },
	{ id = "EAGL", nama = "Eagle Coin",         jenis = "Global", dasar = 640,   vol = 0.05,   tarik = 0.01,  sifat = "liar" },
	{ id = "PENY", nama = "Penny Coin",         jenis = "Global", dasar = 45,    vol = 0.012,  tarik = 0.03,  sifat = "stabil" },
	{ id = "USD",  nama = "US Dollar",          jenis = "Valas",  dasar = 16000, vol = 0.0035, tarik = 0.02,  sifat = "stabil", spread = 0.025 },
}

local ASSET_COLORS = {
	GRNG = Color3.fromRGB(236, 168, 72),  KRDS = Color3.fromRGB(196, 150, 96),
	RCH  = Color3.fromRGB(250, 210, 80),  SNDL = Color3.fromRGB(80, 150, 240),
	ANGK = Color3.fromRGB(60, 200, 120),  IJAH = Color3.fromRGB(230, 70, 60),
	JALI = Color3.fromRGB(170, 185, 205), LELE = Color3.fromRGB(90, 170, 180),
	MCKU = Color3.fromRGB(120, 190, 255), TRMN = Color3.fromRGB(250, 200, 60),
	HTDG = Color3.fromRGB(220, 90, 70),   YCHT = Color3.fromRGB(90, 160, 250),
	RAMN = Color3.fromRGB(255, 150, 120), NEKO = Color3.fromRGB(170, 150, 255),
	CRVN = Color3.fromRGB(215, 170, 110), DUNE = Color3.fromRGB(255, 225, 150),
	EAGL = Color3.fromRGB(240, 180, 40),  PENY = Color3.fromRGB(200, 120, 80),
	USD  = Color3.fromRGB(120, 210, 140),
}

local T = {
	BgDeep   = Color3.fromRGB(11, 14, 24),
	Glass    = Color3.fromRGB(20, 25, 42),
	Card     = Color3.fromRGB(28, 35, 58),
	CardSoft = Color3.fromRGB(36, 44, 72),
	Stroke   = Color3.fromRGB(150, 175, 255),
	Text     = Color3.fromRGB(242, 246, 255),
	Muted    = Color3.fromRGB(154, 166, 200),
	Lime     = Color3.fromRGB(186, 248, 86),
	Cyan     = Color3.fromRGB(72, 212, 255),
	Green    = Color3.fromRGB(46, 218, 128),
	Red      = Color3.fromRGB(246, 84, 96),
	Amber    = Color3.fromRGB(252, 194, 68),
	Ink      = Color3.fromRGB(14, 18, 30),
}

local ST = {
	alive          = true,
	conns          = {},
	PasarData      = nil,
	BeritaData     = nil,
	FlopRemote     = nil,
	PeringkatTrader = nil,
	ASET_LIST      = FALLBACK_ASET,
	ASET_BY_ID     = {},
	rawHargaCache  = nil,
	hargaMap       = {},
	currentJam     = 0,
	lastProcessedJam = -1,
	beritaList     = {},
	lastNewsSig    = "",
	akunData       = nil,
	remoteBusy     = false,
	aiBusy         = false,
	hideBalance    = false,
	panelVisible   = true,
	activeModelStr = "Local Quant",
	selectedAsset  = "GRNG",
	activeFilter   = "All",
	activeSort     = "AI",
	activePage     = "market",
	orderMode      = "beli",
	orderNominalRp = 1000,
	sellAllFlag    = false,
	lastTradeTick  = {},
	peakPnlById    = {},
	activityLogs   = {},
	analysisById   = {},
	aiVerdictById  = {},
	memory         = { version = 1, assets = {} },
}

for _, a in ipairs(ST.ASET_LIST) do
	ST.ASET_BY_ID[a.id] = a
end

local UI = {
	navBtns    = {},
	pages      = {},
	filterBtns = {},
	sortBtns   = {},
}

local F = {}

------------------- CLEANUP INSTANCE LAMA -------------------
pcall(function()
	if _G.__FlopAIStandaloneCleanup then
		pcall(_G.__FlopAIStandaloneCleanup)
	end
	local pg = S.LocalPlayer:FindFirstChild("PlayerGui")
	for _, parent in ipairs({ pg, S.CoreGui }) do
		if parent then
			local old = parent:FindFirstChild("FlopAI_GlassTerminal")
			if old then old:Destroy() end
		end
	end
	if gethui then
		local okH, h = pcall(gethui)
		if okH and typeof(h) == "Instance" then
			local old = h:FindFirstChild("FlopAI_GlassTerminal")
			if old then old:Destroy() end
		end
	end
	local oldBlur = S.Lighting:FindFirstChild("FlopAI_GlassBlur")
	if oldBlur then oldBlur:Destroy() end
end)

------------------- BASIC UTILITIES -------------------
function F.notify(title, text, dur)
	pcall(function()
		S.StarterGui:SetCore("SendNotification", {
			Title = title, Text = tostring(text), Duration = dur or 4,
		})
	end)
end

function F.trim(s)
	if type(s) ~= "string" then return "" end
	return (s:match("^%s*(.-)%s*$") or "")
end

function F.pushLog(msg)
	local stamp = os.date("%H:%M:%S")
	table.insert(ST.activityLogs, 1, ("[%s] %s"):format(stamp, tostring(msg)))
	while #ST.activityLogs > 80 do table.remove(ST.activityLogs) end
end

function F.getHttpRequest()
	if syn and syn.request then return syn.request end
	if http and http.request then return http.request end
	if fluxus and fluxus.request then return fluxus.request end
	if request then return request end
	if http_request then return http_request end
	return nil
end

function F.getGuiParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then return h end
	end
	local okC = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = S.CoreGui
		probe:Destroy()
	end)
	if okC then return S.CoreGui end
	return S.LocalPlayer:WaitForChild("PlayerGui")
end

function F.ensureFolder()
	if isfolder and makefolder then
		pcall(function()
			if not isfolder(STORAGE_FOLDER) then makefolder(STORAGE_FOLDER) end
		end)
	end
end

function F.saveJson(path, tbl)
	if not writefile then return false end
	F.ensureFolder()
	local ok, enc = pcall(function() return S.HttpService:JSONEncode(tbl) end)
	if not ok then return false end
	return pcall(writefile, path, enc)
end

function F.loadJson(path)
	if not (isfile and readfile) then return nil end
	local okE, ex = pcall(isfile, path)
	if not (okE and ex) then return nil end
	local okR, raw = pcall(readfile, path)
	if not (okR and type(raw) == "string" and raw ~= "") then return nil end
	local okD, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
	if okD and type(dec) == "table" then return dec end
	return nil
end

function F.loadConfig()
	local sv = F.loadJson(CONFIG_FILE)
	if type(sv) ~= "table" then return end
	if type(sv.baseUrl) == "string" and sv.baseUrl ~= "" then C.baseUrl = sv.baseUrl end
	if type(sv.apiKey) == "string" then C.apiKey = sv.apiKey end
	if type(sv.models) == "table" and #sv.models > 0 then C.models = sv.models end
	if type(sv.webhookUrl) == "string" and sv.webhookUrl ~= "" then C.webhookUrl = sv.webhookUrl end
	if type(sv.webhookName) == "string" and sv.webhookName ~= "" then C.webhookName = sv.webhookName end
	for _, k in ipairs({ "webhookEnabled", "webhookOnTrade", "webhookOnAi", "webhookOnNews", "autoAiOnTick", "autoTrade", "trailingTp", "skipValas" }) do
		if type(sv[k]) == "boolean" then C[k] = sv[k] end
	end
	if type(sv.orderRp) == "number" then C.orderRp = math.max(1000, math.floor(sv.orderRp)) end
	if type(sv.minConfidence) == "number" then C.minConfidence = math.clamp(math.floor(sv.minConfidence), 50, 95) end
	if type(sv.takeProfitPct) == "number" then C.takeProfitPct = math.clamp(sv.takeProfitPct, 1, 100) end
	if type(sv.stopLossPct) == "number" then C.stopLossPct = math.clamp(sv.stopLossPct, 1, 90) end
	if type(sv.maxPositions) == "number" then C.maxPositions = math.clamp(math.floor(sv.maxPositions), 1, 10) end
	if type(sv.glassBlur) == "number" then C.glassBlur = math.clamp(math.floor(sv.glassBlur), 0, 20) end
end

function F.saveConfig() return F.saveJson(CONFIG_FILE, C) end
function F.saveMemory() return F.saveJson(MEMORY_FILE, ST.memory) end

function F.loadMemory()
	local sv = F.loadJson(MEMORY_FILE)
	if type(sv) == "table" and type(sv.assets) == "table" then ST.memory = sv end
end

function F.formatRp(n)
	n = tonumber(n) or 0
	local sign = n < 0 and "-" or ""
	local absN = math.abs(n)
	if absN < 100 and absN ~= math.floor(absN) then
		return sign .. ("Rp%.2f"):format(absN)
	end
	local s = tostring(math.floor(absN + 0.5))
	local rev = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return sign .. "Rp" .. rev
end

function F.formatQty(q)
	q = tonumber(q) or 0
	local fmt = q >= 1000 and "%.2f" or (q >= 1 and "%.4f" or "%.6f")
	return fmt:format(q):gsub("0+$", ""):gsub("%.$", "")
end

function F.formatRelTime(ts)
	local d = math.max(0, os.time() - (tonumber(ts) or 0))
	if d < 60 then return "baru aja"
	elseif d < 3600 then return ("%d mnt lalu"):format(d // 60)
	elseif d < 86400 then return ("%d jam lalu"):format(d // 3600)
	else return ("%d hari lalu"):format(d // 86400) end
end

function F.maskOr(txt)
	return ST.hideBalance and "Rp ••••••" or txt
end

function F.getWalletUang()
	local ls = S.LocalPlayer:FindFirstChild("leaderstats")
	local u = ls and ls:FindFirstChild("Uang")
	return (u and tonumber(u.Value)) or 0
end

function F.getFeeRate()
	if ST.PasarData and type(ST.PasarData.BIAYA) == "number" then return ST.PasarData.BIAYA end
	return 0.003
end

------------------- DISCORD WEBHOOK REPORTER -------------------
function F.sendDiscord(title, description, colorDec, fields)
	if not C.webhookEnabled then return false, "Webhook OFF" end
	local url = F.trim(C.webhookUrl)
	if url == "" then return false, "Webhook URL kosong" end
	local req = F.getHttpRequest()
	if not req then return false, "Executor tidak support request()" end

	local embed = {
		title = tostring(title),
		description = tostring(description),
		color = colorDec or 5763719,
		fields = fields,
		footer = { text = ("FLOP AI Terminal • Tick #%d • %s"):format(ST.currentJam, S.LocalPlayer.Name) },
		timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	}

	local payload = S.HttpService:JSONEncode({
		username = F.trim(C.webhookName) ~= "" and F.trim(C.webhookName) or "Trading Notifier",
		embeds = { embed },
	})

	local ok, res = pcall(req, {
		Url = url,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = payload,
	})
	if ok and type(res) == "table" then
		local code = tonumber(res.StatusCode or res.status_code) or 0
		if code >= 200 and code < 300 then return true, "OK" end
		return false, "HTTP " .. tostring(code)
	end
	return false, tostring(res)
end

------------------- MARKET READER & KPI -------------------
function F.initGameRefs()
	pcall(function()
		local m = S.ReplicatedStorage:FindFirstChild("PasarData")
		if m then
			local ok, mod = pcall(require, m)
			if ok and type(mod) == "table" then
				ST.PasarData = mod
				if type(mod.ASET) == "table" and #mod.ASET > 0 then
					ST.ASET_LIST = mod.ASET
					ST.ASET_BY_ID = {}
					for _, a in ipairs(ST.ASET_LIST) do ST.ASET_BY_ID[a.id] = a end
				end
			end
		end
	end)
	pcall(function()
		local m = S.ReplicatedStorage:FindFirstChild("BeritaData")
		if m then
			local ok, mod = pcall(require, m)
			if ok and type(mod) == "table" then ST.BeritaData = mod end
		end
	end)
	pcall(function()
		local rem = S.ReplicatedStorage:FindFirstChild("Remotes")
		if rem then ST.FlopRemote = rem:FindFirstChild("Flop") end
	end)
	pcall(function()
		local pr = S.ReplicatedStorage:FindFirstChild("Peringkat")
		if pr then ST.PeringkatTrader = pr:FindFirstChild("Trader") end
	end)
end

function F.readMarketSnapshot()
	local raw = S.ReplicatedStorage:GetAttribute("FlopHarga")
	local jam = S.ReplicatedStorage:GetAttribute("FlopJam")
	if type(raw) == "string" and raw ~= ST.rawHargaCache then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
		if ok and type(dec) == "table" then
			ST.hargaMap = dec
			ST.rawHargaCache = raw
		end
	end
	if type(jam) == "number" then
		ST.currentJam = jam
	elseif ST.PasarData and type(ST.PasarData.jamKini) == "function" then
		local okJ, j = pcall(ST.PasarData.jamKini)
		if okJ and type(j) == "number" then ST.currentJam = j end
	end
	if next(ST.hargaMap) == nil and ST.PasarData and type(ST.PasarData.riwayat) == "function" then
		for _, a in ipairs(ST.ASET_LIST) do
			local okR, hist = pcall(ST.PasarData.riwayat, a.id, 49, ST.currentJam)
			if okR and type(hist) == "table" and #hist > 0 then ST.hargaMap[a.id] = hist end
		end
	end
	local rawB = S.ReplicatedStorage:GetAttribute("FlopBerita")
	if type(rawB) == "string" then
		local okB, decB = pcall(function() return S.HttpService:JSONDecode(rawB) end)
		if okB and type(decB) == "table" then ST.beritaList = decB end
	end
	return ST.currentJam
end

function F.getSisaDetik()
	if ST.PasarData and type(ST.PasarData.sisaDetik) == "function" then
		local ok, s = pcall(ST.PasarData.sisaDetik)
		if ok and type(s) == "number" then return math.max(0, math.floor(s)) end
	end
	local epoch = (ST.PasarData and ST.PasarData.EPOCH) or 1790812800
	local periode = (ST.PasarData and ST.PasarData.PERIODE) or 60
	return math.max(0, math.floor(periode - ((workspace:GetServerTimeNow() - epoch) % periode)))
end

function F.getAssetPrice(id)
	local h = ST.hargaMap[id]
	if type(h) == "table" and #h > 0 then return h[#h] end
	if ST.PasarData and type(ST.PasarData.harga) == "function" then
		local ok, p = pcall(ST.PasarData.harga, id)
		if ok and type(p) == "number" then return p end
	end
	return nil
end

function F.getPrice12hAgo(id)
	local h = ST.hargaMap[id]
	if type(h) == "table" and #h > 0 then return h[1] end
	return F.getAssetPrice(id)
end

function F.applySpread(id, p)
	if not p then return nil, nil end
	local meta = ST.ASET_BY_ID[id]
	if meta and meta.spread then
		return p * (1 + meta.spread / 2), p * (1 - meta.spread / 2)
	end
	return p, p
end

function F.getBuySellPrice(id)
	return F.applySpread(id, F.getAssetPrice(id))
end

function F.getActiveAssets()
	local out = {}
	for _, a in ipairs(ST.ASET_LIST) do
		local h = ST.hargaMap[a.id]
		if type(h) == "table" and #h >= 2 then table.insert(out, a) end
	end
	return out
end

function F.computeKPIs()
	local saldo = (ST.akunData and tonumber(ST.akunData.saldo)) or 0
	local masuk = (ST.akunData and tonumber(ST.akunData.masuk)) or 0
	local curV, prevV, pos = 0, 0, 0
	if ST.akunData and type(ST.akunData.aset) == "table" then
		for id, qty in pairs(ST.akunData.aset) do
			if type(qty) == "number" and qty > 0 then
				pos += 1
				local _, curSell  = F.getBuySellPrice(id)
				local _, prevSell = F.applySpread(id, F.getPrice12hAgo(id))
				curV  += qty * (curSell or 0)
				prevV += qty * (prevSell or curSell or 0)
			end
		end
	end
	local totalV = saldo + curV
	local pnl12  = curV - prevV
	local netP   = totalV - masuk
	return {
		totalVal  = totalV,
		saldo     = saldo,
		assetVal  = curV,
		pnl12h    = pnl12,
		pnl12hPct = prevV > 0 and (pnl12 / prevV * 100) or 0,
		netProfit = netP,
		netPct    = masuk > 0 and (netP / masuk * 100) or 0,
		posCount  = pos,
		masuk     = masuk,
	}
end

function F.readSultanBoard()
	local list, myRank = {}, nil
	if ST.PeringkatTrader and type(ST.PeringkatTrader.Value) == "string" then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(ST.PeringkatTrader.Value) end)
		if ok and type(dec) == "table" then
			list = dec
			for i, r in ipairs(list) do
				if r.id == S.LocalPlayer.UserId then myRank = i; break end
			end
		end
	end
	return list, myRank
end

------------------- QUANT + ONLINE LEARNING ENGINE -------------------
function F.getAssetMem(id)
	if not ST.memory.assets[id] then
		ST.memory.assets[id] = {
			w = { 1.15, 0.35, 0.45, 0.55, 0.25, 0.0 },
			patterns = {},
			stats = { total = 0, correct = 0, streak = 0, bestStreak = 0 },
			aiStats = { total = 0, correct = 0 },
			last = nil, lastAi = nil,
		}
	end
	return ST.memory.assets[id]
end

local function sigmoid(x)
	if x > 20 then return 1 elseif x < -20 then return 0 end
	return 1 / (1 + math.exp(-x))
end

local function calcEMA(arr, period, endIdx)
	local sIdx = math.max(1, endIdx - period * 3)
	local k = 2 / (period + 1)
	local ema = arr[sIdx]
	for i = sIdx + 1, endIdx do ema = arr[i] * k + ema * (1 - k) end
	return ema
end

local function calcRSI(arr, period, endIdx)
	if endIdx <= period then return 50 end
	local g, l = 0, 0
	for i = endIdx - period + 1, endIdx do
		local d = arr[i] - arr[i - 1]
		if d > 0 then g += d else l += -d end
	end
	if l == 0 then return g > 0 and 100 or 50 end
	return 100 - (100 / (1 + (g / period) / (l / period)))
end

local function makePatKey(arr, endIdx)
	if endIdx < 4 then return "FFF" end
	local c = {}
	for i = endIdx - 2, endIdx do
		local prev, cur = arr[i - 1], arr[i]
		local pct = (prev and prev > 0) and ((cur - prev) / prev) or 0
		c[#c + 1] = pct > 0.002 and "U" or (pct < -0.002 and "D" or "F")
	end
	return table.concat(c)
end

function F.getRecentNews(id, jam)
	local score, txt = 0, nil
	for _, b in ipairs(ST.beritaList) do
		if b.id == id then
			local age = jam - (tonumber(b.n) or 0)
			if age >= 0 and age <= 8 then
				local mag = math.clamp(math.abs(tonumber(b.p) or 0) / 15, 0, 1)
				score += (b.a == 1 and 1 or -1) * mag / (1 + age * 0.45)
				if not txt then
					local alasan = ST.BeritaData and ST.BeritaData.alasan and ST.BeritaData.alasan(b) or ""
					txt = ("%s%.1f%% (%dm lalu) %s"):format(b.a > 0 and "+" or "-", math.abs(b.p or 0), age, alasan)
				end
			end
		end
	end
	return math.clamp(score, -1, 1), txt
end

function F.extractFeatures(id, hist, endIdx, jam, mem)
	local meta  = ST.ASET_BY_ID[id] or { dasar = hist[1], vol = 0.02, tarik = 0.02 }
	local price = hist[endIdx]
	local dasar = math.max(1e-6, meta.dasar or hist[1])
	local vol   = math.max(0.002, meta.vol or 0.02)
	local tarik = math.clamp(meta.tarik or 0.02, 0.001, 0.5)

	local xLog     = math.log(math.max(1e-6, price) / dasar)
	local sigmaInf = vol / math.sqrt(math.max(1e-6, 1 - (1 - tarik) ^ 2))
	local zScore   = xLog / math.max(1e-6, sigmaInf)
	local f_ou     = math.clamp(-zScore / 2.2, -1, 1)

	local ema3  = calcEMA(hist, 3, endIdx)
	local ema10 = calcEMA(hist, 10, endIdx)
	local f_mom = math.clamp(((ema3 - ema10) / math.max(1e-6, ema10)) / (vol * 2.5), -1, 1)

	local rsi10 = calcRSI(hist, 10, endIdx)
	local f_rsi = math.clamp((50 - rsi10) / 40, -1, 1)

	local patKey = makePatKey(hist, endIdx)
	local ps = mem.patterns[patKey]
	local upC, dnC = ps and ps.up or 0, ps and ps.dn or 0
	local f_pat = (((upC + 1) / (upC + dnC + 2)) * 2) - 1

	local f_news, newsTxt = F.getRecentNews(id, jam)
	local hi12, lo12 = -math.huge, math.huge
	for i = 1, endIdx do
		if hist[i] > hi12 then hi12 = hist[i] end
		if hist[i] < lo12 then lo12 = hist[i] end
	end

	return {
		vec = { f_ou, f_mom, f_rsi, f_pat, f_news, 1.0 },
		price = price, zScore = zScore, rsi = rsi10, ema3 = ema3, ema10 = ema10,
		patKey = patKey, patUp = upC, patDn = dnC, hi12 = hi12, lo12 = lo12, newsText = newsTxt,
		chg12h = (hist[1] and hist[1] > 0) and ((price / hist[1] - 1) * 100) or 0,
		chg1t  = (endIdx > 1 and hist[endIdx - 1] > 0) and ((price / hist[endIdx - 1] - 1) * 100) or 0,
	}
end

function F.predictFeat(mem, feat)
	local z = 0
	for i = 1, 6 do z += (mem.w[i] or 0) * (feat.vec[i] or 0) end
	local pUp = sigmoid(z)
	local dir, act = "SIDEWAYS", "HOLD"
	if pUp >= 0.55 then
		dir = "UP"; act = pUp >= 0.62 and "BUY" or "HOLD"
	elseif pUp <= 0.45 then
		dir = "DOWN"; act = pUp <= 0.38 and "SELL" or "HOLD"
	end
	return pUp, dir, act, math.floor(math.clamp(50 + math.abs(pUp - 0.5) * 100, 50, 99))
end

function F.updateSGD(mem, vec, pUp, dir, patKey, ret)
	local y = ret > 0.0005 and 1 or (ret < -0.0005 and 0 or nil)
	if not y then return false end
	if patKey then
		local ps = mem.patterns[patKey]
		if not ps then ps = { up = 0, dn = 0 }; mem.patterns[patKey] = ps end
		if y == 1 then ps.up += 1 else ps.dn += 1 end
	end
	if dir == "UP" or dir == "DOWN" then
		mem.stats.total += 1
		if (dir == "UP" and y == 1) or (dir == "DOWN" and y == 0) then
			mem.stats.correct += 1
			mem.stats.streak += 1
			if mem.stats.streak > mem.stats.bestStreak then mem.stats.bestStreak = mem.stats.streak end
		else
			mem.stats.streak = 0
		end
	end
	local err = y - pUp
	for i = 1, 6 do
		local wi = mem.w[i] or 0
		mem.w[i] = math.clamp(wi + 0.08 * (err * (vec[i] or 0) - 0.005 * wi), -3.5, 3.5)
	end
	return true
end

function F.evaluateAll(isNewTick)
	local dirty = false
	for _, a in ipairs(ST.ASET_LIST) do
		local hist = ST.hargaMap[a.id]
		if type(hist) == "table" and #hist >= 5 then
			local mem = F.getAssetMem(a.id)
			if mem.stats.total == 0 and #hist >= 15 then
				for i = 12, #hist - 1 do
					local ft = F.extractFeatures(a.id, hist, i, ST.currentJam - (#hist - i), mem)
					local pU, dr = F.predictFeat(mem, ft)
					if ft.price > 0 and hist[i + 1] then
						F.updateSGD(mem, ft.vec, pU, dr, ft.patKey, (hist[i + 1] - ft.price) / ft.price)
					end
				end
				dirty = true
			end

			local curP = hist[#hist]
			if isNewTick and mem.last and mem.last.jam and ST.currentJam > mem.last.jam and mem.last.price > 0 then
				if F.updateSGD(mem, mem.last.vec, mem.last.pUp, mem.last.dir, mem.last.patKey, (curP - mem.last.price) / mem.last.price) then
					dirty = true
				end
			end
			if isNewTick and mem.lastAi and mem.lastAi.jam and ST.currentJam > mem.lastAi.jam and mem.lastAi.price > 0 then
				local ret = (curP - mem.lastAi.price) / mem.lastAi.price
				local ad = mem.lastAi.direction
				if (ad == "UP" or ad == "DOWN") and math.abs(ret) > 0.0005 then
					mem.aiStats.total += 1
					if (ad == "UP" and ret > 0) or (ad == "DOWN" and ret < 0) then mem.aiStats.correct += 1 end
					dirty = true
				end
				mem.lastAi = nil
			end

			local ft = F.extractFeatures(a.id, hist, #hist, ST.currentJam, mem)
			local pUp, dir, act, conf = F.predictFeat(mem, ft)
			if not mem.last or mem.last.jam ~= ST.currentJam then
				mem.last = { jam = ST.currentJam, price = curP, vec = ft.vec, pUp = pUp, dir = dir, patKey = ft.patKey }
			end

			ST.analysisById[a.id] = {
				id = a.id, nama = a.nama, jenis = a.jenis, sifat = a.sifat, dasar = a.dasar,
				price = curP, chg12h = ft.chg12h, chg1t = ft.chg1t, hi12 = ft.hi12, lo12 = ft.lo12,
				zScore = ft.zScore, rsi = ft.rsi, ema3 = ft.ema3, ema10 = ft.ema10,
				patKey = ft.patKey, patUp = ft.patUp, patDn = ft.patDn, newsText = ft.newsText,
				pUp = pUp, direction = dir, action = act, confidence = conf,
				winrate = mem.stats.total > 0 and (mem.stats.correct / mem.stats.total * 100) or 0,
				totalSamples = mem.stats.total, streak = mem.stats.streak,
				aiWinrate = mem.aiStats.total > 0 and (mem.aiStats.correct / mem.aiStats.total * 100) or 0,
				aiSamples = mem.aiStats.total, weights = mem.w,
			}
		end
	end
	if dirty then F.saveMemory() end
end

------------------- 9ROUTER AI CLIENT -------------------
function F.query9Router(assetId)
	local req = F.getHttpRequest()
	if not req then return nil, "Executor tidak support request()" end
	if F.trim(C.apiKey) == "" then return nil, "API Key belum diisi di tab 9Router & Discord" end
	local info = ST.analysisById[assetId]
	local hist = ST.hargaMap[assetId] or {}
	if not info then return nil, "Data harga aset belum siap" end

	local tail = {}
	for i = math.max(1, #hist - 19), #hist do tail[#tail + 1] = tostring(hist[i]) end
	local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[assetId]) or 0
	local modal = (ST.akunData and ST.akunData.modal and ST.akunData.modal[assetId]) or 0
	local avg   = owned > 0 and (modal / owned) or 0
	local pnl   = (owned > 0 and avg > 0) and ((info.price / avg - 1) * 100) or 0
	local meta  = ST.ASET_BY_ID[assetId] or {}

	local sysPrompt = "Kamu adalah Quant Trading AI untuk pasar simulasi FLOP di Roblox (model Ornstein-Uhlenbeck mean-reversion + shock berita/v2, fee ~0.3%/sisi, USD spread 2.5%). WAJIB balas HANYA satu JSON valid tanpa markdown: {\"action\":\"BUY|SELL|HOLD\",\"direction\":\"UP|DOWN|SIDEWAYS\",\"confidence\":0-100,\"target_pct\":number,\"stop_pct\":number,\"reason\":\"alasan singkat max 18 kata bahasa Indonesia\"}"
	local userPrompt = table.concat({
		("Aset: %s (%s | %s | risk=%s)"):format(info.id, info.nama, info.jenis, tostring(info.sifat)),
		("Params: dasar=%s, vol=%.4f, tarik=%.4f, spread=%.3f"):format(tostring(meta.dasar), meta.vol or 0, meta.tarik or 0, meta.spread or 0),
		("Harga: %s | 1t: %+.2f%% | 12h: %+.2f%% | Hi12=%s Lo12=%s"):format(tostring(info.price), info.chg1t, info.chg12h, tostring(info.hi12), tostring(info.lo12)),
		("Indikator: OU_Z=%.2f | RSI10=%.1f | EMA3=%.2f vs EMA10=%.2f"):format(info.zScore, info.rsi, info.ema3, info.ema10),
		("Pola '%s' (U:%d D:%d) | Quant=%s (%d%%, WR=%.1f%%/%d) | AI WR=%.1f%% (%d)"):format(info.patKey, info.patUp, info.patDn, info.direction, info.confidence, info.winrate, info.totalSamples, info.aiWinrate, info.aiSamples),
		("Bobot belajar: [OU:%.2f Mom:%.2f RSI:%.2f Pat:%.2f News:%.2f]"):format(info.weights[1] or 0, info.weights[2] or 0, info.weights[3] or 0, info.weights[4] or 0, info.weights[5] or 0),
		("Berita: %s"):format(info.newsText or "tidak ada"),
		("Posisi kita: qty=%.4f, avg=%.2f, PnL=%+.2f%%, Saldo=%s"):format(owned, avg, pnl, F.formatRp(ST.akunData and ST.akunData.saldo or 0)),
		("20 tick terakhir: [%s]"):format(table.concat(tail, ", ")),
	}, "\n")

	local url = F.trim(C.baseUrl):gsub("/+$", "") .. "/chat/completions"
	local lastErr = "Semua model gagal"

	for idx, mRaw in ipairs(C.models) do
		local mName = F.trim(mRaw)
		if mName ~= "" then
			local body = S.HttpService:JSONEncode({
				model = mName, temperature = 0.2, max_tokens = 220,
				messages = { { role = "system", content = sysPrompt }, { role = "user", content = userPrompt } },
			})
			local okReq, res = pcall(req, {
				Url = url, Method = "POST",
				Headers = { ["Content-Type"] = "application/json", ["Authorization"] = "Bearer " .. F.trim(C.apiKey) },
				Body = body,
			})
			if okReq and type(res) == "table" then
				local code = tonumber(res.StatusCode or res.status_code) or 0
				local rBody = res.Body or res.body or ""
				if code >= 200 and code < 300 and rBody ~= "" then
					local okJ, dec = pcall(function() return S.HttpService:JSONDecode(rBody) end)
					local content = okJ and dec and dec.choices and dec.choices[1] and dec.choices[1].message and dec.choices[1].message.content
					local jsonStr = type(content) == "string" and content:gsub("```json", ""):gsub("```", ""):match("(%b{})")
					local okP, tbl = pcall(function() return S.HttpService:JSONDecode(jsonStr) end)
					if okP and type(tbl) == "table" then
						local act = tostring(tbl.action or "HOLD"):upper()
						if act ~= "BUY" and act ~= "SELL" and act ~= "HOLD" then act = "HOLD" end
						local dr = tostring(tbl.direction or "SIDEWAYS"):upper()
						if dr ~= "UP" and dr ~= "DOWN" and dr ~= "SIDEWAYS" then dr = "SIDEWAYS" end
						ST.activeModelStr = mName .. (idx > 1 and " [FB]" or "")
						return {
							action = act, direction = dr,
							confidence = math.clamp(math.floor(tonumber(tbl.confidence) or 50), 0, 100),
							targetPct = tonumber(tbl.target_pct) or C.takeProfitPct,
							stopPct   = tonumber(tbl.stop_pct) or C.stopLossPct,
							reason    = tostring(tbl.reason or "Analisa selesai."):sub(1, 160),
							model     = mName, jam = ST.currentJam, ts = os.time(),
						}, nil
					else
						lastErr = mName .. ": JSON invalid"
					end
				else
					lastErr = ("%s: HTTP %d"):format(mName, code)
				end
			else
				lastErr = mName .. ": " .. tostring(res)
			end
			F.pushLog("Fallback dari " .. mName .. " (" .. lastErr .. ")")
		end
	end
	return nil, lastErr
end

------------------- FLOP REMOTE EXECUTION -------------------
function F.invokeFlop(action, ...)
	if not ST.FlopRemote then F.initGameRefs() end
	if not ST.FlopRemote then return nil, "Remote Flop tidak ditemukan" end
	if ST.remoteBusy then return nil, "Remote sedang sibuk" end
	ST.remoteBusy = true
	local ok, res = pcall(ST.FlopRemote.InvokeServer, ST.FlopRemote, action, ...)
	ST.remoteBusy = false
	if not ok or type(res) ~= "table" then return nil, "Invoke gagal: " .. tostring(res) end
	if type(res.akun) == "table" then ST.akunData = res.akun end
	if not res.ok then return res, res.pesan or "Ditolak server" end
	return res, nil
end

function F.refreshAkun()
	local _, err = F.invokeFlop("akun")
	if err then F.pushLog("Akun err: " .. tostring(err)); return false end
	return true
end

function F.executeBuy(id, nominalRp, sourceTag)
	nominalRp = math.floor(tonumber(nominalRp) or 0)
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	if nominalRp < minO then return false, "Minimal beli " .. F.formatRp(minO) end
	local _, err = F.invokeFlop("beli", id, nominalRp)
	if err then F.pushLog(("BUY %s gagal: %s"):format(id, err)); return false, err end
	ST.lastTradeTick[id] = ST.currentJam
	ST.peakPnlById[id] = 0
	F.pushLog(("BUY %s %s OK"):format(id, F.formatRp(nominalRp)))
	if C.webhookOnTrade then
		local kpi = F.computeKPIs()
		task.spawn(F.sendDiscord, "BUY EXECUTED: " .. id, ("Order beli **%s** berhasil (%s)."):format(id, sourceTag or "Manual"), 3066993, {
			{ name = "Nominal", value = F.formatRp(nominalRp), inline = true },
			{ name = "Harga", value = F.formatRp(F.getAssetPrice(id) or 0), inline = true },
			{ name = "Total Aset", value = F.formatRp(kpi.totalVal), inline = true },
		})
	end
	return true, "OK"
end

function F.executeSellUnit(id, qtySell, isAll, sourceTag)
	if not ST.akunData then F.refreshAkun() end
	local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[id]) or 0
	if owned <= 0 then return false, "Tidak punya " .. id end
	local qty = isAll and owned or math.min(owned, qtySell)
	local _, sellP = F.getBuySellPrice(id)
	local estRp = qty * (sellP or 0)
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	if not isAll and estRp < minO then return false, "Nilai jual < " .. F.formatRp(minO) end
	local _, err = F.invokeFlop("jual", id, qty)
	if err then F.pushLog(("SELL %s gagal: %s"):format(id, err)); return false, err end
	ST.lastTradeTick[id] = ST.currentJam
	if isAll then ST.peakPnlById[id] = nil end
	F.pushLog(("SELL %s (%s unit) OK"):format(id, F.formatQty(qty)))
	if C.webhookOnTrade then
		local kpi = F.computeKPIs()
		task.spawn(F.sendDiscord, "SELL EXECUTED: " .. id, ("Order jual **%s** berhasil (%s)."):format(id, sourceTag or "Manual"), 15158332, {
			{ name = "Est. Terima", value = F.formatRp(estRp), inline = true },
			{ name = "Unit", value = F.formatQty(qty), inline = true },
			{ name = "Untung Bersih", value = F.formatRp(kpi.netProfit), inline = true },
		})
	end
	return true, "OK"
end

function F.executeWallet(mode, rp)
	rp = math.floor(tonumber(rp) or 0)
	if rp < 1 then return false, "Nominal harus > 0" end
	local _, err = F.invokeFlop(mode, rp)
	if err then F.pushLog((mode == "isi" and "TopUp" or "WD") .. " gagal: " .. err); return false, err end
	F.pushLog((mode == "isi" and "TopUp +" or "Withdraw ") .. F.formatRp(rp) .. " OK")
	if C.webhookOnTrade then
		task.spawn(F.sendDiscord, mode == "isi" and "TOP UP SALDO FLOP" or "WITHDRAW KE DOMPET", ("Nominal: **%s**"):format(F.formatRp(rp)), 3447003)
	end
	return true, "OK"
end

------------------- AUTO-TRADE ENGINE -------------------
function F.runAutoTrade()
	if not C.autoTrade then return end
	if not F.refreshAkun() or not ST.akunData then return end

	for id, qty in pairs(ST.akunData.aset or {}) do
		if type(qty) == "number" and qty > 0 then
			local meta = ST.ASET_BY_ID[id]
			if not (C.skipValas and meta and meta.jenis == "Valas") then
				local _, sellP = F.getBuySellPrice(id)
				local modal = (ST.akunData.modal and ST.akunData.modal[id]) or 0
				local pnlPct = modal > 0 and (((qty * (sellP or 0)) / modal - 1) * 100) or 0
				ST.peakPnlById[id] = math.max(ST.peakPnlById[id] or pnlPct, pnlPct)

				local hitTP = pnlPct >= C.takeProfitPct
				local hitTr = C.trailingTp and (ST.peakPnlById[id] >= C.takeProfitPct * 0.7) and (pnlPct <= ST.peakPnlById[id] - 2.0) and pnlPct > 1.0
				local hitSL = pnlPct <= -C.stopLossPct
				local qI, aiV = ST.analysisById[id], ST.aiVerdictById[id]
				local aiSell = aiV and aiV.action == "SELL" and aiV.confidence >= C.minConfidence and qI and qI.direction == "DOWN"

				if hitTP or hitTr or hitSL or aiSell then
					local why = hitTP and ("TP " .. string.format("%+.1f%%", pnlPct))
						or (hitTr and ("TrailingTP " .. string.format("%+.1f%%", pnlPct)))
						or (hitSL and ("SL " .. string.format("%+.1f%%", pnlPct))) or "AI+Quant SELL"
					F.pushLog(("Auto-SELL %s (%s)"):format(id, why))
					F.executeSellUnit(id, qty, true, "Auto: " .. why)
					task.wait(0.35)
				end
			end
		end
	end

	local kpi = F.computeKPIs()
	if kpi.posCount >= C.maxPositions or kpi.saldo < C.orderRp then return end

	local bestId, bestScore = nil, 0
	for _, a in ipairs(F.getActiveAssets()) do
		if not (C.skipValas and a.jenis == "Valas") then
			local owned = (ST.akunData.aset and ST.akunData.aset[a.id]) or 0
			local cooled = (ST.currentJam - (ST.lastTradeTick[a.id] or -999)) >= 2
			local qI, aiV = ST.analysisById[a.id], ST.aiVerdictById[a.id]
			if owned <= 0 and cooled and qI and qI.action == "BUY" then
				local score, okE = qI.confidence, false
				if aiV and aiV.jam == ST.currentJam then
					if aiV.action == "BUY" and aiV.confidence >= C.minConfidence then
						score = (qI.confidence + aiV.confidence) / 2
						okE = true
					end
				elseif not C.autoAiOnTick and qI.confidence >= C.minConfidence then
					okE = true
				end
				if okE and score > bestScore then bestScore = score; bestId = a.id end
			end
		end
	end

	if bestId then
		F.pushLog(("Auto-BUY %s (%.0f%%)"):format(bestId, bestScore))
		F.executeBuy(bestId, C.orderRp, ("Auto %.0f%%"):format(bestScore))
	end
end

------------------- UI HELPERS -------------------
local function New(cls, props, children)
	local o = Instance.new(cls)
	if props then for k, v in pairs(props) do o[k] = v end end
	if children then for _, c in ipairs(children) do c.Parent = o end end
	return o
end

local function tw(obj, dur, props)
	if not obj then return end
	S.TweenService:Create(obj, TweenInfo.new(dur or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

local function makeGlassCard(parent, props, children)
	local base = { BackgroundColor3 = T.Card, BackgroundTransparency = 0.22, BorderSizePixel = 0, Parent = parent }
	for k, v in pairs(props or {}) do base[k] = v end
	local f = New("Frame", base)
	New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = f })
	local st = New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.72, Parent = f })
	New("UIGradient", {
		Rotation = 135,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 160, 255)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.85) }),
		Parent = st,
	})
	if children then for _, c in ipairs(children) do c.Parent = f end end
	return f
end

------------------- UI BUILDER (MODULAR, < 30 LOCALS/FUNC) -------------------
function F.switchPage(id)
	ST.activePage = id
	for k, p in pairs(UI.pages) do p.Visible = (k == id) end
	for k, b in pairs(UI.navBtns) do
		local on = (k == id)
		tw(b, 0.14, { BackgroundColor3 = on and T.Lime or T.Card, BackgroundTransparency = on and 0.05 or 0.30 })
		b.TextColor3 = on and T.Ink or T.Text
	end
end

function F.updateOrderPreview()
	if not UI.btnModeBeli then return end
	UI.btnModeBeli.BackgroundColor3  = ST.orderMode == "beli" and T.Green or T.Card
	UI.btnModeBeli.TextColor3        = ST.orderMode == "beli" and T.Ink or T.Text
	UI.btnModeJual.BackgroundColor3  = ST.orderMode == "jual" and T.Red or T.Card
	UI.btnModeJual.TextColor3        = ST.orderMode == "jual" and Color3.new(1, 1, 1) or T.Text
	UI.btnExecOrder.BackgroundColor3 = ST.orderMode == "beli" and T.Green or T.Red
	UI.btnExecOrder.TextColor3       = ST.orderMode == "beli" and T.Ink or Color3.new(1, 1, 1)
	UI.btnExecOrder.Text = (ST.orderMode == "beli" and "EKSEKUSI BELI " or "EKSEKUSI JUAL ") .. ST.selectedAsset

	local buyP, sellP = F.getBuySellPrice(ST.selectedAsset)
	local fee = F.getFeeRate()
	if ST.orderMode == "beli" then
		local qty = (buyP and buyP > 0) and (ST.orderNominalRp * (1 - fee) / buyP) or 0
		UI.estLbl.Text = ("Est. dapat: %s %s (fee %.1f%%)"):format(F.formatQty(qty), ST.selectedAsset, fee * 100)
	else
		local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[ST.selectedAsset]) or 0
		local qtySell = ST.sellAllFlag and owned or ((sellP and sellP > 0) and (ST.orderNominalRp / sellP) or 0)
		local estRp = qtySell * (sellP or 0) * (1 - fee)
		UI.estLbl.Text = ("Est. terima: %s (%s %s%s)"):format(F.formatRp(estRp), F.formatQty(qtySell), ST.selectedAsset, ST.sellAllFlag and " ALL" or "")
	end
end

function F.buildMarketPage(pMarket)
	local leftCol = New("Frame", { Size = UDim2.new(0.41, -5, 1, 0), BackgroundTransparency = 1, Parent = pMarket })
	local filterRow = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = leftCol })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = filterRow })

	for _, fn in ipairs({ "All", "Kripto", "Saham", "Global", "Valas", "Own" }) do
		local fb = New("TextButton", {
			Size = UDim2.new(1 / 6, -3, 1, 0), BackgroundColor3 = T.Card, BackgroundTransparency = 0.25,
			BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = fn, Parent = filterRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		fb.MouseButton1Click:Connect(function() ST.activeFilter = fn; F.refreshAllUI() end)
		UI.filterBtns[fn] = fb
	end

	local sortRow = New("Frame", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Parent = leftCol })
	New("TextLabel", { Size = UDim2.fromOffset(42, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "SORT:", Parent = sortRow })
	for idx, sn in ipairs({ "AI", "12H", "Z", "OWN" }) do
		local sb = New("TextButton", {
			Position = UDim2.fromOffset(42 + (idx - 1) * 58, 0), Size = UDim2.fromOffset(54, 19),
			BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.3, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = sn, Parent = sortRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		sb.MouseButton1Click:Connect(function() ST.activeSort = sn; F.refreshAllUI() end)
		UI.sortBtns[sn] = sb
	end

	local listFrame = makeGlassCard(leftCol, { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50) })
	UI.assetScroll = New("ScrollingFrame", {
		Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = listFrame,
	}, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local rightCard = makeGlassCard(pMarket, { Position = UDim2.new(0.41, 5, 0, 0), Size = UDim2.new(0.59, -5, 1, 0) })
	local detScroll = New("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Cyan,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = rightCard,
	}, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local detHead = New("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = detScroll })
	UI.detTitle    = New("TextLabel", { Size = UDim2.new(0.70, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "GRNG — Gorengan Coin", Parent = detHead })
	UI.detPrice    = New("TextLabel", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(0.75, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Green, Text = "Memuat...", Parent = detHead })
	UI.detRiskPill = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(88, 18), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Amber, Text = "RISK", Parent = detHead }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local chartCard = New("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.fromRGB(13, 17, 30), BackgroundTransparency = 0.12, BorderSizePixel = 0, ClipsDescendants = true, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.78 }) })
	UI.chartCanvas = New("Frame", { Position = UDim2.fromOffset(8, 14), Size = UDim2.new(1, -16, 1, -28), BackgroundTransparency = 1, Parent = chartCard })
	UI.chartHiLbl  = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(0.55, 0, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Hi: -", Parent = chartCard })
	New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Size = UDim2.new(0.45, 0, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Cyan, Text = "Biru=Dasar • Kuning=Modal", Parent = chartCard })
	UI.chartLoLbl  = New("TextLabel", { Position = UDim2.new(0, 8, 1, -13), Size = UDim2.new(1, -16, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Lo: - • 49 tick", Parent = chartCard })

	local posGrid = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	UI.posLbl = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Asetmu: -", Parent = posGrid })

	local aiBox = New("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 86), BackgroundColor3 = Color3.fromRGB(22, 32, 58), BackgroundTransparency = 0.18, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Cyan, Transparency = 0.6 }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	UI.quantInfoLbl = New("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, Text = "Quant: -", Parent = aiBox })
	UI.aiVerdictLbl = New("TextLabel", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Cyan, Text = "9Router AI: Klik 'Ask AI' atau 'Scan Top 3'.", Parent = aiBox })

	local aiBtnRow = New("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = detScroll })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = aiBtnRow })
	UI.btnAskOne   = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Ink, Text = "Ask 9Router AI (Aset Ini)", Parent = aiBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnScanTop3 = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = Color3.fromRGB(130, 108, 255), BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), Text = "Scan Top 3 Peluang (AI)", Parent = aiBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	local orderCard = New("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 116), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.32, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	local modeRow = New("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = orderCard })
	UI.btnModeBeli = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Ink, Text = "MODE BELI", Parent = modeRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	UI.btnModeJual = New("TextButton", { Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, Text = "MODE JUAL", Parent = modeRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })

	UI.nominalBox = New("TextBox", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(0.54, -4, 0, 24), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, PlaceholderText = "Nominal Rp (min 1000)", Text = tostring(ST.orderNominalRp), ClearTextOnFocus = false, Parent = orderCard }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }), New("UIPadding", { PaddingLeft = UDim.new(0, 8) }) })
	local pctH = New("Frame", { Position = UDim2.new(0.54, 2, 0, 30), Size = UDim2.new(0.46, -2, 0, 24), BackgroundTransparency = 1, Parent = orderCard })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = pctH })
	for _, pct in ipairs({ 25, 50, 75, 100 }) do
		local pb = New("TextButton", { Size = UDim2.new(0.25, -3, 1, 0), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Lime, Text = pct .. "%", Parent = pctH }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		pb.MouseButton1Click:Connect(function()
			if ST.orderMode == "beli" then
				ST.orderNominalRp = math.floor(((ST.akunData and ST.akunData.saldo) or 0) * pct / 100)
				ST.sellAllFlag = false
			else
				local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[ST.selectedAsset]) or 0
				local _, sp = F.getBuySellPrice(ST.selectedAsset)
				ST.orderNominalRp = math.floor(owned * (sp or 0) * pct / 100)
				ST.sellAllFlag = (pct == 100)
			end
			UI.nominalBox.Text = tostring(ST.orderNominalRp)
			F.updateOrderPreview()
		end)
	end

	UI.estLbl       = New("TextLabel", { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Est: -", Parent = orderCard })
	UI.btnExecOrder = New("TextButton", { Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = T.Ink, Text = "EKSEKUSI BELI GRNG", Parent = orderCard }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	UI.nominalBox.FocusLost:Connect(function()
		ST.orderNominalRp = math.max(0, math.floor(tonumber(UI.nominalBox.Text:gsub("%D", "")) or 0))
		UI.nominalBox.Text = tostring(ST.orderNominalRp)
		ST.sellAllFlag = false
		F.updateOrderPreview()
	end)
	UI.btnModeBeli.MouseButton1Click:Connect(function() ST.orderMode = "beli"; ST.sellAllFlag = false; F.updateOrderPreview() end)
	UI.btnModeJual.MouseButton1Click:Connect(function() ST.orderMode = "jual"; ST.sellAllFlag = false; F.updateOrderPreview() end)
end

function F.buildPortoPage(pPorto)
	local portoCard = makeGlassCard(pPorto, { Size = UDim2.new(0.60, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(0.6, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "ALOKASI PORTOFOLIO", Parent = portoCard })
	UI.btnPanicSell = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 7), Size = UDim2.fromOffset(108, 22), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = "PANIC SELL ALL", Parent = portoCard }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	UI.allocBar = New("Frame", { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 14), BackgroundColor3 = T.BgDeep, BorderSizePixel = 0, ClipsDescendants = true, Parent = portoCard }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }) })
	UI.holdingsScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = portoCard }, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local walletCard = makeGlassCard(pPorto, { Position = UDim2.new(0.60, 5, 0, 0), Size = UDim2.new(0.40, -5, 1, 0) })
	local wPad = New("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), BackgroundTransparency = 1, Parent = walletCard }, { New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	New("TextLabel", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "WALLET (TOP UP / WD)", Parent = wPad })
	UI.walletBalanceLbl = New("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Dompet: Rp0\nSaldo FLOP: Rp0", Parent = wPad })
	UI.walletBox = New("TextBox", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.Text, PlaceholderText = "Masukkan nominal Rp...", Text = "", ClearTextOnFocus = false, Parent = wPad }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })

	local wPct = New("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = wPad })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = wPct })
	for _, pct in ipairs({ 25, 50, 75, 100 }) do
		local wb = New("TextButton", { Size = UDim2.new(0.25, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Cyan, Text = pct .. "%", Parent = wPct }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		wb.MouseButton1Click:Connect(function()
			local base = F.getWalletUang()
			if base <= 0 then base = (ST.akunData and ST.akunData.saldo) or 0 end
			UI.walletBox.Text = tostring(math.floor(base * pct / 100))
		end)
	end

	UI.btnTopUp    = New("TextButton", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = T.Ink, Text = "TOP UP KE SALDO FLOP", Parent = wPad }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	UI.btnWithdraw = New("TextButton", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = T.Text, Text = "WITHDRAW KE DOMPET", Parent = wPad }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIStroke", { Thickness = 1, Color = T.Cyan, Transparency = 0.5 }) })
end

function F.buildRiwayatPage(pRiw)
	local hCard = makeGlassCard(pRiw, { Size = UDim2.new(0.55, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "RIWAYAT TRANSAKSI FLOP", Parent = hCard })
	UI.historyScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 1, -38), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = hCard }, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local bCard = makeGlassCard(pRiw, { Position = UDim2.new(0.55, 5, 0, 0), Size = UDim2.new(0.45, -5, 0.50, -4) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "BERITA PASAR LIVE (KLIK ASET)", Parent = bCard })
	UI.beritaScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 1, -30), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = bCard }, { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local sCard = makeGlassCard(pRiw, { Position = UDim2.new(0.55, 5, 0.50, 4), Size = UDim2.new(0.45, -5, 0.50, -4) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "PAPAN SULTAN TRADER (TOP 10)", Parent = sCard })
	UI.sultanScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 1, -30), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sCard }, { New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

function F.buildAutoPage(pAuto)
	local ctrl = makeGlassCard(pAuto, { Size = UDim2.new(0.50, -5, 1, 0) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = ctrl }, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local function addToggle(order, label, key)
		local row = New("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(1, -76, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local btn = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(68, 22), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local function paint()
			btn.BackgroundColor3 = C[key] and T.Lime or T.CardSoft
			btn.TextColor3 = C[key] and T.Ink or T.Muted
			btn.Text = C[key] and "ON" or "OFF"
		end
		paint()
		btn.MouseButton1Click:Connect(function()
			C[key] = not C[key]
			paint()
			F.saveConfig()
			F.pushLog(label .. ": " .. (C[key] and "ON" or "OFF"))
		end)
	end

	local function addNum(order, label, key, lo, hi)
		local row = New("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local tb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.40, 0, 0, 22), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Cyan, Text = tostring(C[key]), ClearTextOnFocus = false, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		tb.FocusLost:Connect(function()
			local n = tonumber(tb.Text)
			if n then C[key] = math.clamp(n, lo, hi); tb.Text = tostring(C[key]); F.saveConfig() end
		end)
	end

	addToggle(1, "Auto-AI 9Router tiap Tick (60s)", "autoAiOnTick")
	addToggle(2, "Auto-Trade (Guardrail TP/SL)", "autoTrade")
	addToggle(3, "Trailing Take Profit (-2% peak)", "trailingTp")
	addToggle(4, "Skip Valas USD (Spread 2.5%)", "skipValas")
	addNum(5, "Nominal Order Auto (Rp)", "orderRp", 1000, 999999999)
	addNum(6, "Min Confidence (%)", "minConfidence", 50, 95)
	addNum(7, "Take Profit (%)", "takeProfitPct", 1, 100)
	addNum(8, "Stop Loss (%)", "stopLossPct", 1, 90)
	addNum(9, "Max Posisi Terbuka", "maxPositions", 1, 10)

	local lCard = makeGlassCard(pAuto, { Position = UDim2.new(0.50, 5, 0, 0), Size = UDim2.new(0.50, -5, 1, 0) })
	UI.learnSummaryLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 74), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, Text = "Online Learning...", Parent = lCard })
	UI.logBox = New("TextLabel", { Position = UDim2.fromOffset(10, 86), Size = UDim2.new(1, -20, 1, -96), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.18, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(190, 220, 255), Text = "Terminal siap...", Parent = lCard }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
end

function F.buildConfigPage(pAi)
	local card = makeGlassCard(pAi, { Size = UDim2.fromScale(1, 1) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = card }, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local function addInp(order, label, init, ph)
		local wrap = New("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = label, Parent = wrap })
		return New("TextBox", { Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 25), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, PlaceholderText = ph or "", Text = init or "", ClearTextOnFocus = false, Parent = wrap }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	end

	UI.cfgUrlBox   = addInp(1, "9ROUTER BASE URL", C.baseUrl, "https://9router.dentsweb.my.id/v1")
	UI.cfgKeyBox   = addInp(2, "9ROUTER API KEY (Tersimpan lokal di " .. CONFIG_FILE .. ")", C.apiKey, "sk-...")
	UI.cfgModelBox = addInp(3, "MODEL FALLBACK CHAIN (Utama, Fallback 1, Fallback 2)", table.concat(C.models, ","), "axyz-combos,hermes-combos,bemfkgumi-combos")
	UI.cfgHookBox  = addInp(4, "DISCORD WEBHOOK URL (Username: " .. C.webhookName .. ")", C.webhookUrl, "https://discord.com/api/webhooks/...")
	UI.cfgBlurBox  = addInp(5, "GLASS BLUR SIZE (0 - 20)", tostring(C.glassBlur), "8")

	local btnRow = New("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = btnRow })
	UI.btnSaveCfg    = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "SAVE CONFIG", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnTest9R     = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "TEST 9ROUTER", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnTestHook   = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = Color3.fromRGB(114, 137, 218), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = "TEST WEBHOOK", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnResetLearn = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = "RESET BELAJAR", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	UI.cfgStatusLbl = New("TextLabel", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "GameId: " .. tostring(game.GameId) .. " | Webhook: " .. (C.webhookEnabled and "ON" or "OFF"), Parent = sc })
end

function F.buildUI()
	UI.blur = New("BlurEffect", { Name = "FlopAI_GlassBlur", Size = C.glassBlur, Enabled = true, Parent = S.Lighting })
	UI.gui  = New("ScreenGui", { Name = "FlopAI_GlassTerminal", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50, Parent = F.getGuiParent() })

	UI.dockBtn = New("TextButton", {
		Name = "FlopAIDock", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(118, 36), BackgroundColor3 = T.Glass, BackgroundTransparency = 0.14,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, Parent = UI.gui,
	}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Thickness = 1.4, Color = T.Lime, Transparency = 0.25 }) })
	UI.dockLabel = New("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Lime, Text = "FLOP AI • 60s", Parent = UI.dockBtn })

	local BASE_W, BASE_H = 740, 480
	UI.mainWin = New("Frame", {
		Name = "GlassWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = T.BgDeep, BackgroundTransparency = C.glassAlpha,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = UI.gui,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 18) }) })

	UI.mainScale = New("UIScale", { Scale = 1, Parent = UI.mainWin })
	local mStroke = New("UIStroke", { Thickness = 1.5, Color = T.Stroke, Transparency = 0.52, Parent = UI.mainWin })
	New("UIGradient", { Rotation = 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, T.Cyan), ColorSequenceKeypoint.new(0.5, T.Lime), ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 120, 255)) }), Parent = mStroke })
	New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0, ZIndex = 0, Parent = UI.mainWin }, {
		New("UICorner", { CornerRadius = UDim.new(0, 18) }),
		New("UIGradient", { Rotation = 125, Color = ColorSequence.new(T.Cyan, Color3.fromRGB(150, 90, 255)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.5, 0.95), NumberSequenceKeypoint.new(1, 0.80) }) }),
	})

	local function rescale()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		UI.mainScale.Scale = math.clamp(math.min((vp.X * 0.94) / BASE_W, (vp.Y * 0.90) / BASE_H), 0.50, 1.08)
	end
	rescale()
	if workspace.CurrentCamera then
		ST.conns[#ST.conns + 1] = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	-- Header
	local header = New("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = T.Glass, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = UI.mainWin })
	New("TextLabel", { Position = UDim2.fromOffset(16, 4), Size = UDim2.fromOffset(230, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "FLOP AI TERMINAL", Parent = header })
	UI.subTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(16, 22), Size = UDim2.fromOffset(340, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Tick #0 • Harga baru 60s • AI: Local Quant", Parent = header })
	local tickBg = New("Frame", { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Parent = header })
	UI.tickBarFill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Parent = tickBg })

	local function mkHBtn(rOff, w, txt, bg, tc)
		return New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rOff, 0.5, 0), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = bg, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = tc or T.Text, Text = txt, Parent = header }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	end
	UI.btnClose   = mkHBtn(12, 26, "X", T.Red, Color3.new(1, 1, 1))
	UI.btnHide    = mkHBtn(44, 26, "-", T.CardSoft, T.Text)
	UI.btnMask    = mkHBtn(76, 62, "HIDE Rp", T.CardSoft, T.Cyan)
	UI.btnRefresh = mkHBtn(144, 68, "REFRESH", T.CardSoft, T.Lime)

	-- Drag header
	local drag, dStart, sPos
	ST.conns[#ST.conns + 1] = header.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			drag = true; dStart = inp.Position; sPos = UI.mainWin.Position
		end
	end)
	ST.conns[#ST.conns + 1] = S.UserInputService.InputChanged:Connect(function(inp)
		if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local d = inp.Position - dStart
			UI.mainWin.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
		end
	end)
	ST.conns[#ST.conns + 1] = S.UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)

	-- 5 KPI Strip
	local kpiStrip = New("Frame", { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 0, 56), BackgroundTransparency = 1, Parent = UI.mainWin })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = kpiStrip })
	local function mkKpi(order, title, acc)
		local card = makeGlassCard(kpiStrip, { LayoutOrder = order, Size = UDim2.new(0.2, -6, 1, 0) })
		New("Frame", { Size = UDim2.new(0, 3, 1, -14), Position = UDim2.fromOffset(6, 7), BackgroundColor3 = acc, BorderSizePixel = 0, Parent = card }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		New("TextLabel", { Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -18, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = title, Parent = card })
		local vL = New("TextLabel", { Position = UDim2.fromOffset(14, 18), Size = UDim2.new(1, -18, 0, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Rp0", Parent = card }, { New("UITextSizeConstraint", { MaxTextSize = 15 }) })
		local sL = New("TextLabel", { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -18, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "-", TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		return vL, sL
	end
	UI.kpiTotalVal, UI.kpiTotalSub = mkKpi(1, "TOTAL NILAI ASET", T.Lime)
	UI.kpiTunaiVal, UI.kpiTunaiSub = mkKpi(2, "TUNAI DI FLOP",    T.Cyan)
	UI.kpiAsetVal,  UI.kpiAsetSub  = mkKpi(3, "ASET DIMILIKI",    Color3.fromRGB(168, 130, 255))
	UI.kpiPnl12Val, UI.kpiPnl12Sub = mkKpi(4, "UNTUNG/RUGI 12J",  T.Green)
	UI.kpiNetVal,   UI.kpiNetSub   = mkKpi(5, "UNTUNG BERSIH",    T.Amber)

	-- Nav Tabs
	local navRow = New("Frame", { Position = UDim2.fromOffset(12, 110), Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, Parent = UI.mainWin })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = navRow })
	local pHost = New("Frame", { Position = UDim2.fromOffset(12, 144), Size = UDim2.new(1, -24, 1, -156), BackgroundTransparency = 1, Parent = UI.mainWin })

	for idx, def in ipairs({
		{ id = "market",  label = "Market & Chart" },
		{ id = "porto",   label = "Portofolio & Wallet" },
		{ id = "riwayat", label = "Riwayat & Sultan" },
		{ id = "auto",    label = "Auto & Learning" },
		{ id = "ai",      label = "9Router & Discord" },
	}) do
		local b = New("TextButton", { LayoutOrder = idx, Size = UDim2.new(0.2, -5, 1, 0), BackgroundColor3 = T.Card, BackgroundTransparency = 0.30, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, Text = def.label, Parent = navRow }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.78 }) })
		local pg = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = pHost })
		b.MouseButton1Click:Connect(function() F.switchPage(def.id) end)
		UI.navBtns[def.id] = b
		UI.pages[def.id] = pg
	end

	F.buildMarketPage(UI.pages.market)
	F.buildPortoPage(UI.pages.porto)
	F.buildRiwayatPage(UI.pages.riwayat)
	F.buildAutoPage(UI.pages.auto)
	F.buildConfigPage(UI.pages.ai)
	F.bindActions()
	F.switchPage("market")
end

------------------- CHART & PAGE RENDERERS -------------------
function F.drawChart(id, hist)
	UI.chartCanvas:ClearAllChildren()
	if type(hist) ~= "table" or #hist < 2 then return end
	local meta  = ST.ASET_BY_ID[id] or {}
	local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[id]) or 0
	local modal = (ST.akunData and ST.akunData.modal and ST.akunData.modal[id]) or 0
	local avgM  = owned > 0 and (modal / owned) or nil

	local minV, maxV = math.huge, -math.huge
	for _, v in ipairs(hist) do
		if v < minV then minV = v end
		if v > maxV then maxV = v end
	end
	if meta.dasar then minV = math.min(minV, meta.dasar); maxV = math.max(maxV, meta.dasar) end
	if avgM then minV = math.min(minV, avgM); maxV = math.max(maxV, avgM) end

	local span = math.max(maxV - minV, maxV * 0.002, 1e-6)
	local lo, hi = minV - span * 0.1, maxV + span * 0.1
	local w = math.max(200, UI.chartCanvas.AbsoluteSize.X)
	local h = math.max(50, UI.chartCanvas.AbsoluteSize.Y)
	local function yOf(val) return h - ((val - lo) / (hi - lo)) * h end

	if meta.dasar then
		New("Frame", { BorderSizePixel = 0, BackgroundColor3 = T.Cyan, BackgroundTransparency = 0.55, Position = UDim2.fromOffset(0, yOf(meta.dasar)), Size = UDim2.new(1, 0, 0, 1), Parent = UI.chartCanvas })
	end
	if avgM then
		New("Frame", { BorderSizePixel = 0, BackgroundColor3 = T.Amber, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(0, yOf(avgM)), Size = UDim2.new(1, 0, 0, 1), Parent = UI.chartCanvas })
	end

	local lineCol = hist[#hist] >= hist[1] and T.Green or T.Red
	local n = #hist
	for i = 2, n do
		local x1, y1 = (i - 2) / (n - 1) * w, yOf(hist[i - 1])
		local x2, y2 = (i - 1) / (n - 1) * w, yOf(hist[i])
		local dx, dy = x2 - x1, y2 - y1
		New("Frame", {
			BorderSizePixel = 0, BackgroundColor3 = lineCol, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
			Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1.2, 2.2),
			Rotation = math.deg(math.atan2(dy, dx)), Parent = UI.chartCanvas,
		})
	end
	New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w, yOf(hist[n])), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	UI.chartHiLbl.Text = "Hi: " .. F.formatRp(maxV) .. " | Dasar: " .. F.formatRp(meta.dasar or 0)
	UI.chartLoLbl.Text = "Lo: " .. F.formatRp(minV) .. " • 49 tick (12 jam game)"
end

function F.refreshDetail()
	local info = ST.analysisById[ST.selectedAsset]
	if not info then return end
	local meta = ST.ASET_BY_ID[ST.selectedAsset] or {}
	UI.detTitle.Text = ("%s — %s (%s)"):format(info.id, info.nama, info.jenis)
	local spTxt = meta.spread and (" • Spread " .. string.format("%.1f%%", meta.spread * 100)) or ""
	UI.detPrice.Text = ("%s  |  1t: %+.2f%%  |  12h: %+.2f%%%s"):format(F.formatRp(info.price), info.chg1t, info.chg12h, spTxt)
	UI.detPrice.TextColor3 = info.chg12h >= 0 and T.Green or T.Red
	UI.detRiskPill.Text = info.sifat == "liar" and "HIGH RISK" or (info.sifat == "sedang" and "MEDIUM RISK" or "LOW RISK")
	UI.detRiskPill.TextColor3 = info.sifat == "liar" and T.Red or (info.sifat == "sedang" and T.Amber or T.Green)

	F.drawChart(ST.selectedAsset, ST.hargaMap[ST.selectedAsset])

	local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[ST.selectedAsset]) or 0
	if owned > 0 then
		local _, sellP = F.getBuySellPrice(ST.selectedAsset)
		local val = owned * (sellP or 0)
		local modal = (ST.akunData and ST.akunData.modal and ST.akunData.modal[ST.selectedAsset]) or val
		local pnl = val - modal
		local pct = modal > 0 and (pnl / modal * 100) or 0
		UI.posLbl.Text = ("Asetmu: %s %s  |  Nilai: %s  |  Avg: %s  |  Untung: %s (%+.1f%%)"):format(F.formatQty(owned), ST.selectedAsset, F.maskOr(F.formatRp(val)), F.formatRp(modal / owned), F.maskOr((pnl >= 0 and "+" or "") .. F.formatRp(pnl)), pct)
		UI.posLbl.TextColor3 = pnl >= 0 and T.Green or T.Red
	else
		UI.posLbl.Text = "Asetmu: Belum memiliki " .. ST.selectedAsset .. " • Saldo siap: " .. F.maskOr(F.formatRp(ST.akunData and ST.akunData.saldo or 0))
		UI.posLbl.TextColor3 = T.Muted
	end

	local newsLine = info.newsText and (" | Berita: " .. info.newsText) or ""
	UI.quantInfoLbl.Text = ("QUANT: %s (%s %d%%) • OU Z=%.2f • RSI10=%.0f • Pola '%s' (U:%d D:%d) • WR %.1f%% (%d tick, streak %d)%s"):format(info.action, info.direction, info.confidence, info.zScore, info.rsi, info.patKey, info.patUp, info.patDn, info.winrate, info.totalSamples, info.streak, newsLine)

	local aiV = ST.aiVerdictById[ST.selectedAsset]
	if aiV then
		UI.aiVerdictLbl.Text = ("9ROUTER [%s]: %s (%s %d%%) • TP +%.1f%% / SL -%.1f%%\nAlasan: %s"):format(aiV.model or "?", aiV.action, aiV.direction, aiV.confidence, aiV.targetPct, aiV.stopPct, aiV.reason)
		UI.aiVerdictLbl.TextColor3 = aiV.action == "BUY" and T.Green or (aiV.action == "SELL" and T.Red or T.Cyan)
	else
		UI.aiVerdictLbl.Text = ("9ROUTER AI (%s): Belum di-scan untuk %s."):format(F.trim(C.apiKey) ~= "" and (C.models[1] or "9Router") or "API Key kosong", ST.selectedAsset)
		UI.aiVerdictLbl.TextColor3 = T.Muted
	end
	F.updateOrderPreview()
end

function F.refreshPorto(kpi)
	UI.allocBar:ClearAllChildren()
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Parent = UI.allocBar })
	for _, ch in ipairs(UI.holdingsScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end

	local items = {}
	if ST.akunData and type(ST.akunData.aset) == "table" then
		for id, qty in pairs(ST.akunData.aset) do
			if type(qty) == "number" and qty > 0 then
				local _, sp = F.getBuySellPrice(id)
				local val = qty * (sp or 0)
				local modal = (ST.akunData.modal and ST.akunData.modal[id]) or val
				table.insert(items, { id = id, qty = qty, val = val, modal = modal, col = ASSET_COLORS[id] or T.Lime })
			end
		end
	end
	table.sort(items, function(a, b) return a.val > b.val end)
	table.insert(items, { id = "Tunai", qty = 0, val = kpi.saldo, modal = kpi.saldo, col = T.Muted, isCash = true })

	for idx, it in ipairs(items) do
		local ratio = kpi.totalVal > 0 and (it.val / kpi.totalVal) or 0
		if ratio > 0.002 then
			New("Frame", { LayoutOrder = idx, Size = UDim2.new(ratio, 0, 1, 0), BackgroundColor3 = it.col, BorderSizePixel = 0, Parent = UI.allocBar })
		end
		local row = New("Frame", { LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.42, BorderSizePixel = 0, Parent = UI.holdingsScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		New("Frame", { Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = it.col, BorderSizePixel = 0, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local pnl = it.val - it.modal
		local pct = it.modal > 0 and (pnl / it.modal * 100) or 0
		New("TextLabel", { Position = UDim2.fromOffset(24, 3), Size = UDim2.new(0.55, -24, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = ("%s (%.1f%%)"):format(it.id, ratio * 100), Parent = row })
		New("TextLabel", { Position = UDim2.fromOffset(24, 18), Size = UDim2.new(0.65, -24, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = it.isCash and T.Muted or (pnl >= 0 and T.Green or T.Red), Text = it.isCash and "Saldo tunai siap trading" or ("%s unit • %s (%+.1f%%)"):format(F.formatQty(it.qty), F.maskOr((pnl >= 0 and "+" or "") .. F.formatRp(pnl)), pct), Parent = row })
		New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, it.isCash and -10 or -62, 0.5, 0), Size = UDim2.fromOffset(96, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Text, Text = F.maskOr(F.formatRp(it.val)), Parent = row })
		if not it.isCash then
			local sb = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(48, 22), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "JUAL", Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
			sb.MouseButton1Click:Connect(function()
				task.spawn(function()
					local ok, msg = F.executeSellUnit(it.id, it.qty, true, "Portofolio")
					F.notify("FLOP Sell", ok and ("Jual 100% " .. it.id .. " OK!") or tostring(msg), 3)
					if ST.alive then F.refreshAllUI() end
				end)
			end)
		end
	end
	UI.walletBalanceLbl.Text = ("Dompet Uang: %s\nSaldo FLOP: %s"):format(F.maskOr(F.formatRp(F.getWalletUang())), F.maskOr(F.formatRp(kpi.saldo)))
end

function F.refreshRiwayatAndSultan()
	for _, ch in ipairs(UI.historyScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
	local riw = (ST.akunData and ST.akunData.riwayat) or {}
	if #riw == 0 then
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = T.Muted, Text = "Belum ada riwayat transaksi.", Parent = UI.historyScroll })
	else
		for i, tx in ipairs(riw) do
			local row = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = UI.historyScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
			local j = tx.j or "?"
			local title = (j == "beli" and ("Beli " .. tostring(tx.id))) or (j == "jual" and ("Jual " .. tostring(tx.id))) or (j == "isi" and "Top Up Saldo") or (j == "tarik" and "Withdraw Dompet") or (j == "kerja" and "Upah Kerja") or tostring(j)
			local sub = F.formatRelTime(tx.t)
			if tx.q and tx.h then sub = ("%s @ %s • %s"):format(F.formatQty(tx.q), F.formatRp(tx.h), sub) end
			local isIn = (j == "jual" or j == "isi" or j == "kerja")
			New("TextLabel", { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(0.62, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title, Parent = row })
			New("TextLabel", { Position = UDim2.fromOffset(8, 17), Size = UDim2.new(0.65, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = sub, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(98, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = isIn and T.Green or T.Text, Text = F.maskOr((isIn and "+" or "-") .. F.formatRp(tx.rp or 0)), Parent = row })
		end
	end

	for _, ch in ipairs(UI.beritaScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
	if #ST.beritaList == 0 then
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = T.Muted, Text = "Belum ada berita pasar.", Parent = UI.beritaScroll })
	else
		for i, b in ipairs(ST.beritaList) do
			local meta = ST.ASET_BY_ID[b.id]
			if meta then
				local btn = New("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Text = "", Parent = UI.beritaScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
				local up = (b.a or 0) > 0
				local alasan = ST.BeritaData and ST.BeritaData.alasan and ST.BeritaData.alasan(b) or ""
				New("TextLabel", { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = up and T.Green or T.Red, Text = ("%s (%s) %s%.1f%%"):format(b.id, meta.nama, up and "+" or "-", math.abs(b.p or 0)), Parent = btn })
				New("TextLabel", { Position = UDim2.fromOffset(8, 17), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = alasan, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
				btn.MouseButton1Click:Connect(function() ST.selectedAsset = b.id; F.switchPage("market"); F.refreshAllUI() end)
			end
		end
	end

	for _, ch in ipairs(UI.sultanScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
	local board = F.readSultanBoard()
	if #board == 0 then
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = T.Muted, Text = "Papan Sultan belum termuat.", Parent = UI.sultanScroll })
	else
		for i, r in ipairs(board) do
			local isMe = (r.id == S.LocalPlayer.UserId)
			local f = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = isMe and T.Lime or T.CardSoft, BackgroundTransparency = isMe and 0.78 or 0.55, BorderSizePixel = 0, Parent = UI.sultanScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
			New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = isMe and T.Lime or T.Text, Text = ("#%d %s"):format(i, tostring(r.nama or "?")), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
			New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0.40, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Green, Text = "+" .. F.formatRp(r.nilai or 0), Parent = f })
		end
	end
end

function F.refreshAllUI()
	if not UI.gui or not UI.gui.Parent then return end
	local kpi = F.computeKPIs()
	local _, myRank = F.readSultanBoard()

	UI.kpiTotalVal.Text = F.maskOr(F.formatRp(kpi.totalVal))
	UI.kpiTotalSub.Text = "Modal masuk: " .. F.maskOr(F.formatRp(kpi.masuk))
	UI.kpiTunaiVal.Text = F.maskOr(F.formatRp(kpi.saldo))
	UI.kpiTunaiSub.Text = "Dompet: " .. F.maskOr(F.formatRp(F.getWalletUang()))
	UI.kpiAsetVal.Text  = F.maskOr(F.formatRp(kpi.assetVal))
	UI.kpiAsetSub.Text  = kpi.posCount .. " posisi aktif"
	UI.kpiPnl12Val.Text = F.maskOr((kpi.pnl12h >= 0 and "+" or "") .. F.formatRp(kpi.pnl12h))
	UI.kpiPnl12Val.TextColor3 = kpi.pnl12h >= 0 and T.Green or T.Red
	UI.kpiPnl12Sub.Text = ("%+.2f%% (12 jam)"):format(kpi.pnl12hPct)
	UI.kpiPnl12Sub.TextColor3 = UI.kpiPnl12Val.TextColor3
	UI.kpiNetVal.Text   = F.maskOr((kpi.netProfit >= 0 and "+" or "") .. F.formatRp(kpi.netProfit))
	UI.kpiNetVal.TextColor3 = kpi.netProfit >= 0 and T.Lime or T.Red
	UI.kpiNetSub.Text   = ("%+.2f%% • Rank %s"):format(kpi.netPct, myRank and ("#" .. myRank) or "-")

	for fn, b in pairs(UI.filterBtns) do
		local on = (fn == ST.activeFilter)
		b.BackgroundColor3 = on and T.Lime or T.Card
		b.TextColor3 = on and T.Ink or T.Text
	end
	for sn, b in pairs(UI.sortBtns) do
		local on = (sn == ST.activeSort)
		b.BackgroundColor3 = on and T.Cyan or T.CardSoft
		b.TextColor3 = on and T.Ink or T.Text
	end

	for _, ch in ipairs(UI.assetScroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
	local list = {}
	for _, a in ipairs(F.getActiveAssets()) do
		local owned = (ST.akunData and ST.akunData.aset and ST.akunData.aset[a.id]) or 0
		if ST.activeFilter == "All" or (ST.activeFilter == "Own" and owned > 0) or a.jenis == ST.activeFilter then
			table.insert(list, a)
		end
	end
	table.sort(list, function(a, b)
		local ia, ib = ST.analysisById[a.id], ST.analysisById[b.id]
		if ST.activeSort == "12H" then return (ia and ia.chg12h or -999) > (ib and ib.chg12h or -999)
		elseif ST.activeSort == "Z" then return (ia and ia.zScore or 999) < (ib and ib.zScore or 999)
		elseif ST.activeSort == "OWN" then
			local qa = (ST.akunData and ST.akunData.aset and ST.akunData.aset[a.id]) or 0
			local qb = (ST.akunData and ST.akunData.aset and ST.akunData.aset[b.id]) or 0
			return (qa * (ia and ia.price or 0)) > (qb * (ib and ib.price or 0))
		end
		return (ia and ia.confidence or 0) > (ib and ib.confidence or 0)
	end)

	for idx, a in ipairs(list) do
		local info = ST.analysisById[a.id]
		local isSel = (a.id == ST.selectedAsset)
		local row = New("TextButton", {
			LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = isSel and Color3.fromRGB(40, 56, 98) or T.CardSoft,
			BackgroundTransparency = isSel and 0.12 or 0.45, BorderSizePixel = 0, Text = "", Parent = UI.assetScroll,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIStroke", { Thickness = 1, Color = isSel and T.Lime or T.Stroke, Transparency = isSel and 0.2 or 0.82 }) })
		New("Frame", { Position = UDim2.fromOffset(6, 14), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = ASSET_COLORS[a.id] or T.Lime, BorderSizePixel = 0, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		New("TextLabel", { Position = UDim2.fromOffset(20, 3), Size = UDim2.new(0.55, -16, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = a.id .. "  " .. F.formatRp(info and info.price or 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local c12 = info and info.chg12h or 0
		New("TextLabel", { Position = UDim2.fromOffset(20, 20), Size = UDim2.new(0.68, -16, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = c12 >= 0 and T.Green or T.Red, Text = ("%+.1f%% • Z:%.1f • WR:%.0f%%"):format(c12, info and info.zScore or 0, info and info.winrate or 0), Parent = row })
		local sig = info and info.action or "HOLD"
		New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(54, 20), BackgroundColor3 = sig == "BUY" and T.Green or (sig == "SELL" and T.Red or T.Amber), BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = ("%s %d%%"):format(sig, info and info.confidence or 50), Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		row.MouseButton1Click:Connect(function() ST.selectedAsset = a.id; F.refreshAllUI() end)
	end

	local totQ, hitQ, totA, hitA = 0, 0, 0, 0
	for _, m in pairs(ST.memory.assets) do
		if m.stats then totQ += m.stats.total; hitQ += m.stats.correct end
		if m.aiStats then totA += m.aiStats.total; hitA += m.aiStats.correct end
	end
	local sI = ST.analysisById[ST.selectedAsset]
	local wT = sI and ("[OU:%.2f Mom:%.2f RSI:%.2f Pat:%.2f News:%.2f]"):format(sI.weights[1] or 0, sI.weights[2] or 0, sI.weights[3] or 0, sI.weights[4] or 0, sI.weights[5] or 0) or "-"
	UI.learnSummaryLbl.Text = ("ONLINE LEARNING ENGINE\n• Quant Global WR: %.1f%% (%d/%d tick)\n• 9Router AI WR: %.1f%% (%d/%d verdict)\n• Bobot %s: %s"):format(totQ > 0 and (hitQ / totQ * 100) or 0, hitQ, totQ, totA > 0 and (hitA / totA * 100) or 0, hitA, totA, ST.selectedAsset, wT)
	UI.logBox.Text = #ST.activityLogs > 0 and table.concat(ST.activityLogs, "\n", 1, math.min(14, #ST.activityLogs)) or "Terminal siap..."

	F.refreshDetail()
	F.refreshPorto(kpi)
	F.refreshRiwayatAndSultan()
end

------------------- ACTIONS & LIFECYCLE -------------------
function F.fetchAiSync(assetId)
	if ST.aiBusy then return nil end
	ST.aiBusy = true
	UI.btnAskOne.Text = "Analyzing " .. assetId .. "..."
	local v, err = F.query9Router(assetId)
	ST.aiBusy = false
	UI.btnAskOne.Text = "Ask 9Router AI (Aset Ini)"
	if v then
		ST.aiVerdictById[assetId] = v
		local mem = F.getAssetMem(assetId)
		mem.lastAi = { jam = ST.currentJam, price = F.getAssetPrice(assetId) or 0, direction = v.direction }
		F.saveMemory()
		F.pushLog(("AI [%s] %s -> %s %d%%"):format(v.model, assetId, v.action, v.confidence))
		if C.webhookOnAi and v.confidence >= C.minConfidence and v.action ~= "HOLD" then
			local col = v.action == "BUY" and 3066993 or 15158332
			task.spawn(F.sendDiscord, ("AI SIGNAL: %s %s (%d%%)"):format(v.action, assetId, v.confidence), v.reason, col, {
				{ name = "Harga", value = F.formatRp(F.getAssetPrice(assetId) or 0), inline = true },
				{ name = "Model", value = v.model, inline = true },
				{ name = "TP / SL", value = ("+%.1f%% / -%.1f%%"):format(v.targetPct, v.stopPct), inline = true },
			})
		end
	else
		F.pushLog("9Router err (" .. assetId .. "): " .. tostring(err))
		F.notify("9Router Error", tostring(err), 4)
	end
	if ST.alive then F.refreshAllUI() end
	return v
end

function F.applyConfig()
	C.baseUrl    = F.trim(UI.cfgUrlBox.Text)
	C.apiKey     = F.trim(UI.cfgKeyBox.Text)
	C.webhookUrl = F.trim(UI.cfgHookBox.Text)
	local models = {}
	for part in string.gmatch(UI.cfgModelBox.Text, "[^,]+") do
		local m = F.trim(part)
		if m ~= "" then table.insert(models, m) end
	end
	if #models > 0 then C.models = models end
	local bVal = tonumber(UI.cfgBlurBox.Text)
	if bVal then
		C.glassBlur = math.clamp(math.floor(bVal), 0, 20)
		if UI.blur then UI.blur.Size = C.glassBlur end
	end
	local ok = F.saveConfig()
	UI.cfgStatusLbl.Text = (ok and "Tersimpan: " .. CONFIG_FILE or "Aktif di RAM") .. " | Chain: " .. table.concat(C.models, " -> ")
	F.pushLog("Config 9Router & Discord disimpan.")
	F.notify("FLOP AI", "Config disimpan.", 3)
end

function F.cleanup()
	ST.alive = false
	for _, c in ipairs(ST.conns) do pcall(function() c:Disconnect() end) end
	ST.conns = {}
	F.saveMemory()
	if UI.blur and UI.blur.Parent then UI.blur:Destroy() end
	if UI.gui and UI.gui.Parent then UI.gui:Destroy() end
	_G.__FlopAIStandaloneCleanup = nil
end

function F.bindActions()
	UI.btnAskOne.MouseButton1Click:Connect(function()
		task.spawn(function()
			local v = F.fetchAiSync(ST.selectedAsset)
			if v then F.notify("9Router (" .. v.model .. ")", ("%s: %s (%d%%)\n%s"):format(ST.selectedAsset, v.action, v.confidence, v.reason), 5) end
		end)
	end)
	UI.btnScanTop3.MouseButton1Click:Connect(function()
		if ST.aiBusy then F.notify("FLOP AI", "Scan AI sedang berjalan..."); return end
		task.spawn(function()
			local cands = {}
			for _, a in ipairs(F.getActiveAssets()) do
				if not (C.skipValas and a.jenis == "Valas") and ST.analysisById[a.id] then table.insert(cands, ST.analysisById[a.id]) end
			end
			table.sort(cands, function(a, b) return a.confidence > b.confidence end)
			for i = 1, math.min(3, #cands) do
				if not ST.alive then break end
				F.fetchAiSync(cands[i].id)
				task.wait(0.4)
			end
			F.notify("FLOP AI", "Scan Top 3 selesai!", 4)
		end)
	end)
	UI.btnExecOrder.MouseButton1Click:Connect(function()
		task.spawn(function()
			local ok, msg
			if ST.orderMode == "beli" then
				ok, msg = F.executeBuy(ST.selectedAsset, ST.orderNominalRp, "Manual")
			else
				local _, sp = F.getBuySellPrice(ST.selectedAsset)
				ok, msg = F.executeSellUnit(ST.selectedAsset, (sp and sp > 0) and (ST.orderNominalRp / sp) or 0, ST.sellAllFlag, "Manual")
			end
			F.notify("FLOP Order", ok and (ST.orderMode:upper() .. " " .. ST.selectedAsset .. " sukses!") or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	UI.btnPanicSell.MouseButton1Click:Connect(function()
		task.spawn(function()
			F.refreshAkun()
			local sold = 0
			for id, qty in pairs((ST.akunData and ST.akunData.aset) or {}) do
				if type(qty) == "number" and qty > 0 then
					if F.executeSellUnit(id, qty, true, "Panic Sell") then sold += 1 end
					task.wait(0.3)
				end
			end
			F.notify("FLOP Panic Sell", "Terjual " .. sold .. " aset.", 4)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	UI.btnTopUp.MouseButton1Click:Connect(function()
		task.spawn(function()
			local rp = tonumber(UI.walletBox.Text:gsub("%D", "")) or 0
			local ok, msg = F.executeWallet("isi", rp)
			F.notify("FLOP Top Up", ok and ("+" .. F.formatRp(rp) .. " masuk FLOP!") or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	UI.btnWithdraw.MouseButton1Click:Connect(function()
		task.spawn(function()
			local rp = tonumber(UI.walletBox.Text:gsub("%D", "")) or 0
			local ok, msg = F.executeWallet("tarik", rp)
			F.notify("FLOP Withdraw", ok and (F.formatRp(rp) .. " kembali ke dompet!") or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	UI.btnSaveCfg.MouseButton1Click:Connect(F.applyConfig)
	UI.btnTest9R.MouseButton1Click:Connect(function()
		F.applyConfig()
		task.spawn(function()
			local v = F.fetchAiSync(ST.selectedAsset)
			if v then F.notify("9Router OK (" .. v.model .. ")", ("%s -> %s (%d%%)"):format(ST.selectedAsset, v.action, v.confidence), 4) end
		end)
	end)
	UI.btnTestHook.MouseButton1Click:Connect(function()
		F.applyConfig()
		task.spawn(function()
			local kpi = F.computeKPIs()
			local ok, msg = F.sendDiscord("TEST CONNECTION — FLOP AI TERMINAL", "Webhook Discord **Trading Notifier** aktif dan terhubung!", 5763719, {
				{ name = "Total Nilai Aset", value = F.formatRp(kpi.totalVal), inline = true },
				{ name = "Tunai FLOP", value = F.formatRp(kpi.saldo), inline = true },
				{ name = "Untung Bersih", value = F.formatRp(kpi.netProfit), inline = true },
			})
			F.notify("Discord Webhook", ok and "Test webhook terkirim!" or ("Gagal: " .. tostring(msg)), 4)
			F.pushLog("Test Webhook: " .. (ok and "OK" or tostring(msg)))
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	UI.btnResetLearn.MouseButton1Click:Connect(function()
		ST.memory = { version = 1, assets = {} }
		F.saveMemory()
		F.evaluateAll(false)
		F.pushLog("Memori belajar di-reset.")
		F.refreshAllUI()
	end)
	UI.btnRefresh.MouseButton1Click:Connect(function()
		task.spawn(function() F.refreshAkun(); F.readMarketSnapshot(); F.evaluateAll(false); if ST.alive then F.refreshAllUI() end end)
	end)
	UI.btnMask.MouseButton1Click:Connect(function()
		ST.hideBalance = not ST.hideBalance
		UI.btnMask.Text = ST.hideBalance and "SHOW Rp" or "HIDE Rp"
		F.refreshAllUI()
	end)
	local function setVis(vis)
		ST.panelVisible = vis
		UI.mainWin.Visible = vis
		if UI.blur then UI.blur.Enabled = vis and (C.glassBlur > 0) end
	end
	UI.btnHide.MouseButton1Click:Connect(function() setVis(false) end)
	UI.dockBtn.MouseButton1Click:Connect(function() setVis(not ST.panelVisible) end)
	UI.btnClose.MouseButton1Click:Connect(F.cleanup)
end

function F.onMarketTick(forceNew)
	if not ST.alive then return end
	local jam = F.readMarketSnapshot()
	local isNew = forceNew or (ST.lastProcessedJam > 0 and jam > ST.lastProcessedJam)
	ST.lastProcessedJam = jam

	F.evaluateAll(isNew)
	if not ST.analysisById[ST.selectedAsset] then
		local act = F.getActiveAssets()
		if act[1] then ST.selectedAsset = act[1].id end
	end
	F.refreshAllUI()

	if isNew then
		F.pushLog("Tick #" .. tostring(jam) .. " -> Quant & AI WR dievaluasi.")
		task.spawn(function()
			if C.autoAiOnTick and F.trim(C.apiKey) ~= "" then F.fetchAiSync(ST.selectedAsset) end
			if C.autoTrade then F.runAutoTrade(); if ST.alive then F.refreshAllUI() end end
		end)
	end
end

------------------- BOOT SEQUENCE (UI FIRST, ASYNC DATA) -------------------
F.loadConfig()
F.loadMemory()
_G.__FlopAIStandaloneCleanup = F.cleanup

local okBuild, errBuild = pcall(F.buildUI)
if not okBuild then
	warn("[FlopAI] Build UI gagal:", errBuild)
	F.notify("FlopAI Error", tostring(errBuild), 6)
	return
end

print("[FlopAI] Glassmorphism Terminal loaded successfully!")
F.notify("FLOP AI Terminal", "UI Glassmorphism aktif! Klik tab 9Router & Discord untuk setup.", 4)

task.spawn(function()
	F.initGameRefs()

	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopJam"):Connect(function() F.onMarketTick(true) end)
	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopHarga"):Connect(function() F.onMarketTick(false) end)
	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopBerita"):Connect(function()
		F.readMarketSnapshot()
		F.evaluateAll(false)
		if C.webhookOnNews and #ST.beritaList > 0 then
			local top = ST.beritaList[1]
			local sig = tostring(top.id) .. ":" .. tostring(top.n)
			if sig ~= ST.lastNewsSig and math.abs(tonumber(top.p) or 0) >= 8 then
				ST.lastNewsSig = sig
				local alasan = ST.BeritaData and ST.BeritaData.alasan and ST.BeritaData.alasan(top) or ""
				local up = (top.a or 0) > 0
				task.spawn(F.sendDiscord, ("BERITA PASAR: %s %s%.1f%%"):format(tostring(top.id), up and "+" or "-", math.abs(top.p or 0)), alasan, up and 3066993 or 15158332)
			end
		end
		if ST.alive then F.refreshAllUI() end
	end)
	if ST.PeringkatTrader then
		ST.conns[#ST.conns + 1] = ST.PeringkatTrader.Changed:Connect(function() if ST.alive then F.refreshRiwayatAndSultan() end end)
	end

	F.refreshAkun()
	F.onMarketTick(false)
	F.pushLog("Terminal siap. Webhook Trading Notifier aktif.")
	if ST.alive then F.refreshAllUI() end

	while ST.alive do
		task.wait(1)
		if not ST.alive then break end
		local sisa = F.getSisaDetik()
		tw(UI.tickBarFill, 0.35, { Size = UDim2.fromScale(math.clamp(sisa / 60, 0, 1), 1) })
		UI.subTitleLbl.Text = ("Tick #%d • Harga baru %02ds • AI: %s"):format(ST.currentJam, sisa, ST.activeModelStr)
		UI.dockLabel.Text   = ("FLOP AI • %02ds"):format(sisa)
	end
end)
