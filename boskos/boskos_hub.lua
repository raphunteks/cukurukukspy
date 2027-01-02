--==========================================================
--  boskos_hub.lua (v5.1 — AXAHUB STANDALONE: SIMULATOR BOS KOS)
--  PlaceId Target: 80903798759215 (Simulator Bos Kos / Juragan Kost Simulator, Ver 76)
--  100% Berbasis Dump Nyata (27 Modul Shared + BK_GuiDump.txt + BK_GuiDump 2.txt + BK_GuiDump 3.txt + BK_GuiDumpV2.txt + SS GUI):
--    + FIX PAYCASH ('UANG KURANG' / 'MENERIMA UANG') & AUTO TP TEMPAT LIMBAH (Dump) v5.1:
--        1) Fix PayCash: jika terdeteksi `uang_uv_palsu` / `FOTOKOPI` / `ST.payScamDetected` atau uang kurang -> langsung klik 'Uang kurang' via `F.vimSafeClickBtn` (ZERO 0-arg `c:Fire()`, retry 4x sampai layar tutup!); jika 0 FOTOKOPI & uang cukup -> langsung klik 'Menerima Uang'!
--        2) Auto Sapu Sampah + TP Plot & Tempat Limbah (`Shared.KostLayout.Dump = (24,0,-4)`): otomatis TP ke Tempat Limbah saat membawa sampah (`Errands.Carry.Kind == "Trash"`) / bak penuh (`Errands.Dump`) + TP ke Bin Kamar penuh (`Errands.Bins`) + tombol 'Tempat Limbah' di KOSTLAYOUT RESMI!
--    + ANTI SALAH TP PLOT + 8/8 REPAIR VISUAL SOLVER + KTP 7/7 FULL AUTO (FOTO/CERITA/TERIMA/TOLAK/POPUP) + TAB OTOMASI 9 TOGGLE RAPI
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
	configVer               = 35,
	uiTheme                 = "light",   -- "light" (Blue-Cyan Soft Light) | "dark" (Blue-Cyan Soft Dark)
	uiFont                  = "fredoka", -- "fredoka" | "gotham" | "nunito" | "ubuntu" | "source" | "code"
	autoMinigameTagih       = true,      -- MASTER DEFAULT ON: Kartu + Uang Tunai + QR + Kuitansi/Cutscene + Scanner KTP 6/7
	autoPayCard             = true,      -- Sub-flag: Pure-GUI Auto Gesek Kartu ke bawah + Auto Tahan "TAHAN: TUTUP MATA"
	autoPayCash             = true,      -- Sub-flag: Pure-GUI Auto Uang Tunai (sorot/ketuk FOTOKOPI + hitung -> klik Uang kurang / Menerima Uang)
	autoPayQR               = true,      -- Sub-flag: Pure-GUI Auto Pindai Kode QR (geser bingkai kuning ikut QR + auto tap HP mati)
	autoSkipReceiptCutscene = true,      -- Sub-flag: otomatis klik "Cap Lunas"/"Topi Pelunasan" -> "SELESAI" di Receipt & "LEWATI" di Cutscene!
	autoMinigameRepair      = true,      -- MASTER DEFAULT ON: otomatis selesaikan semua 8 minigame RepairScreen + autoRepair
	autoRepair              = true,      -- Sub-flag: otomatis perbaiki kamar rusak (Auto-TP pintu + RepairStart -> >=1.25s -> Repair)
	autoTpAction            = true,      -- MASTER DEFAULT ON: otomatis TP ke depan pintu (Repair, Tagih, Calon Penghuni, Sampah, Evict) lalu kembali aman
	autoTpTagih             = true,      -- Sub-flag: otomatis TP terstruktur ke kamar TAGIH + picu prompt "Tagih"
	autoTpApplicant         = true,      -- Sub-flag: otomatis TP ke Calon Penghuni di gerbang + buka CheckScreen KTP!
	scamDetector            = true,      -- Sub-flag: Passive read-only HUD Scanner di PayScreen & CheckScreen (0 remote)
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
	lastApplicantStep  = 0,
	tpActionUntil      = 0,
	lastModalOpen      = false,
	lastModalClosedAt  = 0,
	repairScreenAt     = 0,
	repairScrRef       = nil,
	repairCacheNode    = nil,
	repairCacheTitle   = nil,
	lastRepairScanAt   = 0,
	repairScrTries     = 0,
	repairNextTryAt    = 0,
	repairDoneOnSrv    = nil,
	repairTitle        = "",
	repairBannerMsg    = "",
	repairGuiBusy      = false,
	lastRepairGuiAt    = 0,
	lastNantiTryAt     = 0,
	nantiClosing       = false,
	handledRepairScr   = nil,
	vimIsDown          = false,
	vimLastX           = 0,
	vimLastY           = 0,
	vimUsedInModal     = false,
	vimLoweredGui      = false,
	vimPressLock       = false,
	useTouchMode       = (S.UIS.TouchEnabled == true),
	touchSeq           = 9100,
	activeTouchId      = 0,
	needJoyRestoreAt   = 0,
	payCardBusy        = false,
	payCashBusy        = false,
	lastCashTryAt      = 0,
	payCashSweptScr    = nil,
	payCashTries       = 0,
	payCashLastClick   = 0,
	payQrBusy          = false,
	lastQrTryAt        = 0,
	lastReceiptTryAt   = 0,
	receiptBusy        = false,
	receiptScrRef      = nil,
	receiptSeenAt      = 0,
	receiptTries       = 0,
	lastReceiptBtn     = nil,
	lastReceiptTxt     = "",
	payScreenSeenAt    = 0,
	ktpCheckedScr      = nil,
	ktpCheckedKeys     = {},
	ktpUvTries         = 0,
	ktpUvLastTry       = 0,
	ktpUvResult        = nil,
	ktpUvClosed        = false,
	ktpStoryOdd        = false,
	ktpAskTries        = 0,
	ktpAskLastTry      = 0,
	ktpAskedQs         = {},
	ktpSeenAt          = 0,
	ktpLastMarkAt      = 0,
	ktpLastAskAt       = 0,
	ktpLastTanyaLeft   = -1,
	ktpPendingQKey     = nil,
	ktpDecideTries     = 0,
	ktpDecideLastTry   = 0,
	ktpResultSeenAt    = 0,
	ktpResultTries     = 0,
	ktpResultLastTry   = 0,
	ktpActionBusy      = false,
	lastCardTryAt      = 0,
	cardSwipeDur       = 0.58,
	cardAttempts       = 0,
	lastCardScreen     = nil,
	lastCardImgId      = nil,
	lastCardPosY       = nil,
	cardStableSince    = 0,
	lastSaldoResetAt   = 0,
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
	local needSave = false
	if tonumber(data.configVer) and tonumber(data.configVer) >= 35 then
		if type(data.autoMinigameTagih) == "boolean" then C.autoMinigameTagih = data.autoMinigameTagih else C.autoMinigameTagih = true end
		if type(data.autoMinigameRepair) == "boolean" then C.autoMinigameRepair = data.autoMinigameRepair else C.autoMinigameRepair = true end
		if type(data.autoTpAction) == "boolean" then C.autoTpAction = data.autoTpAction else C.autoTpAction = true end
	else
		-- Migrasi sekali ke v3.9 (9 toggle ringkas): 3 master utama langsung DEFAULT ON!
		C.configVer = 35
		C.autoMinigameTagih = true
		C.autoMinigameRepair = true
		C.autoTpAction = true
		needSave = true
	end
	-- Sinkronkan seluruh sub-flag dari 3 master key secara konsisten (anti desync!)
	C.autoPayCard             = C.autoMinigameTagih
	C.autoPayCash             = C.autoMinigameTagih
	C.autoPayQR               = C.autoMinigameTagih
	C.autoSkipReceiptCutscene = C.autoMinigameTagih
	C.scamDetector            = C.autoMinigameTagih
	C.autoRepair              = C.autoMinigameRepair
	C.autoTpTagih             = C.autoTpAction
	C.autoTpApplicant         = C.autoTpAction
	-- 6 toggle aksi manual mulai OFF saat reload demi keamanan
	C.autoPrompt = false; C.autoTpTrash = false; C.autoBuyRoom = false
	C.autoClean = false; C.autoHangout = false
	C.autoEvict = false; C.autoCatch = false
	if needSave then F.saveConfig() end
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
	-- Bangun indeks frasa cerita palsu (Odd) dari Shared.Config.Applicants + fallback 27 frasa verbatim BK_GameData.json
	table.clear(ST.oddPhrases)
	local FALLBACK_ODD = {
		"kost lama kebakaran. eh, kebanjiran. pokoknya basah.",
		"diusir. maksudnya, saya yang mengusir bapak kostnya.",
		"saya belum pernah ngekost. yang lama enak kok.",
		"kuliah jurusan apa? jurusan blok m, juragan.",
		"pulang? saya kuliahnya sudah lulus tahun depan.",
		"nyetir kapal. kantornya di laut.",
		"subuh. kantor saya bukanya pas orang tidur.",
		"saya direktur. direktur magang. eh, apa ya.",
		"saya yang punya kantor, jadi tidak pernah masuk.",
		"antar paket. motornya? belum bisa naik motor.",
		"jam sembilan pagi sampai lima sore, kantoran.",
		"jual cilok. bahannya? wah, saya tidak pernah lihat.",
		"saya jualan dari dalam kamar, lewat doa.",
		"jual barang tetangga. tetangganya belum tahu.",
		"saya tidak punya hp. internet itu apa?",
		"vokalis. tapi saya tidak bisa nyanyi atau bicara.",
		"bandnya bubar tahun 1975. saya ikut dari awal.",
		"perawat tanaman. di rumah sakit. bagian parkir.",
		"saya takut rumah sakit, jadi tidak pernah ke sana.",
		"mengajar matematika. dua tambah dua? lima, santai.",
		"murid saya semuanya kucing, jadi bebas.",
		"keluarga saya kaya. boleh pinjam ongkos pulang?",
		"jalan kaki dari pulau pribadi, sekitar sore.",
		"pengikut saya dua. saya dan akun kedua saya.",
		"saya tidak pernah punya hp, juragan.",
		"dokter cinta. eh, dokter beneran. pokoknya jas putih.",
		"saya buka praktik di kolong jembatan, 24 jam.",
	}
	for _, s in ipairs(FALLBACK_ODD) do ST.oddPhrases[s] = true end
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

	-- Hitung sampah Workspace.Estate.Trash HANYA di dalam batas plot sendiri (anti tembus plot lawan 36 stud!)
	if snap.origin then
		local estate = workspace:FindFirstChild("Estate")
		if estate then
			for _, ch in ipairs(estate:GetChildren()) do
				if ch.Name == "Trash" then
					local okP, piv = pcall(function() return ch:GetPivot().Position end)
					if okP and piv and F.isPosInMyPlot(piv, snap.origin) then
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

function F.getMyPlotOrigin()
	local plotName = S.LocalPlayer and S.LocalPlayer:GetAttribute("Plot")
	if type(plotName) ~= "string" or plotName == "" then return nil, nil end
	if ST.lastSnapshot and ST.lastSnapshot.plotName == plotName and typeof(ST.lastSnapshot.origin) == "CFrame" then
		return plotName, ST.lastSnapshot.origin
	end
	local plotsF = workspace:FindFirstChild("Plots")
	local myPlot = plotsF and plotsF:FindFirstChild(plotName)
	local orig = myPlot and myPlot:GetAttribute("Origin")
	if typeof(orig) == "CFrame" then return plotName, orig end
	return plotName, nil
end

-- Batas local-space plot sendiri (Plot1<->Plot2 seberang jalan cuma 36 stud! Own plot: Z in [-5..420], |X| <= 153)
function F.isPosInMyPlot(pos, origin)
	if not pos then return false end
	if typeof(origin) ~= "CFrame" then
		local _, o = F.getMyPlotOrigin()
		origin = o
	end
	if typeof(origin) ~= "CFrame" then return false end
	local lp = origin:PointToObjectSpace(pos)
	return lp.Z >= -12 and lp.Z <= 450 and math.abs(lp.X) <= 158
end

function F.plotLocalToWorld(localVec)
	local _, origin = F.getMyPlotOrigin()
	if not origin then return nil end
	return origin:PointToWorldSpace(localVec)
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

-- Label resmi kamar sesuai Shared.KostLayout.label() (Lot 1: "1..24", Lot 2: "B1..B24", Lot 3: "C1..C24", dst.)
function F.roomLabel(roomId)
	local rid = tonumber(roomId) or 1
	if ST.cfgLayout and type(ST.cfgLayout.label) == "function" then
		local ok, lbl = pcall(ST.cfgLayout.label, rid)
		if ok and type(lbl) == "string" and #lbl > 0 then return lbl end
	end
	local lot, loc = F.splitRoomId(rid)
	if lot <= 1 then return tostring(loc) end
	return string.char(64 + math.clamp(lot, 2, 26)) .. tostring(loc)
end

-- Offset lokal lahan resmi sesuai Client.Main Travel (Shared.KostLayout.offset(lotId)) + FALLBACK_CELLS 9 Lot
function F.getLotOffset(lotId)
	lotId = math.clamp(tonumber(lotId) or 1, 1, 9)
	if ST.cfgLayout and type(ST.cfgLayout.offset) == "function" then
		local ok, vec = pcall(ST.cfgLayout.offset, lotId)
		if ok and typeof(vec) == "Vector3" then return vec end
	end
	local fallbackCells = {
		[1] = { 0, 0 }, [2] = { -1, 0 }, [3] = { 1, 0 },
		[4] = { 0, 1 }, [5] = { -1, 1 }, [6] = { 1, 1 },
		[7] = { 0, 2 }, [8] = { -1, 2 }, [9] = { 1, 2 },
	}
	local cells = (ST.cfgLayout and type(ST.cfgLayout.Cells) == "table") and ST.cfgLayout.Cells or fallbackCells
	local cell = cells[lotId] or cells[tostring(lotId)] or fallbackCells[lotId]
	local cx = tonumber(cell and (cell[1] or cell["1"])) or 0
	local cz = tonumber(cell and (cell[2] or cell["2"])) or 0
	local px = (ST.cfgLayout and tonumber(ST.cfgLayout.PitchX)) or 102
	local pz = (ST.cfgLayout and tonumber(ST.cfgLayout.PitchZ)) or 140
	return Vector3.new(cx * px, 0, cz * pz)
end

function F.matchesRoomObj(objLo, lblLo)
	if type(objLo) ~= "string" or type(lblLo) ~= "string" or #lblLo == 0 then return false end
	local rest = objLo:match("^kamar%s+" .. lblLo:gsub("([^%w])", "%%%1") .. "(.*)$")
	return rest ~= nil and (rest == "" or rest:sub(1, 1):match("%D") ~= nil)
end

function F.teleportToLot(lotId)
	local _, origin = F.getMyPlotOrigin()
	if not origin then F.notify("Teleport", "Plot belum terdeteksi.", 2.5); return false end
	local lotNames = (ST.cfgLayout and type(ST.cfgLayout.LotNames) == "table") and ST.cfgLayout.LotNames or {}
	local nm = lotNames[lotId] or lotNames[tostring(lotId)] or ("Lot " .. tostring(lotId))
	local off = F.getLotOffset(lotId)
	local cf = origin * CFrame.new(off) * CFrame.new(0, 4, 12)
	return F.teleportTo(cf.Position, "Lahan " .. tostring(nm))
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

-- 100% O(1) / GetChildren (ZERO GetDescendants!): Akurat untuk semua 9 Lahan (1..24, B1..B24, C1..C24, dst.) & 3 Lantai!
function F.getRoomStandPos(roomId)
	local rid = tonumber(roomId) or 1
	local lotId, locId = F.splitRoomId(rid)
	local rLbl = string.lower(F.roomLabel(rid))
	local plotName, origin = F.getMyPlotOrigin()

	-- Prioritas 1: Prompt resmi depan pintu di Workspace.KostPrompts (WAJIB di dalam batas plot sendiri!)
	local kp = workspace:FindFirstChild("KostPrompts")
	if kp and origin then
		for _, ch in ipairs(kp:GetChildren()) do
			local pr = ch:IsA("ProximityPrompt") and ch or ch:FindFirstChildOfClass("ProximityPrompt")
			if pr then
				local okO, objTxt = pcall(function() return tostring(pr.ObjectText or "") end)
				if okO and F.matchesRoomObj(string.lower(objTxt), rLbl) then
					local pPos = F.getPromptWorldPos(pr)
					if pPos and F.isPosInMyPlot(pPos, origin) then return pPos end
				end
			end
		end
	end

	-- Prioritas 2: O(1) FindFirstChild langsung di Workspace.Estate ("Plot<N>_<LotId>_<LocalSlot>" -> koridor & Door!)
	local estate = workspace:FindFirstChild("Estate")
	if estate and type(plotName) == "string" then
		local rmModel = estate:FindFirstChild(("%s_%d_%d"):format(plotName, lotId, locId))
		if rmModel then
			local door = rmModel:FindFirstChild("Door")
			local hasDoor = (door ~= nil and door:IsA("BasePart"))
			-- Cari lantai koridor (Part tipis Size.Y<=1.5, X>=10, Z<=10) — berlaku juga untuk kamar kosong/LOD tanpa Door!
			local corrPos, bestD = nil, math.huge
			for _, ch in ipairs(rmModel:GetChildren()) do
				if ch:IsA("BasePart") and ch ~= door and ch.Size.Y <= 1.5 and ch.Size.X >= 10 and ch.Size.Z <= 10 then
					local d = hasDoor and (ch.Position - door.Position).Magnitude or 0
					if not corrPos or d < bestD then bestD, corrPos = d, ch.Position end
				end
			end
			if hasDoor and corrPos then
				local standX = door.Position.X + (corrPos.X - door.Position.X) * 0.72
				return Vector3.new(standX, corrPos.Y + 1.0, door.Position.Z)
			elseif corrPos then
				return corrPos + Vector3.new(0, 1.0, 0)
			elseif hasDoor then
				return Vector3.new(door.Position.X, door.Position.Y - 3.6, door.Position.Z)
			end
		end
	end

	-- Prioritas 3: Rumus resmi Shared.KostLayout.offset(lotId) + koridor lantai (fallback saat model di luar streaming radius)
	if origin then
		local pf = (ST.cfgLayout and tonumber(ST.cfgLayout.PerFloor)) or 8
		local floorIdx = math.clamp(math.floor((locId - 1) / pf) + 1, 1, 3)
		local fyTbl = (ST.cfgLayout and type(ST.cfgLayout.FloorY) == "table") and ST.cfgLayout.FloorY or FALLBACK_LAYOUT.FloorY
		local y = tonumber(fyTbl[floorIdx] or fyTbl[tostring(floorIdx)]) or (1 + (floorIdx - 1) * 12)
		local idx = ((locId - 1) % pf) + 1
		local lx = (idx <= 4) and -20.5 or 20.5
		local lz = (idx <= 4) and (44 + (idx - 1) * 14) or (38 + (idx - 5) * 14)
		local off = F.getLotOffset(lotId)
		return (origin * CFrame.new(off)):PointToWorldSpace(Vector3.new(lx, y + 0.5, lz))
	end
	return nil
end

function F.teleportMyRoom(roomId)
	local rid = tonumber(roomId) or 1
	local lbl = F.roomLabel(rid)
	local pos = F.getRoomStandPos(rid)
	if not pos then
		F.notify("Teleport", ("Kamar %s belum terlihat di Estate/KostPrompts."):format(lbl), 2.5)
		return false
	end
	return F.teleportTo(pos, ("Kamar %s"):format(lbl))
end

local function isGuiNodeVisible(inst)
	return inst ~= nil and inst.Parent ~= nil and (not inst:IsA("GuiObject") or inst.Visible)
end

function F.isManualModalOpen()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	if not jk then return false end
	for _, nm in ipairs({ "PayScreen", "CheckScreen", "Receipt", "Cutscene" }) do
		local node = jk:FindFirstChild(nm, true)
		if node and F.isDeepVisible(node, jk) then return true end
	end
	return false
end

function F.runNearPos(targetPos, label, fn)
	local root = F.getRootPart()
	local savedCF, moved = nil, false
	-- Jangan pernah Auto-TP saat user membuka modal atau saat async TP Tagih/Calon sedang berlangsung!
	if C.autoTpAction and root and targetPos and not F.isManualModalOpen() and os.clock() >= (ST.tpActionUntil or 0) then
		local dist = (root.Position - targetPos).Magnitude
		if dist > 10 then
			savedCF = root.CFrame
			pcall(function() root.CFrame = CFrame.new(targetPos + Vector3.new(0, 2.6, 0)) end)
			moved = true
			task.wait(dist > 60 and 0.35 or 0.22)
		end
	end
	local ok, r1, r2 = pcall(fn)
	if moved and savedCF and root and root.Parent and not F.isManualModalOpen() then
		task.wait(0.08)
		pcall(function() root.CFrame = savedCF end)
	end
	if not ok then
		F.pushLog(("Error %s: %s"):format(tostring(label), tostring(r1)))
		return nil
	end
	return r1, r2
end

-- 100% Ground-Truth BK_GuiDump.txt: RepairScreen punya ~135 Frame dekorasi sebelum TextLabel judul/subjudul ("Tambal pipa" != "Perbaiki pipa" karena Roblox AutoLocalize!)
function F.matchRepairTitleIn(root)
	local rules = {
		{ "PERBAIKI PIPA",   { "TAMBAL", "PIPA", "SEMBURAN AIR", "BANJIR" } },
		{ "BUKA KUNCI",      { "KUNCI", "GEMBOK", "GARIS KUNING" } },
		{ "CARI SINYAL",     { "SINYAL", "ANTENA", "WIFI" } },
		{ "PALU DIPAN",      { "DIPAN", "ZONA HIJAU", "PALU", "PAKU" } },
		{ "GANTI LAMPU",     { "LAMPU", "BOHLAM", "MELINGKAR" } },
		{ "HUBUNGKAN KABEL", { "KABEL", "SAMBUNG" } },
		{ "POMPA TOILET",    { "TOILET", "POMPA", "MAMPET" } },
		{ "USIR KECOA",      { "KECOA" } },
	}
	local function checkLabel(o)
		if not (o:IsA("TextLabel") and F.isDeepVisible(o, root)) then return nil end
		local okT, txt = pcall(function() return o.Text end)
		if not (okT and type(txt) == "string" and #txt >= 4 and #txt <= 96) then return nil end
		local up = string.upper(txt)
		for _, r in ipairs(rules) do
			for _, kw in ipairs(r[2]) do
				if string.find(up, kw, 1, true) then return r[1], o end
			end
		end
		return nil
	end
	-- 1. Cepat & ZERO GetDescendants: cek direct children TextLabel dulu (langsung ketemu di RepairScreen!)
	local okC, kids = pcall(root.GetChildren, root)
	if okC and type(kids) == "table" then
		for _, ch in ipairs(kids) do
			local key, lbl = checkLabel(ch)
			if key then return key, lbl end
		end
	end
	-- 2. Fallback hanya bila root adalah ScreenGui / container luar
	if root:IsA("ScreenGui") then
		local okD, desc = pcall(root.GetDescendants, root)
		if okD and type(desc) == "table" then
			for i = 1, math.min(#desc, 420) do
				local key, lbl = checkLabel(desc[i])
				if key then return key, lbl end
			end
		end
	end
	return nil, nil
end

-- Hard-Lock: WorldHud.Visible == true berarti karakter sedang jalan di luar (BUKAN di dalam minigame/modal!)
function F.isWorldHudVisible()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local canvas = jk and jk:FindFirstChild("Canvas")
	local wh = canvas and canvas:FindFirstChild("WorldHud")
	return wh ~= nil and wh.Visible == true
end

function F.getOpenRepairScreen(forceScan)
	-- Jika WorldHud terlihat (sedang jalan di luar), MUSTAHIL ada RepairScreen aktif -> cegah false-trigger chat "Lampu/Pipa"!
	if F.isWorldHudVisible() then
		ST.repairCacheNode = nil
		ST.repairCacheTitle = nil
		return nil, nil
	end
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil, nil end
	-- O(1) Cache hit: hindari scan berulang 60fps di Delta iPad! (re-check judul bila frame-1 masih "REPAIR")
	local cn = ST.repairCacheNode
	if cn and cn.Parent and cn:IsDescendantOf(pg) and F.isDeepVisible(cn, pg) then
		if not ST.repairCacheTitle or ST.repairCacheTitle == "REPAIR" then
			local tLate = F.matchRepairTitleIn(cn)
			if tLate then ST.repairCacheTitle = tLate; ST.repairTitle = tLate end
		end
		return cn, ST.repairCacheTitle or "REPAIR"
	end
	ST.repairCacheNode = nil
	ST.repairCacheTitle = nil
	local now = os.clock()
	if not forceScan and (now - ST.lastRepairScanAt) < 0.20 then
		return nil, nil
	end
	ST.lastRepairScanAt = now
	-- Hanya cari node RepairScreen asli di dalam PlayerGui.JuraganKost (terbukti 100% dari BK_GuiDump.txt!)
	local jk = pg:FindFirstChild("JuraganKost")
	if jk and (not jk:IsA("LayerCollector") or jk.Enabled) then
		local rs = jk:FindFirstChild("RepairScreen", true)
		if rs and rs:IsA("GuiObject") and F.isDeepVisible(rs, jk) then
			local t = F.matchRepairTitleIn(rs)
			ST.repairCacheNode, ST.repairCacheTitle = rs, t or "REPAIR"
			return rs, ST.repairCacheTitle
		end
	end
	return nil, nil
end

function F.findNantiButton(rs)
	local function searchIn(root)
		if not root then return nil end
		local okD, desc = pcall(root.GetDescendants, root)
		if not (okD and type(desc) == "table") then return nil end
		for i = 1, math.min(#desc, 450) do
			local o = desc[i]
			if o:IsA("GuiButton") and F.isDeepVisible(o, root) then
				local up = F.getButtonAllTextUp(o)
				if up == "NANTI" or up == "LATER" or string.find(up, "TUTUP", 1, true)
					or string.find(up, "BATAL", 1, true) or string.find(up, "CLOSE", 1, true)
					or string.find(up, "CANCEL", 1, true) then
					return o
				end
			end
		end
		return nil
	end
	local btn = searchIn(rs)
	if btn then return btn end
	local sg = rs and rs:FindFirstAncestorOfClass("ScreenGui")
	if sg then btn = searchIn(sg); if btn then return btn end end
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	return searchIn(jk)
end

function F.closeRepairScreenCleanly(rs)
	if not isGuiNodeVisible(rs) then return true end
	ST.lastNantiTryAt = os.clock()
	local btn = F.findNantiButton(rs)
	if not btn then return false end
	ST.nantiClosing = true
	-- Lepaskan gesture solver yang sedang aktif (anti tabrakan vimPressLock & ZERO 0-arg c:Fire() lockup!)
	F.vimSafeRelease(false)
	local w0 = os.clock()
	while ST.repairGuiBusy and (os.clock() - w0) < 0.25 do task.wait(0.03) end
	if S.VIM and F.isDeepVisible(btn) then
		local nx, ny = F.guiCenterScreen(btn, 0.5, 0.5)
		F.vimSafeTap(nx, ny, 0.055)
		task.wait(0.18)
		local closed = not F.getOpenRepairScreen(true)
		ST.nantiClosing = false
		return closed
	end
	ST.nantiClosing = false
	return false
end

function F.findPromptForRoom(rid, actionKeywords, maxDist)
	local root = F.getRootPart()
	local rPos = root and root.Position or nil
	local _, origin = F.getMyPlotOrigin()
	local lblLo = rid and string.lower(F.roomLabel(rid)) or nil
	local best, bestDist = nil, maxDist or 18
	local function checkPrompt(p)
		if not (p and p.Parent and p:IsA("ProximityPrompt")) then return end
		local okE, en = pcall(function() return p.Enabled end)
		if not (okE and en) then return end
		local posChk = F.getPromptWorldPos(p)
		if not (posChk and F.isPosInMyPlot(posChk, origin)) then return end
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
		local roomMatch = (not lblLo) or F.matchesRoomObj(objLo, lblLo)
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
	-- Flat GetChildren di KostPrompts (ZERO GetDescendants!)
	local kp = workspace:FindFirstChild("KostPrompts")
	if kp then
		for _, ch in ipairs(kp:GetChildren()) do
			local pr = ch:IsA("ProximityPrompt") and ch or ch:FindFirstChildOfClass("ProximityPrompt")
			if pr then checkPrompt(pr) end
		end
	end
	for p in pairs(ST.promptSet) do checkPrompt(p) end
	return best, bestDist
end

function F.tpAndCollectRoom(rid, queueLabel)
	rid = tonumber(rid)
	if not rid then return false end
	if F.isManualModalOpen() or F.getOpenRepairScreen() then
		F.notify("Tagih Sewa", "Selesaikan dulu layar Bayar / KTP / Repair yang sedang terbuka.", 2.5)
		return false
	end
	local lbl = F.roomLabel(rid)
	local okTp = F.teleportMyRoom(rid)
	if not okTp then return false end
	ST.tpActionUntil = os.clock() + 1.85
	task.spawn(function()
		if not HAS_FIREPROMPT then
			ST.tpActionUntil = 0
			F.notify("Tagih " .. lbl, "Sudah TP depan pintu! Tap tombol Tagih di layar.", 2.5)
			return
		end
		-- 4x retry prompt lintas-lahan (0.30s -> 1.55s) agar tidak meleset saat streaming Tanah Timur/Barat!
		local delays = { 0.30, 0.38, 0.42, 0.45 }
		for _, w in ipairs(delays) do
			task.wait(w)
			if not ST.alive or F.isManualModalOpen() or F.getOpenRepairScreen() then ST.tpActionUntil = 0; return end
			local pr = F.findPromptForRoom(rid, { "tagih", "bayar", "sewa" }, 20)
				or F.findPromptForRoom(rid, nil, 15)
			if pr then
				if pcall(fireproximityprompt, pr) then
					ST.promptFired += 1
					ST.tpActionUntil = 0
					F.pushLog(("%sKamar %s -> Prompt Tagih diklik!"):format(queueLabel and (queueLabel .. " ") or "TP & Tagih ", lbl))
					return
				end
			end
		end
		ST.tpActionUntil = 0
		F.pushLog(("TP Kamar %s selesai (prompt Tagih belum muncul / sudah ditagih staf)."):format(lbl))
	end)
	return true
end

function F.tpAndRepairRoom(rid)
	rid = tonumber(rid)
	if not rid then return false end
	if F.isManualModalOpen() or F.getOpenRepairScreen() then return false end
	local lbl = F.roomLabel(rid)
	local okTp = F.teleportMyRoom(rid)
	if not okTp then
		return F.repairSingleRoom(rid)
	end
	ST.tpActionUntil = os.clock() + 2.0
	task.spawn(function()
		local delays = { 0.28, 0.36, 0.42, 0.48 }
		for _, w in ipairs(delays) do
			task.wait(w)
			if not ST.alive or F.isManualModalOpen() or F.getOpenRepairScreen() then
				ST.tpActionUntil = 0
				return
			end
			local pr = F.findPromptForRoom(rid, { "perbaiki", "repair", "fix" }, 22)
				or F.findPromptForRoom(rid, nil, 15)
			if pr then
				if pcall(fireproximityprompt, pr) then
					ST.promptFired += 1
					ST.tpActionUntil = 0
					F.pushLog(("Auto TP Repair Kamar %s -> Prompt 'Perbaiki' diklik!"):format(lbl))
					return
				end
			end
		end
		ST.tpActionUntil = 0
		if ST.alive and not F.getOpenRepairScreen() and not F.isManualModalOpen() then
			F.pushLog(("Auto TP Repair Kamar %s -> prompt tidak muncul, fallback remote RepairStart..."):format(lbl))
			F.repairSingleRoom(rid)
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

function F.hasEmptyRoom(st)
	if type(st) ~= "table" or type(st.Rooms) ~= "table" then return true end
	for _, rm in pairs(st.Rooms) do
		if type(rm) == "table" and type(rm.Tenant) ~= "table" then return true end
	end
	return false
end

function F.findApplicantPrompt(maxDist)
	local root = F.getRootPart()
	local rPos = root and root.Position or nil
	local _, origin = F.getMyPlotOrigin()
	if not origin then return nil, math.huge end
	local gatePos = F.plotLocalToWorld((ST.cfgLayout and ST.cfgLayout.Gate) or FALLBACK_LAYOUT.Gate)
	local best, bestDist = nil, maxDist or 24
	local fb, fbDist = nil, 11
	local function checkPrompt(p)
		if not (p and p.Parent and p:IsA("ProximityPrompt")) then return end
		local okE, en = pcall(function() return p.Enabled end)
		if not (okE and en) then return end
		local actLo = string.lower(tostring(select(2, pcall(function() return p.ActionText end)) or ""))
		local objLo = string.lower(tostring(select(2, pcall(function() return p.ObjectText end)) or ""))
		if string.find(actLo, "bangun", 1, true) or string.find(actLo, "upgrade", 1, true)
			or string.find(actLo, "gabung", 1, true) or string.find(actLo, "buang", 1, true)
			or string.find(actLo, "sampah", 1, true) or string.find(actLo, "tagih", 1, true)
			or string.find(actLo, "perbaiki", 1, true) then
			return
		end
		local pos = F.getPromptWorldPos(p)
		-- WAJIB berada di dalam plot sendiri & dekat gerbang sendiri (anti TP ke kost player seberang jalan 36 stud!)
		if not (pos and F.isPosInMyPlot(pos, origin)) then return end
		if gatePos and (pos - gatePos).Magnitude > 65 then return end
		local d = rPos and (pos - rPos).Magnitude or 0
		local isApplicant = string.find(objLo, "calon", 1, true) or string.find(objLo, "penghuni", 1, true)
			or string.find(objLo, "tamu", 1, true) or string.find(objLo, "applicant", 1, true)
			or string.find(objLo, "pelamar", 1, true) or string.find(actLo, "selamat", 1, true)
			or string.find(actLo, "sambut", 1, true) or string.find(actLo, "temui", 1, true)
			or string.find(actLo, "welcome", 1, true) or string.find(actLo, "greet", 1, true)
			or string.find(actLo, "cek ktp", 1, true)
		if isApplicant and d <= bestDist then
			best, bestDist = p, d
		elseif gatePos and F.isWaitingActive(ST.srvState) then
			local dg = (pos - gatePos).Magnitude
			if dg <= fbDist then fb, fbDist = p, dg end
		end
	end
	local kp = workspace:FindFirstChild("KostPrompts")
	if kp then
		for _, ch in ipairs(kp:GetChildren()) do
			local pr = ch:IsA("ProximityPrompt") and ch or ch:FindFirstChildOfClass("ProximityPrompt")
			if pr then checkPrompt(pr) end
		end
	end
	for p in pairs(ST.promptSet) do checkPrompt(p) end
	return best or fb, best and bestDist or fbDist
end

function F.tpAndOpenApplicant()
	if F.isManualModalOpen() or F.getOpenRepairScreen() then return false end
	local _, origin = F.getMyPlotOrigin()
	if not origin then return false end
	-- Cari prompt Calon Penghuni HANYA di plot sendiri -> TP tepat di depannya (atau ke Gate plot sendiri!)
	local prePr = F.findApplicantPrompt(160)
	local prePos = prePr and F.getPromptWorldPos(prePr) or nil
	local okTp
	if prePos and F.isPosInMyPlot(prePos, origin) then
		okTp = F.teleportTo(prePos + Vector3.new(0, 1.5, 0), "Calon Penghuni")
	else
		okTp = F.teleportPlotSpot("Gate", "Gerbang (Calon Penghuni)")
	end
	if not okTp then return false end
	ST.tpActionUntil = os.clock() + 1.85
	task.spawn(function()
		if not HAS_FIREPROMPT then
			ST.tpActionUntil = 0
			F.notify("Calon Penghuni", "Sudah TP ke Calon Penghuni! Tap 'Selamat datang' untuk cek KTP.", 2.5)
			return
		end
		local delays = { 0.30, 0.38, 0.42, 0.45 }
		for _, w in ipairs(delays) do
			task.wait(w)
			if not ST.alive or F.isManualModalOpen() or F.getOpenRepairScreen() then ST.tpActionUntil = 0; return end
			local pr = F.findApplicantPrompt(24)
			if pr then
				if pcall(fireproximityprompt, pr) then
					ST.promptFired += 1
					ST.tpActionUntil = 0
					F.pushLog("Auto Calon Penghuni -> Prompt 'Selamat datang' diklik (Buka KTP)!")
					return
				end
			end
		end
		ST.tpActionUntil = 0
		F.pushLog("Auto TP Calon Penghuni selesai (prompt belum muncul / sudah dilayani resepsionis).")
	end)
	return true
end

function F.getMinRepairWait()
	local srvMin = ST.cfgBalance and type(ST.cfgBalance.MinTime) == "table" and tonumber(ST.cfgBalance.MinTime.Repair) or 1.0
	return math.max(srvMin + 0.15, C.repairDelay or 1.25)
end

function F.finishOpenRepairScreen(manualClick)
	local rs, rTitle = F.getOpenRepairScreen()
	if not rs then
		if manualClick then F.notify("Minigame Repair", "Tidak ada layar RepairScreen terbuka saat ini.", 2.5) end
		return false
	end
	-- Jika server sudah menerima Repair tapi layar masih terbuka, cukup coba tutup "Nanti" (anti double-invoke!)
	if not manualClick and ST.repairDoneOnSrv == rs then
		local closed = F.closeRepairScreenCleanly(rs)
		if closed then ST.repairBannerMsg = "Layar ditutup bersih!" end
		return closed
	end
	if not manualClick and ST.handledRepairScr == rs then return false end
	local waitNeed = F.getMinRepairWait()
	local elapsed = (ST.repairScreenAt > 0) and (os.clock() - ST.repairScreenAt) or 0
	if elapsed < waitNeed then
		ST.repairBannerMsg = ("Tunggu MinTime %.2fs..."):format(waitNeed - elapsed)
		task.wait(waitNeed - elapsed)
		if not isGuiNodeVisible(rs) then return true end
	end
	ST.repairBannerMsg = ("Mengirim Repair #%d ke server..."):format(ST.repairScrTries + 1)
	local r2 = F.invokeKost("Repair")
	if type(r2) == "table" then
		ST.repairDoneOnSrv = rs
		ST.handledRepairScr = rs
		local closed = F.closeRepairScreenCleanly(rs)
		ST.repairBannerMsg = closed
			and ("SELESAI +%s (layar ditutup)"):format(F.formatRp(r2.Tip or 0))
			or ("SELESAI +%s! Tap 'Nanti' / minimize BOS"):format(F.formatRp(r2.Tip or 0))
		local msg = ("Minigame [%s] SELESAI! +%s%s"):format(
			tostring(rTitle or "REPAIR"),
			F.formatRp(r2.Tip or 0),
			closed and " (layar ditutup)" or " — tap 'Nanti' untuk tutup layar"
		)
		F.pushLog(msg)
		F.notify("Auto Repair Sukses", msg, 3)
		return true
	end
	ST.repairScrTries += 1
	if manualClick then
		ST.repairBannerMsg = "Server menolak Repair (coba klik Nanti / biarkan Visual Solver)"
		F.pushLog("Invoke Repair pada layar aktif ditolak server (coba klik Nanti atau biarkan Visual Solver).")
		F.notify("Minigame Repair", "Server menolak Repair (biarkan Visual Solver / klik Nanti).", 3)
	elseif ST.repairScrTries < 4 then
		local backoff = (ST.repairScrTries == 1 and 0.85) or (ST.repairScrTries == 2 and 1.25) or 1.75
		ST.repairNextTryAt = os.clock() + backoff
		ST.repairBannerMsg = ("Retry server %d/4 + Visual Auto-Solver aktif..."):format(ST.repairScrTries)
		F.pushLog(("Repair [%s] retry %d/4 dalam %.2fs (Visual GUI Solver tetap jalan)..."):format(tostring(rTitle or "?"), ST.repairScrTries, backoff))
	else
		ST.handledRepairScr = rs
		ST.repairBannerMsg = "Visual GUI Auto-Solver aktif menyelesaikan di layar..."
		F.pushLog(("Repair [%s]: server skip 4x -> serahkan penuh ke Visual GUI Solver!"):format(tostring(rTitle or "?")))
	end
	return false
end

function F.repairSingleRoom(rid)
	local pos = F.getRoomStandPos(rid)
	if not pos then
		ST.repairCooldown[rid] = os.clock() + 8
		return false, 0
	end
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
	local _, origin = F.getMyPlotOrigin()
	if not origin then return nil end
	local root = F.getRootPart()
	if not root then return nil end
	local estate = workspace:FindFirstChild("Estate")
	if not estate then return nil end
	local best, bestPos, bestDist = nil, nil, math.huge
	for _, ch in ipairs(estate:GetChildren()) do
		if ch.Name == "Trash" then
			local okP, pos = pcall(function() return ch:GetPivot().Position end)
			if okP and pos and F.isPosInMyPlot(pos, origin) then
				local d = (pos - root.Position).Magnitude
				if d < bestDist then best, bestPos, bestDist = ch, pos, d end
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

-- ZERO workspace:GetDescendants()! Pantau HANYA folder resmi KostPrompts & Plaza via GetChildren + ChildAdded (1000x lebih ringan!)
function F.initPromptRegistry()
	local function regChild(ch)
		if not ch then return end
		local pr = ch:IsA("ProximityPrompt") and ch or ch:FindFirstChildOfClass("ProximityPrompt")
		if pr and not ST.promptSet[pr] then
			ST.promptSet[pr] = true
			ST.promptCount += 1
		end
	end
	local function unregChild(ch)
		if not ch then return end
		local pr = ch:IsA("ProximityPrompt") and ch or ch:FindFirstChildOfClass("ProximityPrompt")
		if pr and ST.promptSet[pr] then
			ST.promptSet[pr] = nil
			ST.promptCount = math.max(0, ST.promptCount - 1)
		end
	end
	local function watchFolder(folder)
		if not folder then return end
		for _, ch in ipairs(folder:GetChildren()) do regChild(ch) end
		F.track(folder.ChildAdded:Connect(function(ch)
			regChild(ch)
			if not ch:IsA("ProximityPrompt") then
				task.defer(function() if ST.alive and ch.Parent then regChild(ch) end end)
			end
		end))
		F.track(folder.ChildRemoved:Connect(unregChild))
	end
	watchFolder(workspace:FindFirstChild("KostPrompts"))
	watchFolder(workspace:FindFirstChild("Plaza"))
	F.track(workspace.ChildAdded:Connect(function(ch)
		if ch.Name == "KostPrompts" or ch.Name == "Plaza" then watchFolder(ch) end
	end))
end

function F.findNearbyPrompts(maxRange)
	local root = F.getRootPart()
	if not root then return {} end
	local _, origin = F.getMyPlotOrigin()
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
					if pos and F.isPosInMyPlot(pos, origin) then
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

-- PARSER TANGGAL (INDONESIA + ENGLISH + NUMERIC) & KODE KOTA KTP RESMI
function F.parseIndoDateNum(str)
	if type(str) ~= "string" then return nil end
	local months = {
		januari = 1, january = 1, jan = 1,
		februari = 2, pebruari = 2, february = 2, feb = 2,
		maret = 3, march = 3, mar = 3,
		april = 4, apr = 4,
		mei = 5, may = 5,
		juni = 6, june = 6, jun = 6,
		juli = 7, july = 7, jul = 7,
		agustus = 8, august = 8, agu = 8, aug = 8,
		september = 9, sep = 9, sept = 9,
		oktober = 10, october = 10, okt = 10, oct = 10,
		november = 11, nopember = 11, nov = 11,
		desember = 12, december = 12, des = 12, dec = 12,
	}
	local d, mStr, y = str:match("(%d%d?)%s+([A-Za-z]+)%s+(%d%d%d%d)")
	if d and mStr and y then
		local m = months[string.lower(mStr)]
		if m then return tonumber(y) * 10000 + m * 100 + tonumber(d) end
	end
	local d2, m2, y2 = str:match("(%d%d?)[/%-](%d%d?)[/%-](%d%d%d%d)")
	if d2 and m2 and y2 then
		return tonumber(y2) * 10000 + tonumber(m2) * 100 + tonumber(d2)
	end
	return nil
end

function F.getCityCodeMap()
	local map = {
		bandung = "BDG", jakarta = "JKT", surabaya = "SBY", yogyakarta = "YOG", semarang = "SMG",
		medan = "MDN", makassar = "MKS", malang = "MLG", denpasar = "DPS", palembang = "PLB",
	}
	local cfg = ST.cfgApplicants
	if cfg and type(cfg.Cities) == "table" then
		for _, pair in pairs(cfg.Cities) do
			if type(pair) == "table" and type(pair[1]) == "string" and type(pair[2]) == "string" then
				map[string.lower(pair[1])] = string.upper(pair[2])
			end
		end
	end
	return map
end

function F.parseRpNumber(str)
	if type(str) ~= "string" then return nil end
	local digits = str:gsub("[^%d]", "")
	if #digits == 0 then return nil end
	return tonumber(digits)
end

function F.resetKtpState()
	ST.ktpCheckedScr = nil
	table.clear(ST.ktpCheckedKeys)
	ST.ktpUvTries = 0; ST.ktpUvLastTry = 0; ST.ktpUvResult = nil; ST.ktpUvClosed = false
	ST.ktpStoryOdd = false; ST.ktpAskTries = 0; ST.ktpAskLastTry = 0; table.clear(ST.ktpAskedQs)
	ST.ktpSeenAt = 0; ST.ktpLastMarkAt = 0; ST.ktpLastAskAt = 0; ST.ktpLastTanyaLeft = -1; ST.ktpPendingQKey = nil
	ST.ktpDecideTries = 0; ST.ktpDecideLastTry = 0
	ST.ktpResultSeenAt = 0; ST.ktpResultTries = 0; ST.ktpResultLastTry = 0
	ST.ktpActionBusy = false
end

function F.normPhotoId(img)
	if type(img) ~= "string" or #img == 0 then return nil end
	local lo = string.lower(img)
	local uid = lo:match("[?&]id=(%d+)") or lo:match("userid=(%d+)")
	if uid then return "u:" .. uid end
	local aid = lo:match("rbxassetid://(%d+)") or lo:match("id=(%d+)") or lo:match("(%d+)")
	if aid then return "a:" .. aid end
	return lo
end

-- Klik aman untuk tombol JuraganKost (TextButton->Face->Label): ZERO 0-arg c:Fire(), Touch tries 1-2, Mouse tries 3-4!
function F.vimSafeClickBtn(btn, container, tryNo, logMsg)
	if ST.ktpActionBusy or not (btn and S.VIM) then return false end
	ST.ktpActionBusy = true
	task.spawn(function()
		pcall(function()
			if not (ST.alive and F.isDeepVisible(btn, container)) then return end
			local bx, by = F.guiCenterScreen(btn, 0.5, 0.5)
			if logMsg then F.pushLog(logMsg) end
			if (tryNo or 1) <= 2 then
				F.vimSafeTap(bx, by, 0.065)
			else
				local cx, cy = F.vimClamp(bx, by)
				if F.ensureTouchPassThrough(cx, cy) then
					pcall(function() S.RunService.RenderStepped:Wait() end)
				end
				pcall(function()
					S.VIM:SendMouseMoveEvent(cx, cy, game)
					task.wait(0.03)
					S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
					task.wait(0.065)
					S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
				end)
				F.restoreGuiDisplayOrder()
			end
		end)
		F.vimSafeRelease(false)
		ST.ktpActionBusy = false
	end)
	return true
end

-- PASSIVE LIVE SCAM DETECTOR + KTP 7/7 FULL AUTO (Foto, UV, Cerita/Tanya, Auto-Tolak/Terima & Popup)
function F.scanActiveChallengeGui(now)
	if not (UI.scamBanner and UI.scamBanner.Parent) then return end
	if not C.scamDetector then UI.scamBanner.Visible = false; return end
	if (now - ST.lastScamScan) < 0.45 then return end
	ST.lastScamScan = now

	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	local psNode = jk and jk:FindFirstChild("PayScreen", true)
	local csNode = jk and jk:FindFirstChild("CheckScreen", true)
	local target = (psNode and F.isDeepVisible(psNode, jk) and psNode)
		or (csNode and F.isDeepVisible(csNode, jk) and csNode)
		or nil
	if not target then
		ST.payScamDetected = false
		F.resetKtpState()
		local rs, rTitle = F.getOpenRepairScreen()
		if rs and (C.autoMinigameRepair or C.autoRepair) then
			UI.scamBanner.Visible = true
			UI.scamBanner.BackgroundColor3 = (ST.repairDoneOnSrv == rs) and T.Green or T.Card
			UI.scamLbl.TextColor3 = (ST.repairDoneOnSrv == rs) and T.Ink or T.Text
			local guiHint = ST.repairGuiBusy and " • Visual Solver aktif!" or " • Visual Solver SIAP (Panel BOS boleh tetap terbuka)"
			local statusTxt = (ST.repairBannerMsg ~= "" and ST.repairBannerMsg) or "Terdeteksi di PlayerGui!"
			UI.scamLbl.Text = ("AUTO REPAIR [%s]: %s%s"):format(tostring(rTitle or "REPAIR"), statusTxt, guiHint)
		else
			UI.scamBanner.Visible = false
		end
		return
	end

	local imgCfg = ST.cfgImages or {}
	local badIds = {
		[tostring(imgCfg.ktp_dasar_typo or 81065622591150)] = { "TYPO 'PENGHUMI' -> TANDAI Judul kartu", "judul kartu" },
		[tostring(imgCfg.lambang_palsu  or 106428949259296)] = { "LAMBANG PALSU -> TANDAI Lambang", "lambang" },
		[tostring(imgCfg.ktp_uv_palsu   or 85916799400515)]  = { "KTP UV FOTOKOPI -> TANDAI Sinar UV", "sinar uv" },
		[tostring(imgCfg.uang_uv_palsu  or 102976387225152)] = { "UANG UV FOTOKOPI", nil },
	}
	local hits, seenHit, markKeys = {}, {}, {}
	local function addHit(msg, chkKey)
		if not seenHit[msg] then seenHit[msg] = true; table.insert(hits, msg) end
		if chkKey then markKeys[chkKey] = true end
	end

	local isCheck = (target == csNode)
	if isCheck and ST.ktpCheckedScr ~= target then
		F.resetKtpState()
		ST.ktpCheckedScr = target
		ST.ktpSeenAt = now
	end
	local idUvPalsu  = tostring(imgCfg.ktp_uv_palsu or 85916799400515)
	local idUvAsli   = tostring(imgCfg.ktp_uv_asli  or 77498878360819)
	local idSenterUv = tostring(imgCfg.senter_uv    or 81440968836627)
	local ktpCtx = {
		uvBtn = nil, uvLensOpen = false,
		tanyaBtn = nil, tanyaLeft = 0, qBtn = nil, qKey = nil,
		terimaBtn = nil, tolakBtn = nil,
		resultOpen = false, resultBtn = nil, resultLbl = "",
		leftImg = nil, ktpImg = nil,
		todayNum = nil, ktpCode3 = nil, ktpCityName = nil,
		cityMap = isCheck and F.getCityCodeMap() or nil,
		ktpDates = isCheck and {} or nil,
		checkBtns = isCheck and {} or nil,
	}

	local okD, desc = pcall(target.GetDescendants, target)
	if okD and type(desc) == "table" then
		for i = 1, math.min(#desc, 680) do
			local o = desc[i]
			if isCheck then
				local oName = o.Name
				if oName == "senter_uv" then
					local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
					if b and F.isDeepVisible(b, target) then ktpCtx.uvBtn = b end
				elseif oName == "Lens" and F.isDeepVisible(o, target) then
					ktpCtx.uvLensOpen = true
				elseif oName == "ktp_uv_palsu" and F.isDeepVisible(o, target) then
					ST.ktpUvResult = "palsu"
					addHit("KTP UV FOTOKOPI -> TANDAI Sinar UV", "sinar uv")
				elseif oName == "ktp_uv_asli" and F.isDeepVisible(o, target) then
					ST.ktpUvResult = "asli"
				elseif oName == "Portrait" and F.isDeepVisible(o, target) then
					local imgObj = o:FindFirstChildWhichIsA("ImageLabel")
					if imgObj then
						local isKtpFoto = (o.Parent and (o.Parent.Name == "foto" or o.Parent.Name == "ktp_dasar"))
							or (o.Parent and o.Parent.Parent and o.Parent.Parent.Name == "ktp_dasar")
						if isKtpFoto then ktpCtx.ktpImg = imgObj else ktpCtx.leftImg = imgObj end
					end
				end
			end
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				local okI, img = pcall(function() return tostring(o.Image or "") end)
				if okI and img ~= "" then
					local idNum = img:match("(%d+)")
					if idNum then
						if isCheck and not ktpCtx.uvBtn and idNum == idSenterUv then
							local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if b and F.isDeepVisible(b, target) then ktpCtx.uvBtn = b end
						elseif isCheck and idNum == idUvAsli and F.isDeepVisible(o, target) then
							ST.ktpUvResult = "asli"
						elseif isCheck and idNum == idUvPalsu and F.isDeepVisible(o, target) then
							ST.ktpUvResult = "palsu"
							addHit("KTP UV FOTOKOPI -> TANDAI Sinar UV", "sinar uv")
						elseif badIds[idNum] then
							addHit(badIds[idNum][1], badIds[idNum][2])
						end
					end
				end
			elseif o:IsA("TextLabel") or o:IsA("TextButton") then
				local okT, txt = pcall(function() return o.Text end)
				if okT and type(txt) == "string" and #txt >= 3 then
					local up = string.upper(txt)
					if string.find(up, "FOTOKOPI", 1, true) and #up <= 24
						and not string.find(up, "SOROT", 1, true)
						and not string.find(up, "KETUK", 1, true)
						and not string.find(up, "HITUNG", 1, true)
						and F.isDeepVisible(o, target) then
						addHit("TULISAN FOTOKOPI (PALSU!)", isCheck and "sinar uv" or nil)
					end
					if string.find(up, "PENGHUMI", 1, true) then addHit("TYPO PENGHUMI -> TANDAI Judul kartu", "judul kartu") end
					local lo = string.lower(txt):gsub("\226\128\153", "'"):gsub("\226\128\152", "'"):gsub("\226\128\156", '"'):gsub("\226\128\157", '"')
					local cleanLo = lo:gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
					if ST.oddPhrases[lo] or ST.oddPhrases[cleanLo] then
						if isCheck then ST.ktpStoryOdd = true end
						addHit("CERITA ANEH -> TANDAI Cerita", "cerita")
					elseif isCheck and #cleanLo >= 12 then
						for phrase in pairs(ST.oddPhrases) do
							if string.find(cleanLo, phrase, 1, true) then
								ST.ktpStoryOdd = true
								addHit("CERITA ANEH -> TANDAI Cerita", "cerita")
								break
							end
						end
					end
					if isCheck and F.isDeepVisible(o, target) then
						if cleanLo == "kembali ke kost" or cleanLo == "kembali ke kos" or cleanLo == "menagih sewa" or cleanLo == "tagih sewa" then
							ktpCtx.resultOpen = true
							local rb = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if rb and F.isDeepVisible(rb, target) then ktpCtx.resultBtn, ktpCtx.resultLbl = rb, up end
						elseif string.find(cleanLo, "penipu ketahuan", 1, true) or string.find(cleanLo, "cuma lupa", 1, true) then
							ktpCtx.resultOpen = true
						elseif cleanLo == "terima" then
							local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if b and F.isDeepVisible(b, target) then ktpCtx.terimaBtn = b end
						elseif cleanLo == "tolak" then
							local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if b and F.isDeepVisible(b, target) then ktpCtx.tolakBtn = b end
						end
						-- Deteksi tombol TANYA (N) (BK_GuiDump 3.txt L333: Label text="TANYA (2)")
						local tCnt = cleanLo:match("^tanya%s*%((%d+)%)") or cleanLo:match("^ask%s*%((%d+)%)")
						if tCnt then
							local tb = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if tb and F.isDeepVisible(tb, target) then
								ktpCtx.tanyaBtn = tb
								ktpCtx.tanyaLeft = tonumber(tCnt) or 0
							end
						end
						-- Deteksi tombol pilihan pertanyaan (Work / Hours / Move)
						if not ktpCtx.qBtn and (string.find(cleanLo, "sehari-hari ngapain", 1, true)
							or string.find(cleanLo, "pulang jam berapa", 1, true)
							or string.find(cleanLo, "kenapa pindah kost", 1, true)
							or string.find(cleanLo, "kenapa pindah kos", 1, true)) then
							if not ST.ktpAskedQs[cleanLo] then
								local qb = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
								if qb and F.isDeepVisible(qb, target) then
									ktpCtx.qBtn, ktpCtx.qKey = qb, cleanLo
								end
							end
						end
						-- Catat SEMUA 7 tombol checklist kanan (termasuk "foto"!)
						if cleanLo == "foto" or cleanLo == "masa berlaku" or cleanLo == "kode nomor" or cleanLo == "lambang" or cleanLo == "judul kartu" or cleanLo == "sinar uv" or cleanLo == "cerita" then
							local btn = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
							if btn then ktpCtx.checkBtns[cleanLo] = btn end
						end
						local dn = F.parseIndoDateNum(txt)
						if dn then
							if string.find(lo, "hari ini", 1, true) or string.find(lo, "today", 1, true) then
								ktpCtx.todayNum = dn
							else
								table.insert(ktpCtx.ktpDates, { num = dn, txt = txt, y = o.AbsolutePosition.Y })
							end
						end
						local c3 = txt:match("^%s*([A-Z][A-Z][A-Z])%-%d+")
						if c3 then ktpCtx.ktpCode3 = c3 end
						if ktpCtx.cityMap[cleanLo] then ktpCtx.ktpCityName = cleanLo end
					end
				end
			end
		end
	end

	-- Cek ke-7: FOTO wajah kiri vs FOTO KTP (normalized UserId/AssetId -> kebal beda ukuran thumbnail!)
	local fotoDone, fotoMismatch = false, false
	if isCheck and ktpCtx.leftImg and ktpCtx.ktpImg then
		local okL, lStr = pcall(function() return tostring(ktpCtx.leftImg.Image or "") end)
		local okK, kStr = pcall(function() return tostring(ktpCtx.ktpImg.Image or "") end)
		local lKey = okL and F.normPhotoId(lStr) or nil
		local kKey = okK and F.normPhotoId(kStr) or nil
		if lKey and kKey then
			fotoDone = true
			if lKey ~= kKey then
				fotoMismatch = true
			else
				local okR, lSz, kSz, lOff, kOff = pcall(function()
					return ktpCtx.leftImg.ImageRectSize, ktpCtx.ktpImg.ImageRectSize, ktpCtx.leftImg.ImageRectOffset, ktpCtx.ktpImg.ImageRectOffset
				end)
				if okR and lSz.Magnitude > 0 and kSz.Magnitude > 0 and (lOff - kOff).Magnitude > 2 then
					fotoMismatch = true
				end
			end
			if fotoMismatch then
				addHit("FOTO PALSU (BERBEDA!) -> TANDAI Foto", "foto")
			end
		end
	end

	-- Cek Masa Berlaku (tanggal paling bawah di KTP = Berlaku s.d.) & Kode Nomor Kota
	if isCheck and ktpCtx.ktpDates and #ktpCtx.ktpDates > 0 then
		table.sort(ktpCtx.ktpDates, function(a, b) return a.y > b.y end)
		local expNum, expStr = ktpCtx.ktpDates[1].num, ktpCtx.ktpDates[1].txt
		if ktpCtx.todayNum and expNum and expNum < ktpCtx.todayNum then
			addHit(("MASA BERLAKU EXPIRED (%s) -> TANDAI Masa berlaku"):format(tostring(expStr)), "masa berlaku")
		end
	end
	if isCheck and ktpCtx.ktpCode3 and ktpCtx.ktpCityName and ktpCtx.cityMap[ktpCtx.ktpCityName] and ktpCtx.ktpCode3 ~= ktpCtx.cityMap[ktpCtx.ktpCityName] then
		addHit(("KODE NOMOR SALAH (%s != %s) -> TANDAI Kode nomor"):format(ktpCtx.ktpCode3, ktpCtx.cityMap[ktpCtx.ktpCityName]), "kode nomor")
	end

	-- AUTO SENTER UV + AUTO TANYA (2->0) + AUTO-CHECKLIST 7/7 + AUTO TERIMA/TOLAK + AUTO POPUP HASIL!
	local autoMarked = false
	if isCheck then
		if ST.ktpUvResult == "palsu" then addHit("KTP UV FOTOKOPI -> TANDAI Sinar UV", "sinar uv") end
		if ST.ktpStoryOdd then addHit("CERITA ANEH -> TANDAI Cerita", "cerita") end

		-- Commit pertanyaan hanya jika tanyaLeft benar-benar turun (anti hangus bila klik gagal!)
		if ktpCtx.tanyaBtn then
			if ST.ktpLastTanyaLeft >= 0 and ktpCtx.tanyaLeft < ST.ktpLastTanyaLeft then
				if ST.ktpPendingQKey then ST.ktpAskedQs[ST.ktpPendingQKey] = true; ST.ktpPendingQKey = nil end
				ST.ktpLastAskAt = now
			end
			ST.ktpLastTanyaLeft = ktpCtx.tanyaLeft
		end

		if ktpCtx.resultOpen then
			-- Auto-klik tombol hasil "KEMBALI KE KOST" / "MENAGIH SEWA" setelah 0.55s
			if ST.ktpResultSeenAt == 0 then ST.ktpResultSeenAt = now end
			if ktpCtx.resultBtn and not ST.ktpActionBusy and (now - ST.ktpResultSeenAt) >= 0.55
				and ST.ktpResultTries < 4 and (now - ST.ktpResultLastTry) >= 0.72 then
				ST.ktpResultTries += 1
				ST.ktpResultLastTry = now
				F.vimSafeClickBtn(ktpCtx.resultBtn, target, ST.ktpResultTries, ("Auto KTP Hasil: klik '%s' (#%d)..."):format(ktpCtx.resultLbl, ST.ktpResultTries))
			end
		elseif not ST.ktpActionBusy then
			-- 1. Auto Senter UV
			if ST.ktpUvResult == nil and ktpCtx.uvBtn and not ktpCtx.uvLensOpen and ST.ktpUvTries < 3 and (now - ST.ktpUvLastTry) >= 0.60 then
				ST.ktpUvTries += 1
				ST.ktpUvLastTry = now
				F.vimSafeClickBtn(ktpCtx.uvBtn, target, ST.ktpUvTries, ("Auto Senter UV: menyalakan senter UV KTP (#%d)..."):format(ST.ktpUvTries))
			elseif ST.ktpUvResult ~= nil and ktpCtx.uvLensOpen and ktpCtx.uvBtn and not ST.ktpUvClosed and (now - ST.ktpUvLastTry) >= 0.35 then
				ST.ktpUvClosed = true
				F.vimSafeClickBtn(ktpCtx.uvBtn, target, 1, ("Auto Senter UV: hasil = %s -> mematikan senter."):format(string.upper(ST.ktpUvResult)))
			-- 2. Auto Tanya (2->0) dengan jeda 1.15s agar jawaban #1 sempat terbaca penuh sebelum ditimpa jawaban #2!
			elseif not ST.ktpStoryOdd and ST.ktpAskTries < 10 and (now - ST.ktpAskLastTry) >= 1.15
				and (ktpCtx.qBtn or (ktpCtx.tanyaBtn and ktpCtx.tanyaLeft > 0)) then
				if ktpCtx.qBtn and ktpCtx.qKey then
					ST.ktpPendingQKey = ktpCtx.qKey
					ST.ktpAskTries += 1
					ST.ktpAskLastTry = now
					F.vimSafeClickBtn(ktpCtx.qBtn, target, ST.ktpAskTries, ("Auto Tanya KTP: pilih '%s' (#%d)..."):format(ktpCtx.qKey, ST.ktpAskTries))
				elseif ktpCtx.tanyaBtn and ktpCtx.tanyaLeft > 0 then
					ST.ktpAskTries += 1
					ST.ktpAskLastTry = now
					F.vimSafeClickBtn(ktpCtx.tanyaBtn, target, ST.ktpAskTries, ("Auto Tanya KTP: klik 'TANYA (%d)' (#%d)..."):format(ktpCtx.tanyaLeft, ST.ktpAskTries))
				end
			else
				-- 3. Auto-Checklist semua 7/7 temuan kecurangan
				for k in pairs(markKeys) do
					if not ST.ktpCheckedKeys[k] and ktpCtx.checkBtns[k] and F.isDeepVisible(ktpCtx.checkBtns[k], target) then
						ST.ktpCheckedKeys[k] = true
						ST.ktpLastMarkAt = now
						autoMarked = true
						F.pushLog(("Auto-Tandai KTP: memilih checklist '%s' secara otomatis!"):format(k))
						task.spawn(function() F.tapGuiObj(ktpCtx.checkBtns[k], target, false) end)
					end
				end
				-- 4. Auto-Decide TOLAK (jika ada kecurangan & semua sudah dicentang) atau TERIMA (jika 7/7 BERSIH!)
				local openDur = (now - ST.ktpSeenAt)
				local uvDone = (not ktpCtx.uvBtn) or (ST.ktpUvResult ~= nil and not ktpCtx.uvLensOpen)
				local tanyaDone = (not ktpCtx.tanyaBtn) or ST.ktpStoryOdd or (ktpCtx.tanyaLeft == 0 and (now - ST.ktpLastAskAt) >= 0.95)
				local allMarked = true
				for k in pairs(markKeys) do
					if ktpCtx.checkBtns[k] and not ST.ktpCheckedKeys[k] then allMarked = false; break end
				end
				if openDur >= 1.2 and uvDone and tanyaDone and allMarked and not autoMarked
					and (#hits == 0 or (now - ST.ktpLastMarkAt) >= 0.45)
					and ST.ktpDecideTries < 4 and (now - ST.ktpDecideLastTry) >= 0.72 then
					if #hits > 0 and ktpCtx.tolakBtn then
						ST.ktpDecideTries += 1
						ST.ktpDecideLastTry = now
						F.vimSafeClickBtn(ktpCtx.tolakBtn, target, ST.ktpDecideTries, ("Auto KTP: %d kecurangan ditandai -> klik TOLAK (#%d)!"):format(#hits, ST.ktpDecideTries))
					elseif #hits == 0 and fotoDone and (not ktpCtx.uvBtn or ST.ktpUvResult == "asli")
						and (not ktpCtx.tanyaBtn or ktpCtx.tanyaLeft == 0) and ktpCtx.terimaBtn then
						ST.ktpDecideTries += 1
						ST.ktpDecideLastTry = now
						F.vimSafeClickBtn(ktpCtx.terimaBtn, target, ST.ktpDecideTries, ("Auto KTP: 7/7 BERSIH (Foto+UV+Cerita AMAN) -> klik TERIMA (#%d)!"):format(ST.ktpDecideTries))
					end
				end
			end
		end
	end

	UI.scamBanner.Visible = true
	ST.payScamDetected = (#hits > 0)
	if #hits > 0 then
		UI.scamBanner.BackgroundColor3 = T.Red
		UI.scamLbl.TextColor3 = Color3.new(1, 1, 1)
		local suffix = isCheck and (ktpCtx.resultOpen and "  — AUTO KLIK HASIL..." or "  — AUTO-CENTANG -> AUTO TOLAK!") or "  — AUTO TOLAK / JANGAN TERIMA!"
		UI.scamLbl.Text = "PENIPU / PALSU TERDETEKSI: " .. table.concat(hits, " + ") .. suffix
	else
		UI.scamBanner.BackgroundColor3 = T.Card
		UI.scamLbl.TextColor3 = T.Text
		local modeHint
		if not isCheck then
			local autoHint = (ST.payCardBusy or ST.payCashBusy or ST.payQrBusy)
				and " • Auto Bayar GUI sedang berjalan..."
				or " • Auto Kartu/Tunai/QR SIAP (Panel BOS boleh tetap terbuka)"
			modeHint = "PayScreen aktif" .. autoHint .. " (MinTime: Kartu/QR >=2s, Tunai >=0.8s)"
		else
			local uvTag = (ST.ktpUvResult == "asli") and "UV: ASLI" or "Cek UV..."
			local storyTag = (ktpCtx.tanyaLeft > 0 and not ktpCtx.resultOpen) and ("TANYA(" .. tostring(ktpCtx.tanyaLeft) .. ")...") or "Cerita: AMAN"
			local fotoTag = fotoDone and "Foto: COCOK" or "Cek Foto..."
			modeHint = ("CheckScreen 7/7 AUTO (%s • %s • %s) -> Auto TERIMA bila bersih!"):format(fotoTag, uvTag, storyTag)
		end
		UI.scamLbl.Text = "SCANNER ANTI-PENIPU: " .. modeHint
	end
end

------------------- NATIVE MOBILE TOUCH & VIM SAFE GUARD (NOL KURSOR MOUSE DI MOBILE!) -------------------
function F.isAnyChallengeOpen()
	if F.isWorldHudVisible() then return false end
	return F.isManualModalOpen() or (F.getOpenRepairScreen() ~= nil)
end

function F.vimClamp(x, y)
	local cam = workspace.CurrentCamera
	local vpX = (cam and cam.ViewportSize.X) or 1024
	local vpY = (cam and cam.ViewportSize.Y) or 768
	return math.clamp(math.floor(x + 0.5), 4, math.floor(vpX - 4)), math.clamp(math.floor(y + 0.5), 4, math.floor(vpY - 4))
end

function F.isPointInsideMainWin(x, y)
	if not (UI.mainWin and UI.mainWin.Visible and UI.gui and UI.gui.Enabled) then return false end
	local ap, as = UI.mainWin.AbsolutePosition, UI.mainWin.AbsoluteSize
	local ix, iy = F.guiInsetFor()
	local l, t = ap.X + ix - 8, ap.Y + iy - 8
	local r, b = ap.X + ix + as.X + 8, ap.Y + iy + as.Y + 8
	return x >= l and x <= r and y >= t and y <= b
end

function F.ensureTouchPassThrough(cx, cy)
	if ST.vimLoweredGui then return false end
	if UI.gui and F.isPointInsideMainWin(cx, cy) then
		local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local jk = pg and pg:FindFirstChild("JuraganKost")
		local jkOrd = (jk and jk:IsA("ScreenGui") and jk.DisplayOrder) or 0
		UI.gui.DisplayOrder = math.min(-5, jkOrd - 1)
		ST.vimLoweredGui = true
		return true
	end
	return false
end

function F.restoreGuiDisplayOrder()
	if ST.vimLoweredGui then
		ST.vimLoweredGui = false
		if UI.gui and UI.gui.Parent then UI.gui.DisplayOrder = 60 end
	end
end

function F.vimSafePress(x, y)
	if not S.VIM or ST.vimPressLock then return false end
	if not F.isAnyChallengeOpen() then return false end
	ST.vimPressLock = true
	local okRes = false
	pcall(function()
		local cx, cy = F.vimClamp(x, y)
		local loweredNow = F.ensureTouchPassThrough(cx, cy)
		if loweredNow then pcall(function() S.RunService.RenderStepped:Wait() end) end
		if ST.useTouchMode then
			if ST.vimIsDown then
				F.vimSafeRelease(false)
				if F.ensureTouchPassThrough(cx, cy) then pcall(function() S.RunService.RenderStepped:Wait() end) end
			end
			ST.touchSeq += 1
			if ST.touchSeq > 99999 then ST.touchSeq = 9100 end
			local tid = ST.touchSeq
			local ok = pcall(function() S.VIM:SendTouchEvent(tid, 0, cx, cy) end)
			if ok then
				ST.activeTouchId = tid
				ST.vimIsDown = true
				ST.vimLastX, ST.vimLastY, ST.vimUsedInModal = cx, cy, true
				okRes = true
				return
			end
			-- Fallback otomatis jika executor tidak menyediakan SendTouchEvent
			ST.useTouchMode = false
		end
		ST.vimLastX, ST.vimLastY, ST.vimUsedInModal = cx, cy, true
		local ok = pcall(function()
			S.VIM:SendMouseMoveEvent(cx, cy, game)
			task.wait(0.022)
			S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
		end)
		if ok then
			ST.vimIsDown = true
			okRes = true
		else
			F.restoreGuiDisplayOrder()
		end
	end)
	ST.vimPressLock = false
	return okRes
end

function F.vimSafeMove(x, y)
	if not S.VIM then return false end
	if not F.isAnyChallengeOpen() then return false end
	local cx, cy = F.vimClamp(x, y)
	F.ensureTouchPassThrough(cx, cy)
	if ST.useTouchMode then
		if not ST.vimIsDown or ST.activeTouchId <= 0 then
			return F.vimSafePress(cx, cy)
		end
		ST.vimLastX, ST.vimLastY, ST.vimUsedInModal = cx, cy, true
		return pcall(function() S.VIM:SendTouchEvent(ST.activeTouchId, 1, cx, cy) end)
	end
	ST.vimLastX, ST.vimLastY, ST.vimUsedInModal = cx, cy, true
	return pcall(function() S.VIM:SendMouseMoveEvent(cx, cy, game) end)
end

function F.vimSafeRelease(moveNeutral)
	if not S.VIM then ST.vimIsDown = false; ST.activeTouchId = 0; F.restoreGuiDisplayOrder(); return end
	if ST.useTouchMode then
		if ST.vimIsDown and ST.activeTouchId > 0 then
			local tid, rx, ry = ST.activeTouchId, ST.vimLastX, ST.vimLastY
			ST.vimIsDown = false
			ST.activeTouchId = 0
			pcall(function() S.VIM:SendTouchEvent(tid, 2, rx, ry) end)
		else
			ST.vimIsDown = false
			ST.activeTouchId = 0
		end
		F.restoreGuiDisplayOrder()
		-- Mobile Touch: JANGAN PERNAH kirim SendMouseMoveEvent (cegah kursor mouse putih muncul!)
		return
	end
	if ST.vimIsDown then
		local rx, ry = ST.vimLastX, ST.vimLastY
		ST.vimIsDown = false
		pcall(function() S.VIM:SendMouseButtonEvent(rx, ry, 0, false, game, 1) end)
	end
	F.restoreGuiDisplayOrder()
	if moveNeutral then
		local cam = workspace.CurrentCamera
		local vpX = (cam and cam.ViewportSize.X) or 1024
		pcall(function() S.VIM:SendMouseMoveEvent(math.max(10, math.floor(vpX - 8)), 8, game) end)
	end
end

function F.vimSafeTap(x, y, holdSec)
	if not F.vimSafePress(x, y) then return false end
	task.wait(holdSec or 0.03)
	F.vimSafeRelease(false)
	return true
end

function F.restoreMobileJoystick()
	F.vimSafeRelease(true)
	if F.v5Cleanup then pcall(F.v5Cleanup) end
	if F.isAnyChallengeOpen() then return end
	pcall(function() S.UIS.ModalEnabled = false end)
	pcall(function() S.GuiService.TouchControlsEnabled = true end)
	pcall(function()
		local pm = S.LocalPlayer:FindFirstChild("PlayerScripts") and S.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		if pm then
			local ctrl = require(pm):GetControls()
			if ctrl and type(ctrl.Enable) == "function" then
				-- Reset DynamicThumbstick.moveTouchObject & moveVector agar joystick mobile 100% bebas dari stuck!
				if S.UIS.TouchEnabled and type(ctrl.Disable) == "function" then
					ctrl:Disable()
				end
				ctrl:Enable(true)
			end
		end
	end)
end

------------------- PURE-GUI AUTO BAYAR (KARTU, UANG TUNAI, PINDAI KODE QR) -------------------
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
	local ps = jk and jk:FindFirstChild("PayScreen", true)
	if ps and F.isDeepVisible(ps, jk) then return ps end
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
	local holdBtn, swapBtn, readerObj, lcdUp = nil, nil, nil, ""
	local cardCands = {}
	local okD, desc = pcall(ps.GetDescendants, ps)
	if not (okD and type(desc) == "table") then return nil, nil, nil, "", nil, nil end
	for i = 1, math.min(#desc, 550) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, ps) then
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				local okI, img = pcall(function() return tostring(o.Image or "") end)
				local idNum = okI and img:match("(%d+)") or nil
				if idNum and cardIds[idNum] and o.AbsoluteSize.X >= 30 and o.AbsoluteSize.Y >= 30 then
					local okTr, tr = pcall(function() return o.ImageTransparency end)
					if not okTr or (tonumber(tr) or 0) < 0.5 then
						local node = (o.Parent and o.Parent:IsA("GuiButton") and F.isDeepVisible(o.Parent, ps)) and o.Parent or o
						table.insert(cardCands, {
							obj = node, id = idNum,
							y = node.AbsolutePosition.Y,
							area = node.AbsoluteSize.X * node.AbsoluteSize.Y,
							z = node.ZIndex or 0,
						})
					end
				elseif idNum and idNum == readerId and o.AbsoluteSize.Y >= 120 then
					readerObj = o
				end
			elseif o:IsA("TextButton") or o:IsA("TextLabel") then
				local okT, txt = pcall(function() return tostring(o.Text or "") end)
				if okT and #txt >= 3 then
					local up = string.upper(txt)
					if string.find(up, "TUTUP MATA", 1, true) then
						local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
						if b and F.isDeepVisible(b, ps) then holdBtn = b end
					elseif string.find(up, "GANTI KARTU", 1, true) or string.find(up, "KARTU LAIN", 1, true) then
						local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
						if b and F.isDeepVisible(b, ps) then swapBtn = b end
						lcdUp = lcdUp .. " " .. up
					elseif string.find(up, "GESEK KARTU", 1, true) or string.find(up, "TERLALU CEPAT", 1, true)
						or string.find(up, "TERLALU LAMBAT", 1, true) or string.find(up, "MASUKKAN PIN", 1, true)
						or string.find(up, "SALDO", 1, true) or string.find(up, "CUKUP", 1, true)
						or string.find(up, "DITOLAK", 1, true) or string.find(up, "GAGAL", 1, true)
						or string.find(up, "GANTI", 1, true) or string.find(up, "PROSES", 1, true)
						or string.find(up, "MEMBACA", 1, true) or string.find(up, "TUNGGU", 1, true)
						or string.find(up, "COBA", 1, true) then
						lcdUp = lcdUp .. " " .. up
					end
				end
			end
		end
	end
	local cardObj, cardImgId = nil, nil
	if #cardCands == 1 then
		cardObj, cardImgId = cardCands[1].obj, cardCands[1].id
	elseif #cardCands > 1 then
		-- Pilih kartu aktif terbaik: prioritas paling atas (siap digesek di atas reader, bukan kartu lama di bawah!)
		table.sort(cardCands, function(a, b)
			if math.abs(a.y - b.y) > 24 then return a.y < b.y end
			if a.z ~= b.z then return a.z > b.z end
			return a.area > b.area
		end)
		cardObj, cardImgId = cardCands[1].obj, cardCands[1].id
	end
	return holdBtn, cardObj, readerObj, lcdUp, cardImgId, swapBtn
end

-- Anti-Double-Hit: picu HANYA 1 sinyal pertama yang punya koneksi aktif (cegah klik ganda di Palu Dipan!)
function F.fireBtnSignals(btn, sigNames)
	if typeof(getconnections) == "function" then
		for _, sn in ipairs(sigNames) do
			local okS, sig = pcall(function() return btn[sn] end)
			if okS and sig then
				local okC, conns = pcall(getconnections, sig)
				if okC and type(conns) == "table" and #conns > 0 then
					for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
					if sn == "MouseButton1Down" then
						local okU, sigU = pcall(function() return btn.MouseButton1Up end)
						if okU and sigU then
							local okCU, connsU = pcall(getconnections, sigU)
							if okCU and type(connsU) == "table" then
								for _, cu in ipairs(connsU) do pcall(function() cu:Fire() end) end
							end
						end
					end
					return true
				end
			end
		end
	end
	if typeof(firesignal) == "function" then
		for _, sn in ipairs(sigNames) do
			local okS, sig = pcall(function() return btn[sn] end)
			if okS and sig and pcall(firesignal, sig) then return true end
		end
	end
	return false
end

function F.stepPayCardGui(now)
	local ps = F.getOpenPayScreen()
	if not ps then
		ST.payScreenSeenAt = 0
		ST.lastCardScreen = nil
		ST.cardAttempts = 0
		ST.lastCardImgId = nil
		ST.lastCardPosY = nil
		ST.cardStableSince = 0
		ST.lastSaldoResetAt = 0
		return
	end
	if ST.lastCardScreen ~= ps then
		ST.lastCardScreen = ps
		ST.payScreenSeenAt = now
		ST.cardAttempts = 0
		ST.cardSwipeDur = 0.58
		ST.lastCardImgId = nil
		ST.lastCardPosY = nil
		ST.cardStableSince = 0
		ST.lastSaldoResetAt = 0
	end
	if not C.autoPayCard or ST.payCardBusy or ST.payScamDetected then return end
	if (now - ST.payScreenSeenAt) < 0.38 then return end
	if (now - ST.lastCardTryAt) < 0.65 then return end

	local holdBtn, cardObj, readerObj, lcdUp, cardImgId, swapBtn = F.inspectPayCardUi(ps)
	if not holdBtn and not swapBtn and not cardObj then return end

	-- Jika ada tombol "Ganti Kartu" / "Kartu Lain" -> klik otomatis & reset counter kartu ke-2!
	if swapBtn and F.isDeepVisible(swapBtn, ps) and not holdBtn then
		ST.payCardBusy = true
		ST.cardAttempts = 0
		ST.cardSwipeDur = 0.58
		ST.lastCardPosY = nil
		task.spawn(function()
			pcall(function()
				F.pushLog("Auto PayCard: klik 'Ganti Kartu' untuk gesek kartu ke-2...")
				F.tapGuiObj(swapBtn, ps, false)
				task.wait(0.45)
			end)
			ST.lastCardTryAt = os.clock()
			ST.payCardBusy = false
		end)
		return
	end

	-- Deteksi kartu ke-2 (ID gambar berubah) -> reset hitungan & durasi gesek agar mulai mulus dari 0.58s!
	if cardImgId and ST.lastCardImgId and cardImgId ~= ST.lastCardImgId then
		ST.lastCardImgId = cardImgId
		ST.cardAttempts = 0
		ST.cardSwipeDur = 0.58
		ST.lastCardPosY = nil
		ST.cardStableSince = now
		F.pushLog("Auto PayCard: kartu ke-2 terdeteksi -> reset hitungan & gesek ulang mulus (0.58s)!")
	elseif cardImgId and not ST.lastCardImgId then
		ST.lastCardImgId = cardImgId
	end

	-- Deteksi LCD sedang proses / membaca -> tunggu tanpa membakar cardAttempts
	if not holdBtn and (string.find(lcdUp, "PROSES", 1, true) or string.find(lcdUp, "MEMBACA", 1, true) or string.find(lcdUp, "TUNGGU", 1, true)) then
		return
	end

	-- Deteksi LCD "SALDO TIDAK CUKUP" / "DITOLAK" / "GANTI" -> reset hitungan & beri jeda animasi kartu ke-2!
	local isSaldoFail = string.find(lcdUp, "SALDO", 1, true) or string.find(lcdUp, "TIDAK CUKUP", 1, true)
		or string.find(lcdUp, "DITOLAK", 1, true) or string.find(lcdUp, "GANTI", 1, true)
	if not holdBtn and isSaldoFail and (now - ST.lastSaldoResetAt) >= 1.6 then
		ST.lastSaldoResetAt = now
		ST.cardAttempts = 0
		ST.cardSwipeDur = 0.58
		ST.lastCardPosY = nil
		ST.cardStableSince = now
		ST.lastCardTryAt = now + 0.35
		F.pushLog("Auto PayCard: saldo kurang/ditolak -> reset hitungan, siap gesek kartu ke-2!")
		return
	end

	-- Pra-cek kesiapan kartu (SEBELUM increment cardAttempts!): tunggu sampai kartu berada di atas & diam (tidak sedang animasi!)
	if not holdBtn and cardObj and F.isDeepVisible(cardObj, ps) then
		local _, syChk = F.guiCenterScreen(cardObj, 0.55, 0.50)
		local camChk = workspace.CurrentCamera
		local vpYChk = (camChk and camChk.ViewportSize.Y) or 768
		local _, iyChk = F.guiInsetFor()
		-- 1) Kartu masih di bagian bawah layar / bawah reader -> tunggu kembali ke posisi siap gesek
		if (math.floor(vpYChk - 12) - syChk) < 85 then
			ST.lastCardPosY = syChk
			ST.cardStableSince = now
			return
		end
		if readerObj and F.isDeepVisible(readerObj, ps) then
			local rTopChk = readerObj.AbsolutePosition.Y + iyChk
			if syChk > rTopChk + readerObj.AbsoluteSize.Y * 0.58 then
				ST.lastCardPosY = syChk
				ST.cardStableSince = now
				return
			end
		end
		-- 2) Kartu masih bergerak (slide-in kartu ke-2 atau reset ke atas) -> tunggu diam >= 0.14s
		if ST.lastCardPosY == nil or math.abs(syChk - ST.lastCardPosY) > 8 then
			ST.lastCardPosY = syChk
			ST.cardStableSince = now
			return
		end
		if (now - ST.cardStableSince) < 0.14 then
			return
		end
	end

	ST.payCardBusy = true
	ST.lastCardTryAt = now
	task.spawn(function()
		pcall(function()
			-- STEP 2: Tombol "TAHAN: TUTUP MATA" aktif -> tekan & tahan sampai hilang/selesai!
			if holdBtn and F.isDeepVisible(holdBtn, ps) then
				local bx, by = F.guiCenterScreen(holdBtn, 0.5, 0.5)
				F.pushLog("Auto PayCard: menahan 'TAHAN: TUTUP MATA' sampai PIN selesai...")
				local usedVim = F.vimSafePress(bx, by)
				if not usedVim then
					F.fireBtnSignals(holdBtn, { "MouseButton1Down" })
				end
				local tStart = os.clock()
				while ST.alive and isGuiNodeVisible(ps) and F.isDeepVisible(holdBtn, ps) and (os.clock() - tStart) < 9.5 do
					task.wait(0.08)
				end
				if usedVim then
					F.vimSafeRelease()
				else
					F.fireBtnSignals(holdBtn, { "MouseButton1Up" })
				end
				-- Reset counter setelah PIN selesai (bila setelah PIN saldo kurang & keluar kartu ke-2 -> langsung siap gesek fresh!)
				ST.cardAttempts = 0
				ST.cardSwipeDur = 0.58
				ST.lastCardPosY = nil
				F.pushLog(("Auto PayCard: selesai tahan PIN (%.1fs)!"):format(os.clock() - tStart))
				return
			end

			-- STEP 1: Gesek kartu ke bawah dengan kecepatan konstan (Heartbeat) & adaptif (anti TERLALU CEPAT / LAMBAT)
			if cardObj and F.isDeepVisible(cardObj, ps) and S.VIM then
				if ST.cardAttempts >= 12 then return end
				local sx, sy = F.guiCenterScreen(cardObj, 0.55, 0.50)
				local cam = workspace.CurrentCamera
				local vpY = (cam and cam.ViewportSize.Y) or 768
				local maxY = math.floor(vpY - 12)
				if (maxY - sy) < 80 then return end
				local _, iy = F.guiInsetFor()
				local targetEndY = sy + math.max(180, math.floor(cardObj.AbsoluteSize.Y * 1.4))
				if readerObj and F.isDeepVisible(readerObj, ps) then
					local rTopY = readerObj.AbsolutePosition.Y + iy
					targetEndY = math.max(sy + math.max(120, math.floor(readerObj.AbsoluteSize.Y * 0.45)), math.floor(rTopY + readerObj.AbsoluteSize.Y * 0.96))
				end
				local minY = math.min(sy + 130, maxY)
				local ey = math.clamp(targetEndY, minY, maxY)

				ST.cardAttempts += 1
				if string.find(lcdUp, "TERLALU CEPAT", 1, true) then
					ST.cardSwipeDur = math.clamp(ST.cardSwipeDur + 0.24, 0.32, 1.30)
				elseif string.find(lcdUp, "TERLALU LAMBAT", 1, true) then
					ST.cardSwipeDur = math.clamp(ST.cardSwipeDur - 0.16, 0.30, 1.30)
				elseif ST.cardAttempts > 2 then
					-- Coba ulang 0.58s dulu di attempt #1-#2 (aman untuk kartu ke-2!), baru variasi bila tetap gagal di kartu yg sama
					local fallbacks = { 0.58, 0.58, 0.78, 0.44, 0.96, 0.36, 0.66, 0.52, 0.84, 0.42, 0.60, 0.72 }
					ST.cardSwipeDur = fallbacks[ST.cardAttempts] or 0.58
				end
				local dur = ST.cardSwipeDur
				F.pushLog(("Auto PayCard: gesek kartu #%d (X=%d, Y %d->%d, %.2fs)..."):format(ST.cardAttempts, sx, sy, ey, dur))
				if F.vimSafePress(sx, sy) then
					task.wait(0.025)
					local t0 = os.clock()
					while ST.alive and isGuiNodeVisible(ps) and F.isDeepVisible(cardObj, ps) do
						local t = math.clamp((os.clock() - t0) / dur, 0, 1)
						local curY = math.floor(sy + (ey - sy) * t + 0.5)
						F.vimSafeMove(sx, curY)
						if t >= 1 then break end
						S.RunService.Heartbeat:Wait()
					end
					task.wait(0.03)
					F.vimSafeRelease()
				end
				ST.lastCardPosY = nil
			end
		end)
		F.vimSafeRelease()
		ST.lastCardTryAt = os.clock()
		ST.payCardBusy = false
	end)
end

-- PURE-GUI AUTO UANG TUNAI v5.1: Deteksi FOTOKOPI / uang_uv_palsu -> langsung klik 'Uang kurang'; 0 FOTOKOPI & cukup -> langsung klik 'Menerima Uang' (ZERO 0-arg c:Fire()!)
function F.inspectPayCashUi(ps)
	local imgCfg = ST.cfgImages or {}
	local id100 = tostring(imgCfg.uang_100rb or 133837601920552)
	local id50  = tostring(imgCfg.uang_50rb  or 93120721762593)
	local idFakeUv = tostring(imgCfg.uang_uv_palsu or 102976387225152)
	local acceptBtn, rejectBtn, dueAmt, hasTitle = nil, nil, 0, false
	local bills, seenPos = {}, {}
	local fakeRects = {}
	local okD, desc = pcall(ps.GetDescendants, ps)
	if not (okD and type(desc) == "table") then return nil end

	for i = 1, math.min(#desc, 680) do
		local o = desc[i]
		if o:IsA("ImageLabel") or o:IsA("ImageButton") then
			local img = tostring(select(2, pcall(function() return o.Image end)) or "")
			if img:match("(%d+)") == idFakeUv then table.insert(fakeRects, o) end
		elseif o:IsA("GuiButton") and F.isDeepVisible(o, ps) then
			local btnUp = F.getButtonAllTextUp(o)
			if string.find(btnUp, "MENERIMA UANG", 1, true) or string.find(btnUp, "TERIMA UANG", 1, true) or btnUp == "ACCEPT" then
				acceptBtn = o
			elseif string.find(btnUp, "UANG KURANG", 1, true) or btnUp == "KURANG" or btnUp == "SHORT" then
				rejectBtn = o
			end
		elseif o:IsA("TextLabel") then
			local txt = tostring(select(2, pcall(function() return o.Text end)) or "")
			local up = string.upper(txt)
			if string.find(up, "FOTOKOPI", 1, true) and #up <= 24
				and not string.find(up, "SOROT", 1, true)
				and not string.find(up, "KETUK", 1, true)
				and not string.find(up, "HITUNG", 1, true) then
				table.insert(fakeRects, o)
			end
			if F.isDeepVisible(o, ps) then
				if string.find(up, "UANG TUNAI", 1, true) then hasTitle = true end
				if not acceptBtn and (string.find(up, "MENERIMA UANG", 1, true) or string.find(up, "TERIMA UANG", 1, true)) then
					acceptBtn = o:FindFirstAncestorWhichIsA("GuiButton")
				elseif not rejectBtn and string.find(up, "UANG KURANG", 1, true) then
					rejectBtn = o:FindFirstAncestorWhichIsA("GuiButton")
				elseif string.find(up, "RP", 1, true) and o.AbsolutePosition.X < ((workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X or 1024) * 0.52) then
					local v = F.parseRpNumber(txt)
					if v and v >= 10000 and v < 500000000 then dueAmt = v end
				end
			end
		end
	end
	if not (hasTitle or (acceptBtn and rejectBtn)) then return nil end

	local function addBill(card, nominal)
		local ap, as = card.AbsolutePosition, card.AbsoluteSize
		if as.X < 55 or as.Y < 30 or as.X > 600 or as.Y > 380 then return end
		local cx, cy = ap.X + as.X * 0.5, ap.Y + as.Y * 0.5
		for _, pt in ipairs(seenPos) do
			if math.abs(pt.x - cx) < 35 and math.abs(pt.y - cy) < 25 then return end
		end
		table.insert(seenPos, { x = cx, y = cy })
		local isFake = false
		local okB, bDesc = pcall(card.GetDescendants, card)
		if okB and type(bDesc) == "table" then
			for _, sub in ipairs(bDesc) do
				if sub:IsA("ImageLabel") or sub:IsA("ImageButton") then
					local idn = tostring(select(2, pcall(function() return sub.Image end)) or ""):match("(%d+)")
					if idn == idFakeUv then isFake = true; break end
				elseif sub:IsA("TextLabel") or sub:IsA("TextButton") then
					local up = string.upper(tostring(select(2, pcall(function() return sub.Text end)) or ""))
					if string.find(up, "FOTOKOPI", 1, true) and #up <= 24 and not string.find(up, "SOROT", 1, true) then isFake = true; break end
				end
			end
		end
		if not isFake then
			for _, fo in ipairs(fakeRects) do
				if fo and fo.Parent then
					local fp, fs = fo.AbsolutePosition, fo.AbsoluteSize
					local fx, fy = fp.X + fs.X * 0.5, fp.Y + fs.Y * 0.5
					if fx >= ap.X - 12 and fx <= ap.X + as.X + 12 and fy >= ap.Y - 12 and fy <= ap.Y + as.Y + 12 then
						isFake = true; break
					end
				end
			end
		end
		table.insert(bills, { obj = card, nominal = nominal, isFake = isFake })
	end

	for i = 1, math.min(#desc, 680) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, ps) then
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				local idNum = tostring(select(2, pcall(function() return o.Image end)) or ""):match("(%d+)")
				if idNum == id100 or idNum == id50 then
					local card = o:FindFirstAncestorWhichIsA("GuiButton") or (o:IsA("GuiButton") and o) or o.Parent or o
					addBill(card, idNum == id100 and 100000 or 50000)
				end
			elseif o:IsA("TextLabel") then
				local txt = tostring(select(2, pcall(function() return o.Text end)) or ""):gsub("%s+", "")
				if txt == "100.000" or txt == "50.000" or txt == "20.000" or txt == "10.000" or txt == "5.000" then
					local nom = F.parseRpNumber(txt) or 0
					local card = o:FindFirstAncestorWhichIsA("GuiButton") or o.Parent or o
					addBill(card, nom)
				end
			end
		end
	end
	return { acceptBtn = acceptBtn, rejectBtn = rejectBtn, dueAmt = dueAmt, bills = bills, fakeRectCount = #fakeRects }
end

function F.stepPayCashGui(now)
	local ps = F.getOpenPayScreen()
	if not ps then
		ST.payCashSweptScr = nil
		ST.payCashTries = 0
		ST.payCashLastClick = 0
		return
	end
	if ST.payScreenSeenAt == 0 then ST.payScreenSeenAt = now end
	if not C.autoPayCash or ST.payCashBusy or ST.payCardBusy or ST.payQrBusy or ST.ktpActionBusy then return end
	if (now - ST.payScreenSeenAt) < 0.45 then return end

	local info = F.inspectPayCashUi(ps)
	if not info or not (info.acceptBtn or info.rejectBtn) then return end

	-- FASE 1 (sekali per PayScreen): Sorot tiap lembar uang dengan lensa UV & ketuk lembar FOTOKOPI
	if ST.payCashSweptScr ~= ps then
		if (now - ST.lastCashTryAt) < 0.85 then return end
		ST.payCashBusy = true
		ST.lastCashTryAt = now
		task.spawn(function()
			pcall(function()
				for _, b in ipairs(info.bills) do
					if not (ST.alive and isGuiNodeVisible(ps)) then return end
					local bx, by = F.guiCenterScreen(b.obj, 0.5, 0.5)
					F.vimSafeMove(bx, by)
					task.wait(0.10)
				end
				F.vimSafeRelease(false)
				local info2 = F.inspectPayCashUi(ps) or info
				for _, b in ipairs(info2.bills) do
					if b.isFake and b.obj and b.obj.Parent and F.isDeepVisible(b.obj, ps) then
						local bx, by = F.guiCenterScreen(b.obj, 0.5, 0.5)
						F.vimSafeTap(bx, by, 0.05)
						task.wait(0.10)
					end
				end
				ST.payCashSweptScr = ps
			end)
			F.vimSafeRelease(false)
			ST.payCashBusy = false
		end)
		return
	end

	-- FASE 2: Keputusan otomatis via F.vimSafeClickBtn (retry maks 4x sampai PayScreen benar-benar tutup, patuhi MinTime.Tunai >= 1.15s!)
	if (now - ST.payScreenSeenAt) < 1.15 then return end
	if ST.payCashTries >= 4 or (now - ST.payCashLastClick) < 1.05 then return end

	local fakeCnt, validSum = 0, 0
	for _, b in ipairs(info.bills) do
		if b.isFake then fakeCnt += 1 else validSum += (b.nominal or 0) end
	end
	local due = info.dueAmt or 0
	local hasFake = (fakeCnt > 0) or ((info.fakeRectCount or 0) > 0) or ST.payScamDetected
	local isShort = (due > 0 and validSum > 0 and validSum < due)

	if hasFake or isShort then
		if info.rejectBtn and F.isDeepVisible(info.rejectBtn, ps) then
			ST.payCashTries += 1
			ST.payCashLastClick = now
			F.vimSafeClickBtn(
				info.rejectBtn, ps, ST.payCashTries,
				("Auto PayCash: %s (Asli %s / %s) -> klik 'Uang kurang' (#%d)!"):format(
					hasFake and "FOTOKOPI UV" or "Uang kurang", F.formatRp(validSum), F.formatRp(due), ST.payCashTries
				)
			)
		end
	elseif (not hasFake) and info.acceptBtn and F.isDeepVisible(info.acceptBtn, ps) and (due == 0 or validSum >= due) then
		ST.payCashTries += 1
		ST.payCashLastClick = now
		F.vimSafeClickBtn(
			info.acceptBtn, ps, ST.payCashTries,
			("Auto PayCash: BERSIH 0 FOTOKOPI (Asli %s >= %s) -> klik 'Menerima Uang' (#%d)!"):format(
				F.formatRp(validSum), F.formatRp(due), ST.payCashTries
			)
		)
	end
end

-- PURE-GUI AUTO PINDAI KODE QR v2.9 (Smooth 60fps direct tracking tanpa windup + anti false-positive HP mati di bezel biru tua!)
function F.inspectPayQRUi(ps)
	local cam = workspace.CurrentCamera
	local vpX = (cam and cam.ViewportSize.X) or 1024
	local okD, desc = pcall(ps.GetDescendants, ps)
	if not (okD and type(desc) == "table") then return nil end
	local hasTitle, kodeLbl, yellowFrame, bestYelArea, phoneCard, qrImg, darkScreen = false, nil, nil, 0, nil, nil, false

	for i = 1, math.min(#desc, 450) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, ps) then
			local ap, as = o.AbsolutePosition, o.AbsoluteSize
			local cx = ap.X + as.X * 0.5
			if o:IsA("TextLabel") or o:IsA("TextButton") then
				local up = string.upper(tostring(select(2, pcall(function() return o.Text end)) or ""))
				if string.find(up, "PINDAI KODE", 1, true) then hasTitle = true end
				if string.find(up, "KODE PEMBAYARAN", 1, true) then kodeLbl = o end
				if cx > vpX * 0.45 and (string.find(up, "MATI", 1, true) or string.find(up, "NYALAKAN", 1, true)) then
					darkScreen = true
				end
			end
			-- Bingkai kuning di area kanan (pilih area terbesar agar tidak tertimpa garis sudut!)
			if cx > vpX * 0.35 and as.X >= 55 and as.Y >= 55 and as.X <= 420 and as.Y <= 420 and math.abs(as.X - as.Y) <= 85 then
				local stroke = o:FindFirstChildOfClass("UIStroke")
				local isYel = false
				if stroke then
					local sc = stroke.Color
					if sc.R > 0.70 and sc.G > 0.50 and sc.B < 0.45 then isYel = true end
				end
				if not isYel and o.BackgroundTransparency < 0.5 then
					local bc = o.BackgroundColor3
					if bc.R > 0.72 and bc.G > 0.52 and bc.B < 0.45 then isYel = true end
				end
				if not isYel and (o:IsA("ImageLabel") or o:IsA("ImageButton")) then
					local ic = o.ImageColor3
					if ic.R > 0.72 and ic.G > 0.52 and ic.B < 0.45 then isYel = true end
				end
				if isYel then
					local yArea = as.X * as.Y
					if yArea > bestYelArea then yellowFrame, bestYelArea = o, yArea end
				end
			end
		end
	end
	if not hasTitle then return nil end

	-- Temukan kartu HP & titik QR (tepat di bawah "Kode pembayaran")
	if kodeLbl then
		local cur = kodeLbl.Parent
		while cur and cur ~= ps do
			if cur:IsA("GuiObject") and cur.AbsoluteSize.X >= 100 and cur.AbsoluteSize.X <= 460 and cur.AbsoluteSize.Y >= 140 then
				phoneCard = cur
				if cur.AbsoluteSize.X <= 360 then break end
			end
			cur = cur.Parent
		end
		if phoneCard then
			local kBot = kodeLbl.AbsolutePosition.Y + kodeLbl.AbsoluteSize.Y
			local kCX  = kodeLbl.AbsolutePosition.X + kodeLbl.AbsoluteSize.X * 0.5
			local bestArea = 0
			for _, sub in ipairs(phoneCard:GetDescendants()) do
				if sub:IsA("GuiObject") and sub ~= yellowFrame and sub ~= kodeLbl and F.isDeepVisible(sub, ps) then
					local as, ap = sub.AbsoluteSize, sub.AbsolutePosition
					local sCX = ap.X + as.X * 0.5
					if ap.Y >= kBot - 12 and as.X >= 60 and as.Y >= 60 and as.X <= 280 and as.Y <= 280 and math.abs(as.X - as.Y) <= 50 and math.abs(sCX - kCX) <= 55 then
						local area = as.X * as.Y
						if area > bestArea then qrImg, bestArea = sub, area end
					end
				end
			end
			-- Cek overlay hitam terpisah di atas layar HP (JANGAN cek warna bezel phoneCard sendiri agar tidak false-positive!)
			if not darkScreen then
				local pArea = phoneCard.AbsoluteSize.X * phoneCard.AbsoluteSize.Y
				for _, sub in ipairs(phoneCard:GetDescendants()) do
					if sub:IsA("GuiObject") and sub ~= phoneCard and sub ~= kodeLbl and sub ~= yellowFrame and F.isDeepVisible(sub, ps) then
						local c = sub.BackgroundColor3
						local sArea = sub.AbsoluteSize.X * sub.AbsoluteSize.Y
						if sub.BackgroundTransparency < 0.30 and c.R < 0.14 and c.G < 0.14 and c.B < 0.14 and sArea >= pArea * 0.55 and sub.ZIndex >= kodeLbl.ZIndex then
							darkScreen = true; break
						end
					end
				end
			end
		end
	else
		-- Jika "Kode pembayaran" tidak terlihat saat Pindai kode aktif -> layar HP benar-benar MATI!
		darkScreen = true
		for i = 1, math.min(#desc, 450) do
			local o = desc[i]
			if o:IsA("GuiObject") and o ~= yellowFrame and F.isDeepVisible(o, ps) then
				local ap, as = o.AbsolutePosition, o.AbsoluteSize
				if ap.X > vpX * 0.44 and as.X >= 110 and as.X <= 380 and as.Y >= 160 and as.Y <= 560 then
					phoneCard = o; break
				end
			end
		end
	end
	return { kodeLbl = kodeLbl, yellowFrame = yellowFrame, phoneCard = phoneCard, qrImg = qrImg, darkScreen = darkScreen }
end

function F.stepPayQRGui(now)
	local ps = F.getOpenPayScreen()
	if not ps then return end
	if not C.autoPayQR or ST.payQrBusy or ST.payCardBusy or ST.payCashBusy or ST.payScamDetected then return end
	if (now - ST.payScreenSeenAt) < 0.35 or (now - ST.lastQrTryAt) < 0.40 then return end

	local info = F.inspectPayQRUi(ps)
	if not info then return end

	ST.payQrBusy = true
	ST.lastQrTryAt = now
	task.spawn(function()
		pcall(function()
			-- 1. Bila layar HP benar-benar mati / gelap -> tap langsung layar HP agar menyala kembali!
			if info.darkScreen and info.phoneCard then
				F.pushLog("Auto PayQR: layar HP mati -> tap untuk menyalakan kembali!")
				local px, py = F.guiCenterScreen(info.phoneCard, 0.5, 0.5)
				local clickObj = info.phoneCard:IsA("GuiButton") and info.phoneCard or info.phoneCard:FindFirstAncestorWhichIsA("GuiButton")
				if clickObj then F.tapGuiObj(clickObj, ps, true) else F.vimSafeTap(px, py, 0.04) end
				task.wait(0.24)
				return
			end
			if not (info.yellowFrame and S.VIM) then return end
			local function getTargetXY()
				if info.qrImg and info.qrImg.Parent and F.isDeepVisible(info.qrImg, ps) then
					return F.guiCenterScreen(info.qrImg, 0.5, 0.5)
				elseif info.kodeLbl and info.kodeLbl.Parent and F.isDeepVisible(info.kodeLbl, ps) then
					local kx, kBotY = F.guiCenterScreen(info.kodeLbl, 0.5, 1.0)
					if info.phoneCard and info.phoneCard.Parent and F.isDeepVisible(info.phoneCard, ps) then
						local _, pBotY = F.guiCenterScreen(info.phoneCard, 0.5, 1.0)
						if pBotY > kBotY + 80 then
							return kx, math.floor(kBotY + (pBotY - kBotY) * 0.46)
						end
					end
					return kx, kBotY + math.max(62, math.floor(info.kodeLbl.AbsoluteSize.Y * 2.6))
				elseif info.phoneCard and info.phoneCard.Parent and F.isDeepVisible(info.phoneCard, ps) then
					return F.guiCenterScreen(info.phoneCard, 0.5, 0.56)
				end
				return nil, nil
			end

			local fx, fy = F.guiCenterScreen(info.yellowFrame, 0.5, 0.5)
			local tx0, ty0 = getTargetXY()
			if not tx0 then return end
			F.pushLog("Auto PayQR: mengunci bingkai kuning smooth 60fps ke Kode Pembayaran...")
			if not F.vimSafePress(fx, fy) then return end
			-- 2. Glide mulus 0.18s dari pusat bingkai kuning ke pusat QR agar grab tidak pernah lepas!
			local g0, gDur = os.clock(), 0.18
			local curX, curY = fx, fy
			while ST.alive and isGuiNodeVisible(ps) do
				local p = math.clamp((os.clock() - g0) / gDur, 0, 1)
				local tx, ty = getTargetXY()
				if not tx then break end
				curX = fx + (tx - fx) * p
				curY = fy + (ty - fy) * p
				F.vimSafeMove(curX, curY)
				if p >= 1 then break end
				S.RunService.Heartbeat:Wait()
			end
			-- 3. Smooth damped direct tracking (0 integral windup -> selalu menempel di tengah QR!)
			local t0, lastDarkChk = os.clock(), 0
			while ST.alive and isGuiNodeVisible(ps) and (os.clock() - t0) < 15.0 do
				local nowT = os.clock()
				if (nowT - lastDarkChk) >= 0.35 then
					lastDarkChk = nowT
					local live = F.inspectPayQRUi(ps)
					if live and live.darkScreen then break end
				end
				local tx, ty = getTargetXY()
				if not tx then break end
				curX = curX + (tx - curX) * 0.62
				curY = curY + (ty - curY) * 0.62
				F.vimSafeMove(curX, curY)
				S.RunService.Heartbeat:Wait()
			end
		end)
		-- Lepas tombol TANPA melempar kursor ke pojok saat PayScreen masih terbuka!
		F.vimSafeRelease(not isGuiNodeVisible(ps))
		ST.payQrBusy = false
	end)
end

------------------- PURE-GUI VISUAL REPAIR SOLVERS (PLAYERGUI GEOMETRI & WARNA — 0 TEBAKAN NAMA) -------------------
-- 100% Ground-Truth BK_GuiDump.txt (L253): Playboard berada di direct-child Frame -> CanvasGroup (ZERO GetDescendants!)
function F.findRepairPlayboard(rs)
	local okC, kids = pcall(rs.GetChildren, rs)
	if okC and type(kids) == "table" then
		for _, ch in ipairs(kids) do
			if ch:IsA("CanvasGroup") and ch.Visible then return ch end
			local cg = ch:FindFirstChildOfClass("CanvasGroup")
			if cg and cg.Visible then return cg end
		end
		local cam = workspace.CurrentCamera
		local vpX = (cam and cam.ViewportSize.X) or 1024
		local vpY = (cam and cam.ViewportSize.Y) or 768
		local best, bestArea = nil, 0
		for _, ch in ipairs(kids) do
			if ch:IsA("Frame") and ch.Visible and ch.BackgroundTransparency < 0.2 then
				local as = ch.AbsoluteSize
				if as.X >= 220 and as.Y >= 140 and as.X <= vpX * 0.84 and as.Y <= vpY * 0.78 then
					local area = as.X * as.Y
					if area > bestArea then best, bestArea = ch, area end
				end
			end
		end
		if best then return best end
	end
	return rs
end

function F.tapGuiObj(obj, rs, forceVim)
	if not (obj and F.isDeepVisible(obj, rs)) then return false end
	local fired = false
	if obj:IsA("GuiButton") then
		fired = F.fireBtnSignals(obj, { "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up", "TouchTap" })
	end
	-- Hemat VIM: hanya gunakan Native Mobile Touch / VIM tap bila sinyal tidak terpicu atau forceVim aktif (jalan walau panel BOS terbuka!)
	if (forceVim or not fired) and S.VIM and F.isDeepVisible(obj, rs) then
		local x, y = F.guiCenterScreen(obj, 0.5, 0.5)
		return F.vimSafeTap(x, y, 0.028)
	end
	return fired
end

-- 100% Ground-Truth v5.1 (Perbaiki Pipa + Usir Kecoa):
-- Scan board:GetDescendants() (skip background besar & tombol NANTI) + fallback warna semburan air/kecoa + WAJIB forceVim native touch multi-pass!
function F.solveRepairPipaOrKecoa(rs, board, isPipa)
	local function isNantiBtn(b)
		local up = F.getButtonAllTextUp(b)
		return up == "NANTI" or up == "LATER" or string.find(up, "TUTUP", 1, true) or string.find(up, "BATAL", 1, true)
	end
	local bs = board.AbsoluteSize
	local function scanTargets()
		local list, seenBtn, pts = {}, {}, {}
		local okD, desc = pcall(board.GetDescendants, board)
		if not (okD and type(desc) == "table") then return list end
		for i = 1, math.min(#desc, 350) do
			local o = desc[i]
			if o:IsA("GuiButton") and F.isDeepVisible(o, rs) and not isNantiBtn(o) and not seenBtn[o] then
				local as = o.AbsoluteSize
				local isHugeBg = bs.X > 60 and bs.Y > 60 and as.X >= bs.X * 0.72 and as.Y >= bs.Y * 0.72
				if as.X >= 14 and as.Y >= 14 and not isHugeBg then
					seenBtn[o] = true
					table.insert(list, o)
				end
			end
		end
		if #list == 0 then
			for i = 1, math.min(#desc, 350) do
				local o = desc[i]
				if o:IsA("GuiObject") and F.isDeepVisible(o, rs) and o.BackgroundTransparency < 0.45 then
					local as, ap, c = o.AbsoluteSize, o.AbsolutePosition, o.BackgroundColor3
					local matchColor = false
					if isPipa then
						-- Semburan air biru/cyan atau titik bocor merah/oranye di pipa
						local isWater = c.B >= 0.55 and c.B > c.R + 0.12 and as.X >= 14 and as.X <= 160 and as.Y >= 14 and as.Y <= 160
						local isLeakRing = c.R >= 0.65 and c.G <= 0.45 and c.B <= 0.45 and as.X >= 16 and as.X <= 120 and as.Y >= 16 and as.Y <= 120
						matchColor = isWater or isLeakRing
					else
						matchColor = as.X >= 18 and as.X <= 115 and as.Y >= 18 and as.Y <= 115
							and c.R >= 0.35 and c.R <= 0.72 and c.G >= 0.14 and c.G <= 0.44 and c.B <= 0.30 and c.R > c.G + 0.08
					end
					if matchColor then
						local cx, cy = ap.X + as.X * 0.5, ap.Y + as.Y * 0.5
						local dup = false
						for _, pt in ipairs(pts) do
							if math.abs(pt.x - cx) < 24 and math.abs(pt.y - cy) < 24 then dup = true; break end
						end
						if not dup then
							table.insert(pts, { x = cx, y = cy })
							table.insert(list, o)
						end
					end
				end
			end
		end
		return list
	end

	local passes = isPipa and 3 or 2
	for pass = 1, passes do
		if not (ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing) then return end
		local targets = scanTargets()
		if #targets == 0 then break end
		ST.repairBannerMsg = ("Visual Auto-Klik %d %s (pass %d)..."):format(#targets, isPipa and "semburan pipa" or "kecoa", pass)
		for i = 1, #targets do
			if not (ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing) then return end
			local tObj = targets[i]
			if tObj and tObj.Parent and F.isDeepVisible(tObj, rs) then
				-- Pure Native Mobile Touch (anti 0-arg c:Fire() lockup pada TextButton JuraganKost!)
				if S.VIM then
					local kx, ky = F.guiCenterScreen(tObj, 0.5, 0.5)
					F.vimSafeTap(kx, ky, 0.035)
				else
					F.tapGuiObj(tObj, rs, true)
				end
				task.wait(0.075)
			end
		end
		task.wait(0.08)
	end
end

-- 100% Ground-Truth IMG_0973.PNG (Pompa Toilet): Tarik gagang pompa ke atas lalu ke bawah berulang-ulang!
function F.solveRepairPompaToilet(rs, board)
	if not S.VIM then return end
	local bp, bs = board.AbsolutePosition, board.AbsoluteSize
	local ix, iy = F.guiInsetFor()
	local boardCX = bp.X + bs.X * 0.5
	local px, startY = math.floor(boardCX + ix + 0.5), math.floor(bp.Y + bs.Y * 0.42 + iy + 0.5)
	local okD, desc = pcall(board.GetDescendants, board)
	if okD and type(desc) == "table" then
		local bestBtn, bestCup = nil, nil
		for i = 1, math.min(#desc, 260) do
			local o = desc[i]
			if o:IsA("GuiObject") and F.isDeepVisible(o, rs) then
				local ap, as = o.AbsolutePosition, o.AbsoluteSize
				local cx, cy = ap.X + as.X * 0.5, ap.Y + as.Y * 0.5
				if math.abs(cx - boardCX) <= bs.X * 0.28 and cy <= bp.Y + bs.Y * 0.72 and as.X >= 18 and as.Y >= 18 then
					if o:IsA("GuiButton") and not bestBtn then
						bestBtn = o
					elseif o.BackgroundTransparency < 0.3 then
						local c = o.BackgroundColor3
						if c.R > 0.58 and c.G > 0.20 and c.G < 0.62 and c.B < 0.45 and not bestCup then
							bestCup = o
						end
					end
				end
			end
		end
		local pick = bestBtn or bestCup
		if pick then px, startY = F.guiCenterScreen(pick, 0.5, 0.5) end
	end
	local topY = math.floor(bp.Y + bs.Y * 0.18 + iy + 0.5)
	local botY = math.floor(bp.Y + bs.Y * 0.68 + iy + 0.5)
	local midY = (topY + botY) * 0.5
	local ampY = math.max(24, (botY - topY) * 0.5)
	ST.repairBannerMsg = "Visual Pompa Toilet: menarik gagang pompa atas-bawah..."
	pcall(function()
		if not F.vimSafePress(px, startY) then return end
		local t0 = os.clock()
		while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing and (os.clock() - t0) < 9.5 do
			local dt = os.clock() - t0
			local curY = math.floor(midY - math.sin(dt * math.pi * 4.0) * ampY + 0.5)
			F.vimSafeMove(px, curY)
			S.RunService.Heartbeat:Wait()
		end
	end)
	F.vimSafeRelease()
end

-- 100% Ground-Truth IMG_0969/0970/0978.PNG (Hubungkan Kabel): Ketuk kabel kiri lalu pasangkan warna sama di kanan!
function F.solveRepairHubungkanKabel(rs, board)
	local bp, bs = board.AbsolutePosition, board.AbsoluteSize
	local okD, desc = pcall(board.GetDescendants, board)
	if not (okD and type(desc) == "table") then return end
	local leftBars, rightBars, btns = {}, {}, {}
	local function addUnique(list, item)
		for _, ex in ipairs(list) do
			if math.abs(ex.cy - item.cy) < 24 then return end
		end
		table.insert(list, item)
	end
	for i = 1, math.min(#desc, 300) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, rs) then
			local ap, as = o.AbsolutePosition, o.AbsoluteSize
			local cx, cy = ap.X + as.X * 0.5, ap.Y + as.Y * 0.5
			if o:IsA("GuiButton") then
				local up = F.getButtonAllTextUp(o)
				if up ~= "NANTI" and up ~= "LATER" then
					table.insert(btns, { obj = o, cx = cx, cy = cy })
				end
			end
			if o.BackgroundTransparency < 0.3 and as.X >= 22 and as.Y >= 8 and as.Y <= 56 then
				local c = o.BackgroundColor3
				local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
				if (mx - mn) > 0.18 then
					local item = { obj = o, cx = cx, cy = cy, r = c.R, g = c.G, b = c.B }
					if cx < bp.X + bs.X * 0.42 then
						addUnique(leftBars, item)
					elseif cx > bp.X + bs.X * 0.58 then
						addUnique(rightBars, item)
					end
				end
			end
		end
	end
	if #leftBars == 0 or #rightBars == 0 then return end
	table.sort(leftBars, function(a, b) return a.cy < b.cy end)
	table.sort(rightBars, function(a, b) return a.cy < b.cy end)
	local function resolveTarget(bar, isLeft)
		if bar.obj:IsA("GuiButton") then return bar.obj end
		if bar.obj.Parent and bar.obj.Parent:IsA("GuiButton") and F.isDeepVisible(bar.obj.Parent, rs) then return bar.obj.Parent end
		local bestB, bestD = nil, 34
		for _, bt in ipairs(btns) do
			local sameSide = isLeft and (bt.cx < bp.X + bs.X * 0.5) or (not isLeft and bt.cx > bp.X + bs.X * 0.5)
			if sameSide then
				local dy = math.abs(bt.cy - bar.cy)
				if dy <= bestD then bestB, bestD = bt.obj, dy end
			end
		end
		return bestB or bar.obj
	end
	ST.repairBannerMsg = ("Visual Hubungkan Kabel: memasangkan %d pasang kabel..."):format(math.min(#leftBars, #rightBars))
	local usedR = {}
	for _, lb in ipairs(leftBars) do
		if not (ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing) then break end
		local bestIdx, bestDist2 = nil, 0.12
		for ri, rb in ipairs(rightBars) do
			if not usedR[ri] then
				local dr, dg, db = lb.r - rb.r, lb.g - rb.g, lb.b - rb.b
				local d2 = dr * dr + dg * dg + db * db
				if d2 < bestDist2 then bestIdx, bestDist2 = ri, d2 end
			end
		end
		if bestIdx then
			usedR[bestIdx] = true
			local tL = resolveTarget(lb, true)
			local tR = resolveTarget(rightBars[bestIdx], false)
			F.tapGuiObj(tL, rs, not tL:IsA("GuiButton"))
			task.wait(0.12)
			if not (ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing) then break end
			F.tapGuiObj(tR, rs, not tR:IsA("GuiButton"))
			task.wait(0.16)
		end
	end
end

function F.solveRepairPaluDipan(rs, board)
	local okD, desc = pcall(board.GetDescendants, board)
	if not (okD and type(desc) == "table") then return end
	local pukulBtn, greenZone = nil, nil
	for i = 1, math.min(#desc, 280) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, rs) then
			if o:IsA("GuiButton") or o:IsA("TextLabel") then
				local up = string.upper(tostring(select(2, pcall(function() return o.Text end)) or ""))
				if string.find(up, "PUKUL", 1, true) then
					pukulBtn = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
				end
			end
			if not greenZone and o.BackgroundTransparency < 0.35 then
				local c, as = o.BackgroundColor3, o.AbsoluteSize
				if c.G > c.R + 0.08 and c.G > c.B + 0.08 and c.G > 0.38 and as.X >= 16 and as.X <= 240 and as.Y >= 10 and as.Y <= 68 then
					greenZone = o
				end
			end
		end
	end
	if not (pukulBtn and greenZone) then return end
	local track = greenZone.Parent
	local gzY = greenZone.AbsolutePosition.Y + greenZone.AbsoluteSize.Y * 0.5
	local marker = nil
	local function isMarkerCandidate(o)
		if not (o and o:IsA("GuiObject") and o ~= greenZone and o ~= pukulBtn and F.isDeepVisible(o, rs)) then return false end
		if o.BackgroundTransparency >= 0.45 and not o:IsA("ImageLabel") then return false end
		local as, ap, c = o.AbsoluteSize, o.AbsolutePosition, o.BackgroundColor3
		local cy = ap.Y + as.Y * 0.5
		if as.X < 2 or as.X > 36 or as.Y < 14 or as.Y <= as.X * 1.05 then return false end
		if math.abs(cy - gzY) > 36 then return false end
		if c.G > c.R + 0.10 and c.G > c.B + 0.08 then return false end
		return true
	end
	-- Pilih penanda yang BENAR-BENAR BERGERAK di sepanjang track (sampling 3 frame Heartbeat -> 100% akurat!)
	local cands = {}
	for i = 1, math.min(#desc, 280) do
		if isMarkerCandidate(desc[i]) then
			table.insert(cands, { obj = desc[i], x0 = desc[i].AbsolutePosition.X, move = 0 })
		end
	end
	if #cands > 1 then
		for _ = 1, 3 do
			S.RunService.Heartbeat:Wait()
			for _, cd in ipairs(cands) do
				if cd.obj and cd.obj.Parent then
					local dx = math.abs(cd.obj.AbsolutePosition.X - cd.x0)
					if dx > cd.move then cd.move = dx end
				end
			end
		end
		table.sort(cands, function(a, b) return a.move > b.move end)
		if cands[1].move > 0.5 then marker = cands[1].obj end
	end
	if not marker and #cands >= 1 then
		for _, cd in ipairs(cands) do
			local c = cd.obj.BackgroundColor3
			if c.R < 0.42 and c.G < 0.42 and c.B < 0.42 then marker = cd.obj; break end
		end
		marker = marker or cands[1].obj
	end
	if not marker then return end
	ST.repairBannerMsg = "Visual Palu Dipan: otomatis klik PUKUL saat masuk zona hijau!"
	local t0, lastHit, lastGzX = os.clock(), 0, greenZone.AbsolutePosition.X
	local prevX, prevT = marker.AbsolutePosition.X + marker.AbsoluteSize.X * 0.5, t0
	while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing and (os.clock() - t0) < 11.5 do
		if not (F.isDeepVisible(marker, rs) and F.isDeepVisible(greenZone, rs)) then break end
		local now = os.clock()
		local gL = greenZone.AbsolutePosition.X
		local gR = gL + greenZone.AbsoluteSize.X
		if math.abs(gL - lastGzX) > 8 then lastGzX = gL; lastHit = 0 end
		local mCX = marker.AbsolutePosition.X + marker.AbsoluteSize.X * 0.5
		local dt = math.max(0.005, now - prevT)
		local vx = (mCX - prevX) / dt
		prevX, prevT = mCX, now
		local predX = mCX + math.clamp(vx, -900, 900) * 0.018
		local inNow  = (mCX >= gL + 1 and mCX <= gR - 1)
		local inLead = (predX >= gL + 2 and predX <= gR - 2)
		if (inNow or inLead) and (now - lastHit) >= 0.34 then
			lastHit = now
			F.tapGuiObj(pukulBtn, rs, false)
		end
		S.RunService.Heartbeat:Wait()
	end
end

function F.solveRepairBukaKunci(rs, board)
	local okD, desc = pcall(board.GetDescendants, board)
	if not (okD and type(desc) == "table") then return end
	local yellowLine = nil
	for i = 1, math.min(#desc, 300) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, rs) and o.BackgroundTransparency < 0.3 then
			local c, as = o.BackgroundColor3, o.AbsoluteSize
			if c.R > 0.70 and c.G > 0.50 and c.B < 0.46 and as.X >= 90 and as.Y >= 2 and as.Y <= 28 then
				if not yellowLine or as.X > yellowLine.AbsoluteSize.X then yellowLine = o end
			end
		end
	end
	if not yellowLine then return end
	local lineY = yellowLine.AbsolutePosition.Y + yellowLine.AbsoluteSize.Y * 0.5
	local lX0 = yellowLine.AbsolutePosition.X - 16
	local lX1 = yellowLine.AbsolutePosition.X + yellowLine.AbsoluteSize.X + 16
	-- Sampling gerak vertikal 3 frame Heartbeat untuk menangkap 100% pin yang benar-benar naik-turun!
	local cands = {}
	for i = 1, math.min(#desc, 300) do
		local o = desc[i]
		if o and o.Parent and o:IsA("GuiObject") and o ~= yellowLine and F.isDeepVisible(o, rs) and o.BackgroundTransparency < 0.35 then
			local as, ap, c = o.AbsoluteSize, o.AbsolutePosition, o.BackgroundColor3
			local cx = ap.X + as.X * 0.5
			local isGreen  = (c.G > c.R + 0.09 and c.G > c.B + 0.07)
			local isWhite  = (c.R > 0.90 and c.G > 0.90 and c.B > 0.90)
			local isYellow = (c.R > 0.70 and c.G > 0.50 and c.B < 0.46)
			if as.X >= 18 and as.X <= 96 and as.Y >= 18 and as.Y <= 96 and cx >= lX0 and cx <= lX1 and not isGreen and not isWhite and not isYellow then
				table.insert(cands, { obj = o, y0 = ap.Y, prevY = ap.Y + as.Y * 0.5, move = 0, lastTap = 0 })
			end
		end
	end
	if #cands == 0 then return end
	for _ = 1, 3 do
		S.RunService.Heartbeat:Wait()
		for _, cd in ipairs(cands) do
			if cd.obj and cd.obj.Parent then
				local dy = math.abs(cd.obj.AbsolutePosition.Y - cd.y0)
				if dy > cd.move then cd.move = dy end
			end
		end
	end
	local pins = {}
	for _, cd in ipairs(cands) do
		if cd.move > 0.4 then table.insert(pins, cd) end
	end
	if #pins == 0 then pins = cands end

	local function resolvePinClickTarget(pinObj)
		if pinObj:IsA("GuiButton") then return pinObj end
		local childBtn = pinObj:FindFirstChildWhichIsA("GuiButton")
		if childBtn and childBtn.Visible then return childBtn end
		local par = pinObj.Parent
		if par then
			if par:IsA("GuiButton") then return par end
			local parBtn = par:FindFirstChildWhichIsA("GuiButton")
			if parBtn and parBtn.Visible then return parBtn end
		end
		return pinObj
	end

	ST.repairBannerMsg = ("Visual Buka Kunci: memantau %d pin di garis kuning..."):format(#pins)
	local t0, prevT = os.clock(), os.clock()
	while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing and (os.clock() - t0) < 11.5 do
		local now = os.clock()
		local dt = math.max(0.005, now - prevT)
		prevT = now
		for _, cd in ipairs(pins) do
			local o = cd.obj
			if o and o.Parent and F.isDeepVisible(o, rs) then
				local c = o.BackgroundColor3
				local isGreen = (c.G > c.R + 0.09 and c.G > c.B + 0.07)
				if not isGreen then
					local cy = o.AbsolutePosition.Y + o.AbsoluteSize.Y * 0.5
					local vy = (cy - cd.prevY) / dt
					cd.prevY = cy
					local predY = cy + math.clamp(vy, -900, 900) * 0.018
					if (math.abs(cy - lineY) <= 12 or math.abs(predY - lineY) <= 11) and (now - cd.lastTap) >= 0.28 then
						cd.lastTap = now
						F.tapGuiObj(resolvePinClickTarget(o), rs, false)
						break
					end
				end
			end
		end
		S.RunService.Heartbeat:Wait()
	end
end

function F.solveRepairCariSinyal(rs, board)
	if not S.VIM then return end
	local okD, desc = pcall(board.GetDescendants, board)
	if not (okD and type(desc) == "table") then return end
	local bp, bs = board.AbsolutePosition, board.AbsoluteSize
	local track, knob = nil, nil
	local sigBars = {}
	for i = 1, math.min(#desc, 260) do
		local o = desc[i]
		if o:IsA("GuiObject") and F.isDeepVisible(o, rs) and o.BackgroundTransparency < 0.3 then
			local ap, as, c = o.AbsolutePosition, o.AbsoluteSize, o.BackgroundColor3
			local cy = ap.Y + as.Y * 0.5
			local cx = ap.X + as.X * 0.5
			-- Slider track di setengah bawah papan
			if as.X >= 150 and as.Y >= 6 and as.Y <= 30 and cy > bp.Y + bs.Y * 0.55 then
				if not track or as.X > track.AbsoluteSize.X then track = o end
			end
			-- Knob merah-oranye di bawah papan
			if as.X >= 18 and as.X <= 68 and as.Y >= 18 and as.Y <= 68 and cy > bp.Y + bs.Y * 0.52 and c.R > 0.65 and c.G < 0.55 and c.B < 0.45 then
				knob = o
			end
			-- 5 batang sinyal vertikal di kanan atas papan
			if cx > bp.X + bs.X * 0.52 and cy < bp.Y + bs.Y * 0.58 and as.X >= 5 and as.X <= 30 and as.Y >= 10 and as.Y <= 130 then
				table.insert(sigBars, o)
			end
		end
	end
	if not (track and knob) then return end
	local function countGreenBars()
		local g = 0
		for _, b in ipairs(sigBars) do
			if b and b.Parent and F.isDeepVisible(b, rs) then
				local c = b.BackgroundColor3
				if c.G > c.R + 0.10 and c.G > c.B + 0.08 then g += 1 end
			end
		end
		return g
	end
	local needBars = math.max(5, #sigBars)
	if #sigBars > 5 then needBars = 5 end
	local _, iy = F.guiInsetFor()
	local ix, _ = F.guiInsetFor()
	local kx, ky = F.guiCenterScreen(knob, 0.5, 0.5)
	local tx0 = math.floor(track.AbsolutePosition.X + ix + 10)
	local tx1 = math.floor(track.AbsolutePosition.X + track.AbsoluteSize.X + ix - 10)
	local ty  = math.floor(track.AbsolutePosition.Y + track.AbsoluteSize.Y * 0.5 + iy)
	ST.repairBannerMsg = "Visual Cari Sinyal: mencari titik 5 bar hijau penuh..."
	local curX, bestX, bestG = kx, kx, countGreenBars()
	pcall(function()
		if not F.vimSafePress(kx, ky) then return end
		task.wait(0.025)
		-- Sweep kiri -> kanan pelan (otomatis melambat 3x saat >=4 bar hijau agar tidak kebablasan!), berhenti seketika saat 5 bar penuh!
		local p, lastT = 0, os.clock()
		local span = math.max(1, tx1 - tx0)
		while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing do
			local g = countGreenBars()
			if g > bestG then bestG, bestX = g, curX end
			if g >= needBars then break end
			local nowT = os.clock()
			local dt = math.min(0.06, nowT - lastT)
			lastT = nowT
			local spd = (g >= (needBars - 1)) and (1 / 5.4) or (1 / 1.9)
			p = math.clamp(p + dt * spd, 0, 1)
			curX = math.floor(tx0 + span * p + 0.5)
			F.vimSafeMove(curX, ty)
			if p >= 1 then break end
			S.RunService.Heartbeat:Wait()
		end
		-- Bila belum terkunci di puncak, kembali ke bestX & tahan sampai 100%!
		if countGreenBars() < needBars and bestG > 0 then
			curX = bestX
			F.vimSafeMove(curX, ty)
		end
		ST.repairBannerMsg = ("Visual Cari Sinyal: tahan di sinyal %d/%d bar..."):format(countGreenBars(), needBars)
		local hold0 = os.clock()
		while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing and (os.clock() - hold0) < 3.6 do
			task.wait(0.08)
		end
	end)
	F.vimSafeRelease()
end

function F.solveRepairGantiLampu(rs, board)
	if not S.VIM then return end
	local cx, cy = F.guiCenterScreen(board, 0.5, 0.54)
	local rad = math.clamp(math.floor(math.min(board.AbsoluteSize.X, board.AbsoluteSize.Y) * 0.22), 36, 95)
	ST.repairBannerMsg = "Visual Ganti Lampu: memutar bohlam searah jarum jam..."
	local lx, ly = cx + rad, cy
	pcall(function()
		if not F.vimSafePress(lx, ly) then return end
		local t0, dur = os.clock(), 2.4
		while ST.alive and isGuiNodeVisible(rs) and ST.repairDoneOnSrv ~= rs and not ST.nantiClosing do
			local p = math.clamp((os.clock() - t0) / dur, 0, 1)
			local ang = p * math.pi * 6
			lx = math.floor(cx + math.cos(ang) * rad + 0.5)
			ly = math.floor(cy + math.sin(ang) * rad + 0.5)
			F.vimSafeMove(lx, ly)
			if p >= 1 then break end
			S.RunService.Heartbeat:Wait()
		end
	end)
	F.vimSafeRelease()
end

function F.stepRepairGuiSolver(now)
	if not (C.autoMinigameRepair or C.autoRepair) or ST.repairGuiBusy or ST.nantiClosing then return end
	local rs, rTitle = F.getOpenRepairScreen()
	if not rs or ST.repairDoneOnSrv == rs then return end
	if (now - ST.repairScreenAt) < 0.28 or (now - ST.lastRepairGuiAt) < 0.45 then return end

	ST.repairGuiBusy = true
	ST.lastRepairGuiAt = now
	task.spawn(function()
		pcall(function()
			local board = F.findRepairPlayboard(rs)
			if not board then return end
			local t = tostring(rTitle or "")
			if t == "PERBAIKI PIPA" then
				F.solveRepairPipaOrKecoa(rs, board, true)
			elseif t == "USIR KECOA" then
				F.solveRepairPipaOrKecoa(rs, board, false)
			elseif t == "PALU DIPAN" then
				F.solveRepairPaluDipan(rs, board)
			elseif t == "BUKA KUNCI" then
				F.solveRepairBukaKunci(rs, board)
			elseif t == "CARI SINYAL" then
				F.solveRepairCariSinyal(rs, board)
			elseif t == "GANTI LAMPU" then
				F.solveRepairGantiLampu(rs, board)
			elseif t == "POMPA TOILET" then
				F.solveRepairPompaToilet(rs, board)
			elseif t == "HUBUNGKAN KABEL" then
				F.solveRepairHubungkanKabel(rs, board)
			end
		end)
		ST.repairGuiBusy = false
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
	if not (C.autoMinigameRepair or C.autoClean or C.autoRepair or C.autoEvict or C.autoCatch or C.autoHangout or C.autoBuyRoom or C.autoTpTagih or C.autoTpApplicant) then return end
	if (now - ST.lastRpcStep) < 0.85 then return end
	ST.lastRpcStep = now
	ST.rpcBusy = true

	task.spawn(function()
		pcall(function()
			-- 0. AUTO MINIGAME REPAIR v2.7 (DEFAULT ON): begitu RepairScreen terdeteksi di PlayerGui, selesaikan via 4x retry + tutup "Nanti" (signal + VIM)!
			local rsOpen = F.getOpenRepairScreen()
			if (C.autoMinigameRepair or C.autoRepair) and rsOpen then
				local tNow = os.clock()
				if ST.repairScreenAt == 0 then ST.repairScreenAt = tNow end
				if ST.repairDoneOnSrv == rsOpen then
					if (tNow - ST.lastNantiTryAt) >= 1.4 then
						F.finishOpenRepairScreen(false)
					end
				elseif ST.handledRepairScr ~= rsOpen and (tNow - ST.repairScreenAt) >= F.getMinRepairWait() and tNow >= ST.repairNextTryAt then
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

			-- 3. Auto Perbaiki Kerusakan: bila Auto TP Aksi ON -> TP pintu + picu prompt 'Perbaiki' (4x retry) -> fallback remote!
			if (C.autoRepair or C.autoMinigameRepair) and not F.isManualModalOpen() and not F.getOpenRepairScreen() and os.clock() >= (ST.tpActionUntil or 0) and type(st.Rooms) == "table" then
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
				if #brokenIds > 0 then
					local pickRid = brokenIds[1]
					if C.autoTpAction and HAS_FIREPROMPT and F.tpAndRepairRoom then
						ST.repairCooldown[pickRid] = tNow + 12
						F.tpAndRepairRoom(pickRid)
					else
						F.repairSingleRoom(pickRid)
					end
					return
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

			-- 7. Auto TP + Buka Tagihan Sewa TERSTRUKTUR (urut Lahan -> Lantai -> Kamar, skip rusak/usir, jeda aman saat PayScreen/Receipt buka!)
			if C.autoTpTagih and C.autoTpAction and not F.isManualModalOpen() and not F.getOpenRepairScreen()
				and (os.clock() - ST.lastModalClosedAt) >= 1.6 and (os.clock() - ST.lastTagihStep) >= 2.2 then
				if type(st.Rooms) == "table" then
					local dueList = {}
					local tNow = os.clock()
					local pf = (ST.cfgLayout and tonumber(ST.cfgLayout.PerFloor)) or 8
					for rId, rm in pairs(st.Rooms) do
						local ten = type(rm) == "table" and type(rm.Tenant) == "table" and rm.Tenant or nil
						if ten and ten.Due and not ten.Refuse and not ten.Broken then
							local rid = tonumber(rm.Id or rId)
							if rid and (ST.tagihCooldown[rid] or 0) <= tNow then
								local lotId, locId = F.splitRoomId(rid)
								local fl = math.floor((locId - 1) / pf) + 1
								table.insert(dueList, { id = rid, lot = lotId, floor = fl, loc = locId })
							end
						end
					end
					table.sort(dueList, function(a, b)
						if a.lot ~= b.lot then return a.lot < b.lot end
						if a.floor ~= b.floor then return a.floor < b.floor end
						return a.loc < b.loc
					end)
					if #dueList > 0 then
						local pick = dueList[1]
						ST.lastTagihStep = tNow
						ST.tagihCooldown[pick.id] = tNow + 12
						local qTag = ("Auto Tagih [1/%d • L%d Lt%d]"):format(#dueList, pick.lot, pick.floor)
						F.tpAndCollectRoom(pick.id, qTag)
						return
					end
				end
			end

			-- 8. Auto TP ke Calon Penghuni di Gerbang & Buka KTP (CheckScreen -> langsung dipindai Auto Senter UV + KTP 6/7!)
			if C.autoTpApplicant and C.autoTpAction and F.isWaitingActive(st) and F.hasEmptyRoom(st)
				and not F.isManualModalOpen() and not F.getOpenRepairScreen()
				and (os.clock() - ST.lastModalClosedAt) >= 1.6 and (os.clock() - ST.lastApplicantStep) >= 8.0 then
				ST.lastApplicantStep = os.clock()
				F.tpAndOpenApplicant()
				return
			end
		end)
		ST.rpcBusy = false
	end)
end

function F.stepAutomation(now)
		if F.stepV5Pro then F.stepV5Pro(now) end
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
	-- Auto-klik prompt "Perbaiki" bila karakter berdiri tepat di depan pintu kamar rusak (anti-race saat rpcBusy!)
	if (C.autoRepair or C.autoMinigameRepair) and HAS_FIREPROMPT and not ST.rpcBusy and not F.getOpenRepairScreen() and not F.isManualModalOpen() and (now - ST.lastPerbaikiFire) >= 2.2 then
		local repPrompt = F.findPromptForRoom(nil, { "perbaiki", "repair", "fix" }, 16)
		if repPrompt then
			ST.lastPerbaikiFire = now
			if pcall(fireproximityprompt, repPrompt) then
				ST.promptFired += 1
				F.pushLog("Auto-Klik prompt 'Perbaiki' depan pintu -> Auto Minigame siap menyelesaikan!")
			end
		end
	end
	if C.autoTpTrash and not F.isManualModalOpen() and not F.getOpenRepairScreen() and os.clock() >= (ST.tpActionUntil or 0) and (now - ST.lastTrashTp) >= 1.8 then
		local st = ST.srvState
		local err = st and type(st.Errands) == "table" and st.Errands or nil
		local carry = err and type(err.Carry) == "table" and err.Carry or nil
		local root = F.getRootPart()
		local rPos = root and root.Position or nil
		-- Prioritas 1: Sedang membawa kantong sampah -> TP langsung ke Tempat Limbah (Shared.KostLayout.Dump) + picu prompt buang!
		if carry and carry.Kind == "Trash" then
			local dumpVec = (ST.cfgLayout and typeof(ST.cfgLayout.Dump) == "Vector3") and (ST.cfgLayout.Dump + Vector3.new(0, 2, 0)) or FALLBACK_LAYOUT.Dump
			local dumpPos = F.plotLocalToWorld(dumpVec)
			if dumpPos and (not rPos or (dumpPos - rPos).Magnitude > 7) then
				ST.lastTrashTp = now
				F.teleportTo(dumpPos, "Tempat Limbah (Buang Sampah)")
			end
			if HAS_FIREPROMPT then
				local nearP = F.findNearbyPrompts(14)
				for _, it in ipairs(nearP) do
					local actLo = string.lower(tostring(select(2, pcall(function() return it.inst.ActionText end)) or ""))
					if string.find(actLo, "buang", 1, true) or string.find(actLo, "sampah", 1, true) or string.find(actLo, "limbah", 1, true) then
						pcall(fireproximityprompt, it.inst); ST.promptFired += 1; ST.lastTrashTp = now; break
					end
				end
			end
		else
			-- Prioritas 2: Sampah jatuh di halaman plot sendiri -> TP ke Sampah Plot
			local _, tPos, tDist = F.findNearestPlotTrash()
			if tPos and tDist > 5 then
				ST.lastTrashTp = now
				F.teleportTo(tPos, "Sampah Plot")
			else
				-- Prioritas 3: Tong sampah kamar penuh (Errands.Bins) -> TP ke kamar lalu ambil untuk dibuang ke Tempat Limbah!
				local _, binRm = F.getErrandDetails(st)
				if binRm then
					local bPos = F.getRoomStandPos(binRm)
					if bPos and (not rPos or (bPos - rPos).Magnitude > 7) then
						ST.lastTrashTp = now
						F.teleportTo(bPos, "Bin Kamar " .. F.roomLabel(binRm))
					end
					if HAS_FIREPROMPT then
						local pr = F.findPromptForRoom(binRm, { "sampah", "ambil", "buang", "bersih" }, 14)
						if pr and pcall(fireproximityprompt, pr) then ST.promptFired += 1; ST.lastTrashTp = now end
					end
				elseif err and type(err.Dump) == "table" and next(err.Dump) ~= nil then
					-- Prioritas 4: Bak Tempat Limbah punya tumpukan kantong -> TP ke Tempat Limbah!
					local dumpVec = (ST.cfgLayout and typeof(ST.cfgLayout.Dump) == "Vector3") and (ST.cfgLayout.Dump + Vector3.new(0, 2, 0)) or FALLBACK_LAYOUT.Dump
					local dumpPos = F.plotLocalToWorld(dumpVec)
					if dumpPos and (not rPos or (dumpPos - rPos).Magnitude > 8) then
						ST.lastTrashTp = now
						F.teleportTo(dumpPos, "Tempat Limbah")
					end
				end
			end
		end
	end
	-- Pantau layar RepairScreen (rekursif PlayerGui + O(1) cache) & transisi modal (grace 1.8d setelah tutup modal)
	local rsNow, rTitle = F.getOpenRepairScreen()
	if rsNow then
		if ST.repairScrRef ~= rsNow then
			ST.repairScrRef = rsNow
			ST.repairScreenAt = now
			ST.repairScrTries = 0
			ST.repairNextTryAt = 0
			ST.repairDoneOnSrv = nil
			ST.handledRepairScr = nil
			ST.repairTitle = rTitle or "REPAIR"
			ST.repairBannerMsg = "Terdeteksi di PlayerGui! Menjalankan Visual Solver + tunggu MinTime..."
			F.pushLog(("RepairScreen terdeteksi [%s]: %s"):format(ST.repairTitle, rsNow:GetFullName()))
		end
	else
		ST.repairScrRef = nil
		ST.repairScreenAt = 0
		ST.repairScrTries = 0
		ST.repairNextTryAt = 0
		ST.repairDoneOnSrv = nil
		ST.handledRepairScr = nil
		ST.repairTitle = ""
		ST.repairBannerMsg = ""
	end
	local modalNow = F.isManualModalOpen() or (rsNow ~= nil)
	if ST.lastModalOpen and not modalNow then
		ST.lastModalClosedAt = now
		F.vimSafeRelease(true)
		if ST.vimUsedInModal then
			ST.needJoyRestoreAt = now + 0.35
		end
	end
	ST.lastModalOpen = modalNow
	if not modalNow and ST.needJoyRestoreAt > 0 and now >= ST.needJoyRestoreAt then
		ST.needJoyRestoreAt = 0
		ST.vimUsedInModal = false
		F.restoreMobileJoystick()
	end
	F.stepRemoteAutomations(now)
	pcall(F.stepPayCardGui, now)
	pcall(F.stepPayCashGui, now)
	pcall(F.stepPayQRGui, now)
	pcall(F.stepReceiptAndCutsceneGui, now)
	pcall(F.stepRepairGuiSolver, now)
	pcall(F.scanActiveChallengeGui, now)
end

-- Helper universal baca teks tombol (tahan pola JuraganKost: TextButton -> Face -> Label[kosong] + TextLabel[teks asli]!)
function F.getButtonAllTextUp(btn)
	local parts = {}
	if btn:IsA("TextButton") then
		local t = tostring(select(2, pcall(function() return btn.Text end)) or "")
		t = t:gsub("^%s+", ""):gsub("%s+$", "")
		if #t > 0 then table.insert(parts, t) end
	end
	local okD, desc = pcall(btn.GetDescendants, btn)
	if okD and type(desc) == "table" then
		for i = 1, math.min(#desc, 24) do
			local sub = desc[i]
			if sub:IsA("TextLabel") then
				local t = tostring(select(2, pcall(function() return sub.Text end)) or "")
				t = t:gsub("^%s+", ""):gsub("%s+$", "")
				if #t > 0 then table.insert(parts, t) end
			end
		end
	end
	return string.upper(table.concat(parts, " "))
end

-- PURE-GUI AUTO KUITANSI ("CAP LUNAS"/"Topi Pelunasan" -> "SELESAI") & AUTO SKIP CUTSCENE ("LEWATI") v3.8
-- ANTI-LOCKUP: ZERO c:Fire() 0-arg (penyebab tombol macet manual!), delay animasi 0.55s, mutex + max 4 retry per teks!
function F.stepReceiptAndCutsceneGui(now)
	if not C.autoSkipReceiptCutscene or not ST.alive or ST.receiptBusy or ST.payCardBusy or ST.payCashBusy or ST.payQrBusy then return end
	if F.isWorldHudVisible() then
		ST.receiptScrRef = nil
		ST.receiptSeenAt = 0
		ST.receiptTries = 0
		ST.lastReceiptBtn = nil
		ST.lastReceiptTxt = ""
		return
	end
	if (now - ST.lastReceiptTryAt) < 0.72 then return end

	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local jk = pg and pg:FindFirstChild("JuraganKost")
	if not jk then return end

	local function matchBtnIn(container, keywords)
		if not (container and F.isDeepVisible(container, jk)) then return nil, nil end
		local function checkOne(btn)
			if not (btn and btn:IsA("GuiButton") and F.isDeepVisible(btn, container)) then return nil end
			local up = F.getButtonAllTextUp(btn)
			if #up < 3 or #up > 48 then return nil end
			for _, kw in ipairs(keywords) do
				if string.find(up, kw, 1, true) then return up end
			end
			return nil
		end
		-- 1. Direct children GuiButton dulu (BK_GuiDump.txt L367: Receipt.TextButton adalah anak langsung Receipt!)
		local okC, kids = pcall(container.GetChildren, container)
		if okC and type(kids) == "table" then
			for _, ch in ipairs(kids) do
				local up = checkOne(ch)
				if up then return ch, up end
			end
		end
		-- 2. Fallback descendants hingga 650 node
		local okD, desc = pcall(container.GetDescendants, container)
		if okD and type(desc) == "table" then
			for i = 1, math.min(#desc, 650) do
				local up = checkOne(desc[i])
				if up then return desc[i], up end
			end
		end
		return nil, nil
	end

	local receiptKw = { "CAP", "TOPI", "PELUNASAN", "LUNAS", "STEMPEL", "SELESAI", "DONE", "TUTUP" }
	local cutKw     = { "LEWATI", "SKIP" }

	local container, btn, up, tag = nil, nil, nil, nil
	local rec = jk:FindFirstChild("Receipt", true)
	if rec then
		btn, up = matchBtnIn(rec, receiptKw)
		if btn then container, tag = rec, "Kuitansi" end
	end
	if not btn then
		local cut = jk:FindFirstChild("Cutscene", true)
		if cut then
			btn, up = matchBtnIn(cut, cutKw)
			if btn then container, tag = cut, "Cutscene" end
		end
	end
	if not btn and not F.getOpenRepairScreen() then
		local canvas = jk:FindFirstChild("Canvas")
		if canvas then
			for _, ch in ipairs(canvas:GetChildren()) do
				if ch.Name ~= "WorldHud" and ch.Name ~= "PayScreen" and ch.Name ~= "CheckScreen" and ch:IsA("GuiObject") and ch.Visible then
					btn, up = matchBtnIn(ch, receiptKw)
					if btn then container, tag = ch, "Kuitansi"; break end
					btn, up = matchBtnIn(ch, cutKw)
					if btn then container, tag = ch, "Cutscene"; break end
				end
			end
		end
	end

	if not (container and btn and up) then
		ST.receiptScrRef = nil
		ST.receiptSeenAt = 0
		ST.receiptTries = 0
		return
	end

	-- Tunggu animasi masuk 0.55s agar tombol siap & tidak mengunci state internal!
	if ST.receiptScrRef ~= container then
		ST.receiptScrRef = container
		ST.receiptSeenAt = now
		ST.receiptTries = 0
		ST.lastReceiptBtn = nil
		ST.lastReceiptTxt = ""
		return
	end
	if (now - ST.receiptSeenAt) < 0.55 then return end

	-- Reset retry bila teks tombol berubah (mis. "CAP LUNAS" -> "SELESAI"!)
	if ST.lastReceiptBtn ~= btn or ST.lastReceiptTxt ~= up then
		ST.lastReceiptBtn = btn
		ST.lastReceiptTxt = up
		ST.receiptTries = 0
	end
	-- Batas maks 4 percobaan per teks tombol (bila tetap tidak berubah, berhenti agar klik manual 100% bebas!)
	if ST.receiptTries >= 4 then return end

	ST.receiptTries += 1
	local tryNo = ST.receiptTries
	ST.receiptBusy = true
	ST.lastReceiptTryAt = now
	task.spawn(function()
		pcall(function()
			if not (ST.alive and F.isDeepVisible(btn, container) and S.VIM) then return end
			local bx, by = F.guiCenterScreen(btn, 0.5, 0.5)
			if tryNo <= 2 then
				F.pushLog(("Auto %s: tap '%s' (#%d)..."):format(tag, up, tryNo))
				F.vimSafeTap(bx, by, 0.065)
			else
				-- Attempt #3-#4: fallback klik VIM mouse langsung (beberapa executor mobile memicu GuiButton.Activated lebih stabil via SendMouseButtonEvent)
				F.pushLog(("Auto %s: klik '%s' (#%d Fallback)..."):format(tag, up, tryNo))
				local cx, cy = F.vimClamp(bx, by)
				if F.ensureTouchPassThrough(cx, cy) then
					pcall(function() S.RunService.RenderStepped:Wait() end)
				end
				pcall(function()
					S.VIM:SendMouseMoveEvent(cx, cy, game)
					task.wait(0.03)
					S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
					task.wait(0.065)
					S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
				end)
				F.restoreGuiDisplayOrder()
			end
		end)
		F.vimSafeRelease(false)
		ST.lastReceiptTryAt = os.clock()
		ST.receiptBusy = false
	end)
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

function F.addSwitchRow(parent, order, title, sub, key, colOn, onChange, subKeys)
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
		local v = not C[key]
		C[key] = v
		if subKeys then
			for _, sk in ipairs(subKeys) do C[sk] = v end
		end
		paint()
		if onChange then onChange(v) end
		F.saveConfig()
		F.pushLog(title .. " -> " .. (v and "AKTIF" or "MATI"))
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
		TextColor3 = T.CodeText, Text = "BosKos Hub v5.1 siap.", Parent = logCard,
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
		{ "Tempat Limbah", function() F.teleportPlotSpot("Dump", "Tempat Limbah") end },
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
		{ "Bin / Limbah",  T.Cyan, function()
			local st = ST.srvState
			local carry = st and type(st.Errands) == "table" and type(st.Errands.Carry) == "table" and st.Errands.Carry or nil
			if carry and carry.Kind == "Trash" then
				F.teleportPlotSpot("Dump", "Tempat Limbah (Buang)")
				return
			end
			local _, binRm = F.getErrandDetails(st)
			if binRm then F.teleportMyRoom(binRm) else F.teleportPlotSpot("Dump", "Tempat Limbah") end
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

	local flrCard = makeCard(pTp, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 86) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "LAHAN (TANAH) & LANTAI:", Parent = flrCard,
	})
	local lRow = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = flrCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5) }) })
	for _, ld in ipairs({ { 1, "Utama (1)" }, { 2, "Timur (B)" }, { 3, "Barat (C)" }, { 4, "Tengah (D)" } }) do
		local b = New("TextButton", {
			Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = ld[2], Parent = lRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.teleportToLot(ld[1]) end)
	end
	local fRow = New("Frame", {
		Position = UDim2.fromOffset(10, 54), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = flrCard,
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
		local rLbl = F.roomLabel(item.id)
		local b = New("TextButton", {
			LayoutOrder = i, BackgroundColor3 = bg, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = tc,
			Text = ("%s • %s"):format(rLbl, item.tag), Parent = UI.roomTpGrid,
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

	-- 9 Toggle Ringkas & Rapi (3 DEFAULT ON + 6 DEFAULT OFF — 100% semua fitur & logic inti tetap aktif!)
	F.addSwitchRow(
		pAuto, 3, "AUTO MINIGAME MENAGIH & KTP (DEFAULT ON)",
		"Kartu (gesek 2x + PIN), Uang Tunai (sorot/tolak FOTOKOPI), QR, Kuitansi/Cutscene, & Scanner KTP 6/7",
		"autoMinigameTagih", T.Green, nil,
		{ "autoPayCash", "autoPayQR", "autoPayCard", "autoSkipReceiptCutscene", "scamDetector" }
	)
	F.addSwitchRow(
		pAuto, 4, "AUTO MINIGAME REPAIR — 8 JENIS (DEFAULT ON)",
		"Auto-Repair remote + klik prompt Perbaiki + 8 Visual Solver (Pipa/Lampu/Kabel/Toilet/Kecoa/Dipan/Kunci/WiFi)",
		"autoMinigameRepair", T.Cyan, nil,
		{ "autoRepair" }
	)
	F.addSwitchRow(
		pAuto, 5, "AUTO TP MENAGIH, REPAIR & CALON (DEFAULT ON)",
		"Auto-TP terstruktur untuk Tagih Sewa, Repair, Sampah, Evict & Sambut Calon Penghuni (Buka KTP)",
		"autoTpAction", T.Lime, nil,
		{ "autoTpTagih", "autoTpApplicant" }
	)
	F.addSwitchRow(pAuto, 6, "AUTO BUY KAMAR KOS (Open)", "Otomatis buka kamar baru di Lot terpilih saat Cash cukup & tukang kosong", "autoBuyRoom", T.Lime)
	F.addSwitchRow(
		pAuto, 7, "AUTO SAPU SAMPAH + TP PLOT (Clean)",
		"Otomatis sapu sampah via remote + Auto-TP ke sampah plot sendiri (Workspace.Estate.Trash)",
		"autoClean", T.Green, nil,
		{ "autoTpTrash" }
	)
	F.addSwitchRow(pAuto, 8, "AUTO NIMBRUNG HANGOUT (Join)", "Otomatis ikut ngobrol grup penghuni tiap 20d agar penghuni makin betah", "autoHangout", T.Lime)
	F.addSwitchRow(pAuto, 9, "AUTO USIR PENUNGGAK (Evict)", "Auto-TP pintu + usir penghuni yang menolak bayar & jatuh tempo", "autoEvict", T.Amber)
	F.addSwitchRow(pAuto, 10, "AUTO TANGKAP MALING (Catch)", "Otomatis kirim Catch saat event state.Thief aktif", "autoCatch", T.Red)

	UI.promptSubLbl = F.addSwitchRow(
		pAuto, 11, "AUTO PROMPT TERDEKAT",
		HAS_FIREPROMPT and ("Picu ProximityPrompt <= " .. tostring(C.promptRange) .. " stud (skip Bangun/Upgrade/Gabung)")
			or "Executor tidak mendukung fireproximityprompt",
		"autoPrompt", T.Green
	)

	local rngCard = makeCard(pAuto, { LayoutOrder = 12, Size = UDim2.new(1, 0, 0, 52) })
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
		TextColor3 = T.Text, Text = "AXAHUB — SIMULATOR BOS KOS v5.1", Parent = header,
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


------------------- V5.0 PRO+ ENGINE & UI EXTENSION (22 FITUR LENGKAP) -------------------
do
	-- Default v5.1 config keys (tersimpan otomatis di config)
	local v5Defaults = {
		autoRemoteCollect = false,
		autoRemind        = false,
		autoRemoteTenants = false,
		autoPackages      = false,
		autoBins          = false,
		autoTour          = false,
		autoParty         = false,
		autoAnnounce      = false,
		autoChaseThief    = false,
		autoUpgradeRooms  = false,
		upgradeItemFilter = "All",
		maxPayback        = 45,
		autoEstate        = false,
		autoExpandBuild   = false,
		autoStaff         = false,
		selectedStaff     = "Penjaga",
		selectedTheme     = 1,
		stopAtTargetCash  = false,
		targetCash        = 0,
		reserveCash       = 3000000,
		spendLimit        = 0,
		salaryLimit       = 2500000,
		visualCashOn      = false,
		visualCashAmount  = 999999999,
		taskEsp           = false,
		antiAfk           = true,
	}
	for k, v in pairs(v5Defaults) do
		if C[k] == nil then C[k] = v end
	end

	local V5 = {
		busy         = false,
		chasing      = false,
		lastStep     = 0,
		lastAnnounce = 0,
		announceIdx  = 1,
		lastEsp      = 0,
		lastVisual   = 0,
		spent        = 0,
		targetHit    = false,
		startedAt    = os.clock(),
		retries      = {},
		remindedAt   = {},
		earnings     = {},
		espFolder    = nil,
		cashLabel    = nil,
		realCashText = nil,
		stats = {
			paid = 0, fail = 0, repaired = 0, accepted = 0, rejected = 0,
			packages = 0, bins = 0, tours = 0, parties = 0,
			upgraded = 0, estate = 0, built = 0, hired = 0, caught = 0,
		},
		mods = nil,
	}
	ST.v5 = V5

	local function loadV5Mods()
		if V5.mods then return V5.mods end
		local shared = S.RS:FindFirstChild("Shared")
		if not shared then return nil end
		local cfg = shared:FindFirstChild("Config")
		local function safeReq(inst)
			if not inst then return nil end
			local ok, mod = pcall(require, inst)
			return ok and mod or nil
		end
		local remMod = safeReq(shared:FindFirstChild("Remotes"))
		V5.mods = {
			Remotes    = remMod,
			Request    = (remMod and remMod.Request) or S.RS:FindFirstChild("KostRequest"),
			RoomsCfg   = safeReq(cfg and cfg:FindFirstChild("Rooms")),
			Balance    = safeReq(cfg and cfg:FindFirstChild("Balance")),
			Applicants = safeReq(cfg and cfg:FindFirstChild("Applicants")),
			Checks     = safeReq(cfg and cfg:FindFirstChild("Checks")),
			StaffCfg   = safeReq(cfg and cfg:FindFirstChild("Staff")),
			KostLayout = safeReq(shared:FindFirstChild("KostLayout")),
			RoomRules  = safeReq(shared:FindFirstChild("RoomRules")),
		}
		return V5.mods
	end

	local function v5Rupiah(val)
		local n = math.floor(math.abs(tonumber(val) or 0))
		local digits = tostring(n)
		local grouped = digits:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
		return ((tonumber(val) or 0) < 0 and "-Rp" or "Rp") .. grouped
	end

	local function v5Ready(key)
		local e = V5.retries[key]
		return not e or os.clock() >= e.at
	end
	local function v5Fail(key)
		local e = V5.retries[key]
		local d = e and math.min(e.delay * 2, 60) or 5
		V5.retries[key] = { at = os.clock() + d, delay = d }
		V5.stats.fail += 1
	end
	local function v5Ok(key)
		V5.retries[key] = nil
	end

	local function v5Earn(amount)
		amount = tonumber(amount) or 0
		if amount <= 0 then return end
		table.insert(V5.earnings, { at = os.clock(), amount = amount })
	end

	local function v5HourlyRate()
		local now = os.clock()
		local elapsed = now - V5.startedAt
		if elapsed < 30 then return 0 end
		while V5.earnings[1] and (now - V5.earnings[1].at) > 600 do
			table.remove(V5.earnings, 1)
		end
		local tot = 0
		for _, e in ipairs(V5.earnings) do tot += e.amount end
		return tot / math.min(elapsed, 600) * 3600
	end

	local function v5PlayerBusy()
		local pg = S.LocalPlayer:FindFirstChild("PlayerGui")
		local jk = pg and pg:FindFirstChild("JuraganKost")
		local cv = jk and jk:FindFirstChild("Canvas")
		if jk and jk:FindFirstChild("Title") then return true end
		if not cv then return false end
		for _, nm in ipairs({ "CheckScreen", "PayScreen", "RepairScreen", "Receipt", "Cutscene", "Title" }) do
			if cv:FindFirstChild(nm) then return true end
		end
		return false
	end

	local function v5Invoke(action, payload)
		local m = loadV5Mods()
		local remote = m and m.Request
		if not remote then return nil end
		local ok, res, snap = pcall(function()
			return remote:InvokeServer(action, payload)
		end)
		if not ok then
			V5.stats.fail += 1
			return nil
		end
		if type(snap) == "table" and F.applyServerState then
			pcall(F.applyServerState, snap)
		elseif type(snap) == "table" and ST then
			ST.liveState = snap
		end
		return res
	end

	local function v5GetState()
		local st = ST.liveState or ST.lastState
		if type(st) ~= "table" then
			v5Invoke("State")
			st = ST.liveState or ST.lastState
		end
		return type(st) == "table" and st or nil
	end

	local function v5RoomsMap(st)
		local map = {}
		if type(st and st.Rooms) ~= "table" then return map end
		for k, rm in pairs(st.Rooms) do
			if type(rm) == "table" then
				map[rm.Id or k] = rm
			end
		end
		return map
	end

	local function v5LotsMap(st)
		local map = {}
		if type(st and st.Lots) ~= "table" then return map end
		for k, lt in pairs(st.Lots) do
			if type(lt) == "table" then
				map[lt.Id or k] = lt
			end
		end
		return map
	end

	local function v5KostLots(lots)
		local out = {}
		for id, lt in pairs(lots) do
			if not lt.Sport then table.insert(out, id) end
		end
		table.sort(out)
		return out
	end

	local function v5Affordable(st, cost)
		cost = tonumber(cost) or 0
		if cost <= 0 then return false end
		local cash = tonumber(st and st.Cash) or 0
		if cash - cost < (tonumber(C.reserveCash) or 0) then return false end
		if (tonumber(C.spendLimit) or 0) > 0 and (V5.spent + cost) > C.spendLimit then return false end
		return true
	end

	local function v5MinTime(kind)
		local m = loadV5Mods()
		local base = (m and m.Balance and m.Balance.MinTime and m.Balance.MinTime[kind]) or 2
		return base + 0.35
	end

	-- 1. Remote Collect + Pay + MoveIn + Remind
	local function v5PaymentPayload(payment)
		if payment.Method ~= "Tunai" then return { Neat = true } end
		local rej, genuine = {}, 0
		for i, note in ipairs(payment.Notes or {}) do
			rej[i] = note.Fake == true
			if not rej[i] then genuine += (tonumber(note.Value) or 0) end
		end
		return { Rejected = rej, Short = genuine < (tonumber(payment.Amount) or 0) }
	end

	local function v5CollectRoom(id)
		local key = "V5Collect:" .. tostring(id)
		if not v5Ready(key) then return false end
		local res = v5Invoke("Collect", { Room = id })
		local t0 = os.clock()
		if not res then v5Fail(key); return false end
		if res.Refused then v5Fail(key); return false end
		local payment = res.Payment
		if not payment then v5Fail(key); return false end
		local waitSec = math.max(0, (t0 + v5MinTime(payment.Method)) - os.clock())
		if waitSec > 0 then task.wait(waitSec) end
		if not ST.alive or v5PlayerBusy() then return false end
		local payload = v5PaymentPayload(payment)
		local receipt
		for _ = 1, 6 do
			receipt = v5Invoke("Pay", payload)
			if receipt then break end
			task.wait(0.45)
		end
		if not receipt then v5Fail(key); return false end
		v5Ok(key)
		V5.stats.paid += 1
		local rec = type(receipt) == "table" and receipt or {}
		v5Earn(rec.Received or 0)
		if rec.Month == 1 then v5Invoke("MoveIn", { Room = id }) end
		F.pushLog(("[v5 Remote Tagih] Kamar %s bayar %s (%s)"):format(tostring(id), v5Rupiah(rec.Received or 0), tostring(payment.Method)))
		return true
	end

	-- 2. Remote Headless Calon Penghuni (Next -> Ask -> Decide)
	local V5_MONTHS = {
		Januari=1, Februari=2, Maret=3, April=4, Mei=5, Juni=6,
		Juli=7, Agustus=8, September=9, Oktober=10, November=11, Desember=12,
	}
	local function v5DateNum(txt)
		local d, mo, y = tostring(txt or ""):match("^(%d+)%s+(%a+)%s+(%d+)$")
		return (d and V5_MONTHS[mo] and y) and (tonumber(y) * 10000 + V5_MONTHS[mo] * 100 + tonumber(d)) or nil
	end
	local function v5SamePerson(look, photo)
		if type(look) ~= "table" or type(photo) ~= "table" then return true end
		if look.User or photo.User then return look.User == photo.User end
		for _, f in ipairs({ "Skin", "Hair", "HairColor", "Shirt", "Face", "Glasses" }) do
			if look[f] ~= photo[f] then return false end
		end
		return true
	end
	local function v5MeetApplicant(st)
		if not st.Waiting or not v5Ready("V5Applicant") then return false end
		local m = loadV5Mods()
		if not (m and m.Applicants and m.Checks) then return false end
		local meeting = v5Invoke("Next")
		local t0 = os.clock()
		if not meeting or type(meeting.Applicant) ~= "table" then v5Fail("V5Applicant"); return false end
		local app = meeting.Applicant
		local card = app.Card or {}
		local job, city
		for _, j in ipairs(m.Applicants.Jobs or {}) do if j.Name == card.Job then job = j; break end end
		for _, c in ipairs(m.Applicants.Cities or {}) do if c[1] == card.City then city = c; break end end
		local expN, todN = v5DateNum(card.Expiry), v5DateNum(app.Today)
		if not (job and city and expN and todN) then v5Fail("V5Applicant"); return false end

		local odd = {
			Foto    = not v5SamePerson(app.Look, card.Photo),
			Berlaku = expN < todN,
			Lambang = card.Emblem ~= "lambang_asli",
			Judul   = card.Title ~= "ktp_dasar",
			Kode    = tostring(card.Number or ""):sub(1, 3) ~= tostring(city[2]),
			UV      = card.UV ~= "ktp_uv_asli",
			Cerita  = false,
		}
		local lv = tonumber(st.Level) or 1
		local ceritaLv = 999
		for _, chk in ipairs(m.Checks) do if chk.Key == "Cerita" then ceritaLv = chk.Level or 999; break end end
		if lv >= ceritaLv and m.Applicants.Questions then
			local qCount = math.min(tonumber(meeting.QuestionsLeft) or 0, #m.Applicants.Questions)
			for i = 1, qCount do
				local qk = m.Applicants.Questions[i].Key
				local rep = v5Invoke("Ask", { Key = qk })
				if rep and rep.Answer then
					if qk == "Move" then
						if m.Applicants.Move and m.Applicants.Move.Odd and table.find(m.Applicants.Move.Odd, rep.Answer) then
							odd.Cerita = true
						end
					elseif job[qk] and rep.Answer == job[qk][2] then
						odd.Cerita = true
					end
				end
			end
		end

		local marks = {}
		for _, chk in ipairs(m.Checks) do
			if (chk.Level or 1) <= lv and odd[chk.Key] then marks[chk.Key] = true end
		end
		local waitSec = math.max(0, (t0 + v5MinTime("Check")) - os.clock())
		if waitSec > 0 then task.wait(waitSec) end
		if not ST.alive or v5PlayerBusy() then return false end

		local accept = next(marks) == nil
		local res = v5Invoke("Decide", { Accept = accept, Marks = marks })
		if not res then v5Fail("V5Applicant"); return false end
		v5Ok("V5Applicant")
		if accept then
			V5.stats.accepted += 1
			F.pushLog(("[v5 KTP] Terima %s -> Kamar %s"):format(tostring(card.Name), tostring(res.Room or "-")))
			if res.Room and C.autoRemoteCollect then v5CollectRoom(res.Room) end
		else
			V5.stats.rejected += 1
			F.pushLog(("[v5 KTP] Tolak penipu %s"):format(tostring(card.Name)))
		end
		return true
	end

	-- 3. Errand Chores: Packages, Room Bins/Dump, Guest Tours
	local function v5StepChores(st)
		local err = st.Errands
		if type(err) ~= "table" then return false end
		local carry = err.Carry
		local m = loadV5Mods()
		local lots = v5LotsMap(st)

		if C.autoTour and err.Tour and not carry and v5Ready("V5Tour") then
			local res = v5Invoke("Errand", { Do = "Tour" })
			if res then v5Ok("V5Tour"); V5.stats.tours += 1; return true else v5Fail("V5Tour") end
		end

		if C.autoPackages then
			if carry and carry.Kind == "Package" then
				local k = "V5Pkg:" .. tostring(carry.Id)
				if v5Ready(k) then
					local res = v5Invoke("Errand", { Do = "Deliver" })
					if res then v5Ok(k); V5.stats.packages += 1; F.pushLog("[v5 Paket] Diantar ke kamar " .. tostring(carry.Room)); return true else v5Fail(k) end
				end
			elseif not carry then
				for _, pkg in ipairs(err.Packages or {}) do
					local k = "V5Pkg:" .. tostring(pkg.Id)
					if pkg.Free and v5Ready(k) then
						local res = v5Invoke("Errand", { Do = "Take", Id = pkg.Id })
						if res then v5Ok(k); return true else v5Fail(k) end
					end
				end
			end
		end

		if C.autoBins then
			if not carry or (carry.Kind == "Trash" and (carry.Count or 0) < 3) then
				for _, binId in ipairs(err.Bins or {}) do
					local k = "V5Bin:" .. tostring(binId)
					if v5Ready(k) then
						local res = v5Invoke("Errand", { Do = "Bin", Id = binId })
						if res then v5Ok(k); return true else v5Fail(k) end
					end
				end
			end
			if carry and carry.Kind == "Trash" and v5Ready("V5Dump") then
				if m and m.KostLayout then pcall(function() m.KostLayout.use(m.KostLayout.planOf(lots, st.Facilities and st.Facilities.Lift)) end) end
				for id, lt in pairs(lots) do
					if not lt.Sport and (not (m and m.KostLayout and m.KostLayout.gateLot) or m.KostLayout.gateLot(id) == id) then
						local res = v5Invoke("Errand", { Do = "Dump", Id = id })
						if res then v5Ok("V5Dump"); V5.stats.bins += (carry.Count or 1); F.pushLog("[v5 Limbah] Buang " .. tostring(carry.Count or 1) .. " kantong"); return true end
					end
				end
				v5Fail("V5Dump")
			end
		end
		return false
	end

	-- 4. Party & Announcements
	local function v5StepSocial(st)
		local m = loadV5Mods()
		local lots = v5LotsMap(st)
		if C.autoParty and m and m.RoomsCfg and m.RoomsCfg.Garden then
			local maxG = #m.RoomsCfg.Garden
			for _, id in ipairs(v5KostLots(lots)) do
				local k = "V5Party:" .. tostring(id)
				if (lots[id].Garden or 0) >= maxG and v5Ready(k) then
					local res = v5Invoke("Party", { Lot = id })
					if res then
						v5Ok(k); V5.stats.parties += 1; v5Earn(res.Money or 0)
						F.pushLog(("[v5 Party] Pesta petak %d (+%s)"):format(id, v5Rupiah(res.Money or 0)))
						return true
					else v5Fail(k) end
				end
			end
		end
		if C.autoAnnounce and (os.clock() - V5.lastAnnounce) >= 46 then
			local keys = { "Sapa", "Bersih", "KerjaBakti" }
			local ak = keys[((V5.announceIdx - 1) % #keys) + 1]
			V5.announceIdx += 1
			V5.lastAnnounce = os.clock()
			if v5Invoke("Announce", { Key = ak }) then
				F.pushLog("[v5 Pengumuman] " .. ak)
				return true
			end
		end
		return false
	end

	-- 5. Thief Position & Pathfinding Chase + TP Maling
	function F.getThiefPosition()
		local prompts = workspace:FindFirstChild("KostPrompts")
		if prompts then
			for _, obj in ipairs(prompts:GetDescendants()) do
				if obj:IsA("ProximityPrompt") and obj.ActionText == "Tangkap!" then
					local part = obj:FindFirstAncestorWhichIsA("BasePart")
					if part and part.Position.Y > -20 then return part.Position end
				end
			end
		end
		return nil
	end

	function F.tpToThief()
		local pos = F.getThiefPosition()
		if not pos then
			F.notify("TP Maling", "Tidak ada maling aktif saat ini.", 3)
			return false
		end
		local ch = S.LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 2))
			if v5Invoke("Catch") then V5.stats.caught += 1 end
			F.notify("TP Maling", "Teleport ke posisi maling & kirim Catch!", 3)
			return true
		end
		return false
	end

	local function v5ChaseThief(st)
		if not (C.autoChaseThief and st.Thief) or V5.chasing then return end
		local pos = F.getThiefPosition()
		if not pos then return end
		V5.chasing = true
		task.spawn(function()
			local pfs = game:GetService("PathfindingService")
			local deadline = os.clock() + 45
			while ST.alive and C.autoChaseThief and os.clock() < deadline do
				local curSt = ST.liveState or ST.lastState
				if curSt and not curSt.Thief then break end
				local target = F.getThiefPosition()
				local ch = S.LocalPlayer.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				if not (target and hum and hrp) or v5PlayerBusy() then task.wait(0.3); continue end
				if (target - hrp.Position).Magnitude <= 15 then
					if v5Invoke("Catch") then V5.stats.caught += 1; F.pushLog("[v5 Maling] Tertangkap!"); break end
				end
				local path = pfs:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
				local ok = pcall(path.ComputeAsync, path, hrp.Position, target)
				local pts = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
				if #pts >= 2 then
					for i = 2, math.min(#pts, 5) do
						if pts[i].Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
						hum:MoveTo(pts[i].Position)
						task.wait(0.22)
					end
				else
					hum:MoveTo(target)
					task.wait(0.45)
				end
			end
			V5.chasing = false
		end)
	end

	-- 6. Auto Shop: Staff, ROI Room Upgrades, Facilities/Estate, Build Rooms/Floors/Balcony/Lots
	local function v5StepShop(st)
		local m = loadV5Mods()
		if not (m and m.RoomsCfg and m.RoomRules) then return false end
		local rooms = v5RoomsMap(st)
		local lots = v5LotsMap(st)
		local kLots = v5KostLots(lots)

		-- Auto Staff
		if C.autoStaff and m.StaffCfg then
			for _, job in ipairs(m.StaffCfg) do
				local hired = st.Staff and st.Staff[job.Key]
				local total = hired and hired.Count or 0
				local key = "V5Staff:" .. job.Key
				local cost = math.floor(job.Cost * (1.5 ^ total) / 100000 + 0.5) * 100000
				if (not hired or hired.On) and total < #kLots and ((st.Salary or 0) + job.Salary) <= (C.salaryLimit or 2500000) and v5Ready(key) and v5Affordable(st, cost) then
					if v5Invoke("Staff", { Key = job.Key, Hire = true }) then
						v5Ok(key); V5.spent += cost; V5.stats.hired += 1
						F.pushLog("[v5 Staf] Rekrut " .. tostring(job.Label or job.Key))
						return true
					else v5Fail(key) end
				end
			end
		end

		-- Auto Upgrade Rooms (ROI Payback Tercepat)
		if C.autoUpgradeRooms then
			local working = {}
			for _, wid in ipairs(st.Works or {}) do working[wid] = true end
			local ceiling = 0
			if m.Applicants and m.Applicants.Jobs then
				for _, j in ipairs(m.Applicants.Jobs) do ceiling = math.max(ceiling, j.Budget or 0) end
			end
			local best
			for id, rm in pairs(rooms) do
				if rm.Tenant and rm.Items and not working[id] then
					local rent = m.RoomRules.rent and m.RoomRules.rent(rm.Items) or (rm.Rent or 0)
					for _, item in ipairs(m.RoomsCfg.Items or {}) do
						if C.upgradeItemFilter == "All" or C.upgradeItemFilter == item.Key then
							local owned = rm.Items[item.Key] or 0
							local lvl = item.Levels and item.Levels[owned + 1]
							local gain = lvl and (lvl.Rent - (owned > 0 and item.Levels[owned].Rent or 0)) or 0
							local k = ("V5Upg:%d:%s"):format(id, item.Key)
							if lvl and gain > 0 and (ceiling == 0 or (rent + gain) <= ceiling) and v5Ready(k) and v5Affordable(st, lvl.Cost) then
								local pb = lvl.Cost / gain
								if pb <= (C.maxPayback or 45) and (not best or pb < best.pb) then
									best = { key = k, id = id, item = item.Key, cost = lvl.Cost, name = lvl.Name, pb = pb }
								end
							end
						end
					end
				end
			end
			if best then
				if v5Invoke("Upgrade", { Room = best.id, Item = best.item }) then
					v5Ok(best.key); V5.spent += best.cost; V5.stats.upgraded += 1
					F.pushLog(("[v5 Upgrade] R%d +%s (%s)"):format(best.id, tostring(best.name), v5Rupiah(best.cost)))
					return true
				else v5Fail(best.key) end
			end
		end

		-- Auto Estate (Facilities + Parking/Garden/Laundry)
		if C.autoEstate then
			local tallest = 0
			for _, id in ipairs(kLots) do tallest = math.max(tallest, lots[id].Floors or 1) end
			for _, fac in ipairs(m.RoomsCfg.Facilities or {}) do
				local k = "V5Fac:" .. fac.Key
				if st.Facilities and not st.Facilities[fac.Key] and (fac.Key ~= "Lift" or tallest >= 2) and v5Ready(k) and v5Affordable(st, fac.Cost) then
					if v5Invoke("Facility", { Key = fac.Key }) then
						v5Ok(k); V5.spent += fac.Cost; V5.stats.estate += 1
						F.pushLog("[v5 Fasilitas] Pasang " .. tostring(fac.Label or fac.Key))
						return true
					else v5Fail(k) end
				end
			end
			if m.KostLayout then pcall(function() m.KostLayout.use(m.KostLayout.planOf(lots, st.Facilities and st.Facilities.Lift)) end) end
			for _, id in ipairs(kLots) do
				local frontId = (m.KostLayout and m.KostLayout.frontLot and m.KostLayout.frontLot(id)) or id
				local srvId = (m.KostLayout and m.KostLayout.serviceLot and m.KostLayout.serviceLot(id)) or id
				local checks = {
					{ act = "Parking", tbl = m.RoomsCfg.Parking, cur = (lots[frontId] and lots[frontId].Parking) or 0 },
					{ act = "Garden",  tbl = m.RoomsCfg.Garden,  cur = lots[id].Garden or 0 },
					{ act = "Laundry", tbl = m.RoomsCfg.Laundry, cur = (lots[srvId] and lots[srvId].Laundry) or 0 },
				}
				for _, ch in ipairs(checks) do
					local nxt = ch.tbl and ch.tbl[ch.cur + 1]
					local k = ("V5Est:%s:%d"):format(ch.act, id)
					if nxt and v5Ready(k) and v5Affordable(st, nxt.Cost) then
						if v5Invoke(ch.act, { Lot = id }) then
							v5Ok(k); V5.spent += nxt.Cost; V5.stats.estate += 1
							F.pushLog(("[v5 Estate] %s Petak %d"):format(ch.act, id))
							return true
						else v5Fail(k) end
					end
				end
			end
		end

		-- Auto Expand Build (Open Room -> Floor -> Balcony -> BuyLot)
		if C.autoExpandBuild then
			if m.KostLayout then pcall(function() m.KostLayout.use(m.KostLayout.planOf(lots, st.Facilities and st.Facilities.Lift)) end) end
			for _, id in ipairs(kLots) do
				local lt = lots[id]
				local floors = lt.Floors or 1
				if m.RoomRules.nextRoom and m.RoomRules.nextRoom(rooms, lots, id) then
					local cost = m.RoomRules.roomCost and m.RoomRules.roomCost(m.RoomRules.count(rooms) + 1) or 0
					local k = "V5Open:" .. id
					if cost > 0 and v5Ready(k) and v5Affordable(st, cost) then
						if v5Invoke("Open", { Lot = id }) then v5Ok(k); V5.spent += cost; V5.stats.built += 1; F.pushLog("[v5 Bangun] Kamar baru Petak " .. id); return true else v5Fail(k) end
					end
				elseif floors < 3 then
					local cost = m.RoomRules.floorCost and m.RoomRules.floorCost(id, floors + 1) or 0
					local k = "V5Floor:" .. id
					if cost > 0 and v5Ready(k) and v5Affordable(st, cost) then
						if v5Invoke("Floor", { Lot = id }) then v5Ok(k); V5.spent += cost; V5.stats.built += 1; F.pushLog("[v5 Bangun] Lantai " .. (floors + 1) .. " Petak " .. id); return true else v5Fail(k) end
					end
				elseif not lt.Balcony then
					local k = "V5Balc:" .. id
					if v5Ready(k) and v5Affordable(st, 500000) then
						if v5Invoke("Balcony", { Lot = id }) then v5Ok(k); V5.stats.built += 1; F.pushLog("[v5 Bangun] Balkon Petak " .. id); return true else v5Fail(k) end
					end
				end
			end
			if m.KostLayout and m.RoomRules.lotCost and not (m.RoomRules.unfinished and m.RoomRules.unfinished(rooms, lots, st.Facilities)) then
				local lCost = m.RoomRules.lotCost(m.RoomRules.count(lots))
				for id = 1, (m.KostLayout.LotCount or 9) do
					if lCost and not lots[id] and v5Ready("V5Lot:" .. id) and v5Affordable(st, lCost) then
						for owned, olt in pairs(lots) do
							if not olt.Sport and m.KostLayout.adjacent and m.KostLayout.adjacent(owned, id) then
								if v5Invoke("BuyLot", { Lot = id, Use = "Kost" }) then
									v5Ok("V5Lot:" .. id); V5.spent += lCost; V5.stats.built += 1
									F.pushLog("[v5 Bangun] Beli Petak baru #" .. id)
									return true
								else v5Fail("V5Lot:" .. id) end
								break
							end
						end
					end
				end
			end
		end
		return false
	end

	-- 7. Visual Cash Override (Client-side display only)
	local function v5RestoreCash()
		if V5.cashLabel and V5.cashLabel.Parent and V5.realCashText then
			pcall(function() V5.cashLabel.Text = V5.realCashText end)
		end
		V5.cashLabel = nil
		V5.realCashText = nil
	end

	local function v5StepVisualCash()
		if not C.visualCashOn then
			if V5.cashLabel then v5RestoreCash() end
			return
		end
		local st = ST.liveState or ST.lastState
		local realStr = v5Rupiah(st and st.Cash or 0)
		if not (V5.cashLabel and V5.cashLabel.Parent) then
			local pg = S.LocalPlayer:FindFirstChild("PlayerGui")
			local jk = pg and pg:FindFirstChild("JuraganKost")
			if jk then
				for _, d in ipairs(jk:GetDescendants()) do
					if d:IsA("TextLabel") and d.TextXAlignment == Enum.TextXAlignment.Right and d.Text == realStr then
						V5.cashLabel = d
						V5.realCashText = realStr
						break
					end
				end
			end
		end
		if V5.cashLabel and V5.cashLabel.Parent then
			V5.realCashText = realStr
			V5.cashLabel.Text = v5Rupiah(C.visualCashAmount or 999999999)
		end
	end

	-- 8. Task ESP Markers (workspace.KostMarks)
	local function v5ClearEsp()
		if V5.espFolder and V5.espFolder.Parent then
			pcall(function() V5.espFolder:Destroy() end)
		end
		V5.espFolder = nil
	end

	local function v5AddMarker(folder, pos, text, col)
		if not pos then return end
		local p = Instance.new("Part")
		p.Name = "Mark"
		p.Size = Vector3.new(1, 1, 1)
		p.Position = pos + Vector3.new(0, 4, 0)
		p.Anchored = true
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = folder
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(145, 24)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 280
		bb.Parent = p
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Font = Enum.Font.GothamBold
		tl.TextSize = 13
		tl.TextColor3 = col
		tl.TextStrokeTransparency = 0.25
		tl.Text = text
		tl.Parent = bb
	end

	local function v5StepEsp()
		if not C.taskEsp then
			if V5.espFolder then v5ClearEsp() end
			return
		end
		local st = ST.liveState or ST.lastState
		local m = loadV5Mods()
		if not (st and m and m.KostLayout) then return end
		local origin = F.getMyPlotOrigin and F.getMyPlotOrigin() or nil
		if typeof(origin) ~= "CFrame" then return end

		v5ClearEsp()
		local folder = Instance.new("Folder")
		folder.Name = "KostMarks"
		folder.Parent = workspace
		V5.espFolder = folder

		local lots = v5LotsMap(st)
		pcall(function() m.KostLayout.use(m.KostLayout.planOf(lots, st.Facilities and st.Facilities.Lift)) end)
		local function toW(v3) return origin:PointToWorldSpace(v3) end

		for id, rm in pairs(v5RoomsMap(st)) do
			if rm.Tenant and m.KostLayout.roomFrame then
				local okF, rf = pcall(m.KostLayout.roomFrame, id)
				if okF and typeof(rf) == "CFrame" then
					local wp = toW((rf * CFrame.new(3, 0, -8)).Position)
					if rm.Tenant.Broken then v5AddMarker(folder, wp, "Rusak R" .. id, Color3.fromRGB(255, 110, 90))
					elseif rm.Tenant.Due then v5AddMarker(folder, wp, "Tagih R" .. id, Color3.fromRGB(110, 255, 140)) end
				end
			end
		end
		for _, slot in ipairs(st.Trash or {}) do
			if m.KostLayout.trashSpot then
				local okS, sp = pcall(m.KostLayout.trashSpot, slot)
				if okS and typeof(sp) == "Vector3" then v5AddMarker(folder, toW(sp), "Sampah", Color3.fromRGB(230, 210, 120)) end
			end
		end
		local err = st.Errands or {}
		for _, pkg in ipairs(err.Packages or {}) do
			if pkg.Free and m.KostLayout.packageSpot then
				local okP, sp = pcall(m.KostLayout.packageSpot, pkg.Spot)
				if okP and typeof(sp) == "Vector3" then v5AddMarker(folder, toW(sp), "Paket R" .. tostring(pkg.Room), Color3.fromRGB(110, 195, 255)) end
			end
		end
		for _, bid in ipairs(err.Bins or {}) do
			if m.KostLayout.binSpot then
				local okB, sp = pcall(m.KostLayout.binSpot, bid)
				if okB and typeof(sp) == "Vector3" then v5AddMarker(folder, toW(sp), "Bin R" .. tostring(bid), Color3.fromRGB(230, 210, 120)) end
			end
		end
		if st.Waiting then v5AddMarker(folder, toW(Vector3.new(0, 0, 6)), "Calon Penghuni", Color3.fromRGB(255, 225, 85)) end
		local tpPos = F.getThiefPosition()
		if tpPos then v5AddMarker(folder, tpPos, "MALING!", Color3.fromRGB(255, 55, 55)) end
	end

	-- 9. Master v5.1 Heartbeat Step
	function F.stepV5Pro(now)
		if (now - V5.lastVisual) >= 0.25 then
			V5.lastVisual = now
			pcall(v5StepVisualCash)
		end
		if (now - V5.lastEsp) >= 0.6 then
			V5.lastEsp = now
			pcall(v5StepEsp)
		end

		if UI.v5ReportLbl and UI.v5ReportLbl.Parent then
			local rate = v5HourlyRate()
			UI.v5ReportLbl.Text = ("Rate: %s/jam | Tagih:%d | KTP:+%d/-%d | Paket:%d | Bin:%d | Tour:%d | Pesta:%d | Upg:%d | Bangun:%d | Staf:%d | Gagal:%d"):format(
				v5Rupiah(rate), V5.stats.paid, V5.stats.accepted, V5.stats.rejected,
				V5.stats.packages, V5.stats.bins, V5.stats.tours, V5.stats.parties,
				V5.stats.upgraded, V5.stats.built, V5.stats.hired, V5.stats.fail
			)
		end

		if V5.busy or (now - V5.lastStep) < 1.1 then return end
		local anyOn = C.autoRemoteCollect or C.autoRemind or C.autoRemoteTenants
			or C.autoPackages or C.autoBins or C.autoTour or C.autoParty
			or C.autoAnnounce or C.autoChaseThief or C.autoUpgradeRooms
			or C.autoEstate or C.autoExpandBuild or C.autoStaff
		if not anyOn then return end
		if v5PlayerBusy() then return end

		V5.lastStep = now
		V5.busy = true
		task.spawn(function()
			local ok, err = pcall(function()
				local st = v5GetState()
				if not st then return end
				-- Target cash stop gate
				if C.stopAtTargetCash and (tonumber(C.targetCash) or 0) > 0 and (tonumber(st.Cash) or 0) >= C.targetCash then
					if not V5.targetHit then
						V5.targetHit = true
						F.notify("Target Cash Tercapai!", "Kas mencapai " .. v5Rupiah(st.Cash) .. " — Auto Farm v5 dijeda.", 5)
						F.pushLog("[v5 Target] Target cash tercapai: " .. v5Rupiah(st.Cash))
					end
					return
				else
					V5.targetHit = false
				end

				v5ChaseThief(st)
				if C.autoRemoteTenants and st.Waiting then
					if v5MeetApplicant(st) then return end
				end
				if C.autoRemoteCollect or C.autoRemind then
					local rooms = v5RoomsMap(st)
					local bestId, bestBill = nil, -1
					for id, rm in pairs(rooms) do
						local t = rm.Tenant
						if t and t.Due and not t.Refuse and not t.Broken then
							local stalling = t.Reminded and (os.clock() - (V5.remindedAt[id] or 0)) < 15
							if not stalling and (rm.Bill or 0) > bestBill and v5Ready("V5Collect:" .. id) then
								bestId, bestBill = id, (rm.Bill or 0)
							end
						end
					end
					if bestId then
						local paid = C.autoRemoteCollect and v5CollectRoom(bestId)
						if not paid and C.autoRemind and v5Ready("V5Rem:" .. bestId) then
							if v5Invoke("Remind", { Room = bestId }) then
								v5Ok("V5Rem:" .. bestId); V5.remindedAt[bestId] = os.clock()
								F.pushLog("[v5 Remind] Ingatkan kamar " .. tostring(bestId))
							else v5Fail("V5Rem:" .. bestId) end
						end
						return
					end
				end
				if v5StepChores(st) then return end
				if v5StepSocial(st) then return end
				v5StepShop(st)
			end)
			if not ok then F.pushLog("[v5 Error] " .. tostring(err)) end
			V5.busy = false
		end)
	end

	-- 10. Anti-AFK (LocalPlayer.Idled -> VirtualUser)
	local vu = select(2, pcall(game.GetService, game, "VirtualUser"))
	if typeof(vu) == "Instance" and S.LocalPlayer and S.LocalPlayer.Idled then
		F.track(S.LocalPlayer.Idled:Connect(function()
			if C.antiAfk then
				pcall(function()
					vu:CaptureController()
					vu:ClickButton2(Vector2.zero)
				end)
			end
		end))
	end

	-- 11. Hook UI Builders (OTOMASI + TELEPORT) & Destroy cleanly
	local origBuildAuto = F.buildAutomationTab
	F.buildAutomationTab = function(pAuto)
		if origBuildAuto then origBuildAuto(pAuto) end
		local T = F.getTheme and F.getTheme() or THEMES[C.uiTheme] or THEMES.light

		local hdr = makeCard(pAuto, { LayoutOrder = 20, Size = UDim2.new(1, 0, 0, 44) })
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Lime, Text = "PRO+ v5.1 — HEADLESS FARM, ERRAND, UPGRADE & MANAGER", Parent = hdr,
		})
		UI.v5ReportLbl = New("TextLabel", {
			Position = UDim2.fromOffset(10, 19), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium, TextSize = 8, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Muted, Text = "Rate: Rp0/jam | Statistik aksi v5 siap...", Parent = hdr,
		})

		F.addSwitchRow(pAuto, 21, "REMOTE AUTO TAGIH SEWA (Collect->Pay)", "Tagih & terima bayar langsung via remote (hormati MinTime, tanpa buka GUI)", "autoRemoteCollect", T.Green)
		F.addSwitchRow(pAuto, 22, "AUTO REMIND PENUNGGAK (Remind)", "Ingatkan penghuni yang menunda bayar secara otomatis", "autoRemind", T.Amber)
		F.addSwitchRow(pAuto, 23, "REMOTE AUTO CALON PENGHUNI (KTP 7/7)", "Headless Next->Ask->Decide verifikasi 7/7 KTP + auto terima/tolak", "autoRemoteTenants", T.Cyan)
		F.addSwitchRow(pAuto, 24, "AUTO ANTAR PAKET (Errand Take/Deliver)", "Ambil paket gratis di rak & antar langsung ke kamar penghuni", "autoPackages", T.Lime)
		F.addSwitchRow(pAuto, 25, "AUTO SAMPAH KAMAR & BUANG LIMBAH", "Kosongkan bin kamar (Errand Bin) & buang otomatis ke bak besar (Dump)", "autoBins", T.Green)
		F.addSwitchRow(pAuto, 26, "AUTO TAMU KELILING (Guest Tours)", "Ajak tamu keliling & jelaskan kamar secara otomatis", "autoTour", T.Cyan)
		F.addSwitchRow(pAuto, 27, "AUTO PESTA TAMAN (Garden Parties)", "Gelar pesta otomatis di petak dengan Taman Festival maksimal", "autoParty", T.Lime)
		F.addSwitchRow(pAuto, 28, "AUTO PENGUMUMAN (Sapa/Bersih/KerjaBakti)", "Kirim pengumuman kost otomatis tiap 45 detik", "autoAnnounce", T.Amber)
		F.addSwitchRow(pAuto, 29, "AUTO KEJAR MALING (Pathfinding + Catch)", "Jalan kaki kejar maling otomatis & tangkap saat <= 15 stud", "autoChaseThief", T.Red)
		F.addSwitchRow(pAuto, 30, "AUTO UPGRADE KAMAR (ROI Tercepat)", "Upgrade kamar terisi payback tercepat, hormati Reserve Cash & Spend Limit", "autoUpgradeRooms", T.Green)
		F.addSwitchRow(pAuto, 31, "AUTO FASILITAS, PARKIR, TAMAN & CUCI", "Beli fasilitas & naikkan level Parkiran/Taman/Area Cuci otomatis", "autoEstate", T.Cyan)
		F.addSwitchRow(pAuto, 32, "AUTO BANGUN KAMAR / LANTAI / BALKON / PETAK", "Ekspansi penuh: Open -> Floor -> Balcony -> BuyLot otomatis", "autoExpandBuild", T.Lime)
		F.addSwitchRow(pAuto, 33, "AUTO REKRUT STAF (Sesuai Jumlah Petak)", "Rekrut staf otomatis sampai 1 per petak (hormati batas gaji)", "autoStaff", T.Amber)
		F.addSwitchRow(pAuto, 34, "TASK ESP MARKERS (3D Billboard)", "Tandai 3D kamar Rusak/Tagih, Sampah, Paket, Bin, Maling & Calon", "taskEsp", T.Cyan)
		F.addSwitchRow(pAuto, 35, "ANTI-AFK (DEFAULT ON)", "Cegah kick idle 20 menit Roblox via VirtualUser", "antiAfk", T.Green)
		F.addSwitchRow(pAuto, 36, "AUTO STOP DI TARGET CASH", "Jeda auto farm v5 otomatis saat Kas >= Target Cash", "stopAtTargetCash", T.Amber)
		F.addSwitchRow(pAuto, 37, "DISPLAY CASH (VISUAL OVERRIDE)", "Ubah tampilan angka Kas di layar lokal saja (client-side)", "visualCashOn", T.Cyan)

		-- Input Card: Target Cash, Reserve Cash, Spend Limit, Display Cash
		local inpCard = makeCard(pAuto, { LayoutOrder = 38, Size = UDim2.new(1, 0, 0, 126) })
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Lime, Text = "PENGATURAN KAS (TARGET / RESERVE / LIMIT / VISUAL):", Parent = inpCard,
		})
		local fields = {
			{ lbl = "Target Cash",  key = "targetCash",       y = 22 },
			{ lbl = "Reserve Cash", key = "reserveCash",      y = 46 },
			{ lbl = "Spend Limit",  key = "spendLimit",       y = 70 },
			{ lbl = "Visual Cash",  key = "visualCashAmount", y = 94 },
		}
		for _, fd in ipairs(fields) do
			New("TextLabel", {
				Position = UDim2.fromOffset(10, fd.y + 3), Size = UDim2.fromOffset(92, 16), BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = T.Text, Text = fd.lbl .. ":", Parent = inpCard,
			})
			local tb = New("TextBox", {
				Position = UDim2.fromOffset(106, fd.y), Size = UDim2.new(1, -116, 0, 20),
				BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold,
				TextSize = 9, TextColor3 = T.Text, ClearTextOnFocus = false,
				Text = tostring(C[fd.key] or 0), Parent = inpCard,
			}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
			tb.FocusLost:Connect(function()
				local n = tonumber((tb.Text or ""):gsub("[^%d]", "")) or 0
				C[fd.key] = n
				tb.Text = tostring(n)
				if F.saveConfig then F.saveConfig() end
			end)
		end

		-- Upgrade Item Filter + Staff Manager + Theme (1-9) + Skip Tutorial
		local mgrCard = makeCard(pAuto, { LayoutOrder = 39, Size = UDim2.new(1, 0, 0, 152) })
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Cyan, Text = "MANAJER STAF, FILTER UPGRADE, TEMA (1-9) & SKIP TUTORIAL:", Parent = mgrCard,
		})

		local itemBtn = New("TextButton", {
			Position = UDim2.fromOffset(10, 23), Size = UDim2.new(0.5, -13, 0, 24),
			BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold,
			TextSize = 9, TextColor3 = T.Text, Text = "Item Upgrade: " .. tostring(C.upgradeItemFilter), Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		local itemOpts = { "All", "Kasur", "Lemari", "Meja", "Pendingin", "Mandi", "Interior", "Eksterior" }
		bindClick(itemBtn, function()
			local idx = table.find(itemOpts, C.upgradeItemFilter) or 1
			C.upgradeItemFilter = itemOpts[(idx % #itemOpts) + 1]
			itemBtn.Text = "Item Upgrade: " .. C.upgradeItemFilter
			if F.saveConfig then F.saveConfig() end
		end)

		local skipBtn = New("TextButton", {
			Position = UDim2.new(0.5, 3, 0, 23), Size = UDim2.new(0.5, -13, 0, 24),
			BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
			TextSize = 9, TextColor3 = T.Ink, Text = "SKIP TUTORIAL", Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(skipBtn, function()
			local okS = v5Invoke("Errand", { Do = "Skip" })
			F.notify("Skip Tutorial", okS and "Tutorial dilewati!" or "Tutorial sudah selesai / ditolak.", 3)
		end)

		local staffOpts = { "Penjaga", "Tukang", "Resepsionis", "Satpam", "Kebersihan" }
		local staffSelBtn = New("TextButton", {
			Position = UDim2.fromOffset(10, 53), Size = UDim2.new(0.36, -8, 0, 24),
			BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold,
			TextSize = 9, TextColor3 = T.Text, Text = "Staf: " .. tostring(C.selectedStaff), Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(staffSelBtn, function()
			local idx = table.find(staffOpts, C.selectedStaff) or 1
			C.selectedStaff = staffOpts[(idx % #staffOpts) + 1]
			staffSelBtn.Text = "Staf: " .. C.selectedStaff
		end)

		local hireBtn = New("TextButton", {
			Position = UDim2.new(0.36, 4, 0, 53), Size = UDim2.new(0.32, -8, 0, 24),
			BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
			TextSize = 9, TextColor3 = T.Ink, Text = "REKRUT", Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(hireBtn, function()
			local r = v5Invoke("Staff", { Key = C.selectedStaff, Hire = true })
			F.notify("Rekrut Staf", r and ("Berhasil rekrut " .. C.selectedStaff) or "Gagal rekrut (cek kas/batas petak).", 3)
		end)

		local togStaffBtn = New("TextButton", {
			Position = UDim2.new(0.68, 4, 0, 53), Size = UDim2.new(0.32, -14, 0, 24),
			BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
			TextSize = 9, TextColor3 = T.Ink, Text = "AKTIF/LIBUR", Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(togStaffBtn, function()
			local r = v5Invoke("Staff", { Key = C.selectedStaff })
			F.notify("Status Staf", r and ("Toggle status " .. C.selectedStaff .. " berhasil!") or "Belum punya staf ini.", 3)
		end)

		New("TextLabel", {
			Position = UDim2.fromOffset(10, 84), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Muted, Text = "TEMA BANGUNAN KOST (1–9) — KLIK LANGSUNG TERAPKAN:", Parent = mgrCard,
		})
		local thRow = New("Frame", {
			Position = UDim2.fromOffset(10, 102), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = mgrCard,
		}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) }) })
		for tNum = 1, 9 do
			local tb = New("TextButton", {
				Size = UDim2.new(1 / 9, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
				Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = tostring(tNum), Parent = thRow,
			}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
			bindClick(tb, function()
				C.selectedTheme = tNum
				local okT = v5Invoke("Theme", { Theme = tNum })
				F.notify("Tema Kost", okT and ("Tema #" .. tNum .. " diterapkan!") or ("Gagal ubah ke Tema #" .. tNum), 3)
			end)
		end

		local tpMalingBtn = New("TextButton", {
			Position = UDim2.fromOffset(10, 130), Size = UDim2.new(1, -20, 0, 18),
			BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
			TextSize = 9, TextColor3 = T.Ink, Text = "TP LANGSUNG KE MALING + TANGKAP", Parent = mgrCard,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		bindClick(tpMalingBtn, F.tpToThief)
	end

	-- Cleanup hook
	F.v5Cleanup = function()
		v5ClearEsp()
		v5RestoreCash()
	end
end

function F.destroy()
	ST.alive = false
	F.vimSafeRelease(true)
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
F.pushLog("BosKos Hub v5.1 aktif — Fix PayCash (FOTOKOPI->Uang kurang / Bersih->Menerima Uang via VIM anti-lockup) + Auto TP Tempat Limbah (Dump)!")
F.notify("AXAHUB — Simulator Bos Kos v5.1", "Aktif! Auto PayCash (Uang kurang / Menerima Uang) + Auto TP Tempat Limbah.", 4)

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
