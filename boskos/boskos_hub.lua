--==========================================================
--  boskos_hub.lua (v2.6 — AXAHUB STANDALONE: SIMULATOR BOS KOS)
--  PlaceId Target: 80903798759215 (Simulator Bos Kos / Juragan Kost Simulator, Ver 76)
--  100% Berbasis Dump Nyata (27 Modul Shared + liveState + Client.Main Protocol Verified):
--    + AUTO GESEK KARTU & TAHAN PIN (DEFAULT ON • 100% GUI, 0 tebakan remote Pay): gesek kartu ke bawah mulus adaptif (auto-koreksi TERLALU CEPAT/LAMBAT) + tahan tombol "TAHAN: TUTUP MATA" sampai PIN selesai!
--    + AUTO MINIGAME REPAIR (DEFAULT ON): otomatis selesaikan SEMUA 8 minigame perbaikan (Perbaiki Pipa, Ganti Lampu, Kabel, Pompa Toilet, Kecoa, Dipan, Kunci, WiFi) (>=1.25s) + tutup "Nanti" bersih!
--    + AUTO PERBAIKI KERUSAKAN (DEFAULT ON) + AUTO-TP KORIDOR + AUTO-KLIK PROMPT "PERBAIKI"
--    + AUTO TP + TAGIH SEWA (SESUAI TP): klik Kamar Tagih / R<id>•TAGIH atau toggle -> TP depan pintu + klik prompt "Tagih" otomatis!
--    + LIVE SCANNER ANTI-PENIPU (HUD Pasif, 0 remote): deteksi FOTOKOPI, TYPO PENGHUMI, LAMBANG PALSU, KTP/UANG UV, Cerita Odd + info MinTime resmi!
--    + Quick-TP Prioritas + Multi-Lot ROI 2X + Parkiran ROI + Standar AXAHUB V3 (PlayerGui, .Activated, Blue-Cyan Light/Dark, 6 Font, <200 locals, Tanpa Anti-AFK)
--==========================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local S = {
	Players     = game:GetService("Players"),
	RS          = game:GetService("ReplicatedStorage"),
	RunService  = game:GetService("RunService"),
	UIS         = game:GetService("UserInputService"),
	GuiService  = game:GetService("GuiService"),
	HttpService = game:GetService("HttpService"),
	StarterGui  = game:GetService("StarterGui"),
	VIM         = select(2, pcall(game.GetService, game, "VirtualInputManager")),
}
if typeof(S.VIM) ~= "Instance" then S.VIM = nil end
S.LocalPlayer = S.Players.LocalPlayer or S.Players.PlayerAdded:Wait()

local CONFIG_DIR      = "AxaHub"
local CONFIG_PATH     = "AxaHub/boskos_config.json"
local PROTO_DIR       = "AxaHub/BosKos_Protocol"
local TARGET_PLACE_ID = 80903798759215
local HAS_FIREPROMPT  = typeof(fireproximityprompt) == "function"

local C = {
	configVer          = 26,
	uiTheme            = "light",   -- "light" (Blue-Cyan Soft Light) | "dark" (Blue-Cyan Soft Dark)
	uiFont             = "fredoka", -- "fredoka" | "gotham" | "nunito" | "ubuntu" | "source" | "code"
	autoPayCard        = true,      -- DEFAULT ON: Pure-GUI Auto Gesek Kartu ke bawah + Auto Tahan "TAHAN: TUTUP MATA" (0 tebakan remote Pay!)
	autoMinigameRepair = true,      -- DEFAULT ON: otomatis selesaikan semua 8 minigame RepairScreen (Pipa/Lampu/Kabel/Toilet/Kecoa/Dipan/Kunci/WiFi)
	autoRepair         = true,      -- DEFAULT ON: otomatis perbaiki kamar rusak (Auto-TP pintu + RepairStart -> >=1.25s -> Repair)
	autoTpAction       = true,      -- DEFAULT ON: otomatis TP ke depan pintu kamar/sampah agar lolos cek jarak server lalu kembali
	scamDetector       = true,      -- DEFAULT ON: Passive read-only HUD Scanner di PayScreen & CheckScreen (0 remote)
	autoTpTagih        = false,     -- Otomatis TP ke kamar jatuh tempo + picu prompt "Tagih" (jeda saat PayScreen/Receipt terbuka)
	autoPrompt         = false,
	autoTpTrash        = false,
	autoBuyRoom        = false,
	autoClean          = false,
	autoHangout        = false,
	autoEvict          = false,
	autoCatch          = false,
	buyLot             = 1,
	repairDelay        = 1.25,      -- Shared.Config.Balance.MinTime.Repair = 1.0s (wajib >= 1.15s)
	promptRange        = 22,
	promptDelay        = 0.25,
}

local THEMES = {
	dark = {
		BgDeep   = Color3.fromRGB(14, 30, 52),
		Glass    = Color3.fromRGB(20, 44, 74),
		Card     = Color3.fromRGB(26, 56, 92),
		CardSoft = Color3.fromRGB(36, 74, 118),
		Stroke   = Color3.fromRGB(98, 214, 255),
		Text     = Color3.fromRGB(242, 250, 255),
		Muted    = Color3.fromRGB(172, 214, 242),
		Lime     = Color3.fromRGB(96, 224, 255),
		Cyan     = Color3.fromRGB(142, 236, 255),
		Green    = Color3.fromRGB(68, 224, 168),
		Red      = Color3.fromRGB(252, 128, 128),
		Amber    = Color3.fromRGB(253, 204, 64),
		Ink      = Color3.fromRGB(10, 24, 44),
		CodeBg   = Color3.fromRGB(16, 36, 62),
		CodeText = Color3.fromRGB(206, 240, 255),
	},
	light = {
		BgDeep   = Color3.fromRGB(224, 242, 254),
		Glass    = Color3.fromRGB(238, 248, 255),
		Card     = Color3.fromRGB(255, 255, 255),
		CardSoft = Color3.fromRGB(206, 234, 252),
		Stroke   = Color3.fromRGB(96, 182, 236),
		Text     = Color3.fromRGB(12, 30, 56),
		Muted    = Color3.fromRGB(48, 82, 118),
		Lime     = Color3.fromRGB(2, 110, 174),
		Cyan     = Color3.fromRGB(3, 105, 161),
		Green    = Color3.fromRGB(5, 150, 105),
		Red      = Color3.fromRGB(220, 38, 38),
		Amber    = Color3.fromRGB(180, 83, 9),
		Ink      = Color3.fromRGB(255, 255, 255),
		CodeBg   = Color3.fromRGB(218, 238, 252),
		CodeText = Color3.fromRGB(14, 40, 72),
	},
}

local FONT_PRESETS = {
	fredoka = { label = "Fredoka",  bold = Enum.Font.FredokaOne,     regular = Enum.Font.Nunito,     mono = Enum.Font.Code },
	gotham  = { label = "Gotham",   bold = Enum.Font.GothamBlack,    regular = Enum.Font.Gotham,     mono = Enum.Font.Code },
	nunito  = { label = "Nunito",   bold = Enum.Font.Nunito,         regular = Enum.Font.Nunito,     mono = Enum.Font.Code },
	ubuntu  = { label = "Ubuntu",   bold = Enum.Font.Ubuntu,         regular = Enum.Font.Ubuntu,     mono = Enum.Font.Code },
	source  = { label = "Source",   bold = Enum.Font.SourceSansBold, regular = Enum.Font.SourceSans, mono = Enum.Font.Code },
	code    = { label = "Mono Pro", bold = Enum.Font.RobotoMono,     regular = Enum.Font.RobotoMono, mono = Enum.Font.RobotoMono },
}

-- Fallback katalog resmi dari BK_GameData.json (Ver 76); otomatis di-override oleh live require() bila tersedia
local FALLBACK_ITEMS = {
	{ Key = "Kasur",     Label = "Kasur",        Levels = { { Cost = 0, Rent = 0, Name = "Kasur Lantai" }, { Cost = 200000, Rent = 50000, Name = "Dipan Kayu" }, { Cost = 1200000, Rent = 150000, Name = "Springbed" }, { Cost = 5000000, Rent = 400000, Name = "Kasur Sultan" } } },
	{ Key = "Lemari",    Label = "Lemari",       Levels = { { Cost = 150000, Rent = 50000, Name = "Lemari Plastik" }, { Cost = 700000, Rent = 100000, Name = "Lemari Kayu" }, { Cost = 2500000, Rent = 200000, Name = "Lemari Cermin" } } },
	{ Key = "Meja",      Label = "Meja",         Levels = { { Cost = 150000, Rent = 50000, Name = "Meja Lipat" }, { Cost = 700000, Rent = 100000, Name = "Meja Belajar" }, { Cost = 2500000, Rent = 200000, Name = "Meja Kerja" } } },
	{ Key = "Pendingin", Label = "Pendingin",    Levels = { { Cost = 200000, Rent = 50000, Name = "Kipas Angin" }, { Cost = 1800000, Rent = 250000, Name = "AC" }, { Cost = 6000000, Rent = 450000, Name = "AC Sultan" } } },
	{ Key = "Mandi",     Label = "Kamar mandi",  Levels = { { Cost = 900000, Rent = 100000, Name = "Mandi Dalam" }, { Cost = 3500000, Rent = 250000, Name = "Shower" }, { Cost = 9000000, Rent = 450000, Name = "Bathtub" } } },
	{ Key = "Interior",  Label = "Cat & lantai", Levels = { { Cost = 300000, Rent = 50000, Name = "Keramik Putih" }, { Cost = 1500000, Rent = 150000, Name = "Lantai Kayu" }, { Cost = 5000000, Rent = 350000, Name = "Marmer Mewah" } } },
	{ Key = "Eksterior", Label = "Bagian luar",  Levels = { { Cost = 800000, Rent = 100000, Name = "Semi Modern" }, { Cost = 3000000, Rent = 250000, Name = "Modern" }, { Cost = 9000000, Rent = 500000, Name = "Mewah" } } },
}

local FALLBACK_FACILITIES = {
	{ Key = "Jemuran",    Label = "Jemuran",             Cost = 400000,   Bonus = 0.03 },
	{ Key = "KamarMandi", Label = "Kamar Mandi Bersama", Cost = 900000,   Bonus = 0.04 },
	{ Key = "Wifi",       Label = "WiFi Kencang",        Cost = 1500000,  Bonus = 0.07 },
	{ Key = "CCTV",       Label = "CCTV (Anti Penipu)",  Cost = 2500000,  Bonus = 0.00 },
	{ Key = "Dapur",      Label = "Dapur Bersama",       Cost = 3500000,  Bonus = 0.10 },
	{ Key = "Lift",       Label = "Lift",                Cost = 18000000, Bonus = 0.08 },
}

local FALLBACK_STAFF = {
	Kebersihan  = { Label = "Petugas Bersih", Cost = 800000,  Salary = 30000 },
	Satpam      = { Label = "Satpam",         Cost = 1500000, Salary = 40000 },
	Penjaga     = { Label = "Penagih Sewa",   Cost = 2500000, Salary = 50000 },
	Tukang      = { Label = "Tukang Servis",  Cost = 3500000, Salary = 60000 },
	Resepsionis = { Label = "Resepsionis",    Cost = 5000000, Salary = 70000 },
}

local FALLBACK_LAYOUT = {
	Hub = Vector3.new(0.8, 3, -1.8), Gate = Vector3.new(0, 3, 6),
	Gazebo = Vector3.new(20, 3, 24.5), Lift = Vector3.new(27.4, 3, 94.2),
	Dump = Vector3.new(24, 3, -4), Rack = Vector3.new(15.2, 3, 14.6),
	Kitchen = Vector3.new(-5, 3, 103), RoofY = 44, FloorY = { 1, 13, 25 },
}

local FALLBACK_OPEN_COST = {
	[1] = 0, [2] = 300000, [3] = 500000, [4] = 900000, [5] = 1300000, [6] = 1800000,
	[7] = 2400000, [8] = 3200000, [9] = 7000000, [10] = 8500000, [11] = 10000000,
	[12] = 12000000, [13] = 14000000, [14] = 17000000, [15] = 20000000, [16] = 25000000,
}

local T = {}
for k, v in pairs(THEMES.light) do T[k] = v end

local ST = {
	alive              = true,
	activeTab          = "home",
	conns              = {},
	logs               = {},
	promptSet          = {},
	promptCount        = 0,
	promptFired        = 0,
	lastPromptAction   = 0,
	lastTrashTp        = 0,
	-- Verified RPC & live server state (Client.Main protocol)
	KostRequest        = nil,
	KostChanged        = nil,
	cfgRooms           = nil,
	cfgStaff           = nil,
	cfgLayout          = nil,
	cfgBalance         = nil,
	cfgApplicants      = nil,
	cfgImages          = nil,
	oddPhrases         = {},
	srvState           = nil,
	rpcBusy            = false,
	lastRpcStep        = 0,
	lastBuyRoomTs      = 0,
	lastScamScan       = 0,
	lastPerbaikiFire   = 0,
	lastTagihStep      = 0,
	lastModalOpen      = false,
	lastModalClosedAt  = 0,
	repairScreenAt     = 0,
	handledRepairScr   = nil,
	payCardBusy        = false,
	payScreenSeenAt    = 0,
	lastCardTryAt      = 0,
	cardSwipeDur       = 0.58,
	cardAttempts       = 0,
	lastCardScreen     = nil,
	repairCooldown     = {},
	cleanCooldown      = {},
	tagihCooldown      = {},
	lastHangoutById    = {},
	lastRoomBtnSig     = "",
	changedEvents      = {},
	lastChangedSummary = "Menunggu event KostChanged dari server...",
	lastSnapshot       = nil,
}

local UI = {
	navBtns    = {},
	pages      = {},
	toggles    = {},
	themeNodes = {},
	fontNodes  = {},
	themeBtns  = {},
	fontBtns   = {},
	rangeBtns       = {},
	lotBtns         = {},
	repairDelayBtns = {},
}

local F = {}

------------------- CLEANUP INSTANCE LAMA -------------------
if _G.__BosKosHubCleanup then pcall(_G.__BosKosHubCleanup) end
if getgenv and getgenv().__BK_HUB then pcall(getgenv().__BK_HUB.destroy) end
pcall(function()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui") or S.LocalPlayer:FindFirstChild("PlayerGui")
	local old = pg and pg:FindFirstChild("BosKos_Hub")
	if old then old:Destroy() end
end)

------------------- UTILITIES & CONFIG -------------------
function F.track(c) table.insert(ST.conns, c); return c end

function F.notify(title, text, dur)
	pcall(function()
		S.StarterGui:SetCore("SendNotification", { Title = title, Text = tostring(text), Duration = dur or 3.5 })
	end)
end

function F.formatRp(n)
	n = tonumber(n) or 0
	local sign = n < 0 and "-" or ""
	local a = math.abs(n)
	if a >= 1e9 then return sign .. ("Rp%.2fM"):format(a / 1e9):gsub("%.00M", "M")
	elseif a >= 1e6 then return sign .. ("Rp%.2fJT"):format(a / 1e6):gsub("%.00JT", "JT")
	elseif a >= 1e3 then return sign .. ("Rp%.0fRB"):format(a / 1e3)
	end
	return sign .. "Rp" .. tostring(math.floor(a + 0.5))
end

function F.pushLog(msg)
	local line = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
	table.insert(ST.logs, 1, line)
	while #ST.logs > 60 do table.remove(ST.logs) end
	if UI.logLbl and UI.logLbl.Parent then
		UI.logLbl.Text = table.concat(ST.logs, "\n", 1, math.min(11, #ST.logs))
	end
end

function F.ensureDir(path)
	if typeof(makefolder) ~= "function" then return end
	local acc = ""
	for part in string.gmatch(path, "[^/]+") do
		acc = (acc == "") and part or (acc .. "/" .. part)
		local exists = typeof(isfolder) == "function" and select(2, pcall(isfolder, acc)) == true
		if not exists then pcall(makefolder, acc) end
	end
end

function F.writeOutFile(dir, name, text)
	if typeof(writefile) ~= "function" then return false, "writefile tidak tersedia" end
	F.ensureDir(dir)
	local full = dir .. "/" .. name
	local ok, err = pcall(writefile, full, text)
	if ok then return true, full end
	local flat = "BK_" .. name
	local ok2, err2 = pcall(writefile, flat, text)
	if ok2 then return true, flat end
	return false, tostring(err) .. " | " .. tostring(err2)
end

function F.safeJson(val)
	local seen = {}
	local function san(v, depth)
		if depth > 6 then return tostring(v) end
		local tv = typeof(v)
		if tv == "string" or tv == "boolean" then return v
		elseif tv == "number" then return (v ~= v or math.abs(v) == math.huge) and 0 or v
		elseif tv == "table" then
			if seen[v] then return "<cycle>" end
			seen[v] = true
			local out, cnt = {}, 0
			pcall(function()
				for k, x in pairs(v) do
					cnt += 1
					if cnt > 250 then break end
					local tk = typeof(k)
					if tk == "string" or tk == "number" then
						local sv = san(x, depth + 1)
						if sv ~= nil then out[tostring(k)] = sv end
					end
				end
			end)
			seen[v] = nil
			return out
		elseif tv == "Vector3" then return { x = v.X, y = v.Y, z = v.Z }
		elseif tv == "CFrame" then local p = v.Position; return { x = p.X, y = p.Y, z = p.Z }
		elseif tv == "function" then return nil
		else return tostring(v) end
	end
	local ok, enc = pcall(function() return S.HttpService:JSONEncode(san(val, 0)) end)
	return ok and enc or "{}"
end

function F.saveConfig()
	if typeof(writefile) ~= "function" then return end
	pcall(function()
		F.ensureDir(CONFIG_DIR)
		writefile(CONFIG_PATH, S.HttpService:JSONEncode(C))
	end)
end

function F.loadConfig()
	if typeof(readfile) ~= "function" then return end
	local ok, raw = pcall(readfile, CONFIG_PATH)
	if not ok or type(raw) ~= "string" or #raw == 0 then return end
	local okJ, data = pcall(function() return S.HttpService:JSONDecode(raw) end)
	if not okJ or type(data) ~= "table" then return end
	if data.uiTheme == "light" or data.uiTheme == "dark" then C.uiTheme = data.uiTheme end
	if type(data.uiFont) == "string" and FONT_PRESETS[data.uiFont] then C.uiFont = data.uiFont end
	if type(data.promptRange) == "number" then C.promptRange = math.clamp(math.floor(data.promptRange), 8, 45) end
	if type(data.buyLot) == "number" then C.buyLot = math.clamp(math.floor(data.buyLot), 1, 9) end
	if data.repairDelay == 1.15 or data.repairDelay == 1.25 or data.repairDelay == 1.8 then C.repairDelay = data.repairDelay else C.repairDelay = 1.25 end
	if tonumber(data.configVer) and tonumber(data.configVer) >= 26 then
		if type(data.autoPayCard) == "boolean" then C.autoPayCard = data.autoPayCard end
		if type(data.autoMinigameRepair) == "boolean" then C.autoMinigameRepair = data.autoMinigameRepair end
		if type(data.autoRepair) == "boolean" then C.autoRepair = data.autoRepair end
	else
		-- Migrasi sekali ke v2.6 agar Auto Gesek Kartu, Auto Minigame & Auto Repair langsung DEFAULT ON!
		C.configVer = 26; C.autoPayCard = true; C.autoMinigameRepair = true; C.autoRepair = true
		F.saveConfig()
	end
	if type(data.autoTpAction) == "boolean" then C.autoTpAction = data.autoTpAction else C.autoTpAction = true end
	if type(data.scamDetector) == "boolean" then C.scamDetector = data.scamDetector else C.scamDetector = true end
	-- Toggle berisiko (buy/tp/prompt/evict/clean/tagih) mulai OFF saat reload demi keamanan
	C.autoPrompt = false; C.autoTpTrash = false; C.autoBuyRoom = false
	C.autoClean = false; C.autoHangout = false; C.autoTpTagih = false
	C.autoEvict = false; C.autoCatch = false
end

function F.getGuiParent()
	local okP, pg = pcall(function()
		return S.LocalPlayer:FindFirstChildOfClass("PlayerGui") or S.LocalPlayer:WaitForChild("PlayerGui", 10)
	end)
	if okP and typeof(pg) == "Instance" then return pg end
	if typeof(gethui) == "function" then
		local okH, h = pcall(gethui)
		if okH and typeof(h) == "Instance" then return h end
	end
	return S.LocalPlayer:WaitForChild("PlayerGui")
end

------------------- LIVE GAME DATA & KOST TELEMETRY (100% DARI DUMP) -------------------
function F.safeRequire(inst)
	if not inst or not inst:IsA("ModuleScript") then return nil end
	local ok, res = pcall(require, inst)
	return (ok and type(res) == "table") and res or nil
end

-- Merge incremental delta state persis seperti Client.Main (apply)
function F.applyServerState(delta)
	if type(delta) ~= "table" then return end
	local prev = (not delta.Full) and ST.srvState or nil
	local nextState = {}
	if prev then
		for k, v in pairs(prev) do nextState[k] = v end
	end
	for k, v in pairs(delta) do
		if k ~= "Rooms" and k ~= "Lots" then
			nextState[k] = v
		end
	end
	local roomsMap = {}
	if prev and type(prev.Rooms) == "table" then
		for id, rm in pairs(prev.Rooms) do roomsMap[id] = rm end
	end
	if type(delta.Rooms) == "table" then
		for _, rm in pairs(delta.Rooms) do
			if type(rm) == "table" and tonumber(rm.Id) then
				roomsMap[tonumber(rm.Id)] = rm
			end
		end
	end
	nextState.Rooms = roomsMap

	local lotsMap = {}
	if prev and type(prev.Lots) == "table" then
		for id, lt in pairs(prev.Lots) do lotsMap[id] = lt end
	end
	if type(delta.Lots) == "table" then
		for _, lt in pairs(delta.Lots) do
			if type(lt) == "table" and tonumber(lt.Id) then
				lotsMap[tonumber(lt.Id)] = lt
			end
		end
	end
	nextState.Lots = lotsMap
	ST.srvState = nextState
end

-- Panggil KostRequest:InvokeServer dengan mutex & sinkronisasi state otomatis
function F.invokeKost(action, payload)
	if not (ST.KostRequest and ST.KostRequest:IsA("RemoteFunction")) then
		return nil, "KostRequest tidak ditemukan"
	end
	local ok, res, delta = pcall(function()
		if payload ~= nil then
			return ST.KostRequest:InvokeServer(action, payload)
		end
		return ST.KostRequest:InvokeServer(action)
	end)
	if not ok then
		F.pushLog(("RPC %s gagal: %s"):format(tostring(action), tostring(res)))
		return nil, tostring(res)
	end
	if type(delta) == "table" then
		F.applyServerState(delta)
	elseif action == "State" and type(res) == "table" and (res.Rooms or res.Cash) then
		F.applyServerState(res)
	end
	return res, nil
end

function F.initGameBindings()
	ST.KostRequest = S.RS:FindFirstChild("KostRequest")
	ST.KostChanged = S.RS:FindFirstChild("KostChanged")
	local shared = S.RS:FindFirstChild("Shared")
	if shared then
		ST.cfgLayout = F.safeRequire(shared:FindFirstChild("KostLayout"))
		local cfgF = shared:FindFirstChild("Config")
		if cfgF then
			ST.cfgRooms      = F.safeRequire(cfgF:FindFirstChild("Rooms"))
			ST.cfgStaff      = F.safeRequire(cfgF:FindFirstChild("Staff"))
			ST.cfgBalance    = F.safeRequire(cfgF:FindFirstChild("Balance"))
			ST.cfgApplicants = F.safeRequire(cfgF:FindFirstChild("Applicants"))
			ST.cfgImages     = F.safeRequire(cfgF:FindFirstChild("Images"))
		end
	end
	-- Bangun indeks frasa cerita palsu (Odd) dari Shared.Config.Applicants untuk Scanner Anti-Penipu
	table.clear(ST.oddPhrases)
	if type(ST.cfgApplicants) == "table" then
		local mv = ST.cfgApplicants.Move
		if type(mv) == "table" and type(mv.Odd) == "table" then
			for _, s in pairs(mv.Odd) do if type(s) == "string" and #s >= 8 then ST.oddPhrases[string.lower(s)] = true end end
		end
		if type(ST.cfgApplicants.Jobs) == "table" then
			for _, jb in pairs(ST.cfgApplicants.Jobs) do
				if type(jb) == "table" then
					local w2 = type(jb.Work) == "table" and (jb.Work[2] or jb.Work["2"])
					local h2 = type(jb.Hours) == "table" and (jb.Hours[2] or jb.Hours["2"])
					if type(w2) == "string" and #w2 >= 8 then ST.oddPhrases[string.lower(w2)] = true end
					if type(h2) == "string" and #h2 >= 8 then ST.oddPhrases[string.lower(h2)] = true end
				end
			end
		end
	end

	-- Live Listener KostChanged.OnClientEvent (merge state + rekam payload server nyata)
	if ST.KostChanged and ST.KostChanged:IsA("RemoteEvent") then
		F.track(ST.KostChanged.OnClientEvent:Connect(function(...)
			if not ST.alive then return end
			local args = { ... }
			if type(args[1]) == "table" then
				pcall(F.applyServerState, args[1])
			end
			local entry = {
				ts = os.date("%H:%M:%S"),
				argc = #args,
				preview = {},
			}
			for i = 1, math.min(#args, 4) do
				local a = args[i]
				if type(a) == "table" then
					local ks = {}
					for k in pairs(a) do
						table.insert(ks, tostring(k))
						if #ks >= 12 then break end
					end
					table.sort(ks)
					entry.preview[i] = { type = "table", keys = ks, sample = a }
				else
					entry.preview[i] = { type = typeof(a), val = tostring(a) }
				end
			end
			table.insert(ST.changedEvents, 1, entry)
			while #ST.changedEvents > 25 do table.remove(ST.changedEvents) end

			local p1 = entry.preview[1]
			local desc = (p1 and p1.type == "table")
				and ("table{" .. table.concat(p1.keys or {}, ",") .. "}")
				or (p1 and tostring(p1.val) or "event")
			ST.lastChangedSummary = ("[%s] KostChanged(%d args): %s"):format(entry.ts, entry.argc, desc:sub(1, 90))
			if UI.protoStatusLbl and UI.protoStatusLbl.Parent then
				UI.protoStatusLbl.Text = ("Terekam %d event KostChanged • Terakhir: %s"):format(#ST.changedEvents, ST.lastChangedSummary)
			end
		end))
	end

	-- Ambil snapshot penuh awal via KostRequest:InvokeServer("State") (sesuai Client.Main)
	task.spawn(function()
		for _ = 1, 5 do
			if not ST.alive or ST.srvState then break end
			F.invokeKost("State")
			if ST.srvState then
				F.pushLog(("Sync State OK: Cash %s | Lv %s | %d kamar"):format(
					F.formatRp(ST.srvState.Cash or 0), tostring(ST.srvState.Level or "-"),
					(function() local n = 0; for _ in pairs(ST.srvState.Rooms or {}) do n += 1 end; return n end)()
				))
				break
			end
			task.wait(0.8)
		end
	end)
end

function F.getRoomsCatalog()
	local items = (ST.cfgRooms and type(ST.cfgRooms.Items) == "table") and ST.cfgRooms.Items or FALLBACK_ITEMS
	local facs  = (ST.cfgRooms and type(ST.cfgRooms.Facilities) == "table") and ST.cfgRooms.Facilities or FALLBACK_FACILITIES
	local baseRent = (ST.cfgRooms and tonumber(ST.cfgRooms.BaseRent)) or 300000
	local rentPeriod = (ST.cfgRooms and tonumber(ST.cfgRooms.RentPeriod)) or 240
	return items, facs, baseRent, rentPeriod
end

function F.parseRoomAttr(raw)
	if type(raw) ~= "string" or raw == "" then return nil end
	local lvStr, userId, extraIdx = raw:match("^([^|]+)|?([^|]*)|?(.*)$")
	local lvls = {}
	for num in string.gmatch(lvStr or "", "[^,]+") do
		table.insert(lvls, tonumber(num) or 0)
	end
	if #lvls == 0 then return nil end
	return {
		levels = lvls,
		tenantId = (userId and userId ~= "") and userId or nil,
		meta = extraIdx,
	}
end

function F.readMyKostSnapshot()
	local plotName = S.LocalPlayer and S.LocalPlayer:GetAttribute("Plot")
	local snap = {
		plotName = (type(plotName) == "string" and plotName ~= "") and plotName or nil,
		origin = nil,
		title = "Belum ada Plot",
		floors = 0,
		garden = 0,
		parking = 0,
		laundry = 0,
		facilities = {},
		facBonusPct = 0,
		rooms = {},        -- { id=1, levels={...}, tenantId=..., rent=... }
		occupiedRooms = 0,
		staffList = {},
		staffSalary = 0,
		trashSlots = {},
		estRentPerCycle = 0,
		rentPeriod = 240,
		worldTrashNear = 0,
		topRoi = {},
	}
	if not snap.plotName then ST.lastSnapshot = snap; return snap end

	local plotsF = workspace:FindFirstChild("Plots")
	local myPlot = plotsF and plotsF:FindFirstChild(snap.plotName)
	if not myPlot then ST.lastSnapshot = snap; return snap end

	local orig = myPlot:GetAttribute("Origin")
	if typeof(orig) == "CFrame" then snap.origin = orig end

	local items, facs, baseRent, rentPeriod = F.getRoomsCatalog()
	snap.rentPeriod = rentPeriod

	-- Decode Lots/Lot1..Lot9
	local lotsF = myPlot:FindFirstChild("Lots")
	if lotsF then
		local lot1 = lotsF:FindFirstChild("Lot1")
		if lot1 then
			local infoRaw = lot1:GetAttribute("Info")
			if type(infoRaw) == "string" then
				local okJ, info = pcall(function() return S.HttpService:JSONDecode(infoRaw) end)
				if okJ and type(info) == "table" then
					snap.title   = tostring(info.Title or ("KOST " .. S.LocalPlayer.Name))
					snap.floors  = tonumber(info.Floors) or 1
					snap.garden  = tonumber(info.Garden) or 0
					snap.parking = tonumber(info.Parking) or 0
					snap.laundry = tonumber(info.Laundry) or 0
					if type(info.Facilities) == "table" then
						for fk, fv in pairs(info.Facilities) do
							if fv == true then snap.facilities[fk] = true end
						end
					end
				end
			end

			local facMult = 1.0
			for _, fDef in ipairs(facs) do
				if snap.facilities[fDef.Key] and tonumber(fDef.Bonus) then
					facMult += tonumber(fDef.Bonus)
				end
			end
			snap.facBonusPct = math.floor((facMult - 1) * 100 + 0.5)

			local trashRaw = lot1:GetAttribute("Trash")
			if type(trashRaw) == "string" and trashRaw ~= "" then
				for tok in string.gmatch(trashRaw, "[^,%s]+") do
					table.insert(snap.trashSlots, tok)
				end
			end

			local okA, attrs = pcall(lot1.GetAttributes, lot1)
			if okA and type(attrs) == "table" then
				for k, v in pairs(attrs) do
					local rIdx = tonumber(tostring(k):match("^R(%d+)$"))
					if rIdx and type(v) == "string" then
						local parsed = F.parseRoomAttr(v)
						if parsed then
							local roomRent = baseRent
							for idxItem, itemDef in ipairs(items) do
								local curLv = parsed.levels[idxItem] or 0
								if curLv > 0 and itemDef.Levels then
									local lvDef = itemDef.Levels[curLv] or itemDef.Levels[tostring(curLv)]
									if lvDef then roomRent += (tonumber(lvDef.Rent) or 0) end
								end
							end
							local totalRoomRent = math.floor(roomRent * facMult + 0.5)
							table.insert(snap.rooms, {
								id = rIdx, levels = parsed.levels, tenantId = parsed.tenantId,
								rent = totalRoomRent,
							})
							if parsed.tenantId then
								snap.occupiedRooms += 1
								snap.estRentPerCycle += totalRoomRent
							end
						end
					end
				end
			end
			table.sort(snap.rooms, function(a, b) return a.id < b.id end)
		end
	end

	-- Hitung Staff aktif dari Plots.<Plot>.People
	local pplF = myPlot:FindFirstChild("People")
	if pplF then
		for _, ch in ipairs(pplF:GetChildren()) do
			local stKey = tostring(ch.Name):match("^S([A-Za-z]+)%d*$")
			if stKey and FALLBACK_STAFF[stKey] then
				table.insert(snap.staffList, stKey)
				snap.staffSalary += FALLBACK_STAFF[stKey].Salary
			end
		end
		table.sort(snap.staffList)
	end

	-- Hitung sampah Workspace.Estate.Trash dalam radius plot sendiri (<= 160 stud dari Origin)
	if snap.origin then
		local estate = workspace:FindFirstChild("Estate")
		if estate then
			for _, ch in ipairs(estate:GetChildren()) do
				if ch.Name == "Trash" then
					local okP, piv = pcall(function() return ch:GetPivot().Position end)
					if okP and piv and (piv - snap.origin.Position).Magnitude <= 160 then
						snap.worldTrashNear += 1
					end
				end
			end
		end
	end

	-- Prioritaskan ST.srvState (Multi-Lot resmi, exact Rent/Bill, Passes.Ganda 2x) bila sudah tersinkron
	local st = ST.srvState
	local gandaMult = (st and type(st.Passes) == "table" and st.Passes.Ganda == true) and 2 or 1
	snap.ganda = (gandaMult == 2)
	snap.dueBillTotal = 0

	if st and type(st.Facilities) == "table" then
		for fk, fv in pairs(st.Facilities) do
			if fv == true then snap.facilities[fk] = true end
		end
		local facMult = 1.0
		for _, fDef in ipairs(facs) do
			if snap.facilities[fDef.Key] and tonumber(fDef.Bonus) then facMult += tonumber(fDef.Bonus) end
		end
		snap.facBonusPct = math.floor((facMult - 1) * 100 + 0.5)
	end

	if st and type(st.Rooms) == "table" and next(st.Rooms) ~= nil then
		table.clear(snap.rooms)
		snap.occupiedRooms = 0
		snap.estRentPerCycle = 0
		local facMultNow = 1 + (snap.facBonusPct / 100)
		for idKey, rm in pairs(st.Rooms) do
			local rid = tonumber(type(rm) == "table" and rm.Id or idKey)
			if rid and type(rm) == "table" then
				local lvls = {}
				local itMap = type(rm.Items) == "table" and rm.Items or {}
				for idxItem, itemDef in ipairs(items) do
					lvls[idxItem] = tonumber(itMap[itemDef.Key]) or 0
				end
				local ten = type(rm.Tenant) == "table" and rm.Tenant or nil
				local srvRent = tonumber(rm.Rent) or baseRent
				local effRent = math.floor(srvRent * facMultNow * gandaMult + 0.5)
				table.insert(snap.rooms, {
					id = rid, levels = lvls,
					tenantId = ten and tostring(ten.Name or "ISI") or nil,
					rent = effRent,
					bill = tonumber(rm.Bill) or srvRent,
					due = ten and ten.Due == true or false,
					broken = ten and ten.Broken == true or false,
					happy = ten and tonumber(ten.Happy) or nil,
				})
				if ten then
					snap.occupiedRooms += 1
					snap.estRentPerCycle += effRent
					if ten.Due then snap.dueBillTotal += math.floor((tonumber(rm.Bill) or srvRent) * gandaMult + 0.5) end
				end
			end
		end
		table.sort(snap.rooms, function(a, b) return a.id < b.id end)
	end

	if st and type(st.Staff) == "table" and next(st.Staff) ~= nil then
		table.clear(snap.staffList)
		for stKey, info in pairs(st.Staff) do
			if type(info) == "table" and info.On ~= false and (tonumber(info.Count) or 1) > 0 then
				table.insert(snap.staffList, tostring(stKey))
			end
		end
		table.sort(snap.staffList)
	end

	-- Hitung Top 6 Upgrade ROI Terbaik (Balik Modal Tercepat: Cost / GainPerCycle, ikut Passes.Ganda 2x)
	local roiList = {}
	local facMultNow = 1 + (snap.facBonusPct / 100)
	for _, rm in ipairs(snap.rooms) do
		for idxItem, itemDef in ipairs(items) do
			local curLv = rm.levels[idxItem] or 0
			local nextLv = curLv + 1
			local lvTbl = itemDef.Levels
			local curDef = curLv > 0 and (lvTbl[curLv] or lvTbl[tostring(curLv)]) or nil
			local nxtDef = lvTbl and (lvTbl[nextLv] or lvTbl[tostring(nextLv)]) or nil
			if nxtDef then
				local cost = tonumber(nxtDef.Cost) or 0
				local gain = ((tonumber(nxtDef.Rent) or 0) - (curDef and (tonumber(curDef.Rent) or 0) or 0)) * facMultNow * gandaMult
				if cost > 0 and gain > 0 then
					table.insert(roiList, {
						label = ("R%d • %s Lv%d (%s)"):format(rm.id, itemDef.Key, nextLv, tostring(nxtDef.Name or "")),
						cost = cost, gain = math.floor(gain + 0.5), cycles = cost / gain,
					})
				end
			end
		end
	end
	if snap.estRentPerCycle > 0 then
		for _, fDef in ipairs(facs) do
			if not snap.facilities[fDef.Key] and (tonumber(fDef.Bonus) or 0) > 0 then
				local gain = (snap.estRentPerCycle / facMultNow) * tonumber(fDef.Bonus)
				if gain > 0 then
					table.insert(roiList, {
						label = ("Fasilitas • %s (+%.0f%%)"):format(fDef.Label, fDef.Bonus * 100),
						cost = fDef.Cost, gain = math.floor(gain + 0.5), cycles = fDef.Cost / gain,
					})
				end
			end
		end
	end
	-- Hitung ROI Upgrade Parkiran bila ada penghuni bawa Mobil/Motor yang belum terparkir
	if st and type(st.Rooms) == "table" and type(st.Lots) == "table" and ST.cfgRooms and type(ST.cfgRooms.Parking) == "table" then
		local unpMobil, unpMotor = 0, 0
		for _, rm in pairs(st.Rooms) do
			local ten = type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant or nil
			if ten and not ten.Parked then
				if ten.Vehicle == "Mobil" then unpMobil += 1 elseif ten.Vehicle == "Motor" then unpMotor += 1 end
			end
		end
		local lot1St = st.Lots[1] or st.Lots["1"]
		local curPk = tonumber(lot1St and lot1St.Parking) or snap.parking or 0
		local pTbl = ST.cfgRooms.Parking
		local curDef = pTbl[curPk] or pTbl[tostring(curPk)]
		local nxtDef = pTbl[curPk + 1] or pTbl[tostring(curPk + 1)]
		if nxtDef and (unpMobil > 0 or unpMotor > 0) then
			local addMob = math.max(0, (tonumber(nxtDef.Mobil) or 0) - (curDef and (tonumber(curDef.Mobil) or 0) or 0))
			local addMot = math.max(0, (tonumber(nxtDef.Motor) or 0) - (curDef and (tonumber(curDef.Motor) or 0) or 0))
			local pkGain = (math.min(unpMobil, addMob) * 150000 + math.min(unpMotor, addMot) * 50000) * facMultNow * gandaMult
			local pkCost = tonumber(nxtDef.Cost) or 0
			if pkCost > 0 and pkGain > 0 then
				table.insert(roiList, {
					label = ("Parkiran Lot1 -> Lv%d (+%d Mobil/+%d Motor)"):format(curPk + 1, addMob, addMot),
					cost = pkCost, gain = math.floor(pkGain + 0.5), cycles = pkCost / pkGain,
				})
			end
		end
	end
	table.sort(roiList, function(a, b) return a.cycles < b.cycles end)
	for i = 1, math.min(6, #roiList) do table.insert(snap.topRoi, roiList[i]) end

	ST.lastSnapshot = snap
	return snap
end

------------------- TELEPORT & WORLD HELPERS -------------------
function F.getRootPart()
	local ch = S.LocalPlayer and S.LocalPlayer.Character
	return ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart) or nil
end

function F.teleportTo(pos, label)
	local root = F.getRootPart()
	if not root then F.notify("Teleport", "Karakter belum siap.", 2.5); return false end
	pcall(function()
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3.2, 0))
	end)
	F.pushLog("TP -> " .. tostring(label or "Lokasi"))
	return true
end

function F.plotLocalToWorld(localVec)
	local snap = ST.lastSnapshot or F.readMyKostSnapshot()
	if not (snap and snap.origin) then return nil end
	return snap.origin:PointToWorldSpace(localVec)
end

function F.teleportPlotSpot(spotKey, label)
	local lay = ST.cfgLayout
	local v = FALLBACK_LAYOUT[spotKey]
	if lay and typeof(lay[spotKey]) == "Vector3" then
		v = lay[spotKey] + Vector3.new(0, 2, 0)
	end
	if not v then F.notify("Teleport", "Koordinat " .. tostring(spotKey) .. " tidak tersedia.", 2.5); return false end
	local wp = F.plotLocalToWorld(v)
	if not wp then F.notify("Teleport", "Plot belum terdeteksi.", 2.5); return false end
	return F.teleportTo(wp, label or spotKey)
end

function F.teleportPlotFloor(floorIdx)
	local y = (ST.cfgLayout and ST.cfgLayout.FloorY and ST.cfgLayout.FloorY[floorIdx]) or FALLBACK_LAYOUT.FloorY[floorIdx] or 1
	if floorIdx == 4 then y = (ST.cfgLayout and ST.cfgLayout.RoofY) or FALLBACK_LAYOUT.RoofY end
	local wp = F.plotLocalToWorld(Vector3.new(0, y + 1.5, 42))
	if not wp then F.notify("Teleport", "Plot belum terdeteksi.", 2.5); return false end
	return F.teleportTo(wp, floorIdx == 4 and "Rooftop" or ("Lantai " .. tostring(floorIdx)))
end

function F.splitRoomId(roomId)
	if ST.cfgLayout and type(ST.cfgLayout.split) == "function" then
		local ok, lot, loc = pcall(ST.cfgLayout.split, roomId)
		if ok and tonumber(lot) and tonumber(loc) then
			return tonumber(lot), tonumber(loc)
		end
	end
	local perLot = (ST.cfgLayout and tonumber(ST.cfgLayout.PerLot)) or 24
	local lot = math.floor((roomId - 1) / perLot) + 1
	local loc = ((roomId - 1) % perLot) + 1
	return lot, loc
end

function F.getOpenCost(localSlot)
	local tbl = (ST.cfgRooms and type(ST.cfgRooms.OpenCost) == "table") and ST.cfgRooms.OpenCost or FALLBACK_OPEN_COST
	return tonumber(tbl[localSlot] or tbl[tostring(localSlot)])
end

function F.getNextRoomInfo(lotId)
	lotId = math.clamp(tonumber(lotId) or 1, 1, 9)
	local perLot = (ST.cfgLayout and tonumber(ST.cfgLayout.PerLot)) or 24
	local maxPerLot = perLot
	local st = ST.srvState
	if st and type(st.Lots) == "table" and st.Lots[lotId] then
		local fl = tonumber(st.Lots[lotId].Floors) or 1
		local pf = (ST.cfgLayout and tonumber(ST.cfgLayout.PerFloor)) or 8
		maxPerLot = math.min(perLot, fl * pf)
	end
	local ownedInLot = {}
	if st and type(st.Rooms) == "table" then
		for id in pairs(st.Rooms) do
			local l, loc = F.splitRoomId(tonumber(id) or 1)
			if l == lotId then ownedInLot[loc] = true end
		end
	else
		local snap = ST.lastSnapshot
		for _, rm in ipairs(snap and snap.rooms or {}) do
			local l, loc = F.splitRoomId(rm.id)
			if l == lotId then ownedInLot[loc] = true end
		end
	end
	local nextLocal = nil
	for i = 1, maxPerLot do
		if not ownedInLot[i] then nextLocal = i; break end
	end
	if not nextLocal then return nil, nil, maxPerLot end
	local globalId = (lotId - 1) * perLot + nextLocal
	return globalId, F.getOpenCost(nextLocal), maxPerLot
end

function F.buyNextRoom(lotId, isAuto)
	lotId = math.clamp(tonumber(lotId) or C.buyLot or 1, 1, 9)
	local st = ST.srvState
	if isAuto and st and type(st.Works) == "table" and next(st.Works) ~= nil then
		return false, "Tukang sedang membangun"
	end
	local nextId, cost = F.getNextRoomInfo(lotId)
	if not nextId then
		if not isAuto then F.notify("Beli Kamar", ("Semua slot lantai aktif Lot %d sudah terbuka!"):format(lotId), 3) end
		return false, "Lot penuh"
	end
	if isAuto and not cost then
		return false, "Harga slot >16 belum di OpenCost"
	end
	local cash = st and tonumber(st.Cash) or nil
	if cash and cost and cash < cost then
		if not isAuto then
			F.notify("Uang Kurang", ("Butuh %s (Cash: %s)"):format(F.formatRp(cost), F.formatRp(cash)), 3)
		end
		return false, "Uang kurang"
	end
	local res = F.invokeKost("Open", { Lot = lotId })
	if type(res) == "table" and res.Room then
		local msg = ("Berhasil buka Kamar R%d (Lot %d)!"):format(tonumber(res.Room) or nextId, lotId)
		F.pushLog(msg)
		if not isAuto then F.notify("Beli Kamar", msg, 3) end
		return true, msg
	end
	if not isAuto then F.notify("Beli Kamar", "Server menolak (uang kurang / butuh buka lantai dulu).", 3) end
	return false, "Ditolak server"
end

function F.getRoomStandPos(roomId)
	local rid = tonumber(roomId) or 1
	-- Prioritas 1: Prompt resmi depan pintu di Workspace.KostPrompts (posisi koridor paling akurat!)
	local kp = workspace:FindFirstChild("KostPrompts")
	if kp then
		local pat = "^kamar%s+" .. tostring(rid) .. "(%D|$)"
		for _, d in ipairs(kp:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				local okO, objTxt = pcall(function() return tostring(d.ObjectText or "") end)
				if okO and string.find(string.lower(objTxt), pat) then
					local pPos = F.getPromptWorldPos(d)
					if pPos then return pPos end
				end
			end
		end
	end
	-- Prioritas 2: Rumus koridor eksak terverifikasi dari KostLayout + Plot.People (anti-nyangkut pintu terbuka/LOD block, support 9 Lot & 3 Lantai!)
	local snap = ST.lastSnapshot or F.readMyKostSnapshot()
	if snap and snap.origin then
		local lotId, locId = F.splitRoomId(rid)
		local pf = (ST.cfgLayout and tonumber(ST.cfgLayout.PerFloor)) or 8
		local floorIdx = math.clamp(math.floor((locId - 1) / pf) + 1, 1, 3)
		local fyTbl = (ST.cfgLayout and type(ST.cfgLayout.FloorY) == "table") and ST.cfgLayout.FloorY or FALLBACK_LAYOUT.FloorY
		local y = tonumber(fyTbl[floorIdx] or fyTbl[tostring(floorIdx)]) or (1 + (floorIdx - 1) * 12)
		local idx = ((locId - 1) % pf) + 1
		local lx = (idx <= 4) and -20.5 or 20.5
		local lz = (idx <= 4) and (44 + (idx - 1) * 14) or (38 + (idx - 5) * 14)
		local cells = ST.cfgLayout and type(ST.cfgLayout.Cells) == "table" and ST.cfgLayout.Cells or nil
		local cell = cells and (cells[lotId] or cells[tostring(lotId)]) or nil
		local cx = tonumber(cell and (cell[1] or cell["1"])) or 0
		local cz = tonumber(cell and (cell[2] or cell["2"])) or 0
		local px = (ST.cfgLayout and tonumber(ST.cfgLayout.PitchX)) or 102
		local pz = (ST.cfgLayout and tonumber(ST.cfgLayout.PitchZ)) or 140
		return snap.origin:PointToWorldSpace(Vector3.new(lx + cx * px, y + 0.5, lz + cz * pz))
	end
	return nil
end

function F.teleportMyRoom(roomId)
	local rid = tonumber(roomId) or 1
	local pos = F.getRoomStandPos(rid)
	if not pos then
		F.notify("Teleport", ("Kamar R%d belum terlihat di Estate/KostPrompts."):format(rid), 2.5)
		return false
	end
	local lotId = F.splitRoomId(rid)
	return F.teleportTo(pos, ("Depan Pintu R%d (L%d)"):format(rid, lotId))
end

local function isGuiNodeVisible(inst)
	return inst ~= nil and inst.Parent ~= nil and (not inst:IsA("GuiObject") or inst.Visible)
end

function F.isManualModalOpen()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local canvas = jk and (jk:FindFirstChild("Canvas") or jk)
	if not canvas then return false end
	return isGuiNodeVisible(canvas:FindFirstChild("PayScreen"))
		or isGuiNodeVisible(canvas:FindFirstChild("CheckScreen"))
		or isGuiNodeVisible(canvas:FindFirstChild("Receipt"))
end

function F.runNearPos(targetPos, label, fn)
	local root = F.getRootPart()
	local savedCF, moved = nil, false
	-- Jangan pernah Auto-TP saat user sedang membuka PayScreen / CheckScreen manual!
	if C.autoTpAction and root and targetPos and not F.isManualModalOpen() then
		local dist = (root.Position - targetPos).Magnitude
		if dist > 10 then
			savedCF = root.CFrame
			pcall(function() root.CFrame = CFrame.new(targetPos + Vector3.new(0, 2.6, 0)) end)
			moved = true
			task.wait(0.22)
		end
	end
	local ok, r1, r2 = pcall(fn)
	if moved and savedCF and root and root.Parent then
		task.wait(0.08)
		pcall(function() root.CFrame = savedCF end)
	end
	if not ok then
		F.pushLog(("Error %s: %s"):format(tostring(label), tostring(r1)))
		return nil
	end
	return r1, r2
end

function F.getOpenRepairScreen()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local canvas = jk and (jk:FindFirstChild("Canvas") or jk)
	local rs = canvas and canvas:FindFirstChild("RepairScreen")
	if isGuiNodeVisible(rs) then return rs end
	return nil
end

function F.closeRepairScreenCleanly(rs)
	if not isGuiNodeVisible(rs) then return true end
	-- Klik tombol "Nanti" secara bersih: cek getconnections dulu baru firesignal agar tidak berhenti di sinyal kosong!
	local okD, desc = pcall(rs.GetDescendants, rs)
	if not (okD and type(desc) == "table") then return false end
	local sigNames = { "Activated", "MouseButton1Click", "MouseButton1Down" }
	for _, o in ipairs(desc) do
		if o:IsA("GuiButton") then
			local txt = ""
			if o:IsA("TextButton") then
				txt = string.lower(tostring(select(2, pcall(function() return o.Text end)) or ""))
			else
				local lbl = o:FindFirstChildOfClass("TextLabel")
				if lbl then txt = string.lower(tostring(select(2, pcall(function() return lbl.Text end)) or "")) end
			end
			if txt == "nanti" or string.find(txt, "tutup", 1, true) or string.find(txt, "batal", 1, true) then
				local fired = false
				if typeof(getconnections) == "function" then
					for _, sn in ipairs(sigNames) do
						local okS, sig = pcall(function() return o[sn] end)
						if okS and sig then
							local okC, conns = pcall(getconnections, sig)
							if okC and type(conns) == "table" and #conns > 0 then
								for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
								fired = true
							end
						end
					end
				end
				if not fired and typeof(firesignal) == "function" then
					for _, sn in ipairs(sigNames) do
						local okS, sig = pcall(function() return o[sn] end)
						if okS and sig then pcall(firesignal, sig) end
					end
				end
				task.wait(0.12)
				return not F.getOpenRepairScreen()
			end
		end
	end
	return false
end

function F.findPromptForRoom(rid, actionKeywords, maxDist)
	local root = F.getRootPart()
	local rPos = root and root.Position or nil
	local pat = rid and ("^kamar%s+" .. tostring(rid) .. "(%D|$)") or nil
	local best, bestDist = nil, maxDist or 18
	local function checkPrompt(p)
		if not (p and p.Parent and p:IsA("ProximityPrompt")) then return end
		local okE, en = pcall(function() return p.Enabled end)
		if not (okE and en) then return end
		local actLo = string.lower(tostring(select(2, pcall(function() return p.ActionText end)) or ""))
		local objLo = string.lower(tostring(select(2, pcall(function() return p.ObjectText end)) or ""))
		if string.find(actLo, "bangun", 1, true) or string.find(actLo, "upgrade", 1, true) or string.find(actLo, "gabung", 1, true) then return end
		local kwMatch = true
		if type(actionKeywords) == "table" and #actionKeywords > 0 then
			kwMatch = false
			for _, kw in ipairs(actionKeywords) do
				if string.find(actLo, kw, 1, true) then kwMatch = true; break end
			end
		end
		local roomMatch = (not pat) or (string.find(objLo, pat) ~= nil)
		if not kwMatch and not roomMatch then return end
		if type(actionKeywords) == "table" and #actionKeywords > 0 and not kwMatch then return end
		local pos = F.getPromptWorldPos(p)
		local d = (pos and rPos) and (pos - rPos).Magnitude or 999
		if roomMatch and d <= (maxDist or 18) then
			if d < bestDist then best, bestDist = p, d end
		elseif kwMatch and d <= 12 then
			if d < bestDist then best, bestDist = p, d end
		end
	end
	local kp = workspace:FindFirstChild("KostPrompts")
	if kp then
		local okK, kids = pcall(kp.GetDescendants, kp)
		if okK and type(kids) == "table" then
			for _, o in ipairs(kids) do checkPrompt(o) end
		end
	end
	for p in pairs(ST.promptSet) do checkPrompt(p) end
	return best, bestDist
end

function F.tpAndCollectRoom(rid)
	rid = tonumber(rid)
	if not rid then return false end
	if F.isManualModalOpen() or F.getOpenRepairScreen() then
		F.notify("Tagih Sewa", "Selesaikan dulu layar Bayar / KTP / Repair yang sedang terbuka.", 2.5)
		return false
	end
	local okTp = F.teleportMyRoom(rid)
	if not okTp then return false end
	task.spawn(function()
		task.wait(0.28)
		if not ST.alive or F.isManualModalOpen() then return end
		if not HAS_FIREPROMPT then
			F.notify("Tagih R" .. tostring(rid), "Sudah TP depan pintu! Tap tombol Tagih di layar.", 2.5)
			return
		end
		local pr = F.findPromptForRoom(rid, { "tagih", "bayar", "sewa" }, 18)
			or F.findPromptForRoom(rid, nil, 14)
		if pr then
			if pcall(fireproximityprompt, pr) then
				ST.promptFired += 1
				F.pushLog(("TP & Auto-Klik Tagih R%d -> Layar bayar dibuka!"):format(rid))
			end
		else
			F.pushLog(("TP R%d selesai (prompt Tagih belum muncul / sudah ditagih staf)."):format(rid))
		end
	end)
	return true
end

function F.tpAndTagihNext()
	local st = ST.srvState
	if not st then F.invokeKost("State"); st = ST.srvState end
	local dueList = {}
	if st and type(st.Rooms) == "table" then
		for id, rm in pairs(st.Rooms) do
			if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Due and not rm.Tenant.Refuse then
				table.insert(dueList, tonumber(rm.Id or id))
			end
		end
	end
	table.sort(dueList)
	if #dueList > 0 then
		return F.tpAndCollectRoom(dueList[1])
	end
	F.notify("Tagih Sewa", "Tidak ada kamar jatuh tempo saat ini!", 2.5)
	return false
end

function F.getMinRepairWait()
	local srvMin = ST.cfgBalance and type(ST.cfgBalance.MinTime) == "table" and tonumber(ST.cfgBalance.MinTime.Repair) or 1.0
	return math.max(srvMin + 0.15, C.repairDelay or 1.25)
end

function F.finishOpenRepairScreen(manualClick)
	local rs = F.getOpenRepairScreen()
	if not rs then
		if manualClick then F.notify("Minigame Repair", "Tidak ada layar RepairScreen terbuka saat ini.", 2.5) end
		return false
	end
	if not manualClick and ST.handledRepairScr == rs then return false end
	local waitNeed = F.getMinRepairWait()
	local elapsed = (ST.repairScreenAt > 0) and (os.clock() - ST.repairScreenAt) or 0
	if elapsed < waitNeed then
		task.wait(waitNeed - elapsed)
	end
	local r2 = F.invokeKost("Repair")
	if type(r2) == "table" then
		ST.handledRepairScr = rs
		local closed = F.closeRepairScreenCleanly(rs)
		local msg = ("Minigame Repair SELESAI! +%s%s"):format(
			F.formatRp(r2.Tip or 0),
			closed and " (layar ditutup)" or " — tap 'Nanti' untuk tutup layar"
		)
		F.pushLog(msg)
		F.notify("Auto Repair Sukses", msg, 3)
		ST.repairScreenAt = 0
		return true
	end
	if manualClick then
		F.pushLog("Invoke Repair pada layar aktif ditolak server (mungkin sudah selesai / belum RepairStart).")
		F.notify("Minigame Repair", "Server menolak Repair (coba klik Nanti lalu pakai Perbaiki Semua).", 3)
	else
		ST.handledRepairScr = rs
	end
	return false
end

function F.repairSingleRoom(rid)
	local pos = F.getRoomStandPos(rid)
	local waitSec = F.getMinRepairWait()
	return F.runNearPos(pos, "Repair R" .. tostring(rid), function()
		local r1 = F.invokeKost("RepairStart", { Room = rid })
		if not r1 then
			ST.repairCooldown[rid] = os.clock() + 10
			F.pushLog(("RepairStart R%d -> DITOLAK (sedang diservis Tukang / cooldown 10d)"):format(rid))
			return false, 0
		end
		F.pushLog(("RepairStart R%d OK (%s) -> tunggu %.2fs..."):format(rid, tostring(type(r1) == "table" and r1.Key or "?"), waitSec))
		task.wait(waitSec)
		local r2 = F.invokeKost("Repair")
		if type(r2) == "table" then
			local tip = tonumber(r2.Tip) or 0
			ST.repairCooldown[rid] = nil
			F.pushLog(("Repair R%d SUKSES! Tip +%s"):format(rid, F.formatRp(tip)))
			return true, tip
		end
		ST.repairCooldown[rid] = os.clock() + 8
		F.pushLog(("Repair R%d -> ditolak server (coba naikkan Jeda ke 1.8s)"):format(rid))
		return false, 0
	end)
end

function F.findNearestPlotTrash()
	local snap = ST.lastSnapshot or F.readMyKostSnapshot()
	local root = F.getRootPart()
	if not root then return nil end
	local estate = workspace:FindFirstChild("Estate")
	if not estate then return nil end
	local best, bestPos, bestDist = nil, nil, math.huge
	for _, ch in ipairs(estate:GetChildren()) do
		if ch.Name == "Trash" then
			local okP, pos = pcall(function() return ch:GetPivot().Position end)
			if okP and pos then
				local inMyPlot = (not (snap and snap.origin)) or ((pos - snap.origin.Position).Magnitude <= 160)
				if inMyPlot then
					local d = (pos - root.Position).Magnitude
					if d < bestDist then best, bestPos, bestDist = ch, pos, d end
				end
			end
		end
	end
	return best, bestPos, bestDist
end

------------------- PROXIMITY PROMPT REGISTRY -------------------
function F.getPromptWorldPos(inst)
	if not inst or not inst.Parent then return nil end
	local p = inst.Parent
	local ok, pos = pcall(function()
		if p:IsA("BasePart") then return p.Position end
		if p:IsA("Attachment") then return p.WorldPosition end
		if p:IsA("Model") then return p:GetPivot().Position end
		return nil
	end)
	return ok and pos or nil
end

function F.initPromptRegistry()
	local ok, desc = pcall(function() return workspace:GetDescendants() end)
	if ok and type(desc) == "table" then
		for _, inst in ipairs(desc) do
			local okI, isP = pcall(function() return inst:IsA("ProximityPrompt") end)
			if okI and isP then ST.promptSet[inst] = true; ST.promptCount += 1 end
		end
	end
	F.track(workspace.DescendantAdded:Connect(function(inst)
		local okI, isP = pcall(function() return inst:IsA("ProximityPrompt") end)
		if okI and isP and not ST.promptSet[inst] then ST.promptSet[inst] = true; ST.promptCount += 1 end
	end))
	F.track(workspace.DescendantRemoving:Connect(function(inst)
		if ST.promptSet[inst] then ST.promptSet[inst] = nil; ST.promptCount = math.max(0, ST.promptCount - 1) end
	end))
end

function F.findNearbyPrompts(maxRange)
	local root = F.getRootPart()
	if not root then return {} end
	local rPos = root.Position
	local found = {}
	for inst in pairs(ST.promptSet) do
		if not inst.Parent then
			ST.promptSet[inst] = nil
		else
			local okE, enabled = pcall(function() return inst.Enabled end)
			if okE and enabled then
				local actLo = string.lower(tostring(select(2, pcall(function() return inst.ActionText end)) or ""))
				local skipUnsafe = string.find(actLo, "bangun", 1, true)
					or string.find(actLo, "upgrade", 1, true)
					or string.find(actLo, "gabung", 1, true)
				if not skipUnsafe then
					local pos = F.getPromptWorldPos(inst)
					if pos then
						local d = (pos - rPos).Magnitude
						if d <= maxRange then table.insert(found, { inst = inst, dist = d }) end
					end
				end
			end
		end
	end
	table.sort(found, function(a, b) return a.dist < b.dist end)
	return found
end

function F.isThiefActive(st)
	if type(st) ~= "table" then return false end
	return (type(st.Thief) == "table" and next(st.Thief) ~= nil) or st.Thief == true
end

function F.isWaitingActive(st)
	if type(st) ~= "table" then return false end
	return (type(st.Waiting) == "table" and next(st.Waiting) ~= nil) or st.Waiting == true
end

function F.getErrandCounts(st)
	local function cnt(v)
		if type(v) == "number" then return math.max(0, v) end
		if type(v) == "boolean" then return v and 1 or 0 end
		if type(v) == "table" then
			local n = 0
			for _, x in pairs(v) do if x ~= false and x ~= nil then n += 1 end end
			return n
		end
		return 0
	end
	local er = type(st) == "table" and type(st.Errands) == "table" and st.Errands or nil
	local p = er and cnt(er.Packages) or 0
	local d = 0
	if er and type(er.Dump) == "table" then
		for _, dm in pairs(er.Dump) do
			if type(dm) == "table" and tonumber(dm.Count) then d += tonumber(dm.Count)
			elseif dm ~= false and dm ~= nil then d += 1 end
		end
	end
	local b = er and cnt(er.Bins) or 0
	return p, d, b, (p + d + b)
end

function F.getActiveTrashSlots(st)
	local list, seen = {}, {}
	local maxSlot = ((ST.cfgLayout and tonumber(ST.cfgLayout.TrashPerLot)) or 8) * ((ST.cfgLayout and tonumber(ST.cfgLayout.LotCount)) or 9)
	if type(st) == "table" and type(st.Trash) == "table" then
		for k, v in pairs(st.Trash) do
			if v ~= false then
				local cand = (type(v) == "number" and v >= 1 and v <= maxSlot and v == math.floor(v) and v)
					or (type(v) == "table" and tonumber(v.Slot or v.Id))
					or tonumber(k)
				if cand and cand >= 1 and cand <= maxSlot and not seen[cand] then
					seen[cand] = true
					table.insert(list, cand)
				end
			end
		end
	end
	if #list == 0 and ST.lastSnapshot and #ST.lastSnapshot.trashSlots > 0 then
		for _, s in ipairs(ST.lastSnapshot.trashSlots) do
			local n = tonumber(s)
			if n and n >= 1 and n <= maxSlot and not seen[n] then seen[n] = true; table.insert(list, n) end
		end
	end
	table.sort(list)
	return list
end

function F.getErrandDetails(st)
	local er = type(st) == "table" and type(st.Errands) == "table" and st.Errands or nil
	local pkgRoom, binRoom, carryTxt = nil, nil, nil
	if er then
		if type(er.Packages) == "table" then
			for _, pk in pairs(er.Packages) do
				if type(pk) == "table" and tonumber(pk.Room) then pkgRoom = tonumber(pk.Room); break end
			end
		end
		if type(er.Bins) == "table" then
			for _, b in pairs(er.Bins) do
				local rn = tonumber(type(b) == "table" and (b.Room or b.Id) or b)
				if rn then binRoom = rn; break end
			end
		end
		if type(er.Carry) == "table" and er.Carry.Kind then
			carryTxt = ("%s(%s)"):format(tostring(er.Carry.Kind), tostring(er.Carry.Count or 1))
		end
	end
	return pkgRoom, binRoom, carryTxt
end

-- PASSIVE LIVE SCAM DETECTOR (100% Ground-Truth Shared.Config.Images & Applicants; 0 remote dikirim!)
function F.scanActiveChallengeGui(now)
	if not (UI.scamBanner and UI.scamBanner.Parent) then return end
	if not C.scamDetector then UI.scamBanner.Visible = false; return end
	if (now - ST.lastScamScan) < 0.45 then return end
	ST.lastScamScan = now

	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local canvas = jk and (jk:FindFirstChild("Canvas") or jk)
	local target = canvas and (
		(isGuiNodeVisible(canvas:FindFirstChild("PayScreen")) and canvas:FindFirstChild("PayScreen"))
		or (isGuiNodeVisible(canvas:FindFirstChild("CheckScreen")) and canvas:FindFirstChild("CheckScreen"))
		or nil
	)
	if not target then
		UI.scamBanner.Visible = false
		ST.payScamDetected = false
		return
	end

	local imgCfg = ST.cfgImages or {}
	local badIds = {
		[tostring(imgCfg.ktp_dasar_typo or 81065622591150)] = "TYPO JUDUL 'PENGHUMI'",
		[tostring(imgCfg.lambang_palsu  or 106428949259296)] = "LAMBANG RUMAH PALSU",
		[tostring(imgCfg.ktp_uv_palsu   or 85916799400515)]  = "KTP UV FOTOKOPI",
		[tostring(imgCfg.uang_uv_palsu  or 102976387225152)] = "UANG UV FOTOKOPI",
	}
	local hits, seenHit = {}, {}
	local function addHit(msg)
		if not seenHit[msg] then seenHit[msg] = true; table.insert(hits, msg) end
	end

	local okD, desc = pcall(target.GetDescendants, target)
	if okD and type(desc) == "table" then
		for i = 1, math.min(#desc, 350) do
			local o = desc[i]
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				local okI, img = pcall(function() return tostring(o.Image or "") end)
				if okI and img ~= "" then
					local idNum = img:match("(%d+)")
					if idNum and badIds[idNum] then addHit(badIds[idNum]) end
				end
				elseif o:IsA("TextLabel") or o:IsA("TextButton") then
				local okT, txt = pcall(function() return o.Text end)
				if okT and type(txt) == "string" and #txt >= 4 then
					local up = string.upper(txt)
					if string.find(up, "FOTOKOPI", 1, true) then addHit("TULISAN FOTOKOPI (PALSU!)") end
					if string.find(up, "PENGHUMI", 1, true) then addHit("TYPO PENGHUMI (PALSU!)") end
					local lo = string.lower(txt)
					if ST.oddPhrases[lo] then addHit("CERITA TIDAK MASUK AKAL (ODD!)") end
				end
			end
		end
	end

	UI.scamBanner.Visible = true
	ST.payScamDetected = (#hits > 0)
	if #hits > 0 then
		UI.scamBanner.BackgroundColor3 = T.Red
		UI.scamLbl.TextColor3 = Color3.new(1, 1, 1)
		UI.scamLbl.Text = "PENIPU / PALSU TERDETEKSI: " .. table.concat(hits, " + ") .. "  — JANGAN TERIMA!"
	else
		UI.scamBanner.BackgroundColor3 = T.Card
		UI.scamLbl.TextColor3 = T.Text
		local modeHint
		if target.Name == "PayScreen" then
			local cardHint = ""
			if C.autoPayCard then
				cardHint = (UI.mainWin and UI.mainWin.Visible)
					and " • Minimize panel BOS agar Auto Gesek Kartu berjalan!"
					or (ST.payCardBusy and " • Auto Gesek/PIN berjalan..." or " • Auto Kartu SIAP")
			end
			modeHint = "PayScreen aktif" .. cardHint .. " (cek nominal/stiker QR! MinTime: Kartu/QR >=2s, Tunai >=0.8s)"
		else
			modeHint = "CheckScreen aktif • Belum ada aset palsu (tetap cek Foto, Tanggal Expired & Kode Kota!)"
		end
		UI.scamLbl.Text = "SCANNER ANTI-PENIPU: " .. modeHint
	end
end

------------------- PURE-GUI AUTO GESEK KARTU & TAHAN PIN (0 TEBAKAN REMOTE PAY) -------------------
function F.isDeepVisible(inst, stopAt)
	if not (inst and inst.Parent) then return false end
	local cur = inst
	while cur and cur ~= stopAt and cur ~= game do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("LayerCollector") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

-- Roblox Engine: AbsolutePosition SELALU relatif di bawah topbar (walau IgnoreGuiInset=true -> Y=-inset.Y), jadi VIM WAJIB selalu + GetGuiInset()!
function F.guiInsetFor()
	local ok, topLeft = pcall(function() return S.GuiService:GetGuiInset() end)
	if ok and typeof(topLeft) == "Vector2" then return topLeft.X, topLeft.Y end
	return 0, 0
end

function F.guiCenterScreen(guiObj, rx, ry)
	local ap, as = guiObj.AbsolutePosition, guiObj.AbsoluteSize
	local ix, iy = F.guiInsetFor()
	return math.floor(ap.X + as.X * (rx or 0.5) + ix + 0.5), math.floor(ap.Y + as.Y * (ry or 0.5) + iy + 0.5)
end

function F.getOpenPayScreen()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local canvas = jk and (jk:FindFirstChild("Canvas") or jk)
	local ps = canvas and canvas:FindFirstChild("PayScreen")
	if isGuiNodeVisible(ps) then return ps end
	return nil
end

function F.inspectPayCardUi(ps)
	local imgCfg = ST.cfgImages or {}
	local cardIds = {
		[tostring(imgCfg.kartu_sultan or 93725618700101)]  = true,
		[tostring(imgCfg.kartu_kasur  or 94951528711342)]  = true,
		[tostring(imgCfg.kartu_celeng or 135807848583111)] = true,
	}
	local readerId = tostring(imgCfg.mesin_kartu or 76233448127420)
	local holdBtn, cardObj, readerObj, lcdUp = nil, nil, nil, ""
	local okD, desc = pcall(ps.GetDescendants, ps)
	if not (okD and type(desc) == "table") then return nil, nil, nil, "" end
	for i = 1, math.min(#desc, 350) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, ps) then
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				local okI, img = pcall(function() return tostring(o.Image or "") end)
				local idNum = okI and img:match("(%d+)") or nil
				if idNum and cardIds[idNum] and o.AbsoluteSize.X >= 30 and o.AbsoluteSize.Y >= 30 then
					cardObj = (o.Parent and o.Parent:IsA("GuiButton") and F.isDeepVisible(o.Parent, ps)) and o.Parent or o
				elseif idNum and idNum == readerId and o.AbsoluteSize.Y >= 120 then
					readerObj = o
				end
			elseif o:IsA("TextButton") or o:IsA("TextLabel") then
				local okT, txt = pcall(function() return tostring(o.Text or "") end)
				if okT and #txt >= 4 then
					local up = string.upper(txt)
					if string.find(up, "TUTUP MATA", 1, true) then
						local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
						if b and F.isDeepVisible(b, ps) then holdBtn = b end
					elseif string.find(up, "GESEK KARTU", 1, true) or string.find(up, "TERLALU CEPAT", 1, true)
						or string.find(up, "TERLALU LAMBAT", 1, true) or string.find(up, "MASUKKAN PIN", 1, true) then
						lcdUp = lcdUp .. " " .. up
					end
				end
			end
		end
	end
	return holdBtn, cardObj, readerObj, lcdUp
end

function F.fireBtnSignals(btn, sigNames)
	local fired = false
	if typeof(getconnections) == "function" then
		for _, sn in ipairs(sigNames) do
			local okS, sig = pcall(function() return btn[sn] end)
			if okS and sig then
				local okC, conns = pcall(getconnections, sig)
				if okC and type(conns) == "table" and #conns > 0 then
					for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
					fired = true
				end
			end
		end
	end
	if not fired and typeof(firesignal) == "function" then
		for _, sn in ipairs(sigNames) do
			local okS, sig = pcall(function() return btn[sn] end)
			if okS and sig and pcall(firesignal, sig) then fired = true end
		end
	end
	return fired
end

function F.stepPayCardGui(now)
	local ps = F.getOpenPayScreen()
	if not ps then
		ST.payScreenSeenAt = 0
		ST.lastCardScreen = nil
		ST.cardAttempts = 0
		return
	end
	if ST.lastCardScreen ~= ps then
		ST.lastCardScreen = ps
		ST.payScreenSeenAt = now
		ST.cardAttempts = 0
		ST.cardSwipeDur = 0.58
	end
	if not C.autoPayCard or ST.payCardBusy or ST.payScamDetected then return end
	if UI.mainWin and UI.mainWin.Visible then return end
	if (now - ST.payScreenSeenAt) < 0.38 then return end
	if (now - ST.lastCardTryAt) < 0.75 then return end

	local holdBtn, cardObj, readerObj, lcdUp = F.inspectPayCardUi(ps)
	if not holdBtn and not cardObj then return end

	ST.payCardBusy = true
	ST.lastCardTryAt = now
	task.spawn(function()
		pcall(function()
			-- STEP 2: Tombol "TAHAN: TUTUP MATA" aktif -> tekan & tahan sampai hilang/selesai!
			if holdBtn and F.isDeepVisible(holdBtn, ps) then
				local bx, by = F.guiCenterScreen(holdBtn, 0.5, 0.5)
				F.pushLog("Auto PayCard: menahan 'TAHAN: TUTUP MATA' sampai PIN selesai...")
				local usedVim = false
				if S.VIM then
					usedVim = pcall(function()
						S.VIM:SendMouseMoveEvent(bx, by, game)
						task.wait(0.03)
						S.VIM:SendMouseButtonEvent(bx, by, 0, true, game, 1)
					end)
				end
				if not usedVim then
					F.fireBtnSignals(holdBtn, { "MouseButton1Down" })
				end
				local tStart = os.clock()
				while ST.alive and isGuiNodeVisible(ps) and F.isDeepVisible(holdBtn, ps) and (os.clock() - tStart) < 9.5 do
					task.wait(0.08)
				end
				if usedVim and S.VIM then
					pcall(function() S.VIM:SendMouseButtonEvent(bx, by, 0, false, game, 1) end)
				else
					F.fireBtnSignals(holdBtn, { "MouseButton1Up" })
				end
				F.pushLog(("Auto PayCard: selesai tahan PIN (%.1fs)!"):format(os.clock() - tStart))
				return
			end

			-- STEP 1: Gesek kartu ke bawah dengan kecepatan konstan (Heartbeat) & adaptif (anti TERLALU CEPAT / LAMBAT)
			if cardObj and F.isDeepVisible(cardObj, ps) and S.VIM then
				if ST.cardAttempts >= 6 then return end
				ST.cardAttempts += 1
				if string.find(lcdUp, "TERLALU CEPAT", 1, true) then
					ST.cardSwipeDur = math.clamp(ST.cardSwipeDur + 0.26, 0.30, 1.35)
				elseif string.find(lcdUp, "TERLALU LAMBAT", 1, true) then
					ST.cardSwipeDur = math.clamp(ST.cardSwipeDur - 0.18, 0.28, 1.35)
				elseif ST.cardAttempts > 1 then
					local fallbacks = { 0.60, 0.86, 0.42, 1.08, 0.32, 0.72 }
					ST.cardSwipeDur = fallbacks[ST.cardAttempts] or 0.60
				end
				local sx, sy = F.guiCenterScreen(cardObj, 0.55, 0.50)
				local cam = workspace.CurrentCamera
				local vpY = (cam and cam.ViewportSize.Y) or 768
				local _, iy = F.guiInsetFor()
				local targetEndY = sy + math.max(180, math.floor(cardObj.AbsoluteSize.Y * 1.4))
				if readerObj and F.isDeepVisible(readerObj, ps) then
					local rTopY = readerObj.AbsolutePosition.Y + iy
					targetEndY = math.max(sy + math.max(120, math.floor(readerObj.AbsoluteSize.Y * 0.45)), math.floor(rTopY + readerObj.AbsoluteSize.Y * 0.96))
				end
				local ey = math.clamp(targetEndY, sy + 130, math.floor(vpY - 12))
				local dur = ST.cardSwipeDur
				F.pushLog(("Auto PayCard: gesek kartu #%d (X=%d, Y %d->%d, %.2fs)..."):format(ST.cardAttempts, sx, sy, ey, dur))
				local lastY = sy
				local pressed = false
				pcall(function()
					S.VIM:SendMouseMoveEvent(sx, sy, game)
					task.wait(0.03)
					S.VIM:SendMouseButtonEvent(sx, sy, 0, true, game, 1)
					pressed = true
					task.wait(0.03)
					local t0 = os.clock()
					while ST.alive and isGuiNodeVisible(ps) and F.isDeepVisible(cardObj, ps) do
						local t = math.clamp((os.clock() - t0) / dur, 0, 1)
						local curY = math.floor(sy + (ey - sy) * t + 0.5)
						lastY = curY
						S.VIM:SendMouseMoveEvent(sx, curY, game)
						if t >= 1 then break end
						S.RunService.Heartbeat:Wait()
					end
					task.wait(0.03)
				end)
				if pressed then
					pcall(function() S.VIM:SendMouseButtonEvent(sx, lastY, 0, false, game, 1) end)
				end
			end
		end)
		ST.payCardBusy = false
	end)
end

function F.repairAllBroken()
	if ST.rpcBusy then F.notify("Repair", "Otomasi sedang berjalan, tunggu sebentar...", 2); return end
	ST.rpcBusy = true
	task.spawn(function()
		local fixed, tipSum, tried = 0, 0, 0
		pcall(function()
			-- Jika layar RepairScreen sedang terbuka, selesaikan dulu secara bersih!
			if F.getOpenRepairScreen() then
				if F.finishOpenRepairScreen(false) then fixed += 1 end
				task.wait(0.25)
			end
			if not ST.srvState then F.invokeKost("State") end
			local st = ST.srvState
			if type(st) ~= "table" or type(st.Rooms) ~= "table" then return end
			local targets = {}
			for rId, rm in pairs(st.Rooms) do
				if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Broken then
					table.insert(targets, tonumber(rm.Id or rId))
				end
			end
			table.sort(targets)
			for _, rid in ipairs(targets) do
				if not ST.alive then break end
				tried += 1
				local okR, tip = F.repairSingleRoom(rid)
				if okR then
					fixed += 1
					tipSum += (tonumber(tip) or 0)
				end
				task.wait(0.2)
			end
		end)
		ST.rpcBusy = false
		local msg = fixed > 0
			and ("Berhasil perbaiki %d/%d kamar rusak! Total Tip +%s"):format(fixed, math.max(fixed, tried), F.formatRp(tipSum))
			or (tried > 0 and "Kamar rusak sedang ditangani Tukang / ditolak server (cek Log Aktivitas)." or "Tidak ada kamar rusak saat ini.")
		F.pushLog(msg)
		F.notify("Perbaiki Semua", msg, 3.5)
		pcall(F.refreshDashboard)
	end)
end

function F.cleanAllTrash()
	if ST.rpcBusy then F.notify("Clean", "Otomasi sedang berjalan, tunggu sebentar...", 2); return end
	ST.rpcBusy = true
	task.spawn(function()
		local cleaned = 0
		pcall(function()
			if not ST.srvState then F.invokeKost("State") end
			local slots = F.getActiveTrashSlots(ST.srvState)
			for _, slot in ipairs(slots) do
				if not ST.alive then break end
				local okC = F.invokeKost("Clean", { Slot = slot })
				if not okC then
					local _, tPos = F.findNearestPlotTrash()
					if tPos then
						okC = F.runNearPos(tPos, "Clean #" .. tostring(slot), function()
							return F.invokeKost("Clean", { Slot = slot })
						end)
					end
				end
				if okC then cleaned += 1 end
				task.wait(0.15)
			end
		end)
		ST.rpcBusy = false
		local msg = cleaned > 0
			and ("Berhasil sapu %d sampah (+%s)!"):format(cleaned, F.formatRp(cleaned * 5000))
			or "Tidak ada sampah aktif saat ini."
		F.pushLog(msg)
		F.notify("Sapu Semua", msg, 3)
		pcall(F.refreshDashboard)
	end)
end

function F.stepRemoteAutomations(now)
	if not ST.alive or ST.rpcBusy then return end
	if not (C.autoMinigameRepair or C.autoClean or C.autoRepair or C.autoEvict or C.autoCatch or C.autoHangout or C.autoBuyRoom or C.autoTpTagih) then return end
	if (now - ST.lastRpcStep) < 0.85 then return end
	ST.lastRpcStep = now
	ST.rpcBusy = true

	task.spawn(function()
		pcall(function()
			-- 0. AUTO MINIGAME REPAIR (DEFAULT ON): begitu layar RepairScreen terbuka (Pipa/Lampu/Kabel/Toilet/Kecoa/Dipan/Kunci/WiFi), langsung selesaikan & tutup bersih!
			if (C.autoMinigameRepair or C.autoRepair) and F.getOpenRepairScreen() then
				if ST.repairScreenAt == 0 then ST.repairScreenAt = os.clock() end
				if (os.clock() - ST.repairScreenAt) >= F.getMinRepairWait() then
					F.finishOpenRepairScreen(false)
				end
				return
			end

			if not ST.srvState then F.invokeKost("State") end
			local st = ST.srvState
			if type(st) ~= "table" then return end

			-- 1. Auto Tangkap Maling (Catch) — hanya return jika berhasil agar tidak menahan otomasi lain!
			if C.autoCatch and F.isThiefActive(st) then
				local res = F.invokeKost("Catch")
				if type(res) == "table" and res.Reward then
					F.pushLog(("Maling tertangkap! +%s"):format(F.formatRp(res.Reward)))
					return
				end
			end

			-- 2. Auto Sapu Sampah (Clean) — hanya return jika berhasil (anti-starvation terhadap Auto Repair!)
			if C.autoClean then
				local trashList = F.getActiveTrashSlots(st)
				for _, slot in ipairs(trashList) do
					if (ST.cleanCooldown[slot] or 0) <= os.clock() then
						local okC = F.invokeKost("Clean", { Slot = slot })
						if not okC then
							local _, tPos = F.findNearestPlotTrash()
							if tPos then
								okC = F.runNearPos(tPos, "Auto Clean #" .. tostring(slot), function()
									return F.invokeKost("Clean", { Slot = slot })
								end)
							end
						end
						if okC then
							ST.cleanCooldown[slot] = nil
							F.pushLog(("Auto Clean Slot #%d (+Rp5RB)"):format(slot))
							return
						else
							ST.cleanCooldown[slot] = os.clock() + 8
							F.pushLog(("Auto Clean Slot #%d ditolak server (cooldown 8d)"):format(slot))
						end
					end
				end
			end

			-- 3. Auto Perbaiki Kerusakan (skip bila PayScreen/CheckScreen sedang terbuka manual)
			if C.autoRepair and not F.isManualModalOpen() and type(st.Rooms) == "table" then
				local brokenIds = {}
				local tNow = os.clock()
				for rId, rm in pairs(st.Rooms) do
					if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Broken then
						local rid = tonumber(rm.Id or rId)
						if rid and (ST.repairCooldown[rid] or 0) <= tNow then
							table.insert(brokenIds, rid)
						end
					end
				end
				table.sort(brokenIds)
				for _, rid in ipairs(brokenIds) do
					if F.repairSingleRoom(rid) then return end
				end
			end

			-- 4. Auto Usir Penunggak (Evict) — hanya return jika berhasil
			if C.autoEvict and not F.isManualModalOpen() and type(st.Rooms) == "table" then
				for rId, rm in pairs(st.Rooms) do
					if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Refuse and rm.Tenant.Due then
						local rid = tonumber(rm.Id or rId)
						local pos = F.getRoomStandPos(rid)
						local r = F.runNearPos(pos, "Evict R" .. tostring(rid), function()
							return F.invokeKost("Evict", { Room = rid })
						end)
						if r then
							F.pushLog(("Auto Evict R%d (%s)"):format(rid, tostring(rm.Tenant.Name or "")))
							return
						end
					end
				end
			end

			-- 5. Auto Nimbrung Hangout (Join, {Group=id}) cooldown 20d/group
			if C.autoHangout and type(st.Groups) == "table" then
				local tNow = os.clock()
				for _, g in pairs(st.Groups) do
					local gid = type(g) == "table" and tonumber(g.Id) or nil
					if gid and (tNow - (ST.lastHangoutById[gid] or 0)) >= 20 then
						ST.lastHangoutById[gid] = tNow
						if F.invokeKost("Join", { Group = gid }) then
							F.pushLog(("Auto Hangout Grup #%d (penghuni makin betah)"):format(gid))
						end
						return
					end
				end
			end

			-- 6. Auto Buy Kamar Kos (Open, {Lot=C.buyLot}) cooldown 2.5d
			if C.autoBuyRoom and (os.clock() - ST.lastBuyRoomTs) >= 2.5 then
				ST.lastBuyRoomTs = os.clock()
				if F.buyNextRoom(C.buyLot, true) then return end
			end

			-- 7. Auto TP + Buka Tagihan Sewa (jeda otomatis saat PayScreen/CheckScreen/Receipt/RepairScreen terbuka + grace 1.8d setelah tutup)
			if C.autoTpTagih and not F.isManualModalOpen() and not F.getOpenRepairScreen()
				and (os.clock() - ST.lastModalClosedAt) >= 1.8 and (os.clock() - ST.lastTagihStep) >= 2.2 then
				if type(st.Rooms) == "table" then
					local dueIds = {}
					local tNow = os.clock()
					for rId, rm in pairs(st.Rooms) do
						if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Due and not rm.Tenant.Refuse then
							local rid = tonumber(rm.Id or rId)
							if rid and (ST.tagihCooldown[rid] or 0) <= tNow then table.insert(dueIds, rid) end
						end
					end
					table.sort(dueIds)
					if #dueIds > 0 then
						local rid = dueIds[1]
						ST.lastTagihStep = tNow
						ST.tagihCooldown[rid] = tNow + 12
						F.tpAndCollectRoom(rid)
						return
					end
				end
			end
		end)
		ST.rpcBusy = false
	end)
end

function F.stepAutomation(now)
	if not ST.alive then return end
	if C.autoPrompt and HAS_FIREPROMPT and not F.isManualModalOpen() and not F.getOpenRepairScreen() and (now - ST.lastPromptAction) >= C.promptDelay then
		local near = F.findNearbyPrompts(C.promptRange)
		if #near > 0 then
			ST.lastPromptAction = now
			if pcall(fireproximityprompt, near[1].inst) then
				ST.promptFired += 1
			end
		end
	end
	-- Auto-klik prompt "Perbaiki" bila karakter berdiri tepat di depan pintu kamar rusak (Gbr 3)
	if (C.autoRepair or C.autoMinigameRepair) and HAS_FIREPROMPT and not F.getOpenRepairScreen() and not F.isManualModalOpen() and (now - ST.lastPerbaikiFire) >= 3.2 then
		local repPrompt = F.findPromptForRoom(nil, { "perbaiki" }, 10)
		if repPrompt then
			ST.lastPerbaikiFire = now
			if pcall(fireproximityprompt, repPrompt) then
				ST.promptFired += 1
				F.pushLog("Auto-Klik prompt 'Perbaiki' depan pintu -> Auto Minigame siap menyelesaikan!")
			end
		end
	end
	if C.autoTpTrash and (now - ST.lastTrashTp) >= 1.5 then
		local _, tPos, tDist = F.findNearestPlotTrash()
		if tPos and tDist > 5 then
			ST.lastTrashTp = now
			F.teleportTo(tPos, "Sampah Plot")
		end
	end
	-- Pantau layar RepairScreen & transisi modal (grace 1.8d setelah tutup modal + reset handledRepairScr)
	local rsNow = F.getOpenRepairScreen()
	if rsNow then
		if ST.repairScreenAt == 0 then ST.repairScreenAt = now end
	else
		ST.repairScreenAt = 0
		ST.handledRepairScr = nil
	end
	local modalNow = F.isManualModalOpen() or (rsNow ~= nil)
	if ST.lastModalOpen and not modalNow then ST.lastModalClosedAt = now end
	ST.lastModalOpen = modalNow
	F.stepRemoteAutomations(now)
	pcall(F.stepPayCardGui, now)
	pcall(F.scanActiveChallengeGui, now)
end

------------------- PROTOCOL EXPORTER (UNTUK SAMBUNG KOSTREQUEST v2.1) -------------------
function F.exportSharedAndGui()
	local out = {
		placeId = game.PlaceId, placeVersion = game.PlaceVersion,
		capturedAt = os.date("!%Y-%m-%d %H:%M:%S UTC"),
		sharedModules = {},
		juraganGuiButtons = {},
		kostChangedRecent = ST.changedEvents,
	}
	local shared = S.RS:FindFirstChild("Shared")
	if shared then
		local targets = {
			"Remotes", "RoomRules", "Facilities", "Courts", "Vehicles",
			"Config.Balance", "Config.Checks", "Config.Applicants", "Config.Passes", "Config.Community", "Config.Guides",
		}
		for _, rel in ipairs(targets) do
			local cur = shared
			for seg in string.gmatch(rel, "[^%.]+") do cur = cur and cur:FindFirstChild(seg) end
			if cur and cur:IsA("ModuleScript") then
				local mod = F.safeRequire(cur)
				if mod then out.sharedModules["Shared." .. rel] = mod end
			end
		end
	end
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	if jk then
		local okG, gDesc = pcall(jk.GetDescendants, jk)
		if okG and type(gDesc) == "table" then
			for _, g in ipairs(gDesc) do
				if g:IsA("GuiButton") then
					local txt = g:IsA("TextButton") and (select(2, pcall(function() return g.Text end)) or "") or ""
					table.insert(out.juraganGuiButtons, { name = g.Name, full = g:GetFullName(), text = tostring(txt), vis = g.Visible })
					if #out.juraganGuiButtons >= 150 then break end
				end
			end
		end
	end
	local jsonTxt = F.safeJson(out)
	local ok, pathOrErr = F.writeOutFile(PROTO_DIR, "BK_Protocol.json", jsonTxt)
	if typeof(setclipboard) == "function" then pcall(setclipboard, jsonTxt) end
	local modN = 0
	for _ in pairs(out.sharedModules) do modN += 1 end
	local msg = ok
		and ("Tersimpan %s (%d modul Shared, %d tombol JuraganKost, %d event KostChanged) + disalin ke clipboard!"):format(pathOrErr, modN, #out.juraganGuiButtons, #ST.changedEvents)
		or ("Gagal tulis file: " .. tostring(pathOrErr))
	F.pushLog(msg)
	if UI.protoStatusLbl and UI.protoStatusLbl.Parent then UI.protoStatusLbl.Text = msg end
	F.notify("Export Protokol", ok and "BK_Protocol.json siap dikirim!" or "Gagal export", 4)
end

function F.dumpActiveGui()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	if not jk then F.notify("Dump GUI", "PlayerGui.JuraganKost tidak ditemukan.", 3); return end
	local out, cnt, trunc = { "-- Full GUI Dump: PlayerGui.JuraganKost | UTC: " .. os.date("!%Y-%m-%d %H:%M:%S") }, 0, false
	local function walk(inst, depth)
		if trunc or depth > 13 then return end
		cnt += 1
		if cnt % 200 == 0 then task.wait() end
		if cnt > 2800 then trunc = true; return end
		local okC, cls, nm = pcall(function() return inst.ClassName, inst.Name end)
		if not okC then return end
		local line = string.rep("  ", depth) .. tostring(nm) .. " [" .. tostring(cls) .. "]"
		if inst:IsA("GuiObject") then
			local okV, vis = pcall(function() return inst.Visible end)
			if okV then line = line .. (vis and " vis=1" or " vis=0") end
		end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			local okT, txt = pcall(function() return inst.Text end)
			if okT and type(txt) == "string" and txt ~= "" then
				if #txt > 70 then txt = string.sub(txt, 1, 70) .. "..." end
				line = line .. " text=" .. string.format("%q", txt)
			end
		end
		table.insert(out, line)
		local okCh, kids = pcall(inst.GetChildren, inst)
		if okCh and type(kids) == "table" then
			for _, ch in ipairs(kids) do walk(ch, depth + 1) end
		end
	end
	task.spawn(function()
		walk(jk, 0)
		if trunc then table.insert(out, "-- TRUNCATED at 2800 lines") end
		local txt = table.concat(out, "\n")
		local ok, pathOrErr = F.writeOutFile(PROTO_DIR, "BK_GuiDump.txt", txt)
		local msg = ok and ("Dump GUI OK (%d baris) -> %s"):format(#out, pathOrErr) or ("Gagal dump GUI: " .. tostring(pathOrErr))
		F.pushLog(msg)
		if UI.protoStatusLbl and UI.protoStatusLbl.Parent then UI.protoStatusLbl.Text = msg end
		F.notify("Dump GUI Aktif", ok and ("Tersimpan %d baris -> BK_GuiDump.txt"):format(#out) or "Gagal dump", 3.5)
	end)
end

------------------- UI ENGINE (AXAHUB V3 BLUE-CYAN LIGHT/DARK + 6 FONT) -------------------
local function matchThemeKey(col)
	if typeof(col) ~= "Color3" then return nil end
	for k, v in pairs(T) do if v == col then return k end end
	return nil
end

local function fontRoleOf(f)
	if f == Enum.Font.Code or f == Enum.Font.RobotoMono then return "mono" end
	if f == Enum.Font.GothamBlack or f == Enum.Font.GothamBold or f == Enum.Font.GothamSemibold
		or f == Enum.Font.FredokaOne or f == Enum.Font.SourceSansBold then
		return "bold"
	end
	return "regular"
end

local function New(cls, props, children)
	local o = Instance.new(cls)
	local fp = FONT_PRESETS[C.uiFont] or FONT_PRESETS.fredoka
	if props then
		for k, v in pairs(props) do
			if k == "BackgroundColor3" or k == "TextColor3" or k == "Color" or k == "ScrollBarImageColor3" then
				local tk = matchThemeKey(v)
				if tk then
					o[k] = T[tk]
					table.insert(UI.themeNodes, { obj = o, prop = k, key = tk })
				else o[k] = v end
			elseif k == "Font" then
				local role = fontRoleOf(v)
				o.Font = fp[role] or v
				table.insert(UI.fontNodes, { obj = o, role = role })
			else o[k] = v end
		end
	end
	if children then for _, ch in ipairs(children) do ch.Parent = o end end
	return o
end

local function bindClick(btn, fn)
	if not btn or type(fn) ~= "function" then return end
	pcall(function() btn.Active = true; btn.Selectable = true end)
	btn.Activated:Connect(fn)
end

local function makeCard(parent, props)
	local p = {
		BackgroundColor3 = T.Card,
		BackgroundTransparency = (C.uiTheme == "light") and 0.04 or 0.08,
		BorderSizePixel = 0, Parent = parent,
	}
	if props then for k, v in pairs(props) do p[k] = v end end
	return New("Frame", p, {
		New("UICorner", { CornerRadius = UDim.new(0, 10) }),
		New("UIStroke", { Thickness = 1.2, Color = T.Stroke, Transparency = (C.uiTheme == "light") and 0.42 or 0.45 }),
	})
end

function F.applyTheme(mode)
	local pal = THEMES[mode] or THEMES.light
	C.uiTheme = (mode == "dark") and "dark" or "light"
	for k, v in pairs(pal) do T[k] = v end
	for _, item in ipairs(UI.themeNodes) do
		if item.obj and item.obj.Parent and T[item.key] then
			pcall(function() item.obj[item.prop] = T[item.key] end)
		end
	end
	F.syncControls()
end

function F.applyFont(presetKey)
	local fp = FONT_PRESETS[presetKey] or FONT_PRESETS.fredoka
	C.uiFont = FONT_PRESETS[presetKey] and presetKey or "fredoka"
	for _, item in ipairs(UI.fontNodes) do
		if item.obj and item.obj.Parent then
			pcall(function() item.obj.Font = fp[item.role] or fp.regular end)
		end
	end
	F.syncControls()
end

function F.makeDraggable(handle, target)
	local dragging, dragInput, startInput, startPos, moved = false, nil, nil, nil, false
	F.track(handle.InputBegan:Connect(function(inp)
		if not dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			dragging, dragInput, startInput, startPos, moved = true, inp, inp.Position, target.Position, false
		end
	end))
	F.track(S.UIS.InputChanged:Connect(function(inp)
		if not dragging then return end
		local isTouch = (dragInput and dragInput.UserInputType == Enum.UserInputType.Touch and inp == dragInput)
		local isMouse = (dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement)
		if isTouch or isMouse then
			local d = inp.Position - startInput
			if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then moved = true end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	F.track(S.UIS.InputEnded:Connect(function(inp)
		if dragging and inp == dragInput then dragging, dragInput = false, nil end
	end))
	return function() return moved end
end

function F.switchTab(tabId)
	ST.activeTab = tabId
	for id, pg in pairs(UI.pages) do pg.Visible = (id == tabId) end
	F.syncControls()
end

function F.syncControls()
	for _, paint in pairs(UI.toggles) do paint() end
	for id, btn in pairs(UI.navBtns) do
		local on = (id == ST.activeTab)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	for tk, btn in pairs(UI.themeBtns) do
		local on = (C.uiTheme == tk)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	for fk, btn in pairs(UI.fontBtns) do
		local on = (C.uiFont == fk)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	for rk, btn in pairs(UI.rangeBtns) do
		local on = (C.promptRange == rk)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	for lk, btn in pairs(UI.lotBtns) do
		local on = (C.buyLot == lk)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	for dk, btn in pairs(UI.repairDelayBtns) do
		local on = (C.repairDelay == dk)
		btn.BackgroundColor3 = on and T.Cyan or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
	if UI.themeTopBtn and UI.themeTopBtn.Parent then
		UI.themeTopBtn.Text = (C.uiTheme == "light") and "DARK" or "LIGHT"
	end
end

function F.addSwitchRow(parent, order, title, sub, key, colOn, onChange)
	local row = makeCard(parent, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 44) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -80, 0, 16), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = title, Parent = row,
	})
	local subLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 21), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted, Text = sub, Parent = row,
	})
	local btn = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(58, 24),
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, Parent = row,
	}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function paint()
		btn.BackgroundColor3 = C[key] and colOn or T.CardSoft
		btn.TextColor3 = C[key] and T.Ink or T.Muted
		btn.Text = C[key] and "AKTIF" or "MATI"
	end
	paint()
	UI.toggles[key] = paint
	bindClick(btn, function()
		C[key] = not C[key]; paint(); F.saveConfig()
		F.pushLog(title .. " -> " .. (C[key] and "AKTIF" or "MATI"))
		if onChange then onChange(C[key]) end
	end)
	return subLbl
end

------------------- TAB BUILDERS (TERPISAH AGAR LOCALS < 50/200) -------------------
function F.buildHomeTab(pHome)
	local alertCard = makeCard(pHome, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 44) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Amber, Text = "LIVE ALERT KOST (GERBANG • PAKET • RUSAK • TAGIH • MALING)", Parent = alertCard,
	})
	UI.alertLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 20), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = "Memeriksa status live kost...", Parent = alertCard,
	})

	local kpiCard = makeCard(pHome, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 74) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "LIVE DASHBOARD KOST (PLOTS & LOTS REALTIME)", Parent = kpiCard,
	})
	UI.kostSummaryLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 46), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, Text = "Memuat data Plot...", Parent = kpiCard,
	})

	local roomCard = makeCard(pHome, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 96) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Green, Text = "RINGKASAN KAMAR, STAF & SAMPAH", Parent = roomCard,
	})
	UI.roomSummaryLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 68), BackgroundTransparency = 1,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Menunggu scan Lot1...", Parent = roomCard,
	})

	local logCard = makeCard(pHome, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 118) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "LOG AKTIVITAS", Parent = logCard,
	})
	UI.logLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -20, 1, -29),
		BackgroundColor3 = T.CodeBg, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 9,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = T.CodeText, Text = "BosKos Hub v2.6 siap.", Parent = logCard,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 7) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
	})
end

function F.buildRoiTab(pRoi)
	local roiCard = makeCard(pRoi, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 168) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 15), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "TOP 6 UPGRADE ROI TERCEPAT (BALIK MODAL TERCEPAT)", Parent = roiCard,
	})
	UI.roiLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 1, -30),
		BackgroundColor3 = T.CodeBg, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 9,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = T.CodeText, Text = "Menghitung ROI kamar & fasilitas...", Parent = roiCard,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 7) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
	})

	local staffCard = makeCard(pRoi, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 114) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "KATALOG STAF & GAJI (SHARED.CONFIG.STAFF)", Parent = staffCard,
	})
	UI.staffInfoLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -20, 1, -28), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Muted,
		Text = "1. Petugas Bersih: Rp800RB (Gaji 30RB)\n2. Satpam (Anti Penipu): Rp1.5JT (Gaji 40RB)\n3. Penagih Sewa: Rp2.5JT (Gaji 50RB)\n4. Tukang Servis: Rp3.5JT (Gaji 60RB)\n5. Resepsionis (KTP+Paket): Rp5JT (Gaji 70RB)",
		Parent = staffCard,
	})
end

function F.buildTeleportTab(pTp)
	local spotCard = makeCard(pTp, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 96) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "TELEPORT LOKASI PLOT SENDIRI (KOSTLAYOUT RESMI)", Parent = spotCard,
	})
	local sGrid = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 66), BackgroundTransparency = 1, Parent = spotCard,
	}, { New("UIGridLayout", { CellSize = UDim2.new(0.25, -4, 0, 28), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local SPOTS = {
		{ "Gerbang", function() F.teleportPlotSpot("Gate", "Gerbang Plot") end },
		{ "Lift",    function() F.teleportPlotSpot("Lift", "Lift") end },
		{ "Gazebo",  function() F.teleportPlotSpot("Gazebo", "Gazebo") end },
		{ "Dapur",   function() F.teleportPlotSpot("Kitchen", "Dapur") end },
		{ "Rak Paket", function() F.teleportPlotSpot("Rack", "Rak Paket") end },
		{ "Bak Sampah", function() F.teleportPlotSpot("Dump", "Bak Sampah") end },
		{ "Sampah Terdekat", function()
			local _, pos = F.findNearestPlotTrash()
			if pos then F.teleportTo(pos, "Sampah Plot") else F.notify("Sampah", "Tidak ada sampah aktif di plotmu!", 2.5) end
		end },
		{ "Plaza Top", function() F.teleportTo(Vector3.new(24.2, 3.0, -10.0), "Plaza Leaderboard") end },
	}
	for i, sp in ipairs(SPOTS) do
		local b = New("TextButton", {
			LayoutOrder = i, BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = sp[1], Parent = sGrid,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, sp[2])
	end

	-- Quick-TP Aksi Prioritas (100% Verified dari liveState.Rooms & liveState.Errands)
	local qCard = makeCard(pTp, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 84) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Amber, Text = "QUICK-TP AKSI PRIORITAS (LIVE STATE):", Parent = qCard,
	})
	local qGrid = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 54), BackgroundTransparency = 1, Parent = qCard,
	}, { New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 0, 24), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local QUICK_TP = {
		{ "Gerbang (KTP)", T.Lime, function() F.teleportPlotSpot("Gate", "Gerbang (Cek KTP)") end },
		{ "Rak Paket",     T.Cyan, function() F.teleportPlotSpot("Rack", "Rak Paket") end },
		{ "Kamar Paket",   T.Green, function()
			local pkgRm = F.getErrandDetails(ST.srvState)
			if pkgRm then F.teleportMyRoom(pkgRm) else F.notify("Paket", "Tidak ada paket aktif untuk diantar!", 2.5) end
		end },
		{ "Bin Penuh",     T.Cyan, function()
			local _, binRm = F.getErrandDetails(ST.srvState)
			if binRm then F.teleportMyRoom(binRm) else F.notify("Bin Sampah", "Tidak ada tong sampah kamar yang penuh!", 2.5) end
		end },
		{ "Kamar Tagih",   T.Amber, function()
			F.tpAndTagihNext()
		end },
		{ "Kamar Rusak",   T.Red, function()
			local st = ST.srvState
			if st and type(st.Rooms) == "table" then
				for id, rm in pairs(st.Rooms) do
					if type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant.Broken then
						local rid = tonumber(rm.Id or id)
						F.teleportMyRoom(rid)
						task.spawn(function() F.repairSingleRoom(rid) end)
						return
					end
				end
			end
			F.notify("Rusak", "Tidak ada kamar rusak saat ini!", 2.5)
		end },
	}
	for i, qt in ipairs(QUICK_TP) do
		local qb = New("TextButton", {
			LayoutOrder = i, BackgroundColor3 = qt[2], BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = qt[1], Parent = qGrid,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(qb, qt[3])
	end

	local flrCard = makeCard(pTp, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 56) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "LANTAI & ROOFTOP:", Parent = flrCard,
	})
	local fRow = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = flrCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5) }) })
	for idx, lbl in ipairs({ "Lantai 1", "Lantai 2", "Lantai 3", "Rooftop" }) do
		local b = New("TextButton", {
			Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = lbl, Parent = fRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.teleportPlotFloor(idx) end)
	end

	-- Daftar Dinamis HANYA Kamar Milik Sendiri (otomatis ikut ST.srvState.Rooms + Workspace.Plots)
	UI.roomTpCard = makeCard(pTp, { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 112) })
	UI.roomTpTitleLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0.58, -10, 0, 16), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Green, Text = "KAMAR SAYA (MEMUAT...):", Parent = UI.roomTpCard,
	})
	local btnTpIssue = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Size = UDim2.fromOffset(160, 20),
		BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8,
		TextColor3 = T.Ink, Text = "TP KAMAR RUSAK / TAGIH", Parent = UI.roomTpCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(btnTpIssue, function()
		local st = ST.srvState
		if st and type(st.Rooms) == "table" then
			for id, rm in pairs(st.Rooms) do
				if type(rm) == "table" and type(rm.Tenant) == "table" and (rm.Tenant.Broken or rm.Tenant.Due) then
					F.teleportMyRoom(tonumber(id) or rm.Id)
					return
				end
			end
		end
		F.notify("Kamar", "Tidak ada kamar rusak atau jatuh tempo saat ini!", 2.5)
	end)
	UI.roomTpGrid = New("Frame", {
		Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 1, -36), BackgroundTransparency = 1, Parent = UI.roomTpCard,
	}, { New("UIGridLayout", { CellSize = UDim2.new(0.25, -4, 0, 28), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

function F.syncRoomTeleportButtons(snap)
	if not (UI.roomTpGrid and UI.roomTpGrid.Parent) then return end
	local list = {}
	local seen = {}
	local st = ST.srvState
	if st and type(st.Rooms) == "table" then
		for id, rm in pairs(st.Rooms) do
			local rid = tonumber(rm and rm.Id or id)
			if rid and not seen[rid] then
				seen[rid] = true
				local ten = type(rm) == "table" and rm.Tenant or nil
				local tag = "KSG"
				if type(ten) == "table" then
					if ten.Broken then tag = "RUSAK!"
					elseif ten.Refuse and ten.Due then tag = "USIR!"
					elseif ten.Due then tag = "TAGIH"
					else tag = "ISI" end
				end
				table.insert(list, { id = rid, tag = tag })
			end
		end
	end
	for _, rm in ipairs(snap and snap.rooms or {}) do
		if not seen[rm.id] then
			seen[rm.id] = true
			table.insert(list, { id = rm.id, tag = rm.tenantId and "ISI" or "KSG" })
		end
	end
	table.sort(list, function(a, b) return a.id < b.id end)

	local sigParts = {}
	for _, x in ipairs(list) do table.insert(sigParts, x.id .. ":" .. x.tag) end
	local sig = table.concat(sigParts, "|")
	if sig == ST.lastRoomBtnSig then return end
	ST.lastRoomBtnSig = sig

	for _, ch in ipairs(UI.roomTpGrid:GetChildren()) do
		if ch:IsA("TextButton") or ch:IsA("TextLabel") then ch:Destroy() end
	end
	if UI.roomTpTitleLbl then
		UI.roomTpTitleLbl.Text = ("KAMAR SAYA (%d TERBUKA — KLIK TP):"):format(#list)
	end
	if #list == 0 then
		UI.roomTpCard.Size = UDim2.new(1, 0, 0, 72)
		New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.Gotham,
			TextSize = 9, TextColor3 = T.Muted, Text = "Belum ada kamar terdeteksi (tunggu State / Plot).", Parent = UI.roomTpGrid,
		})
		return
	end
	local rows = math.ceil(#list / 4)
	UI.roomTpCard.Size = UDim2.new(1, 0, 0, 38 + rows * 33)
	for i, item in ipairs(list) do
		local bg = item.tag == "RUSAK!" and T.Red
			or ((item.tag == "TAGIH" or item.tag == "USIR!") and T.Amber
			or (item.tag == "ISI" and T.CardSoft or T.BgDeep))
		local tc = (item.tag == "RUSAK!" or item.tag == "TAGIH" or item.tag == "USIR!") and T.Ink or T.Text
		local b = New("TextButton", {
			LayoutOrder = i, BackgroundColor3 = bg, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = tc,
			Text = ("R%d • %s"):format(item.id, item.tag), Parent = UI.roomTpGrid,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function()
			if item.tag == "TAGIH" then
				F.tpAndCollectRoom(item.id)
			elseif item.tag == "RUSAK!" then
				F.teleportMyRoom(item.id)
				task.spawn(function() F.repairSingleRoom(item.id) end)
			else
				F.teleportMyRoom(item.id)
			end
		end)
	end
end

function F.buildAutoTab(pAuto)
	-- Kartu Utama: Beli Kamar Kos (100% Verified: InvokeServer("Open", {Lot=lotId}))
	local buyCard = makeCard(pAuto, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 102) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "BELI / BUKA KAMAR KOS (KostRequest: Open)", Parent = buyCard,
	})
	UI.nextRoomLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = "Menghitung kamar berikutnya & biaya...", Parent = buyCard,
	})
	local lotRow = New("Frame", {
		Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1, Parent = buyCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5) }) })
	for l = 1, 4 do
		local lb = New("TextButton", {
			Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = "Lot " .. tostring(l), Parent = lotRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(lb, function() C.buyLot = l; F.saveConfig(); F.syncControls(); pcall(F.refreshDashboard) end)
		UI.lotBtns[l] = lb
	end
	local btnBuyNow = New("TextButton", {
		Position = UDim2.fromOffset(10, 68), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = T.Green,
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink,
		Text = "BELI / BUKA KAMAR BERIKUTNYA SEKARANG", Parent = buyCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	bindClick(btnBuyNow, function()
		task.spawn(function() F.buyNextRoom(C.buyLot, false); pcall(F.refreshDashboard) end)
	end)

	-- Kartu Aksi Instan 1-Klik & Timing Repair (Bypass semua 8 minigame perbaikan + Auto Finish Layar Aktif)
	local batchCard = makeCard(pAuto, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 110) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "AKSI 1-KLIK & JEDA REPAIR (MinTime.Repair = 1.0s + AUTO-TP PINTU):", Parent = batchCard,
	})
	local bRow = New("Frame", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = batchCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
	local btnRepAll = New("TextButton", {
		Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "PERBAIKI SEMUA RUSAK", Parent = bRow,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bindClick(btnRepAll, F.repairAllBroken)
	local btnCleanAll = New("TextButton", {
		Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Green, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "SAPU SEMUA SAMPAH", Parent = bRow,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bindClick(btnCleanAll, F.cleanAllTrash)

	local bRow2 = New("Frame", {
		Position = UDim2.fromOffset(10, 50), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = batchCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
	local btnFinishOpen = New("TextButton", {
		Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Amber, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink,
		Text = "SELESAIKAN MINIGAME AKTIF", Parent = bRow2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bindClick(btnFinishOpen, function() task.spawn(function() F.finishOpenRepairScreen(true) end) end)
	local btnTpTagih = New("TextButton", {
		Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink,
		Text = "TP & TAGIH SEWA BERIKUTNYA", Parent = bRow2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bindClick(btnTpTagih, function() task.spawn(F.tpAndTagihNext) end)

	local dRow = New("Frame", {
		Position = UDim2.fromOffset(10, 80), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1, Parent = batchCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5) }) })
	for _, dOpt in ipairs({ { 1.15, "1.15s (Min)" }, { 1.25, "1.25s (Aman)" }, { 1.8, "1.8s (Anti-Lag)" } }) do
		local db = New("TextButton", {
			Size = UDim2.new(1 / 3, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = dOpt[2], Parent = dRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(db, function() C.repairDelay = dOpt[1]; F.saveConfig(); F.syncControls() end)
		UI.repairDelayBtns[dOpt[1]] = db
	end

	-- Toggle Utama (DEFAULT ON sesuai permintaan) + Otomasi Remote Verified
	F.addSwitchRow(pAuto, 3, "AUTO GESEK KARTU & TAHAN PIN (DEFAULT ON • GUI)", "Gesek kartu mulus adaptif ke bawah + tahan 'TAHAN: TUTUP MATA' otomatis (minimize BOS dulu!)", "autoPayCard", T.Green)
	F.addSwitchRow(pAuto, 4, "AUTO MINIGAME REPAIR — 8 MINIGAME (DEFAULT ON)", "Otomatis selesaikan Pipa/Lampu/Kabel/Toilet/Kecoa/Dipan/Kunci/WiFi (>=1.25s) + tutup Nanti", "autoMinigameRepair", T.Cyan)
	F.addSwitchRow(pAuto, 5, "AUTO PERBAIKI KERUSAKAN (DEFAULT ON)", "Auto-TP pintu + bypass 8 minigame + auto-klik prompt 'Perbaiki' depan pintu", "autoRepair", T.Cyan)
	F.addSwitchRow(pAuto, 6, "AUTO-TP KE PINTU SAAT AKSI (DEFAULT ON)", "Otomatis TP tepat ke koridor depan pintu/sampah agar lolos cek jarak server lalu kembali", "autoTpAction", T.Lime)
	F.addSwitchRow(pAuto, 7, "SCANNER ANTI-PENIPU (DEFAULT ON • HUD PASIF)", "Deteksi FOTOKOPI/TYPO/LAMBANG/KTP UV/Uang UV/Cerita Odd saat PayScreen/CheckScreen buka", "scamDetector", T.Green)
	F.addSwitchRow(pAuto, 8, "AUTO TP + BUKA TAGIHAN SEWA", "Otomatis TP ke tiap kamar TAGIH & picu prompt Tagih (jeda saat layar bayar terbuka)", "autoTpTagih", T.Amber)
	F.addSwitchRow(pAuto, 9, "AUTO BUY KAMAR KOS (Open)", "Otomatis buka kamar baru di Lot terpilih saat Cash cukup & tukang kosong", "autoBuyRoom", T.Lime)
	F.addSwitchRow(pAuto, 10, "AUTO SAPU SAMPAH (Clean)", "Otomatis sapu sampah aktif via remote + Auto-TP fallback (+Rp5RB)", "autoClean", T.Green)
	F.addSwitchRow(pAuto, 11, "AUTO NIMBRUNG HANGOUT (Join)", "Otomatis ikut ngobrol grup penghuni tiap 20d agar penghuni makin betah", "autoHangout", T.Lime)
	F.addSwitchRow(pAuto, 12, "AUTO USIR PENUNGGAK (Evict)", "Auto-TP pintu + usir penghuni yang menolak bayar & jatuh tempo", "autoEvict", T.Amber)
	F.addSwitchRow(pAuto, 13, "AUTO TANGKAP MALING (Catch)", "Otomatis kirim Catch saat event state.Thief aktif", "autoCatch", T.Red)

	UI.promptSubLbl = F.addSwitchRow(
		pAuto, 14, "AUTO PROMPT TERDEKAT",
		HAS_FIREPROMPT and ("Picu ProximityPrompt <= " .. tostring(C.promptRange) .. " stud (skip Bangun/Upgrade/Gabung)")
			or "Executor tidak mendukung fireproximityprompt",
		"autoPrompt", T.Green
	)
	F.addSwitchRow(pAuto, 15, "AUTO TP KE SAMPAH PLOT SENDIRI", "Teleport ke Workspace.Estate.Trash di plotmu (opsional)", "autoTpTrash", T.Cyan)

	local rngCard = makeCard(pAuto, { LayoutOrder = 16, Size = UDim2.new(1, 0, 0, 52) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "JARAK AUTO PROMPT (STUD):", Parent = rngCard,
	})
	local rRow = New("Frame", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1, Parent = rngCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
	for _, rVal in ipairs({ 12, 22, 30, 40 }) do
		local rb = New("TextButton", {
			Size = UDim2.new(0.25, -5, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = tostring(rVal) .. " stud", Parent = rRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(rb, function() C.promptRange = rVal; F.saveConfig(); F.syncControls() end)
		UI.rangeBtns[rVal] = rb
	end

	-- 3 Fitur yang belum ada schema payload-nya (disajikan jujur, 0 tebakan!)
	local LOCKED = {
		{ "AUTO SUBMIT BAYAR (Tunai/QR)", "Kartu sudah 100% Auto-GUI! Tunai/QR butuh log Pay atau dump PayScreen" },
		{ "AUTO UPGRADE PERABOT / STAF",  "Butuh nama action & argumen dari Client/KostPanel" },
		{ "AUTO CEK KTP & ANTAR PAKET",   "Butuh argumen CheckScreen & Errand dari Client/World" },
	}
	for idx, mod in ipairs(LOCKED) do
		local c = makeCard(pAuto, { LayoutOrder = 16 + idx, Size = UDim2.new(1, 0, 0, 42) })
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -96, 0, 15), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Text, Text = mod[1], Parent = c,
		})
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 20), Size = UDim2.new(1, -96, 0, 18), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Muted, Text = mod[2], Parent = c,
		})
		New("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(80, 20),
			BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8,
			TextColor3 = T.Amber, Text = "BUTUH LOG", Parent = c,
		}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
end

function F.buildProtoAndSettingsTab(pProto, pSet)
	-- TAB PROTOKOL
	local pCard = makeCard(pProto, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 178) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 15), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "EXPORT PROTOKOL & DUMP FULL GUI (BUKA FITUR v2.4)", Parent = pCard,
	})
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 34), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted,
		Text = "Export Shared.Remotes + KostChanged ke BK_Protocol.json, atau dump seluruh struktur PlayerGui.JuraganKost (termasuk PayScreen/CheckScreen/KostPanel yang sedang terbuka) ke BK_GuiDump.txt.",
		Parent = pCard,
	})
	local btnExp = New("TextButton", {
		Position = UDim2.fromOffset(10, 60), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = T.Lime,
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink,
		Text = "EXPORT BK_Protocol.json + SALIN CLIPBOARD", Parent = pCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	bindClick(btnExp, F.exportSharedAndGui)

	local btnDumpGui = New("TextButton", {
		Position = UDim2.fromOffset(10, 92), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = T.Cyan,
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink,
		Text = "DUMP FULL GUI AKTIF (PlayerGui.JuraganKost -> BK_GuiDump.txt)", Parent = pCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	bindClick(btnDumpGui, F.dumpActiveGui)

	UI.protoStatusLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 124), Size = UDim2.new(1, -20, 0, 48),
		BackgroundColor3 = T.CodeBg, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 9,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = T.CodeText, Text = ST.lastChangedSummary, Parent = pCard,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 6) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})

	-- TAB PENGATURAN
	local thCard = makeCard(pSet, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 56) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "TEMA TAMPILAN (BLUE-CYAN SOFT):", Parent = thCard,
	})
	local thRow = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = thCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
	for _, td in ipairs({ { id = "light", lbl = "Soft Light (Default)" }, { id = "dark", lbl = "Soft Dark Ocean" } }) do
		local b = New("TextButton", {
			Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = td.lbl, Parent = thRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.applyTheme(td.id); F.saveConfig() end)
		UI.themeBtns[td.id] = b
	end

	local fnCard = makeCard(pSet, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 82) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "PILIH FONT (6 PRESET):", Parent = fnCard,
	})
	local fnGrid = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 50), BackgroundTransparency = 1, Parent = fnCard,
	}, { New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 0, 22), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for idx, fk in ipairs({ "fredoka", "gotham", "nunito", "ubuntu", "source", "code" }) do
		local b = New("TextButton", {
			LayoutOrder = idx, BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Text,
			Text = FONT_PRESETS[fk].label, Parent = fnGrid,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.applyFont(fk); F.saveConfig() end)
		UI.fontBtns[fk] = b
	end

	local actCard = makeCard(pSet, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 44) })
	local btnUnload = New("TextButton", {
		Position = UDim2.fromOffset(10, 9), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = T.Red,
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
		Text = "TUTUP & BERSIHKAN BOSKOS HUB", Parent = actCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	bindClick(btnUnload, function() F.destroy() end)
end

function F.buildUI()
	F.loadConfig()
	local pal = THEMES[C.uiTheme] or THEMES.light
	for k, v in pairs(pal) do T[k] = v end

	local gui = New("ScreenGui", {
		Name = "BosKos_Hub", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 60, Parent = F.getGuiParent(),
	})
	UI.gui = gui

	-- Floating Passive Scam Scanner Banner (tampil otomatis hanya saat PayScreen / CheckScreen terbuka)
	UI.scamBanner = New("Frame", {
		Name = "ScamBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.68, 0, 0, 30), BackgroundColor3 = T.Card, BorderSizePixel = 0,
		Visible = false, ZIndex = 20, Parent = gui,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIStroke", { Thickness = 1.5, Color = T.Stroke }),
	})
	UI.scamLbl = New("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 11, TextScaled = false, TextWrapped = true,
		TextColor3 = T.Text, Text = "", ZIndex = 21, Parent = UI.scamBanner,
	})

	local win = New("Frame", {
		Name = "MainWin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(580, 390), BackgroundColor3 = T.BgDeep, BorderSizePixel = 0,
		ClipsDescendants = true, Parent = gui,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("UIStroke", { Thickness = 1.5, Color = T.Stroke, Transparency = 0.35 }),
	})
	UI.mainWin = win

	local uiScale = New("UIScale", { Scale = 1, Parent = win })
	local function rescale()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1024, 768)
		uiScale.Scale = math.clamp(math.min((vp.X - 24) / 580, (vp.Y - 28) / 390, 1.05), 0.58, 1.05)
	end
	rescale()
	if workspace.CurrentCamera then
		F.track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
	end

	local header = New("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.Glass, BorderSizePixel = 0, Parent = win })
	New("TextLabel", {
		Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(300, 17), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = "AXAHUB — SIMULATOR BOS KOS v2.6", Parent = header,
	})
	UI.subLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 22), Size = UDim2.fromOffset(380, 13), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted, Text = "Menghubungkan data Kost live...", Parent = header,
	})

	local function mkHBtn(rOff, w, txt, bg, tc)
		return New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rOff, 0.5, 0),
			Size = UDim2.fromOffset(w, 24), BackgroundColor3 = bg, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = tc or T.Text, Text = txt, Parent = header,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	end
	local closeBtn = mkHBtn(10, 26, "X", T.Red, Color3.new(1, 1, 1))
	local minBtn   = mkHBtn(42, 26, "-", T.CardSoft, T.Text)
	UI.themeTopBtn = mkHBtn(74, 52, C.uiTheme == "light" and "DARK" or "LIGHT", T.CardSoft, T.Lime)

	local dock = New("TextButton", {
		Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -68, 0.45, 0),
		BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
		TextSize = 13, TextColor3 = T.Ink, Text = "BOS", Visible = false, Parent = gui,
	}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Thickness = 1.6, Color = T.Stroke }) })

	F.makeDraggable(header, win)
	local dockDragged = F.makeDraggable(dock, dock)

	bindClick(UI.themeTopBtn, function() F.applyTheme(C.uiTheme == "light" and "dark" or "light"); F.saveConfig() end)
	bindClick(minBtn, function() win.Visible = false; dock.Visible = true end)
	bindClick(dock, function() if dockDragged() then return end; dock.Visible = false; win.Visible = true end)
	bindClick(closeBtn, function() F.destroy() end)

	local navBar = New("Frame", {
		Position = UDim2.fromOffset(10, 46), Size = UDim2.new(1, -20, 0, 28),
		BackgroundColor3 = T.Glass, BorderSizePixel = 0, Parent = win,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }),
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local host = New("Frame", { Position = UDim2.fromOffset(10, 80), Size = UDim2.new(1, -20, 1, -90), BackgroundTransparency = 1, Parent = win })

	local TABS = {
		{ id = "home",     lbl = "BERANDA" },
		{ id = "roi",      lbl = "ROI UPGRADE" },
		{ id = "tp",       lbl = "TELEPORT" },
		{ id = "auto",     lbl = "OTOMASI" },
		{ id = "proto",    lbl = "PROTOKOL" },
		{ id = "settings", lbl = "ATUR" },
	}
	for i, td in ipairs(TABS) do
		local b = New("TextButton", {
			LayoutOrder = i, Size = UDim2.new(1 / #TABS, -4, 1, 0), BackgroundColor3 = T.CardSoft,
			BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text,
			Text = td.lbl, Parent = navBar,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.switchTab(td.id) end)
		UI.navBtns[td.id] = b

		local pg = New("ScrollingFrame", {
			Name = "Tab_" .. td.id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, Parent = host,
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }),
		})
		UI.pages[td.id] = pg
	end

	F.buildHomeTab(UI.pages.home)
	F.buildRoiTab(UI.pages.roi)
	F.buildTeleportTab(UI.pages.tp)
	F.buildAutoTab(UI.pages.auto)
	F.buildProtoAndSettingsTab(UI.pages.proto, UI.pages.settings)

	F.switchTab("home")
	F.syncControls()
end

function F.refreshDashboard()
	local snap = F.readMyKostSnapshot()
	local st = ST.srvState
	local cashTxt = (st and tonumber(st.Cash)) and F.formatRp(st.Cash) or "-"
	local lvTxt   = (st and tonumber(st.Level)) and ("Lv" .. tostring(st.Level)) or "-"
	local repTxt  = (st and tonumber(st.Reputation)) and (tostring(st.Reputation) .. "%") or "-"
	local brokenN, dueN, refuseN = 0, 0, 0
	if st and type(st.Rooms) == "table" then
		for _, rm in pairs(st.Rooms) do
			if type(rm) == "table" and type(rm.Tenant) == "table" then
				if rm.Tenant.Broken then brokenN += 1 end
				if rm.Tenant.Due then dueN += 1 end
				if rm.Tenant.Refuse and rm.Tenant.Due then refuseN += 1 end
			end
		end
	end
	local waitingOn = F.isWaitingActive(st)
	local thiefOn   = F.isThiefActive(st)
	local pkgN, dumpN, binN, errTot = F.getErrandCounts(st)
	local pkgRm, binRm, carryTxt = F.getErrandDetails(st)
	local trashN = #F.getActiveTrashSlots(st)
	local streakN = (st and tonumber(st.Streak)) or 0

	if UI.subLbl and UI.subLbl.Parent then
		UI.subLbl.Text = ("%s • Cash %s • %s • Streak %d • Rusak:%d Tagih:%d"):format(
			snap.plotName or "NoPlot", cashTxt, lvTxt, streakN, brokenN, dueN
		)
	end
	if UI.alertLbl and UI.alertLbl.Parent then
		local flags = {}
		if thiefOn then table.insert(flags, "MALING!") end
		if waitingOn then table.insert(flags, "TAMU KTP DI GERBANG") end
		if brokenN > 0 then table.insert(flags, ("RUSAK:%d"):format(brokenN)) end
		if dueN > 0 then table.insert(flags, ("TAGIH:%d (%s)%s"):format(dueN, F.formatRp(snap.dueBillTotal or 0), refuseN > 0 and (" USIR:" .. refuseN) or "")) end
		if pkgN > 0 then table.insert(flags, ("PAKET->R%s"):format(tostring(pkgRm or "?"))) end
		if binN > 0 then table.insert(flags, ("BIN->R%s"):format(tostring(binRm or "?"))) end
		if dumpN > 0 then table.insert(flags, ("BAK:%d"):format(dumpN)) end
		if carryTxt then table.insert(flags, "BAWA:" .. carryTxt) end
		if trashN > 0 then table.insert(flags, ("SAMPAH:%d"):format(trashN)) end
		UI.alertLbl.Text = #flags > 0 and table.concat(flags, " • ") or ("Semua aman! Streak: %d tepat beruntun"):format(streakN)
		UI.alertLbl.TextColor3 = (thiefOn or brokenN > 0) and T.Red or ((waitingOn or dueN > 0 or errTot > 0) and T.Amber or T.Green)
	end
	if UI.kostSummaryLbl and UI.kostSummaryLbl.Parent then
		local facNames = {}
		for k in pairs(snap.facilities) do table.insert(facNames, k) end
		table.sort(facNames)
		UI.kostSummaryLbl.Text = ("%s (%s) • Cash: %s • %s • Rep: %s%s\nEst. Sewa: %s/%dd (Fasilitas +%d%%: %s)\nStaf (%d): %s • Gaji: %s"):format(
			snap.title, snap.plotName or "-", cashTxt, lvTxt, repTxt, snap.ganda and " • 2X" or "",
			F.formatRp(snap.estRentPerCycle), snap.rentPeriod, snap.facBonusPct,
			#facNames > 0 and table.concat(facNames, ",") or "-",
			#snap.staffList, #snap.staffList > 0 and table.concat(snap.staffList, ",") or "-",
			F.formatRp((st and tonumber(st.Salary)) or snap.staffSalary)
		)
	end
	if UI.nextRoomLbl and UI.nextRoomLbl.Parent then
		local nxtId, nxtCost, maxSlot = F.getNextRoomInfo(C.buyLot)
		if not nxtId then
			UI.nextRoomLbl.Text = ("Lot %d: semua %d kamar di lantai aktif sudah terbuka!"):format(C.buyLot, maxSlot)
		else
			local costStr = nxtCost and F.formatRp(nxtCost) or "Cek server"
			local cukup = (st and tonumber(st.Cash) and nxtCost) and (tonumber(st.Cash) >= nxtCost and " [CUKUP]" or " [KURANG]") or ""
			UI.nextRoomLbl.Text = ("Lot %d -> Kamar berikutnya: R%d | Biaya: %s | Cash: %s%s"):format(C.buyLot, nxtId, costStr, cashTxt, cukup)
		end
	end
	pcall(F.syncRoomTeleportButtons, snap)
	if UI.roomSummaryLbl and UI.roomSummaryLbl.Parent then
		local lines = {}
		for i = 1, math.min(5, #snap.rooms) do
			local rm = snap.rooms[i]
			table.insert(lines, ("R%-2d [%s] Lv(%s) -> %s"):format(
				rm.id, rm.tenantId and "ISI" or "KOSONG", table.concat(rm.levels, ","), F.formatRp(rm.rent)
			))
		end
		if #snap.rooms > 5 then table.insert(lines, ("... +%d kamar lainnya | Sampah plot: %d (Lot: %s)"):format(#snap.rooms - 5, snap.worldTrashNear, #snap.trashSlots > 0 and table.concat(snap.trashSlots, ",") or "bersih"))
		else table.insert(lines, ("Sampah plot: %d (Lot: %s)"):format(snap.worldTrashNear, #snap.trashSlots > 0 and table.concat(snap.trashSlots, ",") or "bersih")) end
		UI.roomSummaryLbl.Text = table.concat(lines, "\n")
	end
	if UI.roiLbl and UI.roiLbl.Parent then
		if #snap.topRoi == 0 then
			UI.roiLbl.Text = "Belum ada rekomendasi upgrade (pastikan Plot sudah dimuat)."
		else
			local lines = {}
			for i, r in ipairs(snap.topRoi) do
				table.insert(lines, ("%d. %s\n   Biaya %s | +%s/siklus | Balik modal %.1f siklus (~%.0f mnt)"):format(
					i, r.label, F.formatRp(r.cost), F.formatRp(r.gain), r.cycles, (r.cycles * snap.rentPeriod) / 60
				))
			end
			UI.roiLbl.Text = table.concat(lines, "\n")
		end
	end
	if UI.promptSubLbl and UI.promptSubLbl.Parent then
		UI.promptSubLbl.Text = HAS_FIREPROMPT
			and ("Picu ProximityPrompt <= %d stud • terpicu: %d (peta: %d)"):format(C.promptRange, ST.promptFired, ST.promptCount)
			or "Executor tidak mendukung fireproximityprompt"
	end
end

function F.destroy()
	ST.alive = false
	if S.VIM then pcall(function() S.VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1) end) end
	for _, c in ipairs(ST.conns) do pcall(function() c:Disconnect() end) end
	table.clear(ST.conns)
	if UI.gui and UI.gui.Parent then pcall(function() UI.gui:Destroy() end) end
	if _G.__BosKosHubCleanup == F.destroy then _G.__BosKosHubCleanup = nil end
	if getgenv and getgenv().__BK_HUB and getgenv().__BK_HUB.destroy == F.destroy then getgenv().__BK_HUB = nil end
end

------------------- STARTUP & HEARTBEAT -------------------
_G.__BosKosHubCleanup = F.destroy
if getgenv then getgenv().__BK_HUB = { destroy = F.destroy, C = C, ST = ST, F = F } end

F.initGameBindings()
F.initPromptRegistry()
local okUi, errUi = pcall(F.buildUI)
if not okUi then
	warn("[BosKosHub] Gagal build UI:", errUi)
	F.notify("BosKos Hub Error", tostring(errUi), 5)
	return
end

pcall(F.refreshDashboard)
F.pushLog("BosKos Hub v2.6 aktif — Auto Gesek Kartu & Tahan PIN (GUI, DEFAULT ON) + Auto Minigame Repair + Auto TP Tagih siap!")
F.notify("AXAHUB — Simulator Bos Kos v2.6", "Aktif! Auto Gesek Kartu & Tahan PIN (DEFAULT ON) + Auto Minigame Repair siap.", 4)

do
	local lastRefresh = 0
	F.track(S.RunService.Heartbeat:Connect(function()
		if not ST.alive then return end
		local now = os.clock()
		F.stepAutomation(now)
		if (now - lastRefresh) >= 1.2 then
			lastRefresh = now
			if UI.mainWin and UI.mainWin.Visible then
				pcall(F.refreshDashboard)
			end
		end
	end))
end
