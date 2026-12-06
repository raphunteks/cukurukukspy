--==========================================================
--  FlopTradingAI_Standalone.lua (v6.4 — PURE FLOP PHYSICS + AUTO NGAMEN PLAYLIST & PAPAN SKOR)
--  Glassmorphism FLOP Trading Terminal (5 Tab: Pasar, Auto-Trade, Auto Ngamen, Dompet, Pengaturan)
--  + Auto Ngamen v6.4 (Playlist Lagu, Papan Skor Top 10 Tiap Lagu, Akurasi Custom 34-100%, Anti-Hide UI):
--    Playlist multi-lagu (Urut/Loop) + Papan Skor real-time Peringkat.Lagu / PeringkatMusim.Lagu + Rekor & gap #1/#10
--    + Custom % Akurasi Timing (Quick 100% Native SS & 92% Pro + Input Manual) + Anti-Hide UI (whitelist matikanHud)
--  + Pure FLOP Physics Audit & Edge Sizing v6.0: Tombol "Analisa Fisika FLOP" instan (0ms,
--    non-AI) sejajar Tanya AI 9Router + Alokasi % terukur dari Skor Fisika FLOP (0..100)
--    + Fee Pulang-Pergi 0.6% (0.3% beli + 0.3% jual) + Anti-Churn Pasca-Jual + Cap Ekuitas Ketat
--  + Synced 12H Market Chart & Range Physics v5.9: Skala Y grafik murni hi12..lo12
--    (sinkron 100% FlopApp.lua, Tertinggi/Terendah real, garis Normal/Modal anti-gepeng)
--    + Anti-Beli-Pucuk-12J (rangePos<=0.48), Anti-Koin-Mati (span12>=1%), & Peak-12J Harvest
--  + Pure FLOP Physics Engine v5.8: Auto-Trade 100% rumus fisika FLOP
--    (0ms, AI 9Router dinonaktifkan dari Auto-Trade, tetap aktif utk tombol manual!)
--    Wajib diskon di bawah Harga Normal (dasar) + Fast Compound TP (OR % & Normal-Cross)
--    + Valas tidak memakan slot Auto-Trade + Smart Avg-Down Murni Fisika
--  + Smart Average-Down v5.7: Rumus target newAvgModal vs Harga Normal
--    & Proyeksi +10m + Fokus HIGH > MEDIUM (minimalisir LOW) + Auto-Exec Permanen
--  + PlayerGui Fix v5.6: Root UI di PlayerGui (0 error "lacking capability
--    Plugin" di callback Activated/Heartbeat/spawn) + F.isGuiAlive() aman
--  + Mobile Touch Overhaul v5.5: Semua tombol pakai .Activated +
--    Row Pooling Pasar & Analisa (0 kedip/batal tap) + Dompet Anti-Blank
--    + Timeout 5d InvokeServer + Normalisasi Akun FlopApp + Isolasi Boot
--  + Smart Portfolio Allocator v5.4b: Prioritas HIGH > MEDIUM > LOW
--    hingga 18 aset (0=UNL) + Jalur Grafik Tinggi-Rendah 12J
--  + Quant Telemetry v5.3: Ring Buffer 180t + Regime/ACF/S-R/BB
--    + Cross-Market Breadth 19 Aset + Koridor 60d ±1σ Anti-Halusinasi
--  + Hermes-Style Long Learner: Auto-tulis & pelajari terus-menerus
--    AxaHub/FlopAI_Brain.json & AxaHub/FlopAI_Memory.md (Self-Calibrating)
--  + AI Signal Radar: Prediksi Rupiah +60d / +3m / +5m / +10m
--    + Entry/TP Rp + Noise Gate + Auto Hit-Rate & Range 60d
--  + 1-Klik Bagikan Sinyal (Kirim Discord + Copy ke Teman)
--  + Smart Unlimited Profit (Min 500M, Max 0 = Unlimited Ride!
--    Kunci untung seketika sebelum DROP jauh + Anti-Jual Minus)
--  + Hybrid AI 9Router Background Validator (0 Lag, 3-Combo)
--  + Heartbeat Timer 60d + Mode Latihan + Auto-TopUp + Reconnect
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
	TeleportService   = game:GetService("TeleportService"),
	GuiService        = game:GetService("GuiService"),
}
pcall(function() S.CoreGui = game:GetService("CoreGui") end)
pcall(function() S.VirtualInputManager = game:GetService("VirtualInputManager") end)
S.LocalPlayer = S.Players.LocalPlayer or S.Players.PlayerAdded:Wait()

local STORAGE_FOLDER = "AxaHub"
local CONFIG_FILE    = STORAGE_FOLDER .. "/FlopAI_Config.json"
local MEMORY_FILE    = STORAGE_FOLDER .. "/FlopAI_Memory.json"
local BRAIN_FILE     = STORAGE_FOLDER .. "/FlopAI_Brain.json"
local MEMORY_MD_FILE = STORAGE_FOLDER .. "/FlopAI_Memory.md"
local PAPER_FILE     = STORAGE_FOLDER .. "/FlopAI_Paper.json"
local DEFAULT_SCRIPT = STORAGE_FOLDER .. "/FlopAI_Standalone.lua"

local FAST_ASSETS = { SNDL = true, EAGL = true, GRNG = true, NEKO = true, TRMN = true, YCHT = true }

local C = {
	-- 9Router & Discord
	baseUrl           = "https://9router.dentsweb.my.id/v1",
	apiKey            = "",
	models            = { "axyz-combos", "hermes-combos", "bemfkgumi-combos" },
	webhookUrl        = "https://discord.com/api/webhooks/1456139721053966370/Z1Zhp9hh2fDGUB5DRAkb02LkO93-LZp5kjA3Dc_CZdlP6SKm0vvfFrO1VEMLXM7TaR7G",
	webhookName       = "Trading Notifier",
	webhookEnabled    = true,
	webhookOnTrade    = true,
	webhookOnRank     = true,
	reportIntervalMin = 20,

	-- Web Monitor 2-Arah (Next.js + Upstash Redis — Eco Mode hemat Free Tier)
	webMonitorUrl      = "",           -- Contoh: https://domain-anda.vercel.app/api/ingest
	webMonitorKey      = "",           -- Sama dengan BOT_INGEST_KEY di Vercel Env
	webMonitorEnabled  = false,
	webSyncIntervalSec = 45,           -- Default 45d (20-120d) agar aman di Upstash Free Tier 500k/bln

	-- Auto-Run saat Reconnect & Auto-Execute Permanen (tanpa Anti-AFK)
	autoRunReconnect  = true,
	autoRejoinOnError = false,
	autoExecEnabled   = false,
	reconnectSource   = DEFAULT_SCRIPT,

	-- Pengaturan Sederhana Auto-Trade
	autoTrade         = false,
	paperTrade        = false,
	paperStartRp      = 5000000000000, -- 5T untuk latihan skala Sultan (bisa diubah)
	brainMode         = "fast",        -- "fast" (Otomatis Cepat) | "ai" (Pakai AI 9Router)
	stylePreset       = "sultan",      -- "aman" | "seimbang" | "sultan"
	assetGroup        = "semua",       -- "semua" (18 aset) | "kripto" | "saham" | "cepat"
	sizingMode        = "agentic",     -- "agentic" (otomatis 25/50/75/100%) | "manual"

	-- Target Untung & Modal (Mendukung shorthand: 500JT, 500M, 1T, atau 0 = Unlimited/pakai %)
	minProfitRp       = 500000000000,  -- 500 Miliar (500M) -> mulai cek Smart Hold/Drop
	maxProfitRp       = 0,             -- 0 = TANPA BATAS (Unlimited Ride! Jual hanya saat prediksi DROP)
	orderPct          = 50,            -- Modal manual (% saldo, bisa sampai 100% ALL-IN)
	takeProfitPct     = 12,            -- Dipakai jika Min Untung Rp = 0
	stopLossPct       = 7,             -- Batas rugi (hanya aktif jika Anti-Jual Minus dimatikan)
	noSellAtLoss      = true,          -- PRINSIP WAJIB: Dilarang auto-jual jika masih minus/rugi!
	allowDca          = true,          -- Smart Average-Down saat anjlok dalam dari modal rata-rata (cth 340->150)
	maxPositions      = 18,            -- Maksimal aset dipegang bersamaan (0 = UNLIMITED / semua 18 aset)
	autoRotateStale   = true,          -- Jual otomatis aset macet > 15 menit & pindah ke diskon
	autoTopUp         = false,         -- Auto-TopUp dari dompet (ON/OFF)
	autoTopUpAmountRp = 500000000000,  -- 500M (bisa diubah sesuai dompet)

	-- Auto Ngamen (Osu Rhythm v6.4 Native Sync + Playlist + Papan Skor + Custom Accuracy + Anti-Hide UI)
	autoNgamen         = false,         -- Aktifkan Auto Ngamen (Osu Tap/Slider/Spinner + Classic Genjreng)
	ngamenMode         = "perfect",     -- "perfect" (100% Native SS) | "natural" (<100% Custom Accuracy)
	ngamenAccuracyPct  = 100,           -- Target akurasi timing 34..100% (Quick 100% / 92% atau ketik manual!)
	ngamenSlider       = true,          -- Auto-track Slider (bitstring penuh) & Spinner (putaran bonus)
	autoNgamenGuiTap   = true,          -- Auto-Mulai ngamen + Auto-Playlist/Replay lagu Osu
	ngamenKeepGui      = true,          -- Anti-Hide UI: cegah NgamenOsuUI menyembunyikan terminal/dock kita!
	ngamenPlaylistMode = "urut",        -- "urut" (putar bergantian semua lagu terpilih) | "loop" (ulang 1 lagu)
	ngamenPlaylist     = {},            -- Daftar ID lagu pilihan user untuk auto-playlist
	ngamenBoardMode    = "semua",       -- "semua" (Peringkat.Lagu) | "musim" (PeringkatMusim.Lagu)

	-- Visual
	glassBlur         = 8,
	glassAlpha        = 0.14,
}

local STYLES = {
	aman = {
		label = "Aman", orderPct = 15, takeProfitPct = 6, stopLossPct = 4, maxPositions = 8,
		minConf = 66, maxZ = -0.95, allowLiar = false, useDca = false, crashPct = 10,
	},
	seimbang = {
		label = "Seimbang", orderPct = 20, takeProfitPct = 10, stopLossPct = 6, maxPositions = 12,
		minConf = 60, maxZ = -0.70, allowLiar = true, useDca = true, crashPct = 8,
	},
	sultan = {
		label = "Kejar Sultan", orderPct = 25, takeProfitPct = 12, stopLossPct = 7, maxPositions = 18,
		minConf = 56, maxZ = -0.50, allowLiar = true, useDca = true, crashPct = 7,
	},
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
	Purple   = Color3.fromRGB(168, 130, 255),
	Ink      = Color3.fromRGB(14, 18, 30),
}

local ST = {
	alive            = true,
	conns            = {},
	PasarData        = nil,
	BeritaData       = nil,
	FlopRemote       = nil,
	HpRemote         = nil,
	FlopBeritaRemote = nil,
	PeringkatTrader  = nil,
	lastHpPulseTs    = 0,
	lastSyncErr      = nil,
	lastGoodPrices   = {},
	FALLBACK_BERITA  = {
		GRNG = { naik = { "Minyak goreng turun, tukang gorengan borong.", "Influencer bilang to the moon." }, turun = { "Isu gorengan bikin batuk viral.", "Paus misterius jual semua." } },
		KRDS = { naik = { "Musim pindahan, kardus laris.", "Pabrik kardus kehabisan stok." }, turun = { "Hujan semalaman, kardus basah.", "Pengepul banting harga." } },
		RCH  = { naik = { "Warga balik bayar parkir pakai koin.", "Laundry koin rame, cari Receh." }, turun = { "Semua bayar pakai HP.", "Celengan se-kota dipecahin bareng." } },
		SNDL = { naik = { "Artis pakai sandal jepit di TV.", "Musim banjir, sandal wajib." }, turun = { "Sandal ketuker massal di kondangan.", "Pabrik banjirin stok murah." } },
		ANGK = { naik = { "Tarif angkot naik seribu.", "Jalanan macet, warga naik angkot." }, turun = { "Ojek online promo gede-gedean.", "Angkot ngetem kelamaan." } },
		IJAH = { naik = { "Menu nasi telor Bu Ijah laris.", "Bu Ijah buka cabang kedua." }, turun = { "Bu Ijah tutup seminggu.", "Gas elpiji langka." } },
		JALI = { naik = { "Jalan rusak, bengkel kebanjiran order.", "Kontrak servis armada angkot." }, turun = { "Bang Jali ketahuan tidur kerja.", "Bengkel sebelah diskon 50%." } },
		LELE = { naik = { "Pecel lele tren, pesanan melonjak.", "Panen raya, kolam penuh." }, turun = { "Kolam kebanjiran, lele kabur.", "Harga pakan naik 2x lipat." } },
		MCKU = { naik = { "Air PAM mati, antrean MCK mengular.", "MCK habis direnovasi bersih." }, turun = { "Keran MCK bocor, tutup sementara.", "Warga bikin WC sendiri." } },
		TRMN = { naik = { "Musim mudik, Terminal Jaya penuh.", "Izin trayek bus malam baru." }, turun = { "Calo tiket bikin ricuh.", "Jalan ke terminal ditutup." } },
		HTDG = { naik = { "Festival kuliner Liberty Bay rame.", "Turis kapal pesiar borong hotdog." }, turun = { "Badai seminggu di Liberty Bay.", "Saingan baru jual setengah harga." } },
		YCHT = { naik = { "Musim panas, orang kaya sewa yacht.", "Juragan sewa semua yacht." }, turun = { "Badai datang, yacht dilarang berlayar.", "Satu yacht kandas di karang." } },
		RAMN = { naik = { "Ramen pedas level 10 viral.", "Sakura Ramen buka cabang baru." }, turun = { "Harga mi naik, ramen mahal.", "Kedai sebelah kasih porsi dobel." } },
		NEKO = { naik = { "Robot kucing pintar laris.", "Neko pamer robot nyapu joget." }, turun = { "Robot kucing ditarik, nyakar sofa.", "Robot kucing mogok kerja." } },
		CRVN = { naik = { "Rute dagang baru dibuka.", "Festival gurun Sultan Sands." }, turun = { "Badai pasir seminggu.", "Unta-unta mogok jalan." } },
		DUNE = { naik = { "Menara emas terjual habis.", "Sultan borong satu lantai penuh." }, turun = { "Lift menara rusak seminggu.", "Badai pasir bikin kaca buram." } },
		EAGL = { naik = { "Orang kaya pamer Eagle Coin.", "Elang hinggap di kantor Eagle Coin." }, turun = { "Dompet Eagle Coin sempat error.", "Pemegang terbesar jual semua." } },
		PENY = { naik = { "Toko Liberty Bay terima Penny Coin.", "Kolektor borong edisi lama." }, turun = { "Penny Coin kebanyakan beredar.", "Mesin parkir berhenti terima Penny." } },
		USD  = { naik = { "Bank Liberty Bay naikkan suku bunga.", "Banyak yang nabung Dollar." }, turun = { "Kerupuk laris diekspor, Rupiah kuat.", "Ekonomi Liberty Bay melambat." } },
	},
	ASET_LIST        = FALLBACK_ASET,
	ASET_BY_ID       = {},
	rawHargaCache    = nil,
	hargaMap         = {},
	extHistMap       = {}, -- Extended live ring buffer hingga 180 tick per aset
	marketBreadth    = { regime = "MIXED_CHOP", up1 = 0, dn1 = 0, up3 = 0, dn3 = 0, total = 0, avg1 = 0, avg3 = 0, avg5 = 0, sectors = {}, summary = "Pasar: menunggu data" },
	currentJam       = 0,
	lastProcessedJam = -1,
	beritaList       = {},
	lastNewsSig      = "",
	akunData         = nil,
	paperAkun        = nil,
	remoteBusy       = false,
	remoteBusySince  = 0,
	aiBusy           = false,
	bgAiBusy         = false,
	lastBgAiTs       = 0,
	autoBusy         = false,
	lastDcaTick      = {},
	lastDcaPrice     = {},
	hideBalance      = false,
	panelVisible     = true,
	dirtyTabs        = { market = true, auto = true, ngamen = true, dompet = true },
	bootLoggedAkun   = false,
	bootLoggedMarket = false,
	activeModelStr   = "Otomatis",
	selectedAsset    = "SNDL",
	activeFilter     = "Semua",
	activeSort       = "Peluang",
	activePage       = "auto",
	orderMode        = "beli",
	orderNominalRp   = 1000,
	sellAllFlag      = false,
	lastTradeTick    = {},
	lastSellTick     = {},
	lastSellPrice    = {},
	physicsReportById = {},
	analysisViewMode = "physics", -- "physics" (default instan) atau "ai" (setelah klik Tanya AI)
	ngamen           = {
		remote = nil, osuData = nil, pengamenData = nil,
		renderFn = nil, autoUpIdx = nil, stUpIdx = nil, modeUpIdx = nil,
		ketukFn = nil, touchTbl = nil, bidang = nil, osuGui = nil,
		hudWhitelistTbl = nil, guiWhitelisted = false,
		classicGenjrengFn = nil, classicBtnRef = nil,
		nativeAutoOn = false, nativeAutoSupported = false,
		fakeTouch = nil, fakeTouchActive = false, spinAng = 0,
		session = nil, osuMode = nil, songKey = "", lastSongId = nil,
		selectedSongId = nil, playlistCursor = 1,
		sent = {}, tapped = {}, offsets = {}, scanIdx = 1,
		simPas = 0, simOke = 0,
		lastBindScan = 0, lastGcScan = 0, lastJam = -1, lastJamClock = 0,
		lastClassicBeat = -1, lastClassicAlat = "", lastAutoAction = 0, hasilEnteredAt = 0,
		hitsPas = 0, hitsOke = 0, classicHits = 0, totalHits = 0,
		engineLabel = "Menunggu koneksi...",
		status = "MATI (aktifkan switch di kiri)",
		logs = {}, lastUiRefresh = 0, lastSongUiRefresh = 0,
	},
	entryTickById    = {},
	entryRegimeById  = {},
	peakPnlById      = {},
	peakRpById       = {},
	dcaDoneById      = {},
	pumpLockById     = {},
	smartStatusById  = {}, -- Status keputusan smart untuk tiap aset dipegang
	activityLogs     = {},
	analysisById     = {},
	aiVerdictById    = {},
	aiPending60s     = {},
	memory           = { version = 1, assets = {}, ai60sStats = { total = 0, correct = 0, maePctSum = 0 } },
	hermesBrain      = nil,

	sessionStartTs   = os.time(),
	sessionStartNet  = nil,
	sessionWins      = 0,
	sessionLosses    = 0,
	winStreak        = 0,
	lossStreak       = 0,
	agentThought     = "Agen siap menilai peluang (25% / 50% / 75% / 100%)...",
	lastKnownRank    = nil,
	lastReportTs     = os.time(),
	lastAkunSyncTs   = 0,
	syncQueued       = false,
	tickQueued       = false,
	reconnectArmed   = false,
	rejoinTriggered  = false,
	webSyncBusy      = false,
	lastWebSyncTs    = 0,
	webCmdReceipts   = {},
}

for _, a in ipairs(ST.ASET_LIST) do
	ST.ASET_BY_ID[a.id] = a
end

local UI = {
	navBtns    = {},
	pages      = {},
	filterBtns = {},
	sortBtns   = {},
	brainBtns  = {},
	styleBtns  = {},
	groupBtns  = {},
	sizeBtns   = {},
	ngamenModeBtns    = {},
	ngamenSongRows    = {},
	ngamenBoardRows   = {},
	ngamenBoardBtns   = {},
	numBoxes         = {},
	rpBoxes          = {},
	toggles          = {},
	assetRowPool     = {},
	assetRowOrderSig = "",
}

local F = {}

------------------- CLEANUP INSTANCE LAMA (TERISOLASI PER TARGET) -------------------
if _G.__FlopAIStandaloneCleanup then pcall(_G.__FlopAIStandaloneCleanup) end
pcall(function()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui") or S.LocalPlayer:FindFirstChild("PlayerGui")
	local old = pg and pg:FindFirstChild("FlopAI_GlassTerminal")
	if old then old:Destroy() end
end)
pcall(function()
	local old = S.CoreGui and S.CoreGui:FindFirstChild("FlopAI_GlassTerminal")
	if old then old:Destroy() end
end)
pcall(function()
	if gethui then
		local h = gethui()
		if typeof(h) == "Instance" then
			local old = h:FindFirstChild("FlopAI_GlassTerminal")
			if old then old:Destroy() end
		end
	end
end)
pcall(function()
	local oldBlur = S.Lighting:FindFirstChild("FlopAI_GlassBlur")
	if oldBlur then oldBlur:Destroy() end
end)

------------------- UTILITIES & PARSER 500M / 1T -------------------
function F.notify(title, text, dur)
	pcall(function()
		S.StarterGui:SetCore("SendNotification", { Title = title, Text = tostring(text), Duration = dur or 4 })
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
	if UI.logBox and UI.logBox.Parent then
		pcall(function()
			UI.logBox.Text = table.concat(ST.activityLogs, "\n", 1, math.min(14, #ST.activityLogs))
		end)
	end
end

-- Mendukung input singkat Indonesia: 500K/500RB, 500JT, 500M (Miliar)/500B, 1T (Triliun), 1Q, atau angka biasa
function F.parseRpInput(raw)
	if type(raw) == "number" then return math.max(0, math.floor(raw)) end
	local s = F.trim(tostring(raw or "")):upper():gsub("RP", ""):gsub("%s+", ""):gsub(",", ".")
	if s == "" then return nil end
	local numStr, suf = s:match("^([%d%.]+)([A-Z]*)$")
	if not numStr then
		local digits = s:gsub("%D", "")
		return tonumber(digits)
	end
	-- Jika ada lebih dari satu titik (pemisah ribuan seperti 500.000.000), hapus titiknya
	local _, dotCount = numStr:gsub("%.", "")
	if dotCount > 1 then numStr = numStr:gsub("%.", "") end
	local n = tonumber(numStr)
	if not n then return nil end
	local mult = 1
	if suf == "K" or suf == "RB" then mult = 1e3
	elseif suf == "JT" then mult = 1e6
	elseif suf == "M" or suf == "B" or suf == "MLR" then mult = 1e9
	elseif suf == "T" or suf == "TR" then mult = 1e12
	elseif suf == "Q" then mult = 1e15
	end
	return math.max(0, math.floor(n * mult + 0.5))
end

function F.formatRpShort(n)
	n = tonumber(n) or 0
	local sign = n < 0 and "-" or ""
	local a = math.abs(n)
	if a >= 1e15 then return sign .. ("Rp%.2fQ"):format(a / 1e15):gsub("%.00Q", "Q")
	elseif a >= 1e12 then return sign .. ("Rp%.2fT"):format(a / 1e12):gsub("%.00T", "T")
	elseif a >= 1e9 then return sign .. ("Rp%.2fM"):format(a / 1e9):gsub("%.00M", "M")
	elseif a >= 1e6 then return sign .. ("Rp%.2fJT"):format(a / 1e6):gsub("%.00JT", "JT")
	elseif a < 100 and a ~= math.floor(a) then return sign .. ("Rp%.2f"):format(a)
	end
	local s = tostring(math.floor(a + 0.5))
	local rev = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return sign .. "Rp" .. rev
end

function F.formatRpBox(n)
	n = math.floor(tonumber(n) or 0)
	if n <= 0 then return "0" end
	if n >= 1e12 then return ("%.2fT"):format(n / 1e12):gsub("%.00T", "T"):gsub("(%.[1-9])0T", "%1T")
	elseif n >= 1e9 then return ("%.2fM"):format(n / 1e9):gsub("%.00M", "M"):gsub("(%.[1-9])0M", "%1M")
	elseif n >= 1e6 then return ("%.2fJT"):format(n / 1e6):gsub("%.00JT", "JT"):gsub("(%.[1-9])0JT", "%1JT")
	end
	return tostring(n)
end

function F.formatRp(n) return F.formatRpShort(n) end

function F.formatQty(q)
	q = tonumber(q) or 0
	if q >= 1e9 then return ("%.2fM"):format(q / 1e9)
	elseif q >= 1e6 then return ("%.2fJT"):format(q / 1e6) end
	local fmt = q >= 1000 and "%.2f" or (q >= 1 and "%.4f" or "%.6f")
	return fmt:format(q):gsub("0+$", ""):gsub("%.$", "")
end

function F.formatRelTime(ts)
	local d = math.max(0, os.time() - (tonumber(ts) or 0))
	if d < 60 then return "baru aja"
	elseif d < 3600 then return ("%d mnt lalu"):format(math.floor(d / 60))
	elseif d < 86400 then return ("%d jam lalu"):format(math.floor(d / 3600))
	else return ("%d hari lalu"):format(math.floor(d / 86400)) end
end

function F.maskOr(txt) return ST.hideBalance and "Rp ••••••" or txt end

function F.getHttpRequest()
	if syn and syn.request then return syn.request end
	if http and http.request then return http.request end
	if fluxus and fluxus.request then return fluxus.request end
	if request then return request end
	if http_request then return http_request end
	return nil
end

function F.getQueueOnTeleport()
	if queue_on_teleport then return queue_on_teleport end
	if syn and syn.queue_on_teleport then return syn.queue_on_teleport end
	if fluxus and fluxus.queue_on_teleport then return fluxus.queue_on_teleport end
	if queueonteleport then return queueonteleport end
	return nil
end

function F.copyToClipboard(txt)
	local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if not fn then return false, "Executor tidak support setclipboard" end
	local ok, err = pcall(fn, tostring(txt))
	return ok, err
end

-- Prioritaskan PlayerGui (capability None -> 0 error "lacking capability Plugin" di semua callback/thread Mobile!)
function F.getGuiParent()
	local okP, pg = pcall(function()
		return S.LocalPlayer:FindFirstChildOfClass("PlayerGui") or S.LocalPlayer:WaitForChild("PlayerGui", 10)
	end)
	if okP and typeof(pg) == "Instance" then return pg end
	if gethui then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then return h end
	end
	if S.CoreGui then
		local okC = pcall(function()
			local probe = Instance.new("Folder"); probe.Parent = S.CoreGui; probe:Destroy()
		end)
		if okC then return S.CoreGui end
	end
	return S.LocalPlayer:WaitForChild("PlayerGui")
end

-- Helper anti-crash untuk cek status UI.gui tanpa pernah melempar error capability pada .Parent
function F.isGuiAlive()
	if not ST.alive or not UI.gui then return false end
	local ok, p = pcall(function() return UI.gui.Parent end)
	return ok and p ~= nil
end

function F.ensureFolder()
	if isfolder and makefolder then
		pcall(function() if not isfolder(STORAGE_FOLDER) then makefolder(STORAGE_FOLDER) end end)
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

function F.makeFreshPaper()
	local startRp = math.max(1000, math.floor(tonumber(C.paperStartRp) or 5e12))
	return { saldo = startRp, masuk = startRp, aset = {}, modal = {}, riwayat = {} }
end

function F.loadPaper()
	local sv = F.loadJson(PAPER_FILE)
	if type(sv) == "table" and type(sv.saldo) == "number" then
		sv.aset = type(sv.aset) == "table" and sv.aset or {}
		sv.modal = type(sv.modal) == "table" and sv.modal or {}
		sv.riwayat = type(sv.riwayat) == "table" and sv.riwayat or {}
		ST.paperAkun = sv
	else
		ST.paperAkun = F.makeFreshPaper()
	end
end

function F.savePaper()
	if ST.paperAkun then return F.saveJson(PAPER_FILE, ST.paperAkun) end
	return false
end

function F.loadConfig()
	local sv = F.loadJson(CONFIG_FILE)
	if type(sv) ~= "table" then return end
	for _, k in ipairs({ "baseUrl", "apiKey", "webhookUrl", "webhookName", "webMonitorUrl", "webMonitorKey", "reconnectSource", "brainMode", "stylePreset", "assetGroup", "sizingMode" }) do
		if type(sv[k]) == "string" and (k == "apiKey" or k == "webMonitorUrl" or k == "webMonitorKey" or sv[k] ~= "") then C[k] = sv[k] end
	end
	if C.brainMode ~= "fast" and C.brainMode ~= "ai" then C.brainMode = "fast" end
	if C.sizingMode ~= "agentic" and C.sizingMode ~= "manual" then C.sizingMode = "agentic" end
	if not STYLES[C.stylePreset] then C.stylePreset = "sultan" end
	if C.assetGroup ~= "semua" and C.assetGroup ~= "kripto" and C.assetGroup ~= "saham" and C.assetGroup ~= "cepat" then C.assetGroup = "semua" end
	if type(sv.models) == "table" and #sv.models > 0 then
		local cleanM = {}
		for _, m in ipairs(sv.models) do
			if type(m) == "string" and F.trim(m) ~= "" then table.insert(cleanM, F.trim(m)) end
		end
		if #cleanM > 0 then C.models = cleanM end
	end

	for _, k in ipairs({ "webhookEnabled", "webhookOnTrade", "webhookOnRank", "webMonitorEnabled", "autoRunReconnect", "autoRejoinOnError", "autoExecEnabled", "autoTrade", "paperTrade", "autoTopUp", "autoRotateStale", "noSellAtLoss", "allowDca", "autoNgamen", "ngamenSlider", "autoNgamenGuiTap", "ngamenKeepGui" }) do
		if type(sv[k]) == "boolean" then C[k] = sv[k] end
	end
	if sv.ngamenPlaylistMode == "urut" or sv.ngamenPlaylistMode == "loop" then C.ngamenPlaylistMode = sv.ngamenPlaylistMode end
	if sv.ngamenBoardMode == "semua" or sv.ngamenBoardMode == "musim" then C.ngamenBoardMode = sv.ngamenBoardMode end
	if type(sv.ngamenPlaylist) == "table" then
		local pl = {}
		for _, sid in ipairs(sv.ngamenPlaylist) do
			local n = tonumber(sid)
			if n then table.insert(pl, n) end
		end
		C.ngamenPlaylist = pl
	end
	local bounds = {
		reportIntervalMin = { 0, 120 }, webSyncIntervalSec = { 20, 120 }, paperStartRp = { 1000, 1e16 },
		minProfitRp = { 0, 1e16 }, maxProfitRp = { 0, 1e16 },
		orderPct = { 5, 100 }, takeProfitPct = { 2, 200 }, stopLossPct = { 2, 60 },
		maxPositions = { 0, 18 }, autoTopUpAmountRp = { 1000, 1e16 }, glassBlur = { 0, 20 },
		ngamenAccuracyPct = { 34, 100 },
	}
	for k, b in pairs(bounds) do
		if type(sv[k]) == "number" then C[k] = math.clamp(sv[k], b[1], b[2]) end
	end
	C.ngamenMode = (C.ngamenAccuracyPct >= 99.95) and "perfect" or "natural"
end

function F.saveConfig() return F.saveJson(CONFIG_FILE, C) end
function F.saveMemory() return F.saveJson(MEMORY_FILE, ST.memory) end

function F.saveText(path, str)
	if not writefile then return false end
	F.ensureFolder()
	return pcall(writefile, path, tostring(str or ""))
end

function F.loadText(path)
	if not (isfile and readfile) then return nil end
	local okE, ex = pcall(isfile, path)
	if not (okE and ex) then return nil end
	local okR, raw = pcall(readfile, path)
	return (okR and type(raw) == "string") and raw or nil
end

------------------- HERMES-STYLE LONG-TERM LEARNER (FlopAI_Brain.json + FlopAI_Memory.md) -------------------
function F.makeFreshBrain()
	return {
		version = 1,
		updatedAt = os.time(),
		bias60sPct = 0, -- EMA error (aktual% - prediksi%) untuk kalibrasi anti-halusinasi otomatis
		rangeHits = 0,
		rangeTotal = 0,
		regimeStats = {},   -- [regime] = { predTotal, predHit, tradeWins, tradeLosses, avgPnlPct }
		assetStats = {},    -- [id] = { predTotal, predHit, biasPct, tradeWins, tradeLosses, lastNote }
		recentGrades = {},  -- max 15 riwayat penilaian 60d terbaru
		tradeEpisodes = {}, -- max 20 riwayat transaksi selesai + pelajaran
		lessons = {         -- Playbook inti gaya Hermes Agent (terus ditambah & disaring AI)
			{ ts = os.time(), tag = "CORE", text = "Noise 60d aset liar (vol 4-5%) jauh lebih besar dr tarikan 1 tick -> utamakan arah +5m/+10m & skip RANDOM_CHOP." },
			{ ts = os.time(), tag = "CORE", text = "Berita merah FLOP bersifat reaktif (muncul setelah drop 8-15%); tunggu akselerasi berhenti sebelum serok dasar." },
			{ ts = os.time(), tag = "CORE", text = "Saat Market Breadth BEAR_CRASH (>=65% aset merah), hanya beli jika Bottom Rebound dalam + diskon >=10%." },
		},
	}
end

function F.renderHermesMarkdown(b)
	local lines = {
		"# FLOP Agentic Long-Term Memory (Hermes Learner v5.3)",
		"",
		("- **Updated:** `%s`"):format(os.date("%Y-%m-%d %H:%M:%S", b.updatedAt or os.time())),
		("- **Kalibrasi Bias 60d:** `%+.2f%%` (positif = AI terlalu pesimis, negatif = AI terlalu optimis)"):format(b.bias60sPct or 0),
	}
	local hrPct, hrN, mae = F.getAi60sHitRate()
	local rngPct = (b.rangeTotal or 0) > 0 and ((b.rangeHits or 0) / b.rangeTotal * 100) or 0
	table.insert(lines, ("- **Akurasi Arah 60d:** `%s` | **Akurasi Koridor ±1σ:** `%.0f%% (%d)` | **MAE:** `%.2f%%`"):format(
		hrPct and ("%.0f%% (%d)"):format(hrPct, hrN) or "Belum dinilai", rngPct, b.rangeTotal or 0, mae or 0
	))
	table.insert(lines, "")
	table.insert(lines, "## 1. Playbook & Pelajaran Jangka Panjang (Distilled Lessons)")
	for i = 1, math.min(18, #(b.lessons or {})) do
		local ls = b.lessons[i]
		table.insert(lines, ("- **[%s]** %s"):format(tostring(ls.tag or "GEN"), tostring(ls.text or "")))
	end
	table.insert(lines, "")
	table.insert(lines, "## 2. Performa Rezim Pasar (Prediksi & Trade)")
	local hasReg = false
	for reg, rs in pairs(b.regimeStats or {}) do
		hasReg = true
		local pWr = (rs.predTotal or 0) > 0 and ((rs.predHit or 0) / rs.predTotal * 100) or 0
		local tTot = (rs.tradeWins or 0) + (rs.tradeLosses or 0)
		local tWr = tTot > 0 and ((rs.tradeWins or 0) / tTot * 100) or 0
		table.insert(lines, ("- `%s`: Prediksi %.0f%% (%d) | Trade %.0f%% (%dW/%dL)"):format(
			reg, pWr, rs.predTotal or 0, tWr, rs.tradeWins or 0, rs.tradeLosses or 0
		))
	end
	if not hasReg then table.insert(lines, "- Belum ada data rezim tercatat.") end
	table.insert(lines, "")
	table.insert(lines, "## 3. Audit Sinyal 60d Terakhir (Self-Calibration)")
	if #(b.recentGrades or {}) == 0 then
		table.insert(lines, "- Belum ada sinyal 60d yang dinilai.")
	else
		for i = 1, math.min(8, #b.recentGrades) do
			local g = b.recentGrades[i]
			table.insert(lines, ("- `%s` [%s] %s | Pred %s (%s) vs Aktual %s (%+.1f%%) | Range:%s"):format(
				tostring(g.id), tostring(g.regime or "-"), g.hit and "TEPAT" or "MELESET",
				tostring(g.predDir), F.formatRp(g.predPrice or 0), F.formatRp(g.actualPrice or 0),
				g.actualPct or 0, g.inRange and "OK" or "OUT"
			))
		end
	end
	table.insert(lines, "")
	table.insert(lines, "## 4. Riwayat Episode Trade (Win/Loss Reflection)")
	if #(b.tradeEpisodes or {}) == 0 then
		table.insert(lines, "- Belum ada trade selesai tercatat.")
	else
		for i = 1, math.min(8, #b.tradeEpisodes) do
			local ep = b.tradeEpisodes[i]
			table.insert(lines, ("- `%s` [%s] %s (%+.1f%%): %s"):format(
				tostring(ep.id), tostring(ep.regime or "-"), ep.win and "WIN" or "LOSS",
				ep.pnlPct or 0, tostring(ep.note or "")
			))
		end
	end
	return table.concat(lines, "\n") .. "\n"
end

function F.saveHermesBrain()
	if type(ST.hermesBrain) ~= "table" then ST.hermesBrain = F.makeFreshBrain() end
	ST.hermesBrain.updatedAt = os.time()
	F.saveJson(BRAIN_FILE, ST.hermesBrain)
	F.saveText(MEMORY_MD_FILE, F.renderHermesMarkdown(ST.hermesBrain))
end

function F.loadHermesBrain()
	local sv = F.loadJson(BRAIN_FILE)
	if type(sv) == "table" and type(sv.lessons) == "table" then
		sv.regimeStats   = type(sv.regimeStats) == "table" and sv.regimeStats or {}
		sv.assetStats    = type(sv.assetStats) == "table" and sv.assetStats or {}
		sv.recentGrades  = type(sv.recentGrades) == "table" and sv.recentGrades or {}
		sv.tradeEpisodes = type(sv.tradeEpisodes) == "table" and sv.tradeEpisodes or {}
		sv.bias60sPct    = tonumber(sv.bias60sPct) or 0
		sv.rangeHits     = tonumber(sv.rangeHits) or 0
		sv.rangeTotal    = tonumber(sv.rangeTotal) or 0
		ST.hermesBrain = sv
	else
		ST.hermesBrain = F.makeFreshBrain()
		F.saveHermesBrain()
	end
	-- Pastikan FlopAI_Memory.md selalu tersedia di folder AxaHub untuk dibaca user / agent
	if not F.loadText(MEMORY_MD_FILE) then
		F.saveText(MEMORY_MD_FILE, F.renderHermesMarkdown(ST.hermesBrain))
	end
end

function F.addHermesLesson(tag, text)
	local clean = F.trim(tostring(text or "")):gsub("[\r\n]+", " "):sub(1, 140)
	if #clean < 14 then return false end
	if type(ST.hermesBrain) ~= "table" then ST.hermesBrain = F.makeFreshBrain() end
	local low = clean:lower()
	for _, ex in ipairs(ST.hermesBrain.lessons) do
		if tostring(ex.text or ""):lower() == low then return false end
	end
	table.insert(ST.hermesBrain.lessons, 1, { ts = os.time(), tag = tostring(tag or "AI"), text = clean })
	-- Pertahankan 15 pelajaran AI terbaru + 3 aturan CORE agar MEMORY.md selalu tajam & hemat token
	while #ST.hermesBrain.lessons > 18 do
		local remIdx = #ST.hermesBrain.lessons
		for k = #ST.hermesBrain.lessons, 1, -1 do
			if ST.hermesBrain.lessons[k].tag ~= "CORE" then remIdx = k; break end
		end
		table.remove(ST.hermesBrain.lessons, remIdx)
	end
	F.saveHermesBrain()
	return true
end

function F.recordGradeToBrain(id, regime, hit, inRange, predDir, predPrice, actualPrice, predPct, actualPct)
	if type(ST.hermesBrain) ~= "table" then ST.hermesBrain = F.makeFreshBrain() end
	local b = ST.hermesBrain
	local errDelta = (actualPct or 0) - (predPct or 0)
	b.bias60sPct = math.clamp((b.bias60sPct or 0) * 0.80 + errDelta * 0.20, -4.0, 4.0)
	if inRange ~= nil then
		b.rangeTotal = (b.rangeTotal or 0) + 1
		if inRange then b.rangeHits = (b.rangeHits or 0) + 1 end
	end
	local reg = tostring(regime or "UNKNOWN")
	local rs = b.regimeStats[reg]
	if not rs then rs = { predTotal = 0, predHit = 0, tradeWins = 0, tradeLosses = 0 }; b.regimeStats[reg] = rs end
	rs.predTotal += 1
	if hit then rs.predHit += 1 end

	local as = b.assetStats[id]
	if not as then as = { predTotal = 0, predHit = 0, biasPct = 0, tradeWins = 0, tradeLosses = 0 }; b.assetStats[id] = as end
	as.predTotal += 1
	if hit then as.predHit += 1 end
	as.biasPct = math.clamp((as.biasPct or 0) * 0.75 + errDelta * 0.25, -5.0, 5.0)

	table.insert(b.recentGrades, 1, {
		ts = os.time(), id = id, regime = reg, hit = hit, inRange = inRange,
		predDir = predDir, predPrice = predPrice, actualPrice = actualPrice, actualPct = actualPct,
	})
	while #b.recentGrades > 15 do table.remove(b.recentGrades) end
	F.saveHermesBrain()
end

function F.recordTradeLesson(id, pnlRp, pnlPct, entryRegime, reasonText)
	if type(ST.hermesBrain) ~= "table" then ST.hermesBrain = F.makeFreshBrain() end
	local b = ST.hermesBrain
	local win = (pnlRp or 0) >= 0
	local reg = tostring(entryRegime or "UNKNOWN")
	local rs = b.regimeStats[reg]
	if not rs then rs = { predTotal = 0, predHit = 0, tradeWins = 0, tradeLosses = 0 }; b.regimeStats[reg] = rs end
	if win then rs.tradeWins += 1 else rs.tradeLosses += 1 end
	local as = b.assetStats[id]
	if not as then as = { predTotal = 0, predHit = 0, biasPct = 0, tradeWins = 0, tradeLosses = 0 }; b.assetStats[id] = as end
	if win then as.tradeWins += 1 else as.tradeLosses += 1 end
	table.insert(b.tradeEpisodes, 1, {
		ts = os.time(), id = id, regime = reg, win = win, pnlPct = pnlPct or 0,
		note = tostring(reasonText or ""):sub(1, 90),
	})
	while #b.tradeEpisodes > 20 do table.remove(b.tradeEpisodes) end
	F.saveHermesBrain()
end

function F.getRegimeTrustPenalty(regime)
	local b = ST.hermesBrain
	local rs = b and b.regimeStats and b.regimeStats[tostring(regime or "")]
	if not rs then return 0 end
	local tTot = (rs.tradeWins or 0) + (rs.tradeLosses or 0)
	if tTot >= 4 and ((rs.tradeWins or 0) / tTot) < 0.35 then return -1 end
	if (rs.predTotal or 0) >= 6 and ((rs.predHit or 0) / rs.predTotal) < 0.38 then return -1 end
	return 0
end

function F.getHermesPromptContext(assetId, regime)
	local b = ST.hermesBrain or F.makeFreshBrain()
	local out = {}
	local hrPct, hrN, mae = F.getAi60sHitRate()
	local rngPct = (b.rangeTotal or 0) > 0 and ((b.rangeHits or 0) / b.rangeTotal * 100) or 0
	table.insert(out, ("Kalibrasi Hermes: HitArah=%s | HitKoridor=%.0f%% | MAE=%.2f%% | BiasGlobal=%+.2f%%"):format(
		hrPct and ("%.0f%%(%d)"):format(hrPct, hrN) or "baru", rngPct, mae or 0, b.bias60sPct or 0
	))
	local as = b.assetStats and b.assetStats[assetId]
	if as and (as.predTotal or 0) > 0 then
		table.insert(out, ("Memori %s: Akurasi %.0f%% (%d) | Bias=%+.2f%% | Trade %dW/%dL"):format(
			assetId, (as.predHit / as.predTotal) * 100, as.predTotal, as.biasPct or 0, as.tradeWins or 0, as.tradeLosses or 0
		))
	end
	local rs = b.regimeStats and b.regimeStats[tostring(regime or "")]
	if rs and (rs.predTotal or 0) > 0 then
		table.insert(out, ("Memori Rezim %s: Akurasi %.0f%% (%d) | Trade %dW/%dL"):format(
			tostring(regime), (rs.predHit / rs.predTotal) * 100, rs.predTotal, rs.tradeWins or 0, rs.tradeLosses or 0
		))
	end
	local gList = {}
	for i = 1, math.min(4, #(b.recentGrades or {})) do
		local g = b.recentGrades[i]
		gList[#gList + 1] = ("%s:%s(%s->%+.1f%%)"):format(g.id, g.hit and "OK" or "MISS", g.predDir, g.actualPct or 0)
	end
	if #gList > 0 then table.insert(out, "Audit 4 sinyal terakhir: " .. table.concat(gList, ", ")) end
	local lList = {}
	for _, ls in ipairs(b.lessons or {}) do
		if ls.tag == assetId or ls.tag == regime or ls.tag == "CORE" then
			lList[#lList + 1] = ("[%s]%s"):format(ls.tag, ls.text)
			if #lList >= 3 then break end
		end
	end
	if #lList > 0 then table.insert(out, "Pelajaran Hermes: " .. table.concat(lList, " | ")) end
	return table.concat(out, "\n")
end

function F.loadMemory()
	local sv = F.loadJson(MEMORY_FILE)
	if type(sv) == "table" and type(sv.assets) == "table" then
		if type(sv.ai60sStats) ~= "table" then sv.ai60sStats = { total = 0, correct = 0, maePctSum = 0 } end
		ST.memory = sv
	end
	F.loadHermesBrain()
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

function F.getActiveAccount()
	if C.paperTrade then
		if not ST.paperAkun then F.loadPaper() end
		return ST.paperAkun
	end
	return ST.akunData
end

function F.getStyle() return STYLES[C.stylePreset] or STYLES.sultan end

------------------- AUTO-RUN SAAT RECONNECT (TANPA ANTI-AFK) -------------------
function F.buildReconnectPayload()
	local src = F.trim(C.reconnectSource)
	if src == "" then src = DEFAULT_SCRIPT end
	local safe = src:gsub("\\", "\\\\"):gsub('"', '\\"')
	if src:sub(1, 4):lower() == "http" then
		return ('repeat task.wait(0.5) until game:IsLoaded() and game:GetService("Players").LocalPlayer; task.wait(2); loadstring(game:HttpGet("%s"))()'):format(safe)
	end
	return ('repeat task.wait(0.5) until game:IsLoaded() and game:GetService("Players").LocalPlayer; task.wait(2); if isfile and readfile and isfile("%s") then loadstring(readfile("%s"))() else warn("[FlopAI] File tidak ditemukan: %s") end'):format(safe, safe, safe)
end

function F.armAutoReconnect(showToast)
	local qot = F.getQueueOnTeleport()
	if not qot then
		if showToast then F.notify("Auto-Reconnect", "Executor tidak mendukung queue_on_teleport.", 4) end
		return false
	end
	local ok, err = pcall(qot, F.buildReconnectPayload())
	if ok then
		ST.reconnectArmed = true
		F.pushLog("Auto-Run saat Reconnect aktif.")
		if showToast then F.notify("Auto-Reconnect", "Aktif! Script akan jalan otomatis saat masuk ulang.", 4) end
		return true
	end
	if showToast then F.notify("Auto-Reconnect Gagal", tostring(err), 4) end
	return false
end

function F.setupReconnectHooks()
	ST.conns[#ST.conns + 1] = S.LocalPlayer.OnTeleport:Connect(function(state)
		if C.autoRunReconnect and state == Enum.TeleportState.Started and not ST.reconnectArmed then
			F.armAutoReconnect(false)
		end
	end)
	ST.conns[#ST.conns + 1] = S.GuiService.ErrorMessageChanged:Connect(function()
		if not ST.alive or not C.autoRejoinOnError or ST.rejoinTriggered then return end
		local msg = ""
		pcall(function() msg = S.GuiService:GetErrorMessage() end)
		if type(msg) == "string" and msg ~= "" then
			ST.rejoinTriggered = true
			if C.autoRunReconnect then F.armAutoReconnect(false) end
			F.pushLog("Koneksi terputus -> mencoba masuk ulang ke map...")
			task.delay(2.5, function() pcall(function() S.TeleportService:Teleport(game.PlaceId, S.LocalPlayer) end) end)
		end
	end)
end

-- Auto-Execute Permanen (Relogin / Tutup-Buka Roblox / Crash / Pindah Server)
local AUTOEXEC_FILENAME = "FlopAI_AutoLoader.lua"

function F.validateReconnectSource()
	local src = F.trim(C.reconnectSource)
	if src == "" then src = DEFAULT_SCRIPT end
	if src:sub(1, 7):lower() == "http://" or src:sub(1, 8):lower() == "https://" then
		return true, "URL RAW valid: " .. src:sub(1, 48)
	end
	if isfile then
		local okE, exists = pcall(isfile, src)
		if okE and exists then
			return true, "File lokal ditemukan: " .. src
		end
		return false, "File lokal BELUM ada di workspace: " .. src
	end
	return false, "Executor tidak mendukung isfile() — gunakan URL RAW https://..."
end

function F.buildAutoExecLoader()
	local src = F.trim(C.reconnectSource)
	if src == "" then src = DEFAULT_SCRIPT end
	local safe = src:gsub("\\", "\\\\"):gsub('"', '\\"')
	local pid = tonumber(game.PlaceId) or 0
	local runChunk = (src:sub(1, 4):lower() == "http")
		and ('local src = game:HttpGet("%s")\n\tloadstring(src)()'):format(safe)
		or ('if isfile and readfile and isfile("%s") then\n\t\tloadstring(readfile("%s"))()\n\telse\n\t\twarn("[FlopAI AutoExec] File tidak ditemukan: %s")\n\tend'):format(safe, safe, safe)
	return table.concat({
		"-- Auto-generated by FlopTradingAI_Standalone (Auto-Execute Permanen)",
		"task.spawn(function()",
		("\tif %d > 0 and game.PlaceId ~= %d then return end"):format(pid, pid),
		"\tif _G.__FlopAIBooted then return end",
		'\trepeat task.wait(0.5) until game:IsLoaded() and game:GetService("Players").LocalPlayer',
		"\ttask.wait(3)",
		"\tif _G.__FlopAIBooted then return end",
		"\t" .. runChunk,
		"end)",
		"",
	}, "\n")
end

function F.installAutoExec(showToast)
	local srcOk, srcMsg = F.validateReconnectSource()
	local loader = F.buildAutoExecLoader()
	local directPath = nil

	-- Simpan selalu salinan backup di workspace/AxaHub/FlopAI_AutoLoader.lua
	F.ensureFolder()
	local backupPath = STORAGE_FOLDER .. "/" .. AUTOEXEC_FILENAME
	if writefile then
		pcall(writefile, backupPath, loader)
		for _, cand in ipairs({ "../autoexec/" .. AUTOEXEC_FILENAME, "autoexec/" .. AUTOEXEC_FILENAME }) do
			local okW = pcall(writefile, cand, loader)
			if okW and isfile then
				local okChk, ex = pcall(isfile, cand)
				if okChk and ex then directPath = cand; break end
			end
		end
	end

	C.autoExecEnabled = true
	C.autoRunReconnect = true
	F.saveConfig()
	if UI.toggles and UI.toggles.autoExecEnabled then pcall(UI.toggles.autoExecEnabled) end
	if UI.toggles and UI.toggles.autoRunReconnect then pcall(UI.toggles.autoRunReconnect) end
	pcall(F.armAutoReconnect, false)

	if directPath then
		local msg = "Auto-Execute Permanen AKTIF (" .. directPath .. ")" .. (srcOk and "" or (" | PERINGATAN: " .. srcMsg))
		F.pushLog(msg)
		if UI.cfgStatusLbl then UI.cfgStatusLbl.Text = msg end
		if showToast then F.notify("Auto-Exec Terpasang!", msg, 5) end
		return true, msg
	else
		pcall(F.copyToClipboard, loader)
		local msg = "Executor membatasi ../autoexec/. Loader disimpan di " .. backupPath .. " & disalin ke clipboard — tempel 1x ke menu Autoexec executor!"
		F.pushLog(msg)
		if UI.cfgStatusLbl then UI.cfgStatusLbl.Text = msg end
		if showToast then F.notify("Auto-Exec (Salin ke Executor)", msg, 6) end
		return false, msg
	end
end

function F.removeAutoExec(showToast)
	C.autoExecEnabled = false
	F.saveConfig()
	if UI.toggles and UI.toggles.autoExecEnabled then pcall(UI.toggles.autoExecEnabled) end
	for _, cand in ipairs({ "../autoexec/" .. AUTOEXEC_FILENAME, "autoexec/" .. AUTOEXEC_FILENAME, STORAGE_FOLDER .. "/" .. AUTOEXEC_FILENAME }) do
		if delfile then
			pcall(delfile, cand)
		elseif writefile then
			pcall(writefile, cand, "-- FlopAI AutoExec disabled\n")
		end
	end
	local msg = "Auto-Execute Permanen dinonaktifkan & loader dibersihkan."
	F.pushLog(msg)
	if UI.cfgStatusLbl then UI.cfgStatusLbl.Text = msg end
	if showToast then F.notify("Auto-Exec Dihapus", msg, 4) end
end

------------------- DISCORD WEBHOOK ("Trading Notifier") -------------------
function F.sendDiscord(title, description, colorDec, fields)
	if not C.webhookEnabled then return false, "Webhook mati" end
	local url = F.trim(C.webhookUrl)
	if url == "" then return false, "Webhook URL kosong" end
	local req = F.getHttpRequest()
	if not req then return false, "Executor tidak support request()" end

	local tag = C.paperTrade and "[LATIHAN] " or ""
	local payload = S.HttpService:JSONEncode({
		username = F.trim(C.webhookName) ~= "" and F.trim(C.webhookName) or "Trading Notifier",
		embeds = {{
			title = tag .. tostring(title),
			description = tostring(description),
			color = colorDec or 5763719,
			fields = fields,
			footer = { text = ("FLOP Smart Auto-Trade • %s"):format(S.LocalPlayer.Name) },
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}},
	})
	local ok, res = pcall(req, {
		Url = url, Method = "POST",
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

------------------- WEB MONITOR SYNC 2-ARAH (NEXT.JS + UPSTASH REDIS) -------------------
function F.execRemoteCommand(cmd)
	if type(cmd) ~= "table" or type(cmd.type) ~= "string" then return end
	local cid = tostring(cmd.id or tostring(os.time()))
	local ctype = cmd.type
	local pl = type(cmd.payload) == "table" and cmd.payload or {}
	local okRun, msg = false, "Perintah tidak dikenal"

	local okP, errP = pcall(function()
		if ctype == "TOGGLE_AUTO" then
			C.autoTrade = (pl.enabled ~= nil) and (pl.enabled == true) or (not C.autoTrade)
			F.saveConfig(); if F.syncControls then F.syncControls() end
			okRun = true; msg = "Auto-Trade -> " .. (C.autoTrade and "AKTIF" or "MATI")
		elseif ctype == "SET_PAPER" then
			C.paperTrade = (pl.enabled ~= nil) and (pl.enabled == true) or (not C.paperTrade)
			if C.paperTrade and not ST.paperAkun then F.loadPaper() end
			F.saveConfig(); if F.syncControls then F.syncControls() end
			okRun = true; msg = "Mode -> " .. (C.paperTrade and "LATIHAN" or "AKUN ASLI")
		elseif ctype == "TOGGLE_NO_SELL_LOSS" then
			C.noSellAtLoss = (pl.enabled ~= nil) and (pl.enabled == true) or (not C.noSellAtLoss)
			F.saveConfig(); if F.syncControls then F.syncControls() end
			okRun = true; msg = "Anti-Jual Minus -> " .. (C.noSellAtLoss and "AKTIF" or "MATI")
		elseif ctype == "SCAN_NOW" then
			F.runAutoTrade(true)
			okRun = true; msg = "Scan & Auto-Trade manual dijalankan"
		elseif ctype == "REFRESH_AKUN" then
			local synced = F.refreshAkun(false)
			okRun = synced; msg = synced and "Akun FLOP tersinkron" or tostring(ST.lastSyncErr or "Gagal sync")
		elseif ctype == "PANIC_SELL" then
			F.refreshAkun(true)
			local acc = F.getActiveAccount()
			local sold = 0
			for id, qty in pairs((acc and acc.aset) or {}) do
				if type(qty) == "number" and qty > 0 then
					if F.executeSellUnit(id, qty, true, "Remote Panic Sell", false) then sold += 1 end
					task.wait(0.25)
				end
			end
			okRun = true; msg = "Panic Sell selesai (" .. sold .. " aset dijual)"
		elseif ctype == "SELL_ASSET" then
			local aid = tostring(pl.assetId or "")
			local acc = F.getActiveAccount()
			local qty = (acc and acc.aset and tonumber(acc.aset[aid])) or 0
			if aid ~= "" and qty > 0 then
				local okS, mS = F.executeSellUnit(aid, qty, true, "Remote Web Sell", false)
				okRun = okS; msg = okS and ("Berhasil jual " .. aid) or tostring(mS)
			else
				okRun = false; msg = "Tidak memiliki aset " .. aid
			end
		elseif ctype == "TOP_UP" or ctype == "WITHDRAW" then
			local rp = math.floor(tonumber(pl.amountRp) or 0)
			if rp >= 1000 then
				local okW, mW = F.executeWallet(ctype == "TOP_UP" and "isi" or "tarik", rp)
				okRun = okW; msg = okW and ((ctype == "TOP_UP" and "Top Up +" or "Tarik ") .. F.formatRp(rp)) or tostring(mW)
			else
				okRun = false; msg = "Nominal minimal Rp1.000"
			end
		elseif ctype == "ASK_AI" then
			local aid = tostring(pl.assetId or ST.selectedAsset or "SNDL")
			local v = F.fetchAiSync(aid)
			okRun = v ~= nil; msg = v and ("AI " .. aid .. ": " .. tostring(v.action)) or "Analisa AI gagal/sibuk"
		end
	end)

	if not okP then okRun = false; msg = "Err: " .. tostring(errP):sub(1, 60) end
	F.pushLog(("[WEB CMD] %s -> %s"):format(ctype, msg))
	table.insert(ST.webCmdReceipts, 1, { id = cid, type = ctype, ok = okRun, message = msg, doneAt = os.time() })
	while #ST.webCmdReceipts > 15 do table.remove(ST.webCmdReceipts) end
	if ST.alive then pcall(F.refreshAllUI, false) end
end

function F.pushWebSnapshot()
	if not C.webMonitorEnabled then return false end
	local url = F.trim(C.webMonitorUrl)
	if url == "" then return false end
	local req = F.getHttpRequest()
	if not req then return false end

	local acc = F.getActiveAccount()
	local kpi = F.computeKPIs()
	local ri  = F.computeRankInfo(kpi)

	local holdings = {}
	if acc and type(acc.aset) == "table" then
		for id, qtyRaw in pairs(acc.aset) do
			local qty = tonumber(qtyRaw) or 0
			if qty > 0 then
				local meta = ST.ASET_BY_ID[id] or { id = id, nama = id, jenis = "Aset", sifat = "sedang" }
				local _, sp = F.getBuySellPrice(id)
				local price = sp or F.getAssetPrice(id) or 0
				local val = qty * price
				local modal = (acc.modal and tonumber(acc.modal[id])) or val
				local pnl = val - modal
				local tier = meta.sifat == "liar" and "HIGH" or (meta.sifat == "sedang" and "MED" or "LOW")
				table.insert(holdings, {
					id = id, nama = meta.nama or id, jenis = meta.jenis or "Aset", tier = tier,
					qty = qty, avgModal = qty > 0 and (modal / qty) or 0, price = price,
					value = val, pnlRp = pnl, pnlPct = modal > 0 and (pnl / modal * 100) or 0,
				})
			end
		end
	end

	local market = {}
	for _, a in ipairs(F.getActiveAssets()) do
		local info = ST.analysisById[a.id]
		local aiV  = ST.aiVerdictById[a.id]
		local fwd, fwdConf = F.predictForward(a.id)
		local rawH = ST.hargaMap[a.id] or {}
		local slimH = {}
		local startI = math.max(1, #rawH - 23)
		for i = startI, #rawH do table.insert(slimH, tonumber(rawH[i]) or 0) end
		local tier = a.sifat == "liar" and "HIGH" or (a.sifat == "sedang" and "MED" or "LOW")
		table.insert(market, {
			id = a.id, nama = a.nama or a.id, jenis = a.jenis or "Aset", tier = tier,
			price = (info and info.price) or F.getAssetPrice(a.id) or a.dasar or 0,
			dasar = a.dasar or 0,
			chg12h = (info and info.chg12h) or 0,
			diskonPct = (info and info.diskonPct) or 0,
			score = (info and info.score) or 50,
			confidence = fwdConf or 50,
			signal = (fwd == "NAIK" or fwd == "DROP") and fwd or "HOLD",
			regime = (info and info.regime) or "CHOP",
			signalQuality = (aiV and aiV.signalQuality) or (info and info.signalQuality) or "SEDANG",
			probUp60 = (aiV and aiV.probUp60) or (info and info.probUp60) or 50,
			proj1m = (aiV and aiV.price60s) or (info and info.projPrice1m) or 0,
			proj3m = (aiV and aiV.price3m) or (info and info.projPrice3m) or 0,
			proj5m = (aiV and aiV.price5m) or (info and info.projPrice5m) or 0,
			proj10m = (aiV and aiV.price10m) or (info and info.projPrice10m) or 0,
			range60Low = (aiV and aiV.range60Low) or (info and info.range60Low) or 0,
			range60High = (aiV and aiV.range60High) or (info and info.range60High) or 0,
			entryRp = (aiV and aiV.entryRp) or (info and info.entryRp) or 0,
			tpRp = (aiV and aiV.tpRp) or (info and info.tpRp) or 0,
			reason = (aiV and aiV.reason) or (info and info.humanReason) or "",
			aiModel = aiV and aiV.model or nil,
			aiAction = aiV and aiV.action or nil,
			history = slimH,
		})
	end

	local history = {}
	local rawRiw = (acc and acc.riwayat) or {}
	for i = 1, math.min(25, #rawRiw) do
		local tx = rawRiw[i]
		table.insert(history, { j = tostring(tx.j or "?"), id = tx.id and tostring(tx.id) or nil, rp = tonumber(tx.rp) or 0, q = tonumber(tx.q), h = tonumber(tx.h), t = tonumber(tx.t) or 0 })
	end

	local news = {}
	for i = 1, math.min(12, #ST.beritaList) do
		local b = ST.beritaList[i]
		table.insert(news, { id = tostring(b.id or "?"), a = tonumber(b.a) or 0, p = tonumber(b.p) or 0, alasan = F.getBeritaAlasan(b), n = b.n })
	end

	local sultan = {}
	for i, r in ipairs(ri.board or {}) do
		if i > 10 then break end
		table.insert(sultan, { rank = i, id = r.id or i, nama = tostring(r.nama or "?"), nilai = tonumber(r.nilai) or 0, isMe = (r.id == S.LocalPlayer.UserId) })
	end

	local hrPct, hrN = F.getAi60sHitRate()
	local b = ST.hermesBrain
	local recentLessons = {}
	if b and type(b.lessons) == "table" then
		for i = 1, math.min(8, #b.lessons) do
			local ls = b.lessons[i]
			local txt = type(ls) == "string" and ls or tostring(ls.text or ls.note or ls.lesson or ls.id or "")
			if txt ~= "" then table.insert(recentLessons, txt) end
		end
	end

	local logs = {}
	for i = 1, math.min(40, #ST.activityLogs) do table.insert(logs, ST.activityLogs[i]) end

	local receiptsOut = ST.webCmdReceipts
	ST.webCmdReceipts = {}

	local body = S.HttpService:JSONEncode({
		accountId = tostring(S.LocalPlayer.UserId),
		displayName = S.LocalPlayer.Name,
		userId = S.LocalPlayer.UserId,
		timestamp = os.time(),
		kpi = {
			isSynced = kpi.isSynced, totalVal = kpi.totalVal, saldo = kpi.saldo, dompet = F.getWalletUang(),
			assetVal = kpi.assetVal, pnl12h = kpi.pnl12h, pnl12hPct = kpi.pnl12hPct,
			netProfit = kpi.netProfit, netPct = kpi.netPct, masuk = kpi.masuk,
			posCount = kpi.tradePosCount or kpi.posCount, maxPositions = F.getMaxPositions(),
			sessionDelta = kpi.sessionDelta, sessionWins = ST.sessionWins, sessionLosses = ST.sessionLosses,
			myRank = ri.myRank, top10Gap = ri.top10Gap, top1Gap = ri.top1Gap, top1Name = ri.top1Name,
		},
		bot = {
			autoTrade = C.autoTrade, paperTrade = C.paperTrade, noSellAtLoss = C.noSellAtLoss,
			stylePreset = C.stylePreset, sisaDetik = F.getSisaDetik(), currentJam = ST.currentJam,
			agentThought = ST.agentThought, lastSyncErr = ST.lastSyncErr, scriptVersion = "v6.4",
		},
		holdings = holdings, market = market, history = history, news = news, sultanBoard = sultan,
		hermes = {
			hitRate60s = hrPct, hitTotal = hrN or 0,
			bias60sPct = (b and tonumber(b.bias60sPct)) or 0,
			rangeHits = (b and tonumber(b.rangeHits)) or 0,
			rangeTotal = (b and tonumber(b.rangeTotal)) or 0,
			lessonsCount = (b and b.lessons) and #b.lessons or 0,
			recentLessons = recentLessons,
			marketRegime = tostring(ST.marketBreadth and ST.marketBreadth.regime or "-"),
		},
		logs = logs,
		commandReceipts = #receiptsOut > 0 and receiptsOut or nil,
	})

	local okReq, res = pcall(req, {
		Url = url, Method = "POST",
		Headers = { ["Content-Type"] = "application/json", ["x-bot-key"] = F.trim(C.webMonitorKey) },
		Body = body,
	})
	if okReq and type(res) == "table" then
		local code = tonumber(res.StatusCode or res.status_code) or 0
		if code >= 200 and code < 300 and type(res.Body) == "string" then
			local okD, dec = pcall(function() return S.HttpService:JSONDecode(res.Body) end)
			if okD and type(dec) == "table" and type(dec.commands) == "table" and #dec.commands > 0 then
				task.spawn(function()
					for _, cmd in ipairs(dec.commands) do
						if not ST.alive then break end
						F.execRemoteCommand(cmd)
						task.wait(0.2)
					end
					-- Push ulang cepat supaya bukti eksekusi langsung muncul di web!
					task.wait(0.4)
					if ST.alive then F.scheduleWebSync() end
				end)
			end
			return true
		end
	end
	-- Kembalikan receipts jika push gagal agar tidak hilang
	if #receiptsOut > 0 then
		for _, r in ipairs(receiptsOut) do table.insert(ST.webCmdReceipts, r) end
	end
	return false
end

function F.scheduleWebSync(forceNow)
	if not ST.alive or ST.webSyncBusy or not C.webMonitorEnabled or F.trim(C.webMonitorUrl) == "" then return end
	local now = os.clock()
	-- Debounce minimal 5 detik agar multi-buy tidak spam bertubi-tubi ke Vercel/Upstash
	if forceNow and (now - (ST.lastWebPushClock or 0)) < 5 then return end
	ST.webSyncBusy = true
	ST.lastWebPushClock = now
	ST.lastWebSyncTs = now
	task.spawn(function()
		pcall(F.pushWebSnapshot)
		ST.webSyncBusy = false
	end)
end

------------------- MARKET READER, KPI & RANK TRACKER -------------------
function F.initGameRefs()
	-- Ambil Remote & Peringkat DULU (non-blocking, tidak boleh tertahan require() di executor mobile!)
	pcall(function()
		local rem = S.ReplicatedStorage:FindFirstChild("Remotes")
		if rem then
			ST.FlopRemote       = rem:FindFirstChild("Flop")
			ST.HpRemote         = rem:FindFirstChild("Hp")
			ST.FlopBeritaRemote = rem:FindFirstChild("FlopBerita")
		end
	end)
	pcall(function()
		local pr = S.ReplicatedStorage:FindFirstChild("Peringkat")
		if pr then ST.PeringkatTrader = pr:FindFirstChild("Trader") end
	end)
end

function F.getBeritaAlasan(b)
	if type(b) ~= "table" then return "" end
	if ST.BeritaData and type(ST.BeritaData.alasan) == "function" then
		local ok, s = pcall(ST.BeritaData.alasan, b)
		if ok and type(s) == "string" and s ~= "" then return s end
	end
	local entry = ST.FALLBACK_BERITA[b.id]
	local arr = entry and entry[(b.a or 0) > 0 and "naik" or "turun"]
	if type(arr) == "table" and #arr > 0 then
		return arr[((tonumber(b.n) or 0) % #arr) + 1] or ""
	end
	return ""
end

-- Muat modul opsional PasarData/BeritaData di thread terpisah agar jika require() hang di executor mobile, script TIDAK ikut macet!
function F.loadOptionalModulesAsync()
	task.spawn(function()
		local loadedAny = false
		pcall(function()
			local m = S.ReplicatedStorage:FindFirstChild("PasarData")
			if m then
				local ok, mod = pcall(require, m)
				if ok and type(mod) == "table" then
					ST.PasarData = mod
					if type(mod.ASET) == "table" and #mod.ASET > 0 then
						ST.ASET_LIST = mod.ASET; ST.ASET_BY_ID = {}
						for _, a in ipairs(ST.ASET_LIST) do ST.ASET_BY_ID[a.id] = a end
					end
					loadedAny = true
				end
			end
		end)
		pcall(function()
			local m = S.ReplicatedStorage:FindFirstChild("BeritaData")
			if m then local ok, mod = pcall(require, m); if ok and type(mod) == "table" then ST.BeritaData = mod; loadedAny = true end end
		end)
		if loadedAny and ST.alive then
			pcall(function()
				F.readMarketSnapshot()
				F.evaluateAll(false)
				F.refreshAllUI(true)
			end)
		end
	end)
end

-- Jahit histori live 49 tick server menjadi Ring Buffer hingga 180 tick agar S/R & rezim jangka panjang terbaca!
function F.stitchExtendedHistory(id, hist, jam)
	if type(hist) ~= "table" or #hist < 2 then return end
	local ext = ST.extHistMap[id]
	local j = tonumber(jam) or 0
	if not ext or type(ext.prices) ~= "table" or #ext.prices < 2 or j < (ext.lastJam or 0) or (j - (ext.lastJam or 0)) >= #hist then
		local copy = {}
		for i = 1, #hist do copy[i] = hist[i] end
		ST.extHistMap[id] = { lastJam = j, prices = copy }
		return
	end
	local delta = j - ext.lastJam
	if delta > 0 then
		local startIdx = math.max(1, #hist - delta + 1)
		for i = startIdx, #hist do
			table.insert(ext.prices, hist[i])
		end
		while #ext.prices > 180 do table.remove(ext.prices, 1) end
		ext.lastJam = j
	else
		ext.prices[#ext.prices] = hist[#hist]
	end
end

function F.getChartHist(id)
	local ext = ST.extHistMap[id]
	if ext and type(ext.prices) == "table" and #ext.prices >= 5 then return ext.prices end
	return ST.hargaMap[id]
end

function F.readMarketSnapshot()
	local raw = S.ReplicatedStorage:GetAttribute("FlopHarga")
	local jam = S.ReplicatedStorage:GetAttribute("FlopJam")
	if type(raw) == "string" and raw ~= ST.rawHargaCache then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
		if ok and type(dec) == "table" then ST.hargaMap = dec; ST.rawHargaCache = raw end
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
	for id, hist in pairs(ST.hargaMap) do
		F.stitchExtendedHistory(id, hist, ST.currentJam)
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
		if ok and type(s) == "number" and s == s then
			return math.clamp(math.floor(s), 0, 60)
		end
	end
	local epoch = (ST.PasarData and tonumber(ST.PasarData.EPOCH)) or 1790812800
	local periode = (ST.PasarData and tonumber(ST.PasarData.PERIODE)) or 60
	local okT, now = pcall(function() return workspace:GetServerTimeNow() end)
	if not okT or type(now) ~= "number" then now = os.time() end
	local rem = ((now - epoch) % periode + periode) % periode
	return math.clamp(math.floor(periode - rem), 0, periode)
end

function F.getAssetPrice(id)
	local h = ST.hargaMap[id]
	if type(h) == "table" and #h > 0 and type(h[#h]) == "number" and h[#h] > 0 then
		ST.lastGoodPrices[id] = h[#h]
		return h[#h]
	end
	if ST.PasarData and type(ST.PasarData.harga) == "function" then
		local ok, p = pcall(ST.PasarData.harga, id)
		if ok and type(p) == "number" and p > 0 then
			ST.lastGoodPrices[id] = p
			return p
		end
	end
	if ST.lastGoodPrices[id] and ST.lastGoodPrices[id] > 0 then
		return ST.lastGoodPrices[id]
	end
	local meta = ST.ASET_BY_ID[id]
	return meta and meta.dasar or nil
end

function F.getPrice12hAgo(id)
	local h = ST.hargaMap[id]
	if type(h) == "table" and #h > 0 then return h[1] end
	return F.getAssetPrice(id)
end

function F.applySpread(id, p)
	if not p then return nil, nil end
	local meta = ST.ASET_BY_ID[id]
	if meta and meta.spread then return p * (1 + meta.spread / 2), p * (1 - meta.spread / 2) end
	return p, p
end

function F.getBuySellPrice(id)
	if ST.PasarData and type(ST.PasarData.hargaBeli) == "function" and type(ST.PasarData.hargaJual) == "function" then
		local okB, bp = pcall(ST.PasarData.hargaBeli, id)
		local okS, sp = pcall(ST.PasarData.hargaJual, id)
		if okB and okS and type(bp) == "number" and type(sp) == "number" and bp > 0 and sp > 0 then
			return bp, sp
		end
	end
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
	local acc = F.getActiveAccount()
	local isSynced = C.paperTrade or (acc ~= nil)
	local saldo = (acc and tonumber(acc.saldo)) or 0
	local masuk = (acc and tonumber(acc.masuk)) or 0
	local curV, prevV, pos, tradePos = 0, 0, 0, 0
	if acc and type(acc.aset) == "table" then
		for id, qtyRaw in pairs(acc.aset) do
			local qty = tonumber(qtyRaw) or 0
			if qty > 0 then
				pos += 1
				local meta = ST.ASET_BY_ID[id]
				if not (meta and meta.jenis == "Valas") then tradePos += 1 end
				local _, curSell  = F.getBuySellPrice(id)
				local _, prevSell = F.applySpread(id, F.getPrice12hAgo(id))
				curV  += qty * (curSell or 0)
				prevV += qty * (prevSell or curSell or 0)
			end
		end
	end
	local totalV = saldo + curV
	-- Cocokkan dengan rumus HP > FLOP (hanya timpa jika exactTotal valid & >= saldo)
	if (not C.paperTrade) and acc and ST.PasarData and type(ST.PasarData.nilai) == "function" then
		local okN, exactTotal = pcall(ST.PasarData.nilai, acc)
		if okN and type(exactTotal) == "number" and exactTotal == exactTotal and exactTotal > 0 and exactTotal >= (saldo * 0.99) then
			totalV = exactTotal
			curV = math.max(0, totalV - saldo)
		end
	end
	local pnl12  = curV - prevV
	local netP   = totalV - masuk
	if not C.paperTrade then
		local attrNet = tonumber(S.LocalPlayer:GetAttribute("FlopUntung"))
		if (not acc) or (acc.v ~= nil and acc.v ~= 2) or (totalV <= 0 and attrNet and attrNet ~= 0) then
			if attrNet then netP = attrNet end
		end
	end
	if ST.sessionStartNet == nil and acc then ST.sessionStartNet = netP end
	return {
		isSynced = isSynced,
		totalVal = totalV, saldo = saldo, assetVal = curV,
		pnl12h = pnl12, pnl12hPct = prevV > 0 and (pnl12 / prevV * 100) or 0,
		netProfit = netP, netPct = masuk > 0 and (netP / masuk * 100) or 0,
		posCount = pos, tradePosCount = tradePos, masuk = masuk,
		sessionDelta = ST.sessionStartNet and (netP - ST.sessionStartNet) or 0,
	}
end

function F.readSultanBoard()
	local list, myRank = {}, nil
	if not ST.PeringkatTrader then
		pcall(function()
			local pr = S.ReplicatedStorage:FindFirstChild("Peringkat")
			if pr then ST.PeringkatTrader = pr:FindFirstChild("Trader") end
		end)
	end
	if ST.PeringkatTrader and type(ST.PeringkatTrader.Value) == "string" then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(ST.PeringkatTrader.Value) end)
		if ok and type(dec) == "table" then
			list = dec
			for i, r in ipairs(list) do if r.id == S.LocalPlayer.UserId then myRank = i; break end end
		end
	end
	return list, myRank
end

function F.computeRankInfo(kpi)
	local board, myRank = F.readSultanBoard()
	local r10 = board[math.min(10, #board)]
	local r1  = board[1]
	local top10Val = r10 and (tonumber(r10.nilai) or 0) or 0
	local top1Val  = r1 and (tonumber(r1.nilai) or 0) or 0
	return {
		board = board, myRank = myRank,
		top10Val = top10Val, top10Gap = math.max(0, top10Val - kpi.netProfit),
		top1Val  = top1Val,  top1Gap  = math.max(0, top1Val - kpi.netProfit),
		top1Name = r1 and tostring(r1.nama or "?") or "-",
	}
end

function F.checkRankMilestones(kpi)
	if C.paperTrade then return end
	local ri = F.computeRankInfo(kpi)
	if ri.myRank and C.webhookOnRank then
		if ST.lastKnownRank == nil then
			ST.lastKnownRank = ri.myRank
		elseif ri.myRank < ST.lastKnownRank then
			local oldR = ST.lastKnownRank
			ST.lastKnownRank = ri.myRank
			local msg = ri.myRank == 1 and "SELAMAT! KAMU JADI SULTAN TRADER #1!" or ("NAIK PERINGKAT SULTAN: #" .. oldR .. " -> #" .. ri.myRank)
			F.pushLog(msg)
			F.notify("NAIK PERINGKAT!", msg, 6)
			task.spawn(F.sendDiscord, msg, ("Untung bersih sekarang **%s**!"):format(F.formatRp(kpi.netProfit)), 16766720, {
				{ name = "Peringkat", value = "#" .. ri.myRank, inline = true },
				{ name = "Kurang ke #1", value = F.formatRp(ri.top1Gap), inline = true },
			})
		else
			ST.lastKnownRank = ri.myRank
		end
	end
	if C.reportIntervalMin > 0 and (os.time() - ST.lastReportTs) >= (C.reportIntervalMin * 60) then
		ST.lastReportTs = os.time()
		task.spawn(F.sendDiscord, "LAPORAN UNTUNG SMART AUTO-TRADE", ("Peringkat: **%s** | Gaya: **%s**"):format(ri.myRank and ("#" .. ri.myRank) or "Belum Top 10", F.getStyle().label), 3447003, {
			{ name = "Untung Bersih", value = F.formatRp(kpi.netProfit), inline = true },
			{ name = "Untung Sesi", value = (kpi.sessionDelta >= 0 and "+" or "") .. F.formatRp(kpi.sessionDelta), inline = true },
			{ name = "Kurang Top 10 / #1", value = F.formatRp(ri.top10Gap) .. " / " .. F.formatRp(ri.top1Gap), inline = false },
		})
	end
end

------------------- ANALISA OTOMATIS & PREDIKSI KE DEPAN -------------------
function F.getAssetMem(id)
	if not ST.memory.assets[id] then
		ST.memory.assets[id] = { w = { 1.2, 0.35, 0.45, 0.50, 0.25, 0.0 }, patterns = {}, stats = { total = 0, correct = 0 }, last = nil }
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
					local alasan = F.getBeritaAlasan(b)
					txt = ("%s%.1f%% (%dm lalu) %s"):format(b.a > 0 and "+" or "-", math.abs(b.p or 0), age, alasan)
				end
			end
		end
	end
	return math.clamp(score, -1, 1), txt
end

function F.getAllRecentNews(id, jam, maxCount)
	local list = {}
	for _, b in ipairs(ST.beritaList) do
		if b.id == id then
			local age = jam - (tonumber(b.n) or 0)
			if age >= 0 and age <= 15 then
				list[#list + 1] = ("%s%.1f%% (%dm lalu): %s"):format(b.a > 0 and "+" or "-", math.abs(b.p or 0), age, F.getBeritaAlasan(b))
				if #list >= (maxCount or 3) then break end
			end
		end
	end
	return list
end

-- Cross-Market Breadth (19 aset sekaligus): membaca rezim global PasarMesin2 secara realtime!
function F.computeMarketBreadth()
	local up1, dn1, up3, dn3, up5, dn5, tot = 0, 0, 0, 0, 0, 0, 0
	local s1, s3, s5 = 0, 0, 0
	local sec = { Kripto = { s = 0, n = 0 }, Saham = { s = 0, n = 0 }, Global = { s = 0, n = 0 } }
	for _, a in ipairs(ST.ASET_LIST) do
		if a.jenis ~= "Valas" then
			local h = ST.hargaMap[a.id]
			if type(h) == "table" and #h >= 6 then
				local n = #h
				local p0 = h[n]
				local c1 = h[n - 1] > 0 and ((p0 / h[n - 1] - 1) * 100) or 0
				local c3 = h[n - 3] > 0 and ((p0 / h[n - 3] - 1) * 100) or 0
				local c5 = h[n - 5] > 0 and ((p0 / h[n - 5] - 1) * 100) or 0
				tot += 1; s1 += c1; s3 += c3; s5 += c5
				if c1 > 0.1 then up1 += 1 elseif c1 < -0.1 then dn1 += 1 end
				if c3 > 0.2 then up3 += 1 elseif c3 < -0.2 then dn3 += 1 end
				if c5 > 0.3 then up5 += 1 elseif c5 < -0.3 then dn5 += 1 end
				local bucket = sec[a.jenis]
				if bucket then bucket.s += c3; bucket.n += 1 end
			end
		end
	end
	local avg1 = tot > 0 and (s1 / tot) or 0
	local avg3 = tot > 0 and (s3 / tot) or 0
	local avg5 = tot > 0 and (s5 / tot) or 0
	local reg = "MIXED_CHOP"
	if tot >= 4 then
		if (up3 / tot) >= 0.65 and avg3 >= 0.7 then reg = "BULL_WAVE"
		elseif (dn3 / tot) >= 0.65 and avg3 <= -0.7 then reg = "BEAR_CRASH"
		end
	end
	local kAvg = sec.Kripto.n > 0 and (sec.Kripto.s / sec.Kripto.n) or 0
	local shAvg = sec.Saham.n > 0 and (sec.Saham.s / sec.Saham.n) or 0
	local glAvg = sec.Global.n > 0 and (sec.Global.s / sec.Global.n) or 0
	ST.marketBreadth = {
		regime = reg, up1 = up1, dn1 = dn1, up3 = up3, dn3 = dn3, up5 = up5, dn5 = dn5, total = tot,
		avg1 = avg1, avg3 = avg3, avg5 = avg5,
		sectors = { Kripto = kAvg, Saham = shAvg, Global = glAvg },
		summary = ("%s (%d/%d hijau 3t, avg3t %+.1f%% | Kripto %+.1f%%, Saham %+.1f%%, Global %+.1f%%)"):format(
			reg, up3, tot, avg3, kAvg, shAvg, glAvg
		),
	}
	return ST.marketBreadth
end

-- Hitung Statistik Kuantitatif Eksak (Realized Vol, ACF(1), Support/Resistance, Bollinger %B, Streak) tanpa membebani AI!
function F.computeQuantStats(arr, endIdx, vol)
	local price = arr[endIdx] or 0
	local win = math.min(endIdx - 1, 36)
	local rets = {}
	for i = math.max(2, endIdx - win + 1), endIdx do
		if arr[i - 1] > 0 and arr[i] > 0 then
			rets[#rets + 1] = math.log(arr[i] / arr[i - 1])
		end
	end
	local meanR, varR = 0, 0
	for _, r in ipairs(rets) do meanR += r end
	if #rets > 0 then meanR /= #rets end
	for _, r in ipairs(rets) do varR += (r - meanR) ^ 2 end
	local realVol = #rets > 2 and math.sqrt(varR / (#rets - 1)) or vol
	local volRatio = realVol / math.max(0.002, vol)

	-- Autokorelasi lag-1 (ACF1): >0.14 = trending, <-0.14 = mean-reverting/chop
	local cov, den = 0, 0
	for i = 2, #rets do
		cov += (rets[i] - meanR) * (rets[i - 1] - meanR)
	end
	for i = 1, #rets do den += (rets[i] - meanR) ^ 2 end
	local acf1 = den > 1e-10 and math.clamp(cov / den, -1, 1) or 0

	-- Mean return 5 tick terakhir untuk drift rezim
	local avgRet5, c5n = 0, 0
	for i = math.max(1, #rets - 4), #rets do avgRet5 += rets[i]; c5n += 1 end
	if c5n > 0 then avgRet5 /= c5n end

	-- Bollinger Band %B (20 tick)
	local bbStart = math.max(1, endIdx - 19)
	local bbN = endIdx - bbStart + 1
	local bbMean, bbVar = 0, 0
	for i = bbStart, endIdx do bbMean += arr[i] end
	bbMean /= math.max(1, bbN)
	for i = bbStart, endIdx do bbVar += (arr[i] - bbMean) ^ 2 end
	local bbStd = math.sqrt(bbVar / math.max(1, bbN))
	local bbLo, bbHi = bbMean - 2 * bbStd, bbMean + 2 * bbStd
	local bbPos = (bbHi - bbLo) > 1e-6 and math.clamp((price - bbLo) / (bbHi - bbLo), 0, 1) or 0.5

	-- Swing Support (S1) & Resistance (R1) dari seluruh histori
	local s1, r1 = nil, nil
	local loAll, hiAll = math.huge, -math.huge
	for i = 1, endIdx do
		if arr[i] < loAll then loAll = arr[i] end
		if arr[i] > hiAll then hiAll = arr[i] end
		if i > 1 and i < endIdx then
			if arr[i] <= arr[i - 1] and arr[i] <= arr[i + 1] and arr[i] <= price then
				if not s1 or arr[i] > s1 then s1 = arr[i] end
			end
			if arr[i] >= arr[i - 1] and arr[i] >= arr[i + 1] and arr[i] >= price then
				if not r1 or arr[i] < r1 then r1 = arr[i] end
			end
		end
	end
	s1 = s1 or loAll
	r1 = r1 or hiAll

	-- Streak candle berturut-turut (+3 = 3 hijau, -4 = 4 merah)
	local streak = 0
	for i = endIdx, 2, -1 do
		local d = arr[i] - arr[i - 1]
		if d > 0 then
			if streak < 0 then break end
			streak += 1
		elseif d < 0 then
			if streak > 0 then break end
			streak -= 1
		else
			break
		end
	end

	return {
		realVol = realVol, volRatio = volRatio, acf1 = acf1, avgRet5 = avgRet5,
		bbPos = bbPos, s1 = s1, r1 = r1,
		distS1Pct = price > 0 and ((price / math.max(1e-6, s1) - 1) * 100) or 0,
		distR1Pct = price > 0 and ((r1 / price - 1) * 100) or 0,
		streak = streak, ema20 = calcEMA(arr, 20, endIdx),
		rsi7 = calcRSI(arr, 7, endIdx), rsi14 = calcRSI(arr, 14, endIdx),
		histLen = endIdx,
	}
end

function F.makeHumanReason(a, price, dasar, zScore, rsi, chg1t, act, newsTxt)
	local diffPct = dasar > 0 and ((price / dasar - 1) * 100) or 0
	if a.jenis == "Valas" then
		return "Valas USD ada selisih beli/jual 2.5%, kurang cocok untuk kejar untung cepat."
	end
	if act == "BUY" then
		if diffPct <= -6 then
			return ("Harga diskon %.1f%% di bawah normal — peluang mantul naik tinggi!"):format(math.abs(diffPct))
		elseif newsTxt and newsTxt:sub(1, 1) == "-" then
			return "Baru ada berita anjlok — momen bagus beli murah tunggu pantulan naik."
		elseif rsi <= 36 then
			return "Harga sudah turun berturut-turut, sinyal kuat segera berbalik naik."
		end
		return "Tren sedang naik kuat dan berpeluang besar lanjut untung."
	elseif act == "SELL" then
		if diffPct >= 6 then
			return ("Harga sudah mahal (+%.1f%% di atas normal) — prediksi ke depan rawan DROP!"):format(diffPct)
		elseif rsi >= 66 or chg1t < -0.8 then
			return "Tenaga naik mulai habis & mulai berbalik turun — cocok amankan untung!"
		end
		return "Prediksi ke depan cenderung turun/drop, lebih aman kunci untung sekarang."
	end
	return ("Harga %+.1f%% dari normal — pergerakan masih datar (HOLD), tunggu sinyal kuat."):format(diffPct)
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
	local lo3 = price
	for i = math.max(1, endIdx - 3), endIdx do
		if hist[i] < lo3 then lo3 = hist[i] end
	end

	local rangeSpan = math.max(hi12 - lo12, price * 0.005, 1e-6)
	local rangePos  = math.clamp((price - lo12) / rangeSpan, 0, 1)

	local toDasarPct = price > 0 and ((dasar / price - 1) * 100) or 0
	local expectedEdge = math.max(toDasarPct * 0.6, 0) + (vol * 100 * math.max(0, -zScore) * 0.85)
	local chg1t = (endIdx > 1 and hist[endIdx - 1] > 0) and ((price / hist[endIdx - 1] - 1) * 100) or 0
	local velPrev = (endIdx > 2 and hist[endIdx - 2] > 0) and ((hist[endIdx - 1] / hist[endIdx - 2] - 1) * 100) or chg1t
	local accel = chg1t - velPrev
	local chg3t = (endIdx > 3 and hist[endIdx - 3] > 0) and ((price / hist[endIdx - 3] - 1) * 100) or chg1t

	-- Anti-Falling-Knife & Deteksi Titik Terendah (Pivot Low siap mantul meroket!)
	local isFallingKnife = (chg1t < -1.8 and accel < -0.3) or (chg1t < -3.0)
	local diskonPct = dasar > 0 and ((1 - price / dasar) * 100) or 0
	local isBottomRebound = (not isFallingKnife)
		and (rangePos <= 0.28 or diskonPct >= 8.0)
		and (diskonPct >= 4.5 or zScore <= -1.0 or (newsTxt and newsTxt:sub(1, 1) == "-"))
		and (accel > 0 or chg1t >= -0.45 or rsi10 <= 38 or price > lo3 * 1.001)

	-- Quant Telemetry v5.3 (dari Extended Ring Buffer hingga 180t bila evaluasi live)
	local qSrc = (endIdx == #hist) and (F.getChartHist(id) or hist) or hist
	local qs = F.computeQuantStats(qSrc, (endIdx == #hist) and #qSrc or endIdx, vol)
	local chg5t = (#qSrc > 5 and qSrc[#qSrc - 5] > 0) and ((price / qSrc[#qSrc - 5] - 1) * 100) or chg3t
	-- Jalur Grafik Tinggi-Rendah 12J: deteksi pantulan zona bawah (rangePos <= 30% atau dekat S1), BERLAKU walau harga > dasar!
	local isChartLowBounce = (not isFallingKnife)
		and (rangePos <= 0.30 or (qs.distS1Pct or 99) <= 2.2)
		and (accel > 0 or chg1t >= -0.35 or (qs.rsi7 or rsi10) <= 38 or price > lo3 * 1.001)
		and (hi12 > lo12 * 1.015)
	local regime = "RANDOM_CHOP"
	if isFallingKnife or (qs.volRatio >= 1.55 and chg3t <= -3.0) then regime = "SHOCK_DOWN"
	elseif qs.volRatio >= 1.55 and chg3t >= 3.0 then regime = "SHOCK_UP"
	elseif ema3 > ema10 and ema10 > qs.ema20 and (qs.acf1 >= 0.10 or chg5t >= 2.5) then regime = "TRENDING_UP"
	elseif ema3 < ema10 and ema10 < qs.ema20 and (qs.acf1 >= 0.10 or chg5t <= -2.5) then regime = "TRENDING_DOWN"
	elseif math.abs(zScore) >= 1.35 or qs.acf1 <= -0.16 then regime = "MEAN_REVERT"
	end

	-- Proyeksi Matematis Jujur v5.3: Pure OU Mean-Reversion + Regime-Gated Drift (hanya jika ACF > 0.12) + Kalibrasi Bias Hermes!
	local trendDrift = (qs.acf1 > 0.12) and math.clamp(qs.avgRet5 * math.min(qs.acf1, 0.45), -vol * 0.6, vol * 0.6) or 0
	local biasCorr = ST.hermesBrain and math.clamp((ST.hermesBrain.bias60sPct or 0) / 100, -0.02, 0.02) * 0.45 or 0
	local function projK(k)
		local ouLog = xLog * ((1 - tarik) ^ k)
		local pK = dasar * math.exp(ouLog + trendDrift * math.min(k, 4) * 0.55 + biasCorr)
		return pK, price > 0 and ((pK / price - 1) * 100) or 0
	end
	local projP1, fc1m = projK(1)
	local projP3, fc3m = projK(3)
	local projP5, fc5m = projK(5)
	local projP10, fc10m = projK(10)
	local effVol = math.max(qs.realVol, vol)
	local range60Low = math.max(0.01, projP1 * math.exp(-effVol * 0.85))
	local range60High = projP1 * math.exp(effVol * 0.85)
	local snr5m = math.abs(fc5m) / math.max(0.5, effVol * 100 * math.sqrt(5) * 0.5)
	local signalQuality = "NOISE_SKIP"
	if isBottomRebound or math.abs(zScore) >= 1.45 or snr5m >= 0.70 or regime == "TRENDING_UP" or regime == "SHOCK_DOWN" then
		signalQuality = "KUAT"
	elseif math.abs(zScore) >= 0.85 or snr5m >= 0.35 or regime == "MEAN_REVERT" or regime == "TRENDING_DOWN" then
		signalQuality = "SEDANG"
	end
	local entryRp = isBottomRebound and price or math.min(price, math.max(qs.s1 * 1.008, lo12 * 1.015, dasar * 0.94))
	local tpRp = math.max(projP10, qs.r1 * 0.99, price * 1.04, dasar * 1.02)

	local fcTag = "DATAR"
	if isFallingKnife then fcTag = "PISAU JATUH"
	elseif isBottomRebound and fc5m >= 1.5 then fcTag = "DASAR->MEROKET"
	elseif fc5m >= 2.5 or fc10m >= 4.5 then fcTag = "CALON MEROKET"
	elseif fc5m >= 0.8 then fcTag = "NAIK"
	elseif fc5m <= -1.8 or (rangePos >= 0.82 and chg1t < -0.6) then fcTag = "RAWAN DROP"
	end

	return {
		vec = { f_ou, f_mom, f_rsi, f_pat, f_news, 1.0 },
		price = price, dasar = dasar, vol = vol, tarik = tarik, zScore = zScore, rsi = rsi10, ema3 = ema3, ema10 = ema10,
		patKey = patKey, hi12 = hi12, lo12 = lo12, lo3 = lo3, rangePos = rangePos,
		newsText = newsTxt, expectedEdge = expectedEdge, diskonPct = diskonPct,
		chg12h = (hist[1] and hist[1] > 0) and ((price / hist[1] - 1) * 100) or 0,
		chg1t = chg1t, chg3t = chg3t, chg5t = chg5t, accel = accel,
		isFallingKnife = isFallingKnife, isBottomRebound = isBottomRebound, isChartLowBounce = isChartLowBounce,
		forecast1m = fc1m, forecast3m = fc3m, forecast5m = fc5m, forecast10m = fc10m,
		projPrice1m = projP1, projPrice3m = projP3, projPrice5m = projP5, projPrice10m = projP10,
		range60Low = range60Low, range60High = range60High, snr5m = snr5m,
		regime = regime, signalQuality = signalQuality, qs = qs,
		entryRp = entryRp, tpRp = tpRp, forecastTag = fcTag,
	}
end

function F.predictFeat(mem, feat)
	local z = 0
	for i = 1, 6 do z += (mem.w[i] or 0) * (feat.vec[i] or 0) end
	local pUp = sigmoid(z)
	local dir, act = "HOLD", "HOLD"
	if pUp >= 0.55 then
		dir = "NAIK"; act = pUp >= 0.60 and "BUY" or "HOLD"
	elseif pUp <= 0.45 then
		dir = "DROP"; act = pUp <= 0.40 and "SELL" or "HOLD"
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
	if dir == "NAIK" or dir == "DROP" then
		mem.stats.total += 1
		if (dir == "NAIK" and y == 1) or (dir == "DROP" and y == 0) then mem.stats.correct += 1 end
	end
	local err = y - pUp
	for i = 1, 6 do
		local wi = mem.w[i] or 0
		mem.w[i] = math.clamp(wi + 0.08 * (err * (vec[i] or 0) - 0.005 * wi), -3.5, 3.5)
	end
	return true
end

-- Prediksi arah ke depan (ignoreAi=true -> 100% Pure FLOP Physics untuk Auto-Trade; false -> tampilkan AI manual di UI)
function F.predictForward(id, ignoreAi)
	local qI = ST.analysisById[id]
	if not qI then return "HOLD", 50, "Data belum siap" end
	local aiV = (not ignoreAi) and ST.aiVerdictById[id] or nil

	-- AI 9Router hanya dipakai untuk tampilan manual UI (bukan penghambat Auto-Trade!)
	if aiV and aiV.jam and (ST.currentJam - aiV.jam) <= 2 then
		if (aiV.action == "SELL" or aiV.forecast5m == "DROP") and aiV.confidence >= 62 then
			return "DROP", aiV.confidence, "AI 9Router prediksi DROP: " .. aiV.reason
		elseif (aiV.action == "BUY" or aiV.forecast5m == "MEROKET" or aiV.isBottom) and aiV.confidence >= 62 then
			return "NAIK", aiV.confidence, "AI 9Router prediksi " .. (aiV.forecast5m or "NAIK") .. ": " .. aiV.reason
		end
	end

	-- Skor prediksi cepat + proyeksi 5-10 menit (OU Mean-Reversion + Range 12J + Velocity/Accel + RSI)
	local dropRisk = 0
	if qI.direction == "DROP" then dropRisk += 2 end
	if qI.zScore >= 0.9 then dropRisk += 2 elseif qI.zScore >= 0.45 then dropRisk += 1 end
	if (qI.rangePos or 0.5) >= 0.82 then dropRisk += 2 end
	if (qI.forecast5m or 0) <= -1.8 then dropRisk += 2 end
	if qI.rsi >= 66 then dropRisk += 1 end
	if qI.chg1t < -0.5 then dropRisk += 2 end
	if qI.ema3 < qI.ema10 then dropRisk += 1 end

	local upPower = 0
	if qI.direction == "NAIK" then upPower += 2 end
	if qI.isBottomRebound then upPower += 3 end
	if (qI.forecast5m or 0) >= 2.0 then upPower += 2 elseif (qI.forecast5m or 0) >= 0.8 then upPower += 1 end
	if qI.zScore <= -0.7 then upPower += 2 elseif qI.zScore <= -0.2 then upPower += 1 end
	if qI.chg1t > 0.5 and qI.chg3t > 0.8 then upPower += 2 end
	if qI.ema3 > qI.ema10 and qI.rsi < 72 then upPower += 1 end

	if dropRisk >= upPower + 2 then
		return "DROP", math.clamp(55 + dropRisk * 5, 55, 96), ("Prediksi akan DROP (+5m: %+.1f%%)"):format(qI.forecast5m or 0)
	elseif upPower >= dropRisk + 2 then
		return "NAIK", math.clamp(55 + upPower * 5, 55, 96), ("Prediksi %s (+5m: %+.1f%%, +10m: %+.1f%%)"):format(qI.forecastTag or "NAIK", qI.forecast5m or 0, qI.forecast10m or 0)
	end
	return "HOLD", 55, ("Prediksi DATAR (+5m: %+.1f%%)"):format(qI.forecast5m or 0)
end

function F.evaluateAll(isNewTick)
	F.computeMarketBreadth()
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

			local ft = F.extractFeatures(a.id, hist, #hist, ST.currentJam, mem)
			local pUp, dir, act, conf = F.predictFeat(mem, ft)
			if not mem.last or mem.last.jam ~= ST.currentJam then
				mem.last = { jam = ST.currentJam, price = curP, vec = ft.vec, pUp = pUp, dir = dir, patKey = ft.patKey }
			end

			local wr = mem.stats.total > 0 and (mem.stats.correct / mem.stats.total * 100) or 0
			-- Prioritas Tier Risiko: HIGH RISK (liar) > MEDIUM (sedang) > LOW (stabil) + bonus Bottom Sniper & Proyeksi +5m!
			local riskBonus = a.sifat == "liar" and 18 or (a.sifat == "sedang" and 8 or 0)
			local bottomBonus = ft.isBottomRebound and 16 or (ft.isFallingKnife and -20 or 0)
			local score = conf + riskBonus + bottomBonus + math.max(0, -ft.zScore * 14) + math.clamp((ft.forecast5m or 0) * 3.5, -10, 22) + math.min(20, ft.expectedEdge * 1.2)
			ST.analysisById[a.id] = {
				id = a.id, nama = a.nama, jenis = a.jenis, sifat = a.sifat, dasar = ft.dasar, vol = ft.vol, tarik = ft.tarik,
				price = curP, chg12h = ft.chg12h, chg1t = ft.chg1t, chg3t = ft.chg3t, chg5t = ft.chg5t, accel = ft.accel,
				hi12 = ft.hi12, lo12 = ft.lo12, lo3 = ft.lo3, rangePos = ft.rangePos,
				ema3 = ft.ema3, ema10 = ft.ema10,
				diskonPct = ft.diskonPct, zScore = ft.zScore, rsi = ft.rsi, newsText = ft.newsText,
				expectedEdge = ft.expectedEdge, score = score,
				isFallingKnife = ft.isFallingKnife, isBottomRebound = ft.isBottomRebound, isChartLowBounce = ft.isChartLowBounce,
				forecast1m = ft.forecast1m, forecast3m = ft.forecast3m, forecast5m = ft.forecast5m, forecast10m = ft.forecast10m,
				projPrice1m = ft.projPrice1m, projPrice3m = ft.projPrice3m, projPrice5m = ft.projPrice5m, projPrice10m = ft.projPrice10m,
				range60Low = ft.range60Low, range60High = ft.range60High, snr5m = ft.snr5m,
				regime = ft.regime, signalQuality = ft.signalQuality, qs = ft.qs,
				entryRp = ft.entryRp, tpRp = ft.tpRp, forecastTag = ft.forecastTag,
				direction = dir, action = act, confidence = conf, winrate = wr,
				humanReason = F.makeHumanReason(a, curP, ft.dasar, ft.zScore, ft.rsi, ft.chg1t, act, ft.newsText),
			}
		end
	end
	if isNewTick and F.gradePending60sSignals() then dirty = true end
	if dirty then F.saveMemory() end
end

-- Auto-Hitung Akurasi Sinyal 60 Detik (Hit Rate Tracker Realtime)
function F.getAi60sHitRate()
	local st60 = ST.memory.ai60sStats
	if type(st60) ~= "table" or (st60.total or 0) <= 0 then return nil, 0, 0 end
	local pct = (st60.correct / st60.total) * 100
	local mae = (st60.maePctSum or 0) / st60.total
	return pct, st60.total, mae
end

function F.gradePending60sSignals()
	local graded = false
	local st60 = ST.memory.ai60sStats
	if type(st60) ~= "table" then st60 = { total = 0, correct = 0, maePctSum = 0 }; ST.memory.ai60sStats = st60 end
	for id, rec in pairs(ST.aiPending60s) do
		if ST.currentJam > (rec.jam or 0) then
			local curP = F.getAssetPrice(id)
			if curP and curP > 0 and rec.basePrice and rec.basePrice > 0 then
				local chgPct = (curP / rec.basePrice - 1) * 100
				local predPct = rec.predPrice and rec.predPrice > 0 and ((rec.predPrice / rec.basePrice - 1) * 100) or 0
				local actDir = chgPct > 0.15 and "NAIK" or (chgPct < -0.15 and "DROP" or "DATAR")
				local hit = (rec.predDir == actDir)
					or (rec.predDir == "NAIK" and curP > rec.basePrice)
					or (rec.predDir == "DROP" and curP < rec.basePrice)
					or (rec.predDir == "DATAR" and math.abs(chgPct) <= 0.7)
				local inRange = (rec.rangeLo and rec.rangeHi) and (curP >= rec.rangeLo and curP <= rec.rangeHi) or nil
				local errPct = rec.predPrice and rec.predPrice > 0 and (math.abs(curP - rec.predPrice) / curP * 100) or 0
				st60.total = (st60.total or 0) + 1
				if hit then st60.correct = (st60.correct or 0) + 1 end
				st60.maePctSum = (st60.maePctSum or 0) + errPct
				local accPct = (st60.correct / st60.total) * 100
				F.recordGradeToBrain(id, rec.regime, hit, inRange, rec.predDir, rec.predPrice, curP, predPct, chgPct)
				F.pushLog(("Cek 60d %s: %s (Rng:%s) | Pred %s %s vs Aktual %s | Akurasi %.0f%%"):format(
					id, hit and "TEPAT" or "MELESET", inRange == true and "OK" or (inRange == false and "OUT" or "-"),
					rec.predDir, F.formatRp(rec.predPrice or curP), F.formatRp(curP), accPct
				))
				graded = true
			end
			ST.aiPending60s[id] = nil
		end
	end
	return graded
end

-- Pagar Anti-Halusinasi Harga Rupiah AI (clamp ketat sesuai volatilitas asli aset FLOP!)
function F.clampAiPrice(rawVal, refPrice, maxPct, fallbackPrice)
	local n = tonumber(rawVal)
	if not n or n ~= n or n <= 0 or not refPrice or refPrice <= 0 then
		return fallbackPrice or refPrice or 0
	end
	local lo = refPrice * math.max(0.25, 1 - maxPct)
	local hi = refPrice * (1 + maxPct)
	local clamped = math.clamp(n, lo, hi)
	return clamped >= 100 and math.floor(clamped + 0.5) or (math.floor(clamped * 100 + 0.5) / 100)
end

------------------- 9ROUTER AI CLIENT v5.3 (QUANT TELEMETRY + HERMES MEMORY + HARD CONSISTENCY GATE) -------------------
function F.query9Router(assetId, intentLabel)
	local req = F.getHttpRequest()
	if not req then return nil, "Executor tidak support request()" end
	if F.trim(C.apiKey) == "" then return nil, "Isi API Key dulu di tab Pengaturan" end
	local info = ST.analysisById[assetId]
	local hist = F.getChartHist(assetId) or ST.hargaMap[assetId] or {}
	if not info then return nil, "Data harga belum siap" end

	-- Poin 1: Helper angka murni 100% (TANPA singkatan Rp/K/Jt/M/T agar AI tidak pernah salah skala!)
	local function rawNum(v)
		local n = tonumber(v) or 0
		if n ~= n then return "0" end
		local a = math.abs(n)
		if a >= 100 or a == 0 then return string.format("%.0f", n) end
		return string.format("%.2f", n)
	end

	-- Format 24 candle terakhir sebagai AngkaMurni(%Δ) agar AI baca tren penuh tanpa salah hitung!
	local candles = {}
	local cStart = math.max(2, #hist - 23)
	for i = cStart, #hist do
		local pPrev, pCur = hist[i - 1], hist[i]
		local dPct = (pPrev and pPrev > 0) and ((pCur / pPrev - 1) * 100) or 0
		candles[#candles + 1] = ("%s(%+.1f%%)"):format(rawNum(pCur), dPct)
	end

	local acc   = F.getActiveAccount()
	local kpi   = F.computeKPIs()
	local fee   = F.getFeeRate()
	local owned = (acc and acc.aset and tonumber(acc.aset[assetId])) or 0
	local modal = (acc and acc.modal and tonumber(acc.modal[assetId])) or 0
	local avgModal = owned > 0 and (modal / owned) or 0
	local buyP, sellP = F.getBuySellPrice(assetId)
	local netVal = owned * (sellP or info.price) * (1 - fee)
	local pnlRp  = owned > 0 and (netVal - modal) or 0
	local pnlPct = (owned > 0 and modal > 0) and ((netVal / modal - 1) * 100) or 0
	local dropAvgPct = avgModal > 0 and ((1 - info.price / avgModal) * 100) or 0
	local dasar = tonumber(info.dasar) or 0
	local posVsNormal = avgModal <= 0 and "BELUM_PUNYA" or (dasar > 0 and avgModal > dasar * 1.03 and "DI_ATAS_NORMAL" or "DI_BAWAH_NORMAL")
	local tierTag = F.getRiskTier(info.sifat) == 3 and "HIGH" or (F.getRiskTier(info.sifat) == 2 and "MED" or "LOW")
	local intent = tostring(intentLabel or (owned > 0 and (pnlRp > 0 and "KawalProfit" or "CekAvgDown") or "BeliBaru"))

	local vol = math.max(0.005, info.vol or 0.025)
	local qs = info.qs or {}
	local effVol = math.max(vol, qs.realVol or vol)
	local newsList = F.getAllRecentNews(assetId, ST.currentJam, 3)
	local hermesCtx = F.getHermesPromptContext(assetId, info.regime)

	local sysPrompt = "Kamu Quant Analyst FLOP Roblox + Hermes Long-Learner. Aturan WAJIB ANTI-HALUSINASI: (1) Analisa rezim, struktur S1/R1, spread/fee, dan bukti angka DULU sebelum mengeluarkan angka Rupiah; (2) SEMUA harga input dan output JSON WAJIB angka murni penuh (integer/float Rupiah persis — DILARANG pakai singkatan K/Jt/M/T/Rp); (3) Jangan memaksa arah NAIK/DROP jika pasar RANDOM_CHOP atau sinyal lemah — isi signal_quality=NOISE_SKIP & next_60s_dir=DATAR & action=HOLD; (4) Berita FLOP bersifat reaktif (muncul SETELAH lonjakan/anjlok), bukan jaminan langsung mantul; (5) next_60s_dir WAJIB konsisten dengan price_60s dan prob_up_60s; (6) Jangan BUY saat SHOCK_DOWN / pisau jatuh; (7) Jika AntiJualMinus=AKTIF dan NetPnL<=0, DILARANG action=SELL — pilih HOLD atau BUY hanya jika pantulan valid untuk Average-Down menurunkan ModalAvg; (8) Fokus agresif pada aset HIGH/MED, hati-hati pada LOW. Balas HANYA 1 objek JSON valid tanpa markdown dengan urutan field: {\"regime\":\"TRENDING_UP|TRENDING_DOWN|MEAN_REVERT|SHOCK_DOWN|SHOCK_UP|RANDOM_CHOP\",\"evidence\":\"2 bukti angka nyata\",\"signal_quality\":\"KUAT|SEDANG|NOISE_SKIP\",\"prob_up_60s\":0-100,\"range_60s_low\":number,\"range_60s_high\":number,\"price_60s\":number,\"price_3m\":number,\"price_5m\":number,\"price_10m\":number,\"entry_rp\":number,\"tp_rp\":number,\"next_60s_dir\":\"NAIK|DROP|DATAR\",\"forecast_5m\":\"MEROKET|NAIK|DATAR|DROP\",\"is_bottom\":true|false,\"action\":\"BUY|SELL|HOLD\",\"confidence\":0-100,\"lesson_note\":\"1 pelajaran singkat pola aset/rezim ini untuk memori jangka panjang\",\"reason\":\"alasan singkat max 16 kata bahasa Indonesia\"}"
	local userPrompt = table.concat({
		("Aset: %s (%s | %s | Tier=%s | Sifat=%s) | VolTeori=%.3f RealVol=%.3f (x%.2f) | Tarik=%.3f | Rezim=%s | ACF1=%+.2f | Streak=%+d"):format(
			info.id, info.nama, info.jenis, tierTag, info.sifat, vol, qs.realVol or vol, qs.volRatio or 1, info.tarik or 0.015,
			info.regime or "RANDOM_CHOP", qs.acf1 or 0, qs.streak or 0
		),
		("Harga Eksekusi (Angka Murni): Now=%s | BuyP=%s | SellP=%s | Fee=%.2f%% | Normal=%s (Diskon %+.1f%%, Z=%+.2f)"):format(
			rawNum(info.price), rawNum(buyP or info.price), rawNum(sellP or info.price), fee * 100,
			rawNum(dasar), info.diskonPct or 0, info.zScore or 0
		),
		("Struktur (%dt): S1=%s (+%.1f%%) | R1=%s (+%.1f%%) | 12J=[%s..%s] Pos=%.0f%%"):format(
			qs.histLen or #hist, rawNum(qs.s1 or info.lo12), qs.distS1Pct or 0, rawNum(qs.r1 or info.hi12), qs.distR1Pct or 0,
			rawNum(info.lo12), rawNum(info.hi12), (info.rangePos or 0.5) * 100
		),
		("Indikator: EMA3=%s EMA10=%s EMA20=%s | RSI7=%.0f RSI14=%.0f | BB%%B=%.0f%% | 1t=%+.2f%% 3t=%+.2f%% 5t=%+.2f%% Accel=%+.2f"):format(
			rawNum(info.ema3 or 0), rawNum(info.ema10 or 0), rawNum(qs.ema20 or 0), qs.rsi7 or info.rsi or 50, qs.rsi14 or info.rsi or 50,
			(qs.bbPos or 0.5) * 100, info.chg1t or 0, info.chg3t or 0, info.chg5t or 0, info.accel or 0
		),
		("Referensi OU Murni (Angka Murni, batas kewajaran): Koridor60d=[%s..%s] | OU +60d=%s | +3m=%s | +5m=%s | +10m=%s | SNR5m=%.2f (%s)"):format(
			rawNum(info.range60Low or info.price), rawNum(info.range60High or info.price),
			rawNum(info.projPrice1m or info.price), rawNum(info.projPrice3m or info.price),
			rawNum(info.projPrice5m or info.price), rawNum(info.projPrice10m or info.price),
			info.snr5m or 0, info.signalQuality or "SEDANG"
		),
		("Breadth Pasar 19 Aset: " .. tostring(ST.marketBreadth.summary or "-")),
		("Berita Reaktif: " .. (#newsList > 0 and table.concat(newsList, " ; ") or "tidak ada")),
		("Posisi Kita: Status=%s | Qty=%s | ModalAvg=%s (TurunDrAvg=%+.1f%%) | NetVal=%s | NetPnL=%s (%+.1f%%) | KasSiap=%s"):format(
			posVsNormal, rawNum(owned), rawNum(avgModal), dropAvgPct, rawNum(netVal), rawNum(pnlRp), pnlPct, rawNum(kpi.saldo or 0)
		),
		("Aturan Bot: TujuanAnalisa=%s | AntiJualMinus=%s | MinProfitTarget=%s | Slot=%d/%d"):format(
			intent, C.noSellAtLoss and "AKTIF" or "MATI", rawNum(C.minProfitRp or 0), kpi.posCount or 0, F.getMaxPositions()
		),
		("24 Candle Terakhir Harga(%%Δ): [%s]"):format(table.concat(candles, ", ")),
		hermesCtx,
	}, "\n")

	-- Helper ekstrak JSON paling akhir yang valid (tahan terhadap blok <think>...</think> atau teks reasoning!)
	local function extractValidJson(rawTxt)
		if type(rawTxt) ~= "string" or rawTxt == "" then return nil end
		local cleaned = rawTxt:gsub("<think>.-</think>", ""):gsub("```json", ""):gsub("```", "")
		local bestTbl = nil
		for block in cleaned:gmatch("(%b{})") do
			local okP, t = pcall(function() return S.HttpService:JSONDecode(block) end)
			if okP and type(t) == "table" and (t.action or t.price_60s or t.next_60s_dir) then
				bestTbl = t
			end
		end
		return bestTbl
	end

	local url = F.trim(C.baseUrl):gsub("/+$", "") .. "/chat/completions"
	local lastErr = "Semua model AI gagal"

	for idx, mRaw in ipairs(C.models) do
		local mName = F.trim(mRaw)
		if mName ~= "" then
			-- Poin 3: TANPA batas max_tokens (unlimited/full context model) agar model thinking/combo tidak terpotong!
			local body = S.HttpService:JSONEncode({
				model = mName,
				temperature = 0.12,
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
					local msgObj = okJ and dec and dec.choices and dec.choices[1] and dec.choices[1].message
					local content = msgObj and (msgObj.content or msgObj.reasoning_content or "")
					local tbl = extractValidJson(content)
					if tbl then
						local act = tostring(tbl.action or "HOLD"):upper()
						if act ~= "BUY" and act ~= "SELL" and act ~= "HOLD" then act = "HOLD" end
						local aiReg = tostring(tbl.regime or info.regime or "RANDOM_CHOP"):upper()
						local sigQual = tostring(tbl.signal_quality or info.signalQuality or "SEDANG"):upper()
						if sigQual ~= "KUAT" and sigQual ~= "SEDANG" and sigQual ~= "NOISE_SKIP" then sigQual = "SEDANG" end
						local probUp60 = math.clamp(math.floor(tonumber(tbl.prob_up_60s) or 50), 5, 95)
						local conf = math.clamp(math.floor(tonumber(tbl.confidence) or 50), 0, 100)

						-- Anti-Halusinasi Clamp berdasarkan volatilitas efektif (max teori & realized)
						local refP = info.price
						local p60  = F.clampAiPrice(tbl.price_60s, refP, math.clamp(effVol * 2.5, 0.03, 0.16), info.projPrice1m or refP)
						local p3m  = F.clampAiPrice(tbl.price_3m,  refP, math.clamp(effVol * 4.2, 0.06, 0.26), info.projPrice3m or refP)
						local p5m  = F.clampAiPrice(tbl.price_5m,  refP, math.clamp(effVol * 5.5, 0.08, 0.36), info.projPrice5m or refP)
						local p10m = F.clampAiPrice(tbl.price_10m, refP, math.clamp(effVol * 7.5, 0.12, 0.50), info.projPrice10m or refP)
						local rLo  = F.clampAiPrice(tbl.range_60s_low,  refP, math.clamp(effVol * 2.8, 0.04, 0.18), info.range60Low or (refP * (1 - effVol)))
						local rHi  = F.clampAiPrice(tbl.range_60s_high, refP, math.clamp(effVol * 2.8, 0.04, 0.18), info.range60High or (refP * (1 + effVol)))
						if rLo > rHi then rLo, rHi = rHi, rLo end
						rLo = math.min(rLo, p60)
						rHi = math.max(rHi, p60)
						local entP = F.clampAiPrice(tbl.entry_rp,  refP, 0.30, info.entryRp or refP)
						local tpP  = F.clampAiPrice(tbl.tp_rp,     refP, 0.60, info.tpRp or p10m)

						-- HARD CONSISTENCY & NOISE GATE (0 kontradiksi antara arah, probabilitas, dan angka Rp!)
						local pct60 = refP > 0 and ((p60 / refP - 1) * 100) or 0
						local pct5m = refP > 0 and ((p5m / refP - 1) * 100) or 0
						local d60 = "DATAR"
						if sigQual == "NOISE_SKIP" or (probUp60 >= 44 and probUp60 <= 56 and math.abs(pct60) < 0.45) then
							d60 = "DATAR"
							conf = math.min(conf, 56)
							if sigQual == "NOISE_SKIP" and act == "BUY" then act = "HOLD" end
						elseif probUp60 >= 57 and pct60 > 0.15 then
							d60 = "NAIK"
						elseif probUp60 <= 43 and pct60 < -0.15 then
							d60 = "DROP"
						elseif math.abs(pct60) >= 0.40 then
							d60 = pct60 > 0 and "NAIK" or "DROP"
						end

						local fc5 = tostring(tbl.forecast_5m or "DATAR"):upper()
						if fc5 ~= "MEROKET" and fc5 ~= "NAIK" and fc5 ~= "DATAR" and fc5 ~= "DROP" then fc5 = "DATAR" end
						if (fc5 == "MEROKET" or fc5 == "NAIK") and pct5m < -0.2 then fc5 = "DROP"
						elseif fc5 == "DROP" and pct5m > 0.3 then fc5 = "NAIK"
						end
						-- Hard safety: jangan pernah suruh BUY saat pisau jatuh / SHOCK_DOWN
						if act == "BUY" and (info.isFallingKnife or aiReg == "SHOCK_DOWN") then
							act = "HOLD"
						end

						-- Simpan pelajaran jangka panjang ke Hermes Learner (FlopAI_Brain.json & FlopAI_Memory.md)
						if type(tbl.lesson_note) == "string" and #F.trim(tbl.lesson_note) >= 14 then
							F.addHermesLesson(assetId, tbl.lesson_note)
						end

						-- Simpan ke tracker akurasi 60 detik (cek arah + cek koridor ±1σ!)
						ST.aiPending60s[assetId] = {
							jam = ST.currentJam, basePrice = refP, predDir = d60, predPrice = p60,
							rangeLo = rLo, rangeHi = rHi, regime = aiReg,
						}

						ST.activeModelStr = mName .. (idx > 1 and " (cadangan)" or "")
						return {
							action = act,
							regime = aiReg,
							signalQuality = sigQual,
							evidence = tostring(tbl.evidence or ""):sub(1, 120),
							probUp60 = probUp60,
							range60Low = rLo, range60High = rHi,
							isBottom = tbl.is_bottom == true,
							next60sDir = d60,
							forecast5m = fc5,
							price60s = p60, price3m = p3m, price5m = p5m, price10m = p10m,
							pct60s = pct60,
							pct3m  = refP > 0 and ((p3m / refP - 1) * 100) or 0,
							pct5m  = pct5m,
							pct10m = refP > 0 and ((p10m / refP - 1) * 100) or 0,
							entryRp = entP, tpRp = tpP,
							confidence = conf,
							reason = tostring(tbl.reason or "Analisa selesai."):sub(1, 150),
							model = mName, jam = ST.currentJam,
						}, nil
					else
						lastErr = mName .. ": respon tidak terbaca"
					end
				else
					lastErr = ("%s: HTTP %d"):format(mName, code)
				end
			else
				lastErr = mName .. ": koneksi gagal"
			end
		end
	end
	return nil, lastErr
end

-- Paket Sinyal Siap Bagikan ke Teman (Clipboard & Discord Embed)
function F.buildSignalPackage(assetId)
	local info = ST.analysisById[assetId]
	if not info then return nil, "Data aset belum siap" end
	local aiV = ST.aiVerdictById[assetId]
	local useAi = aiV and aiV.jam and (ST.currentJam - aiV.jam) <= 3
	local curP = info.price or 0
	local p60  = useAi and aiV.price60s or (info.projPrice1m or curP)
	local rLo  = useAi and aiV.range60Low or (info.range60Low or curP)
	local rHi  = useAi and aiV.range60High or (info.range60High or curP)
	local p3m  = useAi and aiV.price3m  or (info.projPrice3m or curP)
	local p5m  = useAi and aiV.price5m  or (info.projPrice5m or curP)
	local p10m = useAi and aiV.price10m or (info.projPrice10m or curP)
	local pct60 = curP > 0 and ((p60 / curP - 1) * 100) or 0
	local pct5m = curP > 0 and ((p5m / curP - 1) * 100) or 0
	local pct10 = curP > 0 and ((p10m / curP - 1) * 100) or 0
	local d60  = useAi and aiV.next60sDir or (pct60 > 0.2 and "NAIK" or (pct60 < -0.2 and "DROP" or "DATAR"))
	local act  = useAi and aiV.action or info.action
	local conf = useAi and aiV.confidence or info.confidence
	local reg  = useAi and aiV.regime or (info.regime or "RANDOM_CHOP")
	local qual = useAi and aiV.signalQuality or (info.signalQuality or "SEDANG")
	local prob = useAi and aiV.probUp60 or math.clamp(math.floor(50 + pct60 * 10), 20, 80)
	local entP = useAi and aiV.entryRp or (info.entryRp or curP)
	local tpP  = useAi and aiV.tpRp or (info.tpRp or p10m)
	local why  = useAi and aiV.reason or info.humanReason
	local srcTag = useAi and ("AI 9Router (" .. (aiV.model or "AI") .. ")") or "Quant Telemetry FLOP"
	local hrPct, hrN = F.getAi60sHitRate()
	local b = ST.hermesBrain
	local rngPct = (b and (b.rangeTotal or 0) > 0) and ((b.rangeHits / b.rangeTotal) * 100) or nil
	local hrStr = hrPct and ("Arah %.0f%% (%d)%s"):format(hrPct, hrN, rngPct and (" | Koridor %.0f%%"):format(rngPct) or "") or "Belum dinilai"
	local riskLbl = info.sifat == "liar" and "HIGH RISK" or (info.sifat == "sedang" and "MEDIUM RISK" or "LOW RISK")

	local clipText = table.concat({
		("SINYAL FLOP v5.3 — %s (%s | %s)"):format(info.id, info.nama, riskLbl),
		("Aksi: %s (%d%%) | Kualitas: %s | Rezim: %s"):format(act == "BUY" and "BELI/NAIK" or (act == "SELL" and "JUAL/DROP" or "TAHAN"), conf, qual, reg),
		("Harga Sekarang: %s (Normal: %s) | Pasar: %s"):format(F.formatRp(curP), F.formatRp(info.dasar), tostring(ST.marketBreadth.regime or "-")),
		("Prediksi 60d: %s -> %s (%+.1f%%) | Koridor: %s - %s | Prob Naik: %d%%"):format(d60, F.formatRp(p60), pct60, F.formatRp(rLo), F.formatRp(rHi), prob),
		("Proyeksi Harga: +3m %s | +5m %s (%+.1f%%) | +10m %s (%+.1f%%)"):format(F.formatRp(p3m), F.formatRp(p5m), pct5m, F.formatRp(p10m), pct10),
		("Zona Beli: %s | Target Jual (TP): %s"):format(F.formatRp(entP), F.formatRp(tpP)),
		("Akurasi 60d: %s | Sumber: %s | Alasan: %s"):format(hrStr, srcTag, why),
	}, "\n")

	return {
		id = info.id, nama = info.nama, riskLbl = riskLbl, act = act, conf = conf, srcTag = srcTag,
		regime = reg, qual = qual, prob = prob, rLo = rLo, rHi = rHi,
		curP = curP, d60 = d60, p60 = p60, pct60 = pct60, p3m = p3m, p5m = p5m, pct5m = pct5m, p10m = p10m, pct10 = pct10,
		entP = entP, tpP = tpP, why = why, hrStr = hrStr, clipText = clipText,
	}, nil
end

-- Validator AI 9Router non-blocking di background (jalan diam-diam jika API Key terisi, 0 lag UI!)
function F.triggerBgAiValidation(assetId, contextLabel)
	if not ST.alive or F.trim(C.apiKey) == "" or ST.bgAiBusy or ST.aiBusy then return end
	if (os.clock() - ST.lastBgAiTs) < 3.5 then return end
	local old = ST.aiVerdictById[assetId]
	if old and old.jam and (ST.currentJam - old.jam) <= 1 then return end
	ST.bgAiBusy = true
	ST.lastBgAiTs = os.clock()
	task.spawn(function()
		local ok, v = pcall(F.query9Router, assetId, contextLabel)
		ST.bgAiBusy = false
		if ok and type(v) == "table" then
			ST.aiVerdictById[assetId] = v
			local bTag = v.isBottom and " [DASAR]" or ""
			F.pushLog(("AI BG (%s): %s%s -> %s / %s (%d%%)"):format(contextLabel or "Validasi", assetId, bTag, v.action, v.forecast5m or "-", v.confidence))
			if ST.alive then pcall(F.refreshAllUI, false) end
		end
	end)
end

------------------- EKSEKUSI BELI / JUAL / DOMPET (+ MODE LATIHAN) -------------------
local function normalizeAkun(tbl)
	if type(tbl) ~= "table" then return nil end
	local hasField = (tbl.saldo ~= nil) or (tbl.aset ~= nil) or (tbl.masuk ~= nil) or (tbl.riwayat ~= nil) or (tbl.modal ~= nil) or (tbl.v ~= nil)
	if not hasField then return nil end
	tbl.saldo   = tonumber(tbl.saldo) or 0
	tbl.masuk   = tonumber(tbl.masuk) or 0
	tbl.aset    = type(tbl.aset) == "table" and tbl.aset or {}
	tbl.modal   = type(tbl.modal) == "table" and tbl.modal or {}
	tbl.riwayat = type(tbl.riwayat) == "table" and tbl.riwayat or {}
	return tbl
end

function F.invokeFlop(action, ...)
	if not ST.FlopRemote then
		F.initGameRefs()
		if not ST.FlopRemote then
			pcall(function()
				local rem = S.ReplicatedStorage:WaitForChild("Remotes", 3)
				if rem then ST.FlopRemote = rem:WaitForChild("Flop", 3) end
			end)
		end
	end
	if not ST.FlopRemote then
		ST.lastSyncErr = "Remote Flop tidak ditemukan"
		return nil, ST.lastSyncErr
	end

	-- Auto-lepas kunci jika panggilan sebelumnya macet > 6 detik
	if ST.remoteBusy and (os.clock() - ST.remoteBusySince) > 6 then
		ST.remoteBusy = false
	end
	if ST.remoteBusy and action == "akun" then
		for _ = 1, 20 do
			if not ST.remoteBusy then break end
			task.wait(0.1)
		end
	end
	if ST.remoteBusy then return nil, "Sedang memproses order lain" end

	-- Wrapper Timeout 5 Detik: InvokeServer TIDAK PERNAH bisa membekukan thread boot/UI saat AFK/lockscreen!
	ST.remoteBusy = true
	ST.remoteBusySince = os.clock()
	local args = { ... }
	local done, ok, res = false, false, nil
	task.spawn(function()
		ok, res = pcall(ST.FlopRemote.InvokeServer, ST.FlopRemote, action, table.unpack(args))
		done = true
	end)
	local t0 = os.clock()
	while not done and (os.clock() - t0) < 5.0 do
		task.wait(0.05)
	end
	ST.remoteBusy = false

	if not done then
		ST.lastSyncErr = "Server FLOP timeout (>5d)"
		return nil, ST.lastSyncErr
	end
	if not ok then
		ST.lastSyncErr = "Invoke err: " .. tostring(res):sub(1, 50)
		return nil, ST.lastSyncErr
	end
	if type(res) ~= "table" then
		ST.lastSyncErr = "Respon server: " .. tostring(res):sub(1, 40)
		return nil, ST.lastSyncErr
	end

	-- Terima & normalisasi format resmi FlopApp { ok = true, akun = {...} } maupun langsung { saldo = ..., aset = ... }
	local gotAkun = false
	local cand = type(res.akun) == "table" and res.akun or res
	local norm = normalizeAkun(cand)
	if norm then
		ST.akunData = norm
		ST.lastSyncErr = nil
		gotAkun = true
	end

	if action == "akun" and gotAkun then
		return res, nil
	end
	if res.ok == false or (not res.ok and not gotAkun) then
		local msg = tostring(res.pesan or "Ditolak server")
		if action == "akun" then ST.lastSyncErr = msg end
		return res, msg
	end
	return res, nil
end

function F.refreshAkun(silent)
	if C.paperTrade then
		if not ST.paperAkun then F.loadPaper() end
		ST.lastSyncErr = nil
		return true
	end
	F.initGameRefs()
	local _, err = F.invokeFlop("akun")
	-- Fallback dari source HpClient: jika akun belum tersinkron & "akun" gagal, pulse Hp:FireServer("buka", true) (cooldown 12d)
	if err and ST.akunData == nil and (os.clock() - (ST.lastHpPulseTs or 0)) >= 12 then
		if ST.HpRemote then
			ST.lastHpPulseTs = os.clock()
			pcall(function() ST.HpRemote:FireServer("buka", true) end)
			task.wait(0.45)
			_, err = F.invokeFlop("akun")
			pcall(function() ST.HpRemote:FireServer("buka", false) end)
		end
	end
	if err then
		ST.lastSyncErr = tostring(err)
		if not silent then F.pushLog("Sync akun gagal: " .. tostring(err)) end
		return false
	end
	ST.lastSyncErr = nil
	ST.dirtyTabs.market = true; ST.dirtyTabs.auto = true; ST.dirtyTabs.dompet = true
	if not ST.bootLoggedAkun and ST.akunData then
		ST.bootLoggedAkun = true
		local kpi = F.computeKPIs()
		F.pushLog(("Akun FLOP sinkron! Total %s | Tunai %s | %d aset"):format(F.formatRp(kpi.totalVal), F.formatRp(kpi.saldo), kpi.posCount))
	end
	return true
end

function F.executeBuy(id, nominalRp, reasonText, isDca)
	nominalRp = math.floor(tonumber(nominalRp) or 0)
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	if nominalRp < minO then return false, "Minimal beli " .. F.formatRp(minO) end

	if C.paperTrade then
		local pa = F.getActiveAccount()
		if pa.saldo < nominalRp then return false, "Uang latihan kurang" end
		local buyP = F.getBuySellPrice(id)
		if not buyP or buyP <= 0 then return false, "Harga belum siap" end
		local qty = (nominalRp * (1 - F.getFeeRate())) / buyP
		pa.saldo -= nominalRp
		pa.aset[id] = (pa.aset[id] or 0) + qty
		pa.modal[id] = (pa.modal[id] or 0) + nominalRp
		table.insert(pa.riwayat, 1, { j = "beli", id = id, rp = nominalRp, q = qty, h = buyP, t = os.time() })
		while #pa.riwayat > 60 do table.remove(pa.riwayat) end
		F.savePaper()
	else
		local _, err = F.invokeFlop("beli", id, nominalRp)
		if err then F.pushLog(("Gagal beli %s: %s"):format(id, err)); return false, err end
	end

	ST.lastTradeTick[id] = ST.currentJam
	if isDca then
		ST.dcaDoneById[id] = true
	else
		ST.entryTickById[id] = ST.currentJam
		ST.entryRegimeById[id] = (ST.analysisById[id] and ST.analysisById[id].regime) or "UNKNOWN"
		ST.peakPnlById[id] = 0
		ST.peakRpById[id] = 0
		ST.dcaDoneById[id] = false
	end
	F.pushLog(("%sBeli %s %s (%s)"):format(C.paperTrade and "[LATIHAN] " or "", id, F.formatRp(nominalRp), reasonText or "Manual"))
	if C.webhookOnTrade then
		local kpi = F.computeKPIs()
		task.spawn(F.sendDiscord, "BELI " .. id, ("Berhasil beli **%s** (%s)."):format(id, reasonText or "Manual"), 3066993, {
			{ name = "Modal Beli", value = F.formatRp(nominalRp), inline = true },
			{ name = "Harga", value = F.formatRp(F.getAssetPrice(id) or 0), inline = true },
			{ name = "Total Aset", value = F.formatRp(kpi.totalVal), inline = true },
		})
	end
	if C.webMonitorEnabled then F.scheduleWebSync(true) end
	return true, "OK"
end

function F.executeSellUnit(id, qtySell, isAll, reasonText, isAuto)
	local acc = F.getActiveAccount()
	if not acc then F.refreshAkun(); acc = F.getActiveAccount() end
	local owned = (acc and acc.aset and acc.aset[id]) or 0
	if owned <= 0 then return false, "Tidak punya " .. id end
	local qty = isAll and owned or math.min(owned, qtySell)
	local _, sellP = F.getBuySellPrice(id)
	if not sellP or sellP <= 0 then return false, "Harga belum siap" end
	local grossRp = qty * sellP
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	if not isAll and grossRp < minO then return false, "Nilai jual < " .. F.formatRp(minO) end

	local modalBefore = (acc.modal and acc.modal[id]) or 0
	local propModal = owned > 0 and (modalBefore * (qty / owned)) or 0
	local netTerima = grossRp * (1 - F.getFeeRate())
	local untungRp  = netTerima - propModal

	-- PRINSIP KERAS ANTI-JUAL MINUS: Auto-Trade DILARANG menjual jika masih minus/rugi (termasuk setelah biaya 0.3%)
	if isAuto and C.noSellAtLoss and untungRp <= 0 then
		F.pushLog(("BLOKIR JUAL MINUS %s (%s) — Anti-Rugi aktif, tahan sampai untung!"):format(id, F.formatRp(untungRp)))
		return false, "Diblokir Anti-Jual Minus (masih rugi)"
	end

	if C.paperTrade then
		acc.saldo += netTerima
		local rem = owned - qty
		if isAll or rem <= 1e-8 then acc.aset[id] = nil; acc.modal[id] = nil
		else acc.aset[id] = rem; acc.modal[id] = math.max(0, modalBefore - propModal) end
		table.insert(acc.riwayat, 1, { j = "jual", id = id, rp = netTerima, q = qty, h = sellP, t = os.time() })
		while #acc.riwayat > 60 do table.remove(acc.riwayat) end
		F.savePaper()
	else
		local _, err = F.invokeFlop("jual", id, qty)
		if err then F.pushLog(("Gagal jual %s: %s"):format(id, err)); return false, err end
	end

	if untungRp >= 0 then
		ST.sessionWins += 1; ST.winStreak += 1; ST.lossStreak = 0
	else
		ST.sessionLosses += 1; ST.lossStreak += 1; ST.winStreak = 0
	end
	ST.lastTradeTick[id] = ST.currentJam
	ST.lastSellTick[id]  = ST.currentJam
	ST.lastSellPrice[id] = sellP
	if isAll then
		local pnlPctClosed = propModal > 0 and ((untungRp / propModal) * 100) or 0
		local entryReg = ST.entryRegimeById[id] or (ST.analysisById[id] and ST.analysisById[id].regime) or "UNKNOWN"
		F.recordTradeLesson(id, untungRp, pnlPctClosed, entryReg, reasonText)
		ST.peakPnlById[id] = nil; ST.peakRpById[id] = nil; ST.entryTickById[id] = nil; ST.entryRegimeById[id] = nil
		ST.dcaDoneById[id] = nil; ST.pumpLockById[id] = nil; ST.smartStatusById[id] = nil
	end
	local statusTxt = untungRp >= 0 and ("UNTUNG +" .. F.formatRp(untungRp)) or ("RUGI " .. F.formatRp(untungRp))
	F.pushLog(("%sJual %s -> %s (%s)"):format(C.paperTrade and "[LATIHAN] " or "", id, statusTxt, reasonText or "Manual"))
	if C.webhookOnTrade then
		local kpi = F.computeKPIs()
		task.spawn(F.sendDiscord, "JUAL " .. id .. " — " .. statusTxt, ("Alasan: %s"):format(reasonText or "Manual"), untungRp >= 0 and 3066993 or 15158332, {
			{ name = "Hasil Jual", value = F.formatRp(netTerima), inline = true },
			{ name = "Untung/Rugi", value = (untungRp >= 0 and "+" or "") .. F.formatRp(untungRp), inline = true },
			{ name = "Untung Bersih Total", value = F.formatRp(kpi.netProfit), inline = true },
		})
	end
	if C.webMonitorEnabled then F.scheduleWebSync(true) end
	return true, "OK"
end

function F.executeWallet(mode, rp)
	rp = math.floor(tonumber(rp) or 0)
	if rp < 1 then return false, "Nominal harus > 0" end
	if C.paperTrade then
		local pa = F.getActiveAccount()
		if mode == "isi" then pa.saldo += rp; pa.masuk += rp
		else
			if pa.saldo < rp then return false, "Uang latihan kurang" end
			pa.saldo -= rp; pa.masuk = math.max(0, pa.masuk - rp)
		end
		table.insert(pa.riwayat, 1, { j = mode, rp = rp, t = os.time() })
		F.savePaper()
		return true, "OK"
	end
	local _, err = F.invokeFlop(mode, rp)
	if err then return false, err end
	F.pushLog((mode == "isi" and "Top Up +" or "Tarik ") .. F.formatRp(rp) .. " sukses")
	if C.webhookOnTrade then
		task.spawn(F.sendDiscord, mode == "isi" and "TOP UP SALDO FLOP" or "TARIK KE DOMPET", ("Nominal: **%s**"):format(F.formatRp(rp)), 3447003)
	end
	return true, "OK"
end

------------------- MESIN SMART AUTO BUY & SELL v5.1 (BOTTOM SNIPER + UNLIMITED RIDE + AVERAGE-DOWN) -------------------
function F.isAssetInGroup(a, st)
	if not a or a.jenis == "Valas" then return false end
	if C.assetGroup == "cepat" then return FAST_ASSETS[a.id] == true
	elseif C.assetGroup == "kripto" then return a.jenis == "Kripto"
	elseif C.assetGroup == "saham" then return a.jenis == "Saham" or a.jenis == "Global"
	end
	return st.allowLiar or a.sifat ~= "liar"
end

function F.getRiskTier(sifat)
	if sifat == "liar" then return 3      -- Prioritas #1: HIGH RISK (gerak paling kencang & cepat untung besar)
	elseif sifat == "sedang" then return 2 -- Prioritas #2: MEDIUM RISK
	end
	return 1                               -- Prioritas #3: LOW RISK
end

function F.getMaxPositions()
	local mp = tonumber(C.maxPositions)
	if not mp or mp <= 0 then return 18 end -- 0 = UNLIMITED (semua 18 aset Kripto + Saham + Global)
	return math.clamp(math.floor(mp), 1, 18)
end

function F.isBreakoutValid(qI)
	if not qI or qI.isFallingKnife then return false end
	return (qI.ema3 or 0) > (qI.ema10 or 0)
		and (qI.chg1t or 0) >= 0.35
		and (qI.chg3t or 0) >= 0.75
		and (qI.rsi or 50) >= 40 and (qI.rsi or 50) <= 68
		and (qI.rangePos or 0.5) <= 0.78
		and qI.direction ~= "DROP"
		and ((qI.forecast5m or 0) >= 0.2 or qI.regime == "TRENDING_UP")
end

-- Skor Validitas Agentic (0..5 bukti) -> dipakai Smart Portfolio Allocator untuk bagi modal antar beberapa saham & kripto!
function F.scoreBuyConviction(qI, aiV)
	if not qI then return 0, "Data belum siap" end
	local score, notes = 0, {}
	local isBreakout = F.isBreakoutValid(qI)
	if qI.isBottomRebound then
		score += 2
		table.insert(notes, ("DASAR %.0f%% (diskon %.0f%%)"):format((qI.rangePos or 0) * 100, math.max(0, qI.diskonPct)))
	elseif qI.isChartLowBounce then
		score += 2
		table.insert(notes, ("Rendah 12J %.0f%%"):format((qI.rangePos or 0) * 100))
	elseif qI.diskonPct >= 5.5 or qI.zScore <= -1.0 then
		score += 1
		table.insert(notes, ("diskon %.0f%%"):format(math.max(0, qI.diskonPct)))
	elseif isBreakout and (qI.chg3t or 0) >= 1.0 then
		score += 1
		table.insert(notes, ("breakout +%.1f%%"):format(qI.chg3t or 0))
	end
	if (qI.forecast5m or 0) >= 2.0 or (qI.forecast10m or 0) >= 3.5 then
		score += 1
		table.insert(notes, ("+5m %+.1f%%"):format(qI.forecast5m or 0))
	elseif (qI.chg1t >= -0.8 and qI.rsi <= 42) or qI.chg1t > 0.35 then
		score += 1
		table.insert(notes, qI.chg1t > 0.35 and "mulai mantul" or "jenuh jual")
	end
	if qI.sifat == "liar" or qI.winrate >= 54 or qI.confidence >= 68 then
		score += 1
		table.insert(notes, qI.sifat == "liar" and "HIGH RISK" or ("yakin %d%%"):format(qI.confidence))
	end
	if aiV and aiV.jam and (ST.currentJam - aiV.jam) <= 2 then
		if aiV.signalQuality ~= "NOISE_SKIP" and (aiV.action == "BUY" or aiV.isBottom or aiV.forecast5m == "MEROKET") and aiV.confidence >= 65 then
			score += 1
			table.insert(notes, "AI:" .. (aiV.forecast5m or "BUY"))
		end
	elseif (qI.direction == "NAIK" and qI.confidence >= 70) or (qI.newsText and qI.newsText:sub(1, 1) == "-") then
		score += 1
		table.insert(notes, (qI.newsText and qI.newsText:sub(1, 1) == "-") and "berita anjlok" or "tren naik")
	end
	-- Quant Telemetry v5.3 + Pure FLOP Physics v5.9:
	local qs = qI.qs or {}
	if (qs.distS1Pct or 99) <= 2.0 and (qI.regime == "MEAN_REVERT" or qI.isBottomRebound or qI.isChartLowBounce) then
		score += 1
		table.insert(notes, "dekat S1")
	end
	if (qI.rangePos or 0.5) <= 0.35 and (qI.diskonPct or 0) >= 5.0 then
		score += 1
		table.insert(notes, "dasar 12J+diskon")
	end
	if ST.marketBreadth.regime == "BEAR_CRASH" and not (qI.isBottomRebound and (qI.diskonPct or 0) >= 10) then
		score -= 1
		table.insert(notes, "pasar BEAR")
	end
	-- Penalti Hermes hanya berlaku jika memakai AI manual (aiV ~= nil), tidak menghambat Auto-Trade Pure Physics
	if aiV then
		local trustPen = F.getRegimeTrustPenalty(qI.regime)
		if trustPen < 0 then
			score += trustPen
			table.insert(notes, "Hermes hati2")
		end
	end
	score = math.clamp(score, 0, 5)
	return score, (#notes > 0 and table.concat(notes, ", ") or "sinyal awal")
end

-- =========================================================================
-- ENGINE FISIKA FLOP MURNI v6.0 (SINGLE SOURCE OF TRUTH: UI AUDIT + AUTO-TRADE!)
-- 100% berbasis rumus nyata PasarData.lua & FlopApp.lua:
--   * Fee pulang-pergi = 0.60% (0.3% saat beli + 0.3% saat jual)
--   * Gravitasi OU mean-reversion (dasar, tarik, vol, zScore)
--   * Koridor real 12 jam (hi12, lo12, rangePos, suasana Lesu/Normal/Ramai)
--   * Anti-Churn pasca-jual (tahan 5 menit / wajib turun >= 1.8% dr harga jual)
--   * Alokasi % terukur langsung dari Skor Fisika (0..100), NOL angka acak!
-- =========================================================================
function F.computePhysicsVerdict(id, acc, kpi)
	local qI = ST.analysisById[id]
	local meta = ST.ASET_BY_ID[id]
	if not qI or not meta then return nil end

	local a = acc or F.getActiveAccount()
	local k = kpi or F.computeKPIs()
	local fee = F.getFeeRate()
	local rtFeePct = (1 - (1 - fee) * (1 - fee)) * 100 -- ~0.60% (0.3% beli + 0.3% jual)

	local tier = F.getRiskTier(meta.sifat) -- 3=HIGH, 2=MED, 1=LOW
	local tierTag = tier == 3 and "HIGH" or (tier == 2 and "MED" or "LOW")
	local price = tonumber(qI.price) or F.getAssetPrice(id) or 0
	local dasar = tonumber(meta.dasar) or price
	local hi12 = tonumber(qI.hi12) or price
	local lo12 = tonumber(qI.lo12) or price
	local disk = tonumber(qI.diskonPct) or 0
	local rPos = math.clamp(tonumber(qI.rangePos) or 0.5, 0, 1)
	local span12Pct = lo12 > 0 and ((hi12 / lo12 - 1) * 100) or 0
	local suasana = span12Pct < 2.5 and "Lesu" or (span12Pct < 6.0 and "Normal" or "Ramai")
	local hasBadNews = (qI.newsText and qI.newsText:sub(1, 1) == "-")

	-- Ruang cuan bersih setelah dipotong fee pulang-pergi 0.60%
	local upside12hNet = (price > 0 and hi12 > price) and ((hi12 / price - 1) * 100 - rtFeePct) or -rtFeePct
	local ouPull10mNet = (tonumber(qI.forecast10m) or 0) - rtFeePct
	local bestNetUpside = math.max(upside12hNet, ouPull10mNet)

	-- Cek Anti-Churning pasca-jual (memori sesi + riwayat akun agar kebal reload!)
	local lastSellP = ST.lastSellPrice[id]
	local ticksSinceSell = ST.lastSellTick[id] and (ST.currentJam - ST.lastSellTick[id]) or 999
	if (not lastSellP or ticksSinceSell >= 5) and a and type(a.riwayat) == "table" then
		local nowTs = os.time()
		for i = 1, math.min(12, #a.riwayat) do
			local r = a.riwayat[i]
			if r and r.j == "jual" and r.id == id and tonumber(r.h) and tonumber(r.h) > 0 then
				local ageSec = nowTs - (tonumber(r.t) or 0)
				if ageSec >= 0 and ageSec < 300 then
					lastSellP = tonumber(r.h)
					ticksSinceSell = math.floor(ageSec / 60)
				end
				break
			end
		end
	end
	local churnBlocked = (lastSellP ~= nil) and (ticksSinceSell < 5) and (price > lastSellP * 0.982)

	-- Evaluasi Hard Gates Fisika FLOP
	local rejectWhy = nil
	local minDiskReq = tier == 3 and 5.5 or (tier == 2 and 4.5 or 12.0)
	local diskPass = false
	if tier == 3 then
		diskPass = (disk >= 5.5) or (hasBadNews and disk >= 3.0) or (qI.isBottomRebound and disk >= 4.0)
	elseif tier == 2 then
		diskPass = (disk >= 4.5) or (hasBadNews and disk >= 3.0) or (qI.isBottomRebound and disk >= 3.5)
	else
		diskPass = (disk >= 12.0) and (qI.isBottomRebound == true)
	end
	local inBuyZone12h = (rPos <= 0.48) or (disk >= 18.0 and rPos <= 0.62) or (hasBadNews and rPos <= 0.55)
	local alive12h = (span12Pct >= 1.0) or (disk >= 12.0) or hasBadNews
	local braking = (qI.accel or 0) >= -0.15 or (qI.chg1t or 0) >= -0.45 or (qI.rsi or 50) <= 38 or qI.isBottomRebound
	local idealEntry = math.min(price, lo12 + math.max(0, hi12 - lo12) * 0.35)

	if meta.jenis == "Valas" then
		rejectWhy = "Valas (spread 2.5%, bukan target auto-trade)"
	elseif qI.isFallingKnife or qI.regime == "SHOCK_DOWN" then
		rejectWhy = "Pisau jatuh / SHOCK_DOWN — tunggu rem dulu"
	elseif churnBlocked then
		rejectWhy = ("Pasca-jual (%d mnt lalu @%s) — tunggu <=%s"):format(ticksSinceSell, F.formatRp(lastSellP), F.formatRp(lastSellP * 0.982))
	elseif not diskPass then
		rejectWhy = ("Belum diskon cukup (%.1f%% < %.1f%% di bawah Normal %s)"):format(disk, minDiskReq, F.formatRp(dasar))
	elseif not inBuyZone12h then
		rejectWhy = ("Pucuk 12J (posisi %.0f%% > 48%%) — tunggu turun <=%s"):format(rPos * 100, F.formatRp(idealEntry))
	elseif not alive12h then
		rejectWhy = ("Grafik 12J terlalu mati (span %.2f%% < 1.0%%)"):format(span12Pct)
	elseif bestNetUpside < 1.2 then
		rejectWhy = ("Cuan bersih %+.2f%% < +1.2%% setelah fee %.2f%%"):format(bestNetUpside, rtFeePct)
	elseif not braking then
		rejectWhy = ("Masih meluncur turun (1t %+.1f%%) — tunggu pantul"):format(qI.chg1t or 0)
	end

	-- Skor Fisika FLOP (0..100) dari 4 bukti matematis murni
	local fDisk = math.clamp(disk / 20, 0, 1) * 35
	local fBot  = math.clamp((0.65 - rPos) / 0.65, 0, 1) * 30
	local fEdge = math.clamp(bestNetUpside / 6.0, 0, 1) * 20
	local fMom  = (qI.isBottomRebound and 9 or 0)
		+ (((qI.chg1t or 0) > 0.1 or (qI.rsi or 50) <= 38) and 4 or 0)
		+ ((qI.zScore or 0) <= -1.2 and 2 or 0)
	local physScore = math.clamp(math.floor(fDisk + fBot + fEdge + fMom + 0.5), 0, 100)

	local canBuy = (rejectWhy == nil) and (physScore >= 42)
	if not rejectWhy and physScore < 42 then
		rejectWhy = ("Skor Fisika lemah (%d/100 < 42)"):format(physScore)
	end

	-- Alokasi % TERUKUR langsung dari Skor Fisika & Tier (bukan 68-85% asal-asalan!)
	local allocPct = 0
	if canBuy then
		local edgeFrac = math.clamp((physScore - 42) / 53, 0, 1)
		if tier == 3 then
			allocPct = math.floor(10 + edgeFrac * 18 + 0.5) -- HIGH: 10%..28% saldo
		elseif tier == 2 then
			allocPct = math.floor(7 + edgeFrac * 13 + 0.5)  -- MED:  7%..20% saldo
		else
			allocPct = math.floor(3 + edgeFrac * 5 + 0.5)   -- LOW:  3%..8% saldo
		end
		if ST.lossStreak >= 2 then
			allocPct = math.max(3, math.floor(allocPct * 0.85))
		end
	end

	local score5 = math.clamp(math.floor(physScore / 20 + 0.5), 0, 5)
	local tpFast = math.max(hi12, price * (1 + (rtFeePct + 1.5) / 100))
	local tpNormal = math.max(dasar, tpFast)
	local estOrderRp = allocPct > 0 and F.calcOrderRp(k, allocPct, false, false, meta.sifat) or 0

	-- Status kepemilikan (jika sudah dipegang)
	local owned = (a and a.aset and tonumber(a.aset[id])) or 0
	local posNote = ""
	if owned > 0 then
		local modal = (a and a.modal and tonumber(a.modal[id])) or 0
		local avgM = modal / owned
		local _, sellP = F.getBuySellPrice(id)
		local netVal = owned * (sellP or price) * (1 - fee)
		local netPnl = netVal - modal
		local netPct = modal > 0 and ((netVal / modal - 1) * 100) or 0
		local bepSell = avgM / math.max(0.01, 1 - fee)
		local actPos = netPnl > 0 and (rPos >= 0.82 and "SIAP PANEN" or "TAHAN PROFIT") or ("ANTI-MINUS HOLD (BEP >=" .. F.formatRp(bepSell) .. ")")
		posNote = ("Posisi: %+.2f%% (%s) -> %s"):format(netPct, netPnl >= 0 and ("+" .. F.formatRp(netPnl)) or F.formatRp(netPnl), actPos)
	end

	local action = canBuy and "BELI" or ((owned > 0 and rPos >= 0.85) and "PANTAU JUAL" or "TAHAN")
	local whyShort = canBuy
		and ("LOLOS: Diskon %.1f%% • 12J %.0f%% • Net %+.2f%% (>Fee %.2f%%)"):format(disk, rPos * 100, bestNetUpside, rtFeePct)
		or tostring(rejectWhy)

	return {
		id = id, tier = tier, tierTag = tierTag, price = price, dasar = dasar,
		hi12 = hi12, lo12 = lo12, disk = disk, rPos = rPos, span12Pct = span12Pct,
		suasana = suasana, rtFeePct = rtFeePct, upside12hNet = upside12hNet,
		ouPull10mNet = ouPull10mNet, bestNetUpside = bestNetUpside,
		physScore = physScore, score5 = score5, canBuy = canBuy, allocPct = allocPct,
		estOrderRp = estOrderRp, action = action, why = whyShort, rejectWhy = rejectWhy,
		idealEntry = idealEntry, tpFast = tpFast, tpNormal = tpNormal,
		owned = owned, posNote = posNote, qI = qI,
	}
end

-- Smart Physics Edge Allocator v6.0: 100% sinkron dengan F.computePhysicsVerdict (nol persen asal-asalan!)
function F.decideAgenticBuy(qI, aiV, kpi)
	if not qI then return 0, 0, "Data belum siap" end
	local pv = F.computePhysicsVerdict(qI.id, F.getActiveAccount(), kpi)
	if not pv then return 0, 0, "Analisa fisika belum siap" end
	if C.sizingMode == "manual" then
		local pct = pv.canBuy and math.clamp(math.floor(C.orderPct or 25), 5, 100) or 0
		return pct, pv.score5, ("Manual %d%% [Skor %d/100] %s"):format(pct, pv.physScore, pv.why)
	end
	local k = kpi or F.computeKPIs()
	local maxPos = F.getMaxPositions()
	local usedSlots = (k.tradePosCount ~= nil) and k.tradePosCount or (k.posCount or 0)
	local alasan = ("%s Slot %d/%d -> %d%% [Fisika %d/100 | %s]"):format(
		pv.tierTag, usedSlots + 1, maxPos, pv.allocPct, pv.physScore, pv.why
	)
	return pv.allocPct, pv.score5, alasan
end

-- Hitung modal beli dengan Batas Konsentrasi Ekuitas KETAT per Tier (v6.0: HIGH<=25%, MED<=18%, LOW<=6% anti all-in 1 koin!)
function F.calcOrderRp(kpi, pctOverride, allowFullAllIn, isDca, assetSifat)
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	local saldoTunai = math.max(0, math.floor(tonumber(kpi and kpi.saldo) or 0))
	if saldoTunai < minO then return 0 end
	local pct = math.clamp(tonumber(pctOverride) or C.orderPct or 25, 3, 100)
	local maxPos = F.getMaxPositions()
	local usedSlots = (kpi and kpi.tradePosCount ~= nil) and kpi.tradePosCount or ((kpi and kpi.posCount) or 0)
	local slotsLeft = math.max(1, maxPos - usedSlots)

	-- Sisakan kas cadangan 10% untuk DCA/serok (kecuali manual 100%)
	local reserveRate = (C.sizingMode == "manual" and pct >= 95) and 0 or (slotsLeft >= 2 and 0.10 or (allowFullAllIn and 0.05 or 0.10))
	local siapPakai = math.min(saldoTunai, math.max(minO, math.floor(saldoTunai * (1 - reserveRate))))
	local nominal = pct >= 100 and siapPakai or math.floor(siapPakai * (pct / 100))

	-- Batas konsentrasi ekuitas ketat di mode Agentic (mencegah 1 koin menelan 40-60% total aset!)
	if C.sizingMode == "agentic" and not isDca and kpi and (kpi.totalVal or 0) > minO * 3 then
		local tier = F.getRiskTier(assetSifat or "sedang")
		local eqCapPct = tier == 3 and 0.25 or (tier == 2 and 0.18 or 0.06)
		local eqCapRp = math.floor(kpi.totalVal * eqCapPct)
		if eqCapRp >= minO then
			nominal = math.min(nominal, eqCapRp)
		end
	end
	return math.max(minO, math.min(saldoTunai, nominal))
end

-- Scan aset BARU lintas Kripto/Saham/Global (v6.0 SINGLE SOURCE OF TRUTH: memakai F.computePhysicsVerdict!)
function F.getBestBuyCandidates(acc, st)
	local out = {}
	local secOwned = { Kripto = 0, Saham = 0, Global = 0 }
	if acc and type(acc.aset) == "table" then
		for oid, oq in pairs(acc.aset) do
			if (tonumber(oq) or 0) > 0 then
				local om = ST.ASET_BY_ID[oid]
				if om and secOwned[om.jenis] ~= nil then secOwned[om.jenis] += 1 end
			end
		end
	end
	local kpi = F.computeKPIs()
	local pvById = {}
	for _, a in ipairs(F.getActiveAssets()) do
		if F.isAssetInGroup(a, st) then
			local owned = (acc and acc.aset and tonumber(acc.aset[a.id])) or 0
			local cooled = (ST.currentJam - (ST.lastTradeTick[a.id] or -999)) >= 2
			if owned <= 0 and cooled then
				local pv = F.computePhysicsVerdict(a.id, acc, kpi)
				if pv and pv.canBuy and pv.allocPct > 0 then
					pvById[a.id] = pv
					table.insert(out, pv.qI)
				end
			end
		end
	end
	table.sort(out, function(a, b)
		local pva, pvb = pvById[a.id], pvById[b.id]
		local ta, tb = (pva and pva.tier or 1), (pvb and pvb.tier or 1)
		local sa, sb = secOwned[a.jenis] or 0, secOwned[b.jenis] or 0
		local divA = sa == 0 and 8 or (sa >= 3 and -6 or 0)
		local divB = sb == 0 and 8 or (sb >= 3 and -6 or 0)
		local ba = (ta * 35) + (pva and pva.physScore or 0) + divA
		local bb = (tb * 35) + (pvb and pvb.physScore or 0) + divB
		return ba > bb
	end)
	return out
end

-- Smart Average-Down v5.7:
-- 1. Deteksi posisi beli ketinggian (avgModal > harga normal/dasar) & jatuh dalam
-- 2. Rumus aljabar target newAvgModal agar langsung profit tebal saat grafik meroket ke Normal/+10m
-- 3. Fokus ketat HIGH RISK > MEDIUM RISK, minimalisir LOW RISK + batas konsentrasi ekuitas anti-nyangkut!
function F.evaluateAverageDown(acc, kpi)
	local out = {}
	if not C.allowDca or not acc or type(acc.aset) ~= "table" then return out end
	local minO = (ST.PasarData and ST.PasarData.MIN_ORDER) or 1000
	local saldoTunai = math.max(0, math.floor(tonumber(kpi and kpi.saldo) or 0))
	if saldoTunai < minO then return out end
	local totalEq = math.max(saldoTunai, tonumber(kpi and kpi.totalVal) or saldoTunai)
	local siapKas = math.max(minO, math.floor(saldoTunai * 0.90)) -- selalu sisakan 10% kas cadangan

	for id, qtyRaw in pairs(acc.aset) do
		local qty = tonumber(qtyRaw) or 0
		if qty > 0 then
			local meta = ST.ASET_BY_ID[id]
			local qI = ST.analysisById[id]
			if meta and meta.jenis ~= "Valas" and qI and not qI.isFallingKnife and qI.regime ~= "SHOCK_DOWN" then
				local tier = F.getRiskTier(meta.sifat) -- 3=HIGH, 2=MED, 1=LOW
				local modal = (acc.modal and tonumber(acc.modal[id])) or 0
				local avgModal = modal / qty
				local buyP, sellP = F.getBuySellPrice(id)
				local curP = buyP or qI.price or F.getAssetPrice(id) or 0
				local dasar = tonumber(meta.dasar) or 0

				if avgModal > 0 and curP > 0 and curP < avgModal then
					local dropFromAvgPct = (1 - curP / avgModal) * 100
					local isOverNormal = dasar > 0 and (avgModal > dasar * 1.03)
					local belowOrNearNormal = dasar > 0 and (curP <= dasar * 1.04)

					local lastPrice = ST.lastDcaPrice[id]
					local fellAgain = (not lastPrice) or (curP <= lastPrice * 0.88)
					local cooled = (ST.currentJam - (ST.lastDcaTick[id] or -999)) >= 3

					-- Pure FLOP Physics v5.8: Avg-Down 100% fisika (tidak diperlambat/diblokir AI 9Router)
					local readyBounce = qI.isBottomRebound
						or qI.isChartLowBounce
						or ((qI.chg1t or 0) >= 0.20 and (qI.rsi or 50) <= 50)
						or (qI.accel or 0) > 0.15
						or (qI.forecast5m or 0) >= 1.0
						or (qI.forecast10m or 0) >= 2.0

					-- Ambang jatuh adaptif per Tier & kondisi AvgModal vs Normal:
					-- HIGH/MED yang beli di atas normal (avgModal > dasar): mulai rescue di -8% saat harga sudah <= normal!
					-- LOW RISK diminimalisir: wajib jatuh >= 22% DAN di bawah harga normal (<0.95*dasar)!
					local triggerOk = false
					local modeTag = "AvgDown"
					if tier == 1 then
						triggerOk = dropFromAvgPct >= 22 and (dasar <= 0 or curP <= dasar * 0.95) and qI.isBottomRebound
						modeTag = "LowDeepRescue"
					else
						local minDeep = tier == 3 and 13 or 15
						if isOverNormal and belowOrNearNormal and dropFromAvgPct >= 8 then
							triggerOk = true
							modeTag = "Rescue>Normal"
						elseif dropFromAvgPct >= minDeep then
							triggerOk = true
							modeTag = "DeepDip"
						end
					end

					local dcaZoneOk = ((qI.rangePos or 0.5) <= 0.55) or (dropFromAvgPct >= 25)
					if triggerOk and readyBounce and dcaZoneOk and (cooled or fellAgain) then
						-- Batas konsentrasi total per aset (termasuk modal lama!) agar tidak ALL-IN 1 koin nyangkut
						local maxEqCapPct = tier == 3 and 0.35 or (tier == 2 and 0.24 or 0.09)
						local curVal = qty * (sellP or curP)
						local curExposure = math.max(modal, curVal)
						local roomRp = math.floor(totalEq * maxEqCapPct - curExposure)

						if roomRp >= minO then
							-- Target pantulan realistis murni Fisika FLOP: maksimal antara Harga Normal & Proyeksi OU +10m
							local proj10 = math.max(
								tonumber(qI.projPrice10m) or 0,
								dasar,
								curP * 1.08
							)
							-- Target modal rata-rata baru: minimal 5% di bawah target pantulan ATAU tarik 50% lebih dekat ke harga kini
							local targetAvg = math.min(proj10 * 0.945, curP + (avgModal - curP) * 0.50)
							targetAvg = math.max(curP * 1.015, math.min(avgModal * 0.96, targetAvg))

							-- Rumus eksak aljabar modal yang dibutuhkan agar rata-rata turun ke targetAvg:
							local denom = (targetAvg / curP) - 1
							local idealRp = denom > 0.005 and math.floor((modal - targetAvg * qty) / denom) or math.floor(modal * 0.8)
							idealRp = math.max(minO, idealRp)

							-- Batasi juga per sekali tembak sesuai Tier (HIGH max 35% kas, MED max 24% kas, LOW max 10% kas)
							local maxCashPct = tier == 3 and 0.35 or (tier == 2 and 0.24 or 0.10)
							if dropFromAvgPct >= 30 and tier >= 2 then maxCashPct += 0.10 end
							local capCashRp = math.floor(siapKas * maxCashPct)
							local dcaRp = math.min(idealRp, roomRp, capCashRp, siapKas)
							if C.sizingMode == "manual" then
								dcaRp = math.min(roomRp, math.floor(siapKas * math.clamp(C.orderPct or 25, 10, 60) / 100))
							end

							if dcaRp >= minO then
								-- Simulasikan modal rata-rata baru (termasuk fee beli 0.3% resmi FlopApp!) & pastikan turun >= 2% & prospek cuan > +3%!
								local addQty = (dcaRp * (1 - F.getFeeRate())) / curP
								local newAvg = (modal + dcaRp) / (qty + addQty)
								local avgDropPct = (1 - newAvg / avgModal) * 100
								local upsideToTargetPct = newAvg > 0 and ((proj10 / newAvg - 1) * 100) or 0

								if avgDropPct >= 2.0 and upsideToTargetPct >= 3.0 then
									local priorityScore = (tier * 45)
										+ (isOverNormal and 25 or 0)
										+ math.min(40, dropFromAvgPct)
										+ math.min(20, upsideToTargetPct * 0.6)
									table.insert(out, {
										id = id, avgModal = avgModal, newAvg = newAvg, avgDropPct = avgDropPct,
										curPrice = curP, dasar = dasar, proj10 = proj10, upsidePct = upsideToTargetPct,
										dropPct = dropFromAvgPct, dcaRp = dcaRp, tier = tier, sifat = meta.sifat,
										modeTag = modeTag, isOverNormal = isOverNormal, priorityScore = priorityScore, qI = qI,
									})
								end
							end
						end
					end
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.priorityScore > b.priorityScore end)
	return out
end

function F.runAutoTrade(isManualTrigger)
	if not isManualTrigger and not C.autoTrade then return end
	if ST.autoBusy then return end
	ST.autoBusy = true
	local okRun, errRun = pcall(function()
		if not F.refreshAkun(false) then return end
		local acc = F.getActiveAccount()
		if not acc then return end
		local st = F.getStyle()
		local fee = F.getFeeRate()
		local candsPreview = F.getBestBuyCandidates(acc, st)
		local adaPeluangBagus = #candsPreview > 0 and (candsPreview[1].isBottomRebound or candsPreview[1].diskonPct >= 5 or candsPreview[1].confidence >= 68 or F.isBreakoutValid(candsPreview[1]))

		-- TAHAP 1: SMART UNLIMITED RIDE (500M -> TANPA BATAS! JUAL CEPAT SEBELUM DROP JAUH + ANTI-MINUS)
		for id, qtyRaw in pairs(acc.aset or {}) do
			local qty = tonumber(qtyRaw) or 0
			if qty > 0 then
				local meta = ST.ASET_BY_ID[id]
				if not (meta and meta.jenis == "Valas") then
					local _, sellP = F.getBuySellPrice(id)
					local modal = (acc.modal and tonumber(acc.modal[id])) or 0
					local netVal = qty * (sellP or 0) * (1 - fee)
					local pnlRp  = netVal - modal
					local pnlPct = modal > 0 and ((netVal / modal - 1) * 100) or 0

					ST.peakPnlById[id] = math.max(ST.peakPnlById[id] or pnlPct, pnlPct)
					ST.peakRpById[id]  = math.max(ST.peakRpById[id] or pnlRp, pnlRp)
					if not ST.entryTickById[id] then ST.entryTickById[id] = ST.currentJam end
					local heldTicks = math.max(0, ST.currentJam - ST.entryTickById[id])

					local useRpMode = (C.minProfitRp or 0) > 0
					local tpPctTarget = math.max(3, tonumber(C.takeProfitPct) or 10)
					-- FIX v5.8: OR (bukan AND-only Rp!) agar aset bermodal kecil/menengah tetap panen saat >= takeProfitPct, aset besar tetap panen di >= minProfitRp!
					local inProfitZone = (useRpMode and pnlRp >= C.minProfitRp) or (pnlPct >= tpPctTarget)
					local hitMaxRp = useRpMode and (C.maxProfitRp or 0) > 0 and (pnlRp >= C.maxProfitRp)
					local qI = ST.analysisById[id]
					local curDasar = (meta and tonumber(meta.dasar)) or 0
					local curPrice = (qI and qI.price) or sellP or 0

					-- Auto-Trade v5.8: 100% Pure FLOP Physics (0 HTTP lag, AI 9Router dinonaktifkan dari Auto-Trade!)
					local fwd, fwdConf = F.predictForward(id, true)
					local jarakTurun = (ST.pumpLockById[id] and (ST.currentJam - ST.pumpLockById[id]) <= 3) and 1.1 or 1.8
					local peakPct = ST.peakPnlById[id]

					-- Physics Normal-Cross Fast Compound: untung bersih >= +4.5% saat tembus Normal / zona atas 12J
					local overNormalHarvest = pnlRp > 0 and pnlPct >= 4.5 and (
						(curDasar > 0 and curPrice >= curDasar * 1.015)
						or (qI and (qI.rangePos or 0) >= 0.72)
					) and (fwd == "DROP" or (qI and (qI.chg1t or 0) <= -0.25) or peakPct >= (pnlPct + 1.2))

					-- Peak-12J Range Harvest v5.9: di suasana Lesu/sideways, panen cepat untung bersih >= +1.5% (lewat fee 0.3%) saat menyentuh Tertinggi 12J & mulai berbalik!
					local peak12hHarvest = pnlRp > 0 and pnlPct >= 1.5
						and qI and (qI.rangePos or 0) >= 0.85
						and (fwd == "DROP" or (qI.chg1t or 0) <= -0.15 or peakPct >= (pnlPct + 0.8))

					-- Deteksi DROP JAUH (Pure Physics Big Drop Protection): langsung kunci untung sebelum berbalik rugi!
					local isBigDropWarning = pnlRp > 0 and (
						overNormalHarvest
						or peak12hHarvest
						or (fwd == "DROP" and qI and ((qI.rangePos or 0) >= 0.76 or (qI.forecast5m or 0) <= -1.8 or (qI.chg1t or 0) <= -1.0))
					)

					local shouldSell, sellWhy = false, ""

					if hitMaxRp and pnlRp > 0 then
						-- Opsional hanya jika user manual mengisi Max Target > 0; jika 0 = Unlimited Ride!
						if fwd == "NAIK" and qI and (qI.chg1t > 0.8 or (qI.forecast5m or 0) >= 1.5) then
							ST.smartStatusById[id] = ("Untung +%s -> Masih MEROKET, lanjut tahan!"):format(F.formatRp(pnlRp))
						else
							shouldSell = true
							sellWhy = ("Target Max Tercapai (+%s) — %s"):format(F.formatRp(pnlRp), fwd)
						end
					elseif inProfitZone and pnlRp > 0 then
						-- UNLIMITED RIDE + FAST COMPOUND: tahan selama masih NAIK; begitu prediksi DROP / turun dari peak -> LANGSUNG PANEN!
						if fwd == "DROP" then
							shouldSell = true
							sellWhy = ("Fisika Lock +%s (%+.1f%% | Prediksi DROP %d%%)"):format(F.formatRp(pnlRp), pnlPct, fwdConf)
						elseif peakPct >= (pnlPct + jarakTurun) then
							shouldSell = true
							sellWhy = ("Amankan Puncak +%s (%+.1f%%, turun -%.1f%% dr peak)"):format(F.formatRp(pnlRp), pnlPct, peakPct - pnlPct)
						else
							ST.smartStatusById[id] = ("Untung +%s (%+.1f%%) • %s -> TAHAN UNLIMITED!"):format(F.formatRp(pnlRp), pnlPct, fwd)
						end
					elseif isBigDropWarning then
						-- Kunci untung lebih awal saat tembus Normal / puncak 12J sebelum DROP agar modal cepat berputar!
						shouldSell = true
						sellWhy = overNormalHarvest
							and ("Fast Compound +%s (%+.1f%% di atas Normal/Puncak)"):format(F.formatRp(pnlRp), pnlPct)
							or (peak12hHarvest
								and ("Panen Puncak 12J +%s (%+.1f%%, range %.0f%%)"):format(F.formatRp(pnlRp), pnlPct, (qI and qI.rangePos or 0) * 100)
								or ("Kunci Untung +%s SEBELUM DROP JAUH (+5m: %+.1f%%)"):format(F.formatRp(pnlRp), qI and qI.forecast5m or 0))
					elseif (not C.noSellAtLoss) and pnlPct <= -C.stopLossPct then
						shouldSell = true
						sellWhy = ("Batas Rugi (%.1f%% / %s)"):format(pnlPct, F.formatRp(pnlRp))
					elseif (not C.noSellAtLoss) and pnlPct <= -(C.stopLossPct * 0.65) and fwd == "DROP" and fwdConf >= 65 then
						shouldSell = true
						sellWhy = ("Smart Cut-Loss %.1f%% (Prediksi terus DROP)"):format(pnlPct)
					elseif C.autoRotateStale and heldTicks >= 15 and pnlPct <= 1.5 and adaPeluangBagus and fwd ~= "NAIK" and (pnlRp > 0 or (not C.noSellAtLoss and pnlPct >= -1.0)) then
						shouldSell = true
						sellWhy = ("Rotasi Aset Macet (%d mnt, +%s) -> pindah ke titik dasar"):format(heldTicks, F.formatRp(pnlRp))
					else
						if pnlRp > 0 then
							ST.smartStatusById[id] = ("+%s (%+.1f%%) • +5m %+.1f%% -> TAHAN"):format(F.formatRp(pnlRp), pnlPct, qI and qI.forecast5m or 0)
						else
							local avgM = modal / qty
							local dropAvg = avgM > 0 and ((1 - (sellP or 0) / avgM) * 100) or 0
							local dcaHint = (C.allowDca and dropAvg >= 15) and (" • Siap Serok (-" .. string.format("%.0f%%", dropAvg) .. " dr Avg)") or ""
							ST.smartStatusById[id] = ("%s (%+.1f%%) • %s%s"):format(F.formatRp(pnlRp), pnlPct, C.noSellAtLoss and "ANTI-MINUS: HOLD" or fwd, dcaHint)
						end
					end

					if shouldSell then
						F.executeSellUnit(id, qty, true, sellWhy, true)
						task.wait(0.35)
					end
				end
			end
		end

		-- AUTO-TOPUP JIKA AKTIF & SALDO MENIPIS (AKUN ASLI)
		acc = F.getActiveAccount()
		local kpi = F.computeKPIs()
		if C.autoTopUp and not C.paperTrade and kpi.saldo < 2000 then
			local dompet = F.getWalletUang()
			local isiRp = math.min(math.floor(C.autoTopUpAmountRp), math.floor(dompet))
			if isiRp >= 1000 then
				if F.executeWallet("isi", isiRp) then
					F.refreshAkun(true); acc = F.getActiveAccount(); kpi = F.computeKPIs()
				end
			end
		end

		-- TAHAP 2 (PRIORITAS UTAMA): PURE FLOP PHYSICS MULTI-BUY (WAJIB DISKON DI BAWAH NORMAL, 0ms TANPA AI 9ROUTER!)
		local kandidat = F.getBestBuyCandidates(acc, st)
		local maxPos = F.getMaxPositions()
		local usedSlots = kpi.tradePosCount or kpi.posCount

		-- Agentic Rebalance: jika ada Jackpot Diskon 5/5 tapi slot penuh atau kas tipis, lepas 1 posisi datar yg SUDAH UNTUNG (> Rp0!)
		if C.sizingMode == "agentic" and #kandidat > 0 then
			local topPct, topScore = F.decideAgenticBuy(kandidat[1], nil, kpi)
			if topScore >= 5 and topPct >= 14 and (usedSlots >= maxPos or kpi.saldo < 2000) then
				for oid, oqtyRaw in pairs(acc.aset or {}) do
					local oqty = tonumber(oqtyRaw) or 0
					local ometa = ST.ASET_BY_ID[oid]
					if oqty > 0 and not (ometa and ometa.jenis == "Valas") then
						local _, osp = F.getBuySellPrice(oid)
						local omod = (acc.modal and tonumber(acc.modal[oid])) or 0
						local onet = oqty * (osp or 0) * (1 - fee)
						local opnlRp = onet - omod
						local opnl = omod > 0 and ((onet / omod - 1) * 100) or 0
						local ofwd = F.predictForward(oid, true)
						local okNoLoss = (not C.noSellAtLoss) or (opnlRp > 0)
						if okNoLoss and opnl >= -1.5 and opnl <= 2.5 and ofwd ~= "NAIK" then
							ST.agentThought = ("Rebalance: lepas %s (+%s) demi Diskon %s 5/5!"):format(oid, F.formatRp(opnlRp), kandidat[1].id)
							F.executeSellUnit(oid, oqty, true, "Fisika Rebalance -> Diskon " .. kandidat[1].id, true)
							task.wait(0.35)
							acc = F.getActiveAccount(); kpi = F.computeKPIs()
							usedSlots = kpi.tradePosCount or kpi.posCount
							break
						end
					end
				end
			end
		end

		local beliBaru = 0
		if usedSlots >= maxPos then
			ST.agentThought = ("Slot trading penuh (%d/%d, Valas tdk dihitung) — kawal profit & pantau drop!"):format(usedSlots, maxPos)
		elseif kpi.saldo < 1000 then
			ST.agentThought = ("Tunai FLOP %s (< Rp1.000) — tunggu panen/Top Up."):format(F.formatRp(kpi.saldo))
		else
			local maxBuyThisScan = math.min(5, math.max(1, maxPos - usedSlots))
			for _, qI in ipairs(kandidat) do
				usedSlots = kpi.tradePosCount or kpi.posCount
				if usedSlots >= maxPos or beliBaru >= maxBuyThisScan or kpi.saldo < 1000 then break end
				local pct, score, alasan = F.decideAgenticBuy(qI, nil, kpi)
				if pct > 0 then
					local rp = F.calcOrderRp(kpi, pct, (maxPos - usedSlots) <= 1, false, qI.sifat)
					if rp >= 1000 then
						local rTag = qI.sifat == "liar" and "HIGH" or (qI.sifat == "sedang" and "MED" or "LOW")
						ST.agentThought = ("BELI FISIKA %s [%s|Diskon %.0f%%] -> %d%% (%s)"):format(qI.id, rTag, qI.diskonPct or 0, pct, F.formatRp(rp))
						if F.executeBuy(qI.id, rp, alasan, false) then
							beliBaru += 1
							if score >= 4 and C.webhookOnTrade then
								task.spawn(F.sendDiscord, "SMART BUY " .. qI.id .. " (" .. pct .. "%)", alasan, 16766720, {
									{ name = "Modal Masuk", value = F.formatRp(rp) .. " (" .. pct .. "%)", inline = true },
									{ name = "Diskon dr Normal", value = ("-%.1f%% (+10m %+.1f%%)"):format(qI.diskonPct or 0, qI.forecast10m or 0), inline = true },
									{ name = "Tier / Sektor", value = rTag .. " • " .. qI.jenis .. " (" .. score .. "/5)", inline = true },
								})
							end
							acc = F.getActiveAccount(); kpi = F.computeKPIs()
							task.wait(0.35)
						end
					else
						break
					end
				else
					F.pushLog("Tunda beli " .. qI.id .. " (fisika: belum cukup diskon/rawan drop)")
				end
			end
			if beliBaru == 0 then
				ST.agentThought = #kandidat > 0
					and ("Intai %d aset diskon (teratas %s -%.0f%% dr Normal)..."):format(#kandidat, kandidat[1].id, kandidat[1].diskonPct or 0)
					or "Fisika FLOP: menunggu aset diskon di bawah Harga Normal..."
			end
		end

		-- TAHAP 3: SMART AVERAGE-DOWN v5.8 MURNI FISIKA FLOP (0ms, Tanpa AI 9Router, Fokus HIGH > MEDIUM)
		if C.allowDca and kpi.saldo >= 1000 then
			local avgDownList = F.evaluateAverageDown(acc, kpi)
			local dcaDoneThisScan = 0
			local maxDcaPerScan = beliBaru == 0 and 2 or 1
			for _, topD in ipairs(avgDownList) do
				if dcaDoneThisScan >= maxDcaPerScan or kpi.saldo < 1000 then break end
				if beliBaru == 0 or topD.isOverNormal or topD.dropPct >= 18 then
					local rp = math.min(topD.dcaRp, math.floor(kpi.saldo * 0.90))
					if rp >= 1000 then
						local rTag = topD.tier == 3 and "HIGH" or (topD.tier == 2 and "MED" or "LOW")
						local why = ("Fisika Avg-Down [%s|%s] Modal %s -> %s (-%.1f%%) | Target %s (+%.1f%%)"):format(
							rTag, topD.modeTag, F.formatRp(topD.avgModal), F.formatRp(topD.newAvg), topD.avgDropPct,
							F.formatRp(topD.proj10), topD.upsidePct
						)
						ST.agentThought = ("AVG-DOWN %s [%s]: %s -> %s (+%.0f%% ke Normal)"):format(topD.id, rTag, F.formatRp(topD.avgModal), F.formatRp(topD.newAvg), topD.upsidePct)
						if F.executeBuy(topD.id, rp, why, true) then
							dcaDoneThisScan += 1
							ST.lastDcaTick[topD.id] = ST.currentJam
							ST.lastDcaPrice[topD.id] = topD.curPrice
							acc = F.getActiveAccount(); kpi = F.computeKPIs()
							task.wait(0.35)
						end
					end
				end
			end
		end
	end)
	ST.autoBusy = false
	if not okRun then F.pushLog("AutoTrade err: " .. tostring(errRun)) end
end

function F.handleNewsShock(top)
	if not top or not top.id then return end
	local pct = math.abs(tonumber(top.p) or 0)
	local up = (top.a or 0) > 0
	local id = tostring(top.id)
	local st = F.getStyle()
	if not C.autoTrade then return end
	local acc = F.getActiveAccount()
	if not acc then return end
	local owned = (acc.aset and acc.aset[id]) or 0

	if up and pct >= st.crashPct and owned > 0 then
		ST.pumpLockById[id] = ST.currentJam
		F.pushLog(("Berita %s melonjak +%.1f%% -> profit langsung dikawal ketat!"):format(id, pct))
	elseif (not up) and pct >= st.crashPct and owned > 0 then
		-- Berita crash pada aset yang dipegang: jika masih UNTUNG BERSIH > Rp0, langsung amankan profit!
		local _, sellP = F.getBuySellPrice(id)
		local modal = (acc.modal and tonumber(acc.modal[id])) or 0
		local netVal = owned * (sellP or 0) * (1 - F.getFeeRate())
		local pnlRp = netVal - modal
		if pnlRp > 0 then
			F.pushLog(("Berita %s crash -%.1f%% -> amankan untung +%s seketika!"):format(id, pct, F.formatRp(pnlRp)))
			F.executeSellUnit(id, owned, true, ("Amankan Profit Berita Crash -%.1f%%"):format(pct), true)
		end
	elseif (not up) and pct >= st.crashPct and owned <= 0 then
		local meta = ST.ASET_BY_ID[id]
		local qI = ST.analysisById[id]
		local kpi = F.computeKPIs()
		local maxPos = F.getMaxPositions()
		local usedSlots = kpi.tradePosCount or kpi.posCount
		-- Snipe berita crash hanya jika benar-benar diskon di bawah Normal (dasar) & bukan LOW RISK biasa!
		local disk = (qI and qI.diskonPct) or 0
		local tier = F.getRiskTier(meta and meta.sifat)
		if F.isAssetInGroup(meta, st) and usedSlots < maxPos and disk >= (tier == 1 and 12 or 3) then
			local slotsLeft = math.max(1, maxPos - usedSlots)
			local baseSnipe = tier == 3 and 22 or (tier == 2 and 14 or 5)
			local smartSnipe = slotsLeft <= 1 and (tier == 3 and 60 or 35) or math.clamp(baseSnipe + (pct >= 12 and 4 or 0), 5, 28)
			local snipePct = C.sizingMode == "agentic" and smartSnipe or C.orderPct
			local rp = F.calcOrderRp(kpi, snipePct, slotsLeft <= 1, false, meta and meta.sifat)
			if rp >= 1000 then
				ST.agentThought = ("Berita %s anjlok -%.1f%% (Diskon %.0f%%) -> sambar %d%%!"):format(id, pct, disk, snipePct)
				F.executeBuy(id, rp, ("Fisika Snipe Crash -%.1f%% (Diskon %.0f%%)"):format(pct, disk), false)
			end
		end
	end
end

------------------- AUTO NGAMEN v6.3 (100% NATIVE OSU SYNC + CLASSIC BEAT-SYNC) -------------------
local CLASSIC_NGAMEN_JEDA = {
	Kecrekan = 0.80, Galon = 0.84, Ukulele = 0.88,
	Gitar = 1.00, Listrik = 0.92, DJ = 0.94,
}

function F.pushNgamenLog(msg)
	local ng = ST.ngamen
	local line = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
	table.insert(ng.logs, 1, line)
	while #ng.logs > 20 do table.remove(ng.logs) end
	if UI.ngamenLogLbl and UI.ngamenLogLbl.Parent then
		UI.ngamenLogLbl.Text = table.concat(ng.logs, "\n", 1, math.min(10, #ng.logs))
	end
end

function F.getNgamenRemote()
	local ng = ST.ngamen
	if ng.remote and ng.remote.Parent then return ng.remote end
	local remFolder = S.ReplicatedStorage:FindFirstChild("Remotes")
	local rem = remFolder and remFolder:FindFirstChild("Ngamen")
	if rem then ng.remote = rem end
	return rem
end

function F.getNgamenOsuData()
	local ng = ST.ngamen
	if ng.osuData then return ng.osuData end
	local mod = S.ReplicatedStorage:FindFirstChild("NgamenOsuData")
	if mod and mod:IsA("ModuleScript") then
		local ok, data = pcall(require, mod)
		if ok and type(data) == "table" then ng.osuData = data end
	end
	return ng.osuData
end

function F.getPengamenData()
	local ng = ST.ngamen
	if ng.pengamenData then return ng.pengamenData end
	local mod = S.ReplicatedStorage:FindFirstChild("PengamenData")
	if mod and mod:IsA("ModuleScript") then
		local ok, data = pcall(require, mod)
		if ok and type(data) == "table" then ng.pengamenData = data end
	end
	return ng.pengamenData
end

-- Baca jam lagu Osu persis rumus resmi NgamenOsuUI (dump_NgamenOsuUI.lua:3937)
local function getOsuJam(st)
	if not st then return 0 end
	local raw = st.jam and (st.jam + (os.clock() - (tonumber(st.jamOs) or os.clock())))
		or (workspace:GetServerTimeNow() - (tonumber(st.mulai) or 0))
	return raw - (tonumber(st.geser) or 0)
end

-- Hitung posisi layar (Vector2) persis rumus NgamenOsuUI (dump_NgamenOsuUI.lua:1060-1075, 2915)
local function getOsuNotePos(bidang, note)
	if not bidang or not bidang.Parent or not note then return nil end
	local ok, pos, sz = pcall(function() return bidang.AbsolutePosition, bidang.AbsoluteSize end)
	if not ok or not pos or not sz or sz.X < 10 or sz.Y < 10 then return nil end
	local w, h = sz.X, sz.Y
	local d = math.floor(math.clamp(h * 0.19, 64, 128))
	return pos + Vector2.new(d / 2 + (tonumber(note.x) or 0.5) * (w - d), d / 2 + (tonumber(note.y) or 0.5) * (h - d))
end

-- Aktif/matikan flag auto-play native NgamenOsuUI (v_u_1068 di RenderStepped)
function F.setNativeOsuAuto(enable)
	local ng = ST.ngamen
	local setUp = (type(debug) == "table" and type(debug.setupvalue) == "function" and debug.setupvalue)
		or (type(setupvalue) == "function" and setupvalue)
	if not setUp or not ng.renderFn or not ng.autoUpIdx then
		ng.nativeAutoOn = false
		return false
	end
	local want = enable == true
	if ng.nativeAutoOn == want then return true end
	local ok = pcall(setUp, ng.renderFn, ng.autoUpIdx, want)
	if ok then
		ng.nativeAutoOn = want
		return true
	end
	ng.nativeAutoOn = false
	return false
end

-- Bersihkan virtual touch dari tabel v_u_881 (posTahan) milik NgamenOsuUI
function F.clearNgamenFakeTouch()
	local ng = ST.ngamen
	if ng.touchTbl and ng.fakeTouch then
		pcall(function() ng.touchTbl[ng.fakeTouch] = nil end)
	end
	ng.fakeTouchActive = false
end

-- Lepaskan semua hook/tahanan auto ngamen dengan aman saat dimatikan atau cleanup
function F.releaseNgamenPointer()
	F.setNativeOsuAuto(false)
	F.clearNgamenFakeTouch()
end

-- Ikat ke callback RenderStepped asli NgamenOsuUI (sekali scan, O(1) akses tiap frame)
function F.bindOsuEngine(force)
	local ng = ST.ngamen
	local now = os.clock()
	if not force and ng.renderFn and ng.osuGui and ng.osuGui.Parent then return true end
	if not force and (now - ng.lastBindScan) < 1.2 then return ng.renderFn ~= nil end
	ng.lastBindScan = now

	local getupFn = (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues)
		or (type(getupvalues) == "function" and getupvalues)
	if not getupFn then return false end
	local getinfoFn = (type(debug) == "table" and type(debug.getinfo) == "function" and debug.getinfo) or nil
	local iscFn = (type(iscclosure) == "function") and iscclosure or nil

	local function inspectCandidate(fn)
		if type(fn) ~= "function" then return false end
		if iscFn then
			local okC, isC = pcall(iscFn, fn)
			if okC and isC then return false end
		end
		local okU, ups = pcall(getupFn, fn)
		if not okU or type(ups) ~= "table" then return false end

		local osuGui, bidang, bidangIdx, osuData = nil, nil, nil, nil
		local maxIdx = 0
		for k, v in pairs(ups) do
			if type(k) == "number" and k > maxIdx then maxIdx = k end
			if typeof(v) == "Instance" then
				local okN, cls, nm = pcall(function() return v.ClassName, v.Name end)
				if okN then
					if cls == "ScreenGui" and nm == "NgamenOsuGui" then osuGui = v
					elseif cls == "Frame" and nm == "Bidang" then bidang = v; bidangIdx = k end
				end
			elseif type(v) == "table" and type(rawget(v, "bagianSlider")) == "function" and type(rawget(v, "LAGU")) == "table" then
				osuData = v
			end
		end
		if not osuGui or not bidang then return false end

		-- Cari index boolean v_u_1068 (APIT 2 function: segarSpinner & kepalaSlider; BUKAN v_u_19 IsStudio yg diapit Sound & Player!)
		local autoIdx, ketukFn, posTahanFn = nil, nil, nil
		for i = 2, maxIdx - 1 do
			if type(ups[i]) == "boolean" and type(ups[i - 1]) == "function" and type(ups[i + 1]) == "function" then
				autoIdx = i
				if type(ups[i - 2]) == "function" then posTahanFn = ups[i - 2] end
				break
			end
		end
		-- Ambil fungsi ketuk (tepat sebelum Bidang, atau cek nama fungsi)
		if bidangIdx and type(ups[bidangIdx - 1]) == "function" then
			ketukFn = ups[bidangIdx - 1]
		elseif getinfoFn then
			for i = 1, maxIdx do
				if type(ups[i]) == "function" then
					local okI, inf = pcall(getinfoFn, ups[i])
					if okI and type(inf) == "table" and inf.name == "ketuk" then ketukFn = ups[i]; break end
				end
			end
		end
		-- Ambil tabel v_u_881 (sentuhan aktif) dari upvalue #1 posTahan untuk slider/spinner Natural mode
		local touchTbl = nil
		if posTahanFn then
			local okP, pUps = pcall(getupFn, posTahanFn)
			if okP and type(pUps) == "table" and type(pUps[1]) == "table" then
				touchTbl = pUps[1]
			end
		end

		ng.renderFn = fn
		ng.osuGui = osuGui
		ng.bidang = bidang
		ng.autoUpIdx = autoIdx
		ng.stUpIdx = 1
		ng.modeUpIdx = 2
		ng.ketukFn = ketukFn
		ng.touchTbl = touchTbl
		if osuData then ng.osuData = osuData end
		local setUp = (type(debug) == "table" and type(debug.setupvalue) == "function" and debug.setupvalue)
			or (type(setupvalue) == "function" and setupvalue)
		ng.nativeAutoSupported = (setUp ~= nil and autoIdx ~= nil)
		ng.engineLabel = ng.nativeAutoSupported and "NATIVE OSU ENGINE (100% SS)"
			or (ketukFn and "NATIVE KETUK() SYNC" or "PROTOCOL KETUKOSU FALLBACK")
		F.protectGuiFromOsu()
		F.pushNgamenLog(("Engine Osu terhubung: %s (autoIdx=%s, ketuk=%s)"):format(
			ng.engineLabel, tostring(autoIdx or "-"), tostring(ketukFn ~= nil)))
		return true
	end

	-- Jalur 1 (tercepat & paling akurat): scan getconnections(RunService.RenderStepped)
	local getconns = (type(getconnections) == "function") and getconnections or nil
	if getconns then
		local okC, conns = pcall(getconns, S.RunService.RenderStepped)
		if okC and type(conns) == "table" then
			for i = 1, #conns do
				local okF, fn = pcall(function() return conns[i].Function end)
				if okF and inspectCandidate(fn) then return true end
			end
		end
	end

	-- Jalur 2 fallback: scan getgc(false)
	local getgcFn = (type(getgc) == "function") and getgc or nil
	if getgcFn then
		local okG, fns = pcall(getgcFn, false)
		if okG and type(fns) == "table" then
			for i = 1, #fns do
				if inspectCandidate(fns[i]) then return true end
			end
		end
	end
	return false
end

-- Anti-Hide UI saat Ngamen berlangsung: whitelist ScreenGui kita di tabel v_u_28 milik NgamenOsuUI + DisplayOrder tinggi
function F.protectGuiFromOsu()
	local ng = ST.ngamen
	if not UI.gui or not UI.gui.Parent then return false end
	pcall(function() UI.gui.DisplayOrder = 100 end)
	if not ng.hudWhitelistTbl then
		local getgcFn = (type(getgc) == "function") and getgc or nil
		if getgcFn then
			local okG, objs = pcall(getgcFn, true)
			if okG and type(objs) == "table" then
				for i = 1, #objs do
					local t = objs[i]
					if type(t) == "table" and rawget(t, "NgamenOsuGui") == true and rawget(t, "IntroGui") == true then
						ng.hudWhitelistTbl = t
						break
					end
				end
			end
		end
	end
	if ng.hudWhitelistTbl then
		ng.hudWhitelistTbl[UI.gui.Name] = C.ngamenKeepGui and true or nil
		ng.guiWhitelisted = C.ngamenKeepGui == true
	end
	if C.ngamenKeepGui and not UI.gui.Enabled then
		pcall(function() UI.gui.Enabled = true end)
	end
	return ng.guiWhitelisted
end

-- Format angka skor dengan titik ribuan (418391 -> "418.391") sesuai Papan Skor game
function F.formatScoreDot(n)
	local s = tostring(math.floor(math.max(0, tonumber(n) or 0) + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return out:gsub("^%.", "")
end

-- Format durasi detik -> "m:ss"
function F.formatDurMMSS(sec)
	local t = math.max(0, math.floor(tonumber(sec) or 0))
	return ("%d:%02d"):format(math.floor(t / 60), t % 60)
end

-- Ambil daftar lagu resmi dari NgamenOsuData.LAGU
function F.getOsuSongList()
	local osuData = F.getNgamenOsuData()
	if osuData and type(osuData.LAGU) == "table" and #osuData.LAGU > 0 then
		return osuData.LAGU
	end
	return {}
end

function F.isSongInPlaylist(songId)
	local idNum = tonumber(songId)
	if not idNum or type(C.ngamenPlaylist) ~= "table" then return false end
	for _, v in ipairs(C.ngamenPlaylist) do
		if tonumber(v) == idNum then return true end
	end
	return false
end

function F.toggleSongInPlaylist(songId)
	local idNum = tonumber(songId)
	if not idNum then return false end
	if type(C.ngamenPlaylist) ~= "table" then C.ngamenPlaylist = {} end
	for i, v in ipairs(C.ngamenPlaylist) do
		if tonumber(v) == idNum then
			table.remove(C.ngamenPlaylist, i)
			F.saveConfig()
			return false
		end
	end
	table.insert(C.ngamenPlaylist, idNum)
	F.saveConfig()
	return true
end

function F.isSongAllowed(song)
	if type(song) ~= "table" or not song.id then return false end
	local hasBoombox = S.LocalPlayer and S.LocalPlayer:GetAttribute("Boombox") == true
	return (song.boombox ~= true) or hasBoombox
end

-- Baca rekor pribadi user untuk 1 lagu (dump_NgamenOsuPeringkat.lua:106-169)
function F.getMySongRecord(song, useSeason)
	if type(song) ~= "table" or not S.LocalPlayer then return nil, nil end
	local osuData = F.getNgamenOsuData()
	if useSeason then
		local raw = S.LocalPlayer:GetAttribute("NgamenRekorMusim")
		if type(raw) == "string" and raw ~= "" then
			local ok, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
			if ok and type(dec) == "table" then
				local val = tonumber(dec[tostring(song.id)])
				if val and val > 0 then return val, nil end
			end
		end
		return nil, nil
	end
	local raw = S.LocalPlayer:GetAttribute("NgamenRekor")
	if type(raw) ~= "string" or raw == "" then return nil, nil end
	local ok, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
	if not ok or type(dec) ~= "table" then return nil, nil end
	local isV2 = osuData and type(osuData.v2) == "function" and pcall(osuData.v2) and osuData.v2()
	local rec = (isV2 and dec[tostring(song.tingkat) .. "_" .. tostring(song.id)]) or dec[tostring(song.id)]
	if type(rec) == "table" then
		return tonumber(rec.skor), rec.huruf
	end
	return tonumber(rec), nil
end

-- Baca Papan Skor Top 10 untuk 1 lagu langsung dari ReplicatedStorage.Peringkat.Lagu / PeringkatMusim.Lagu
function F.readSongLeaderboard(songId, useSeason)
	local entries, myRank = {}, nil
	if not songId then return entries, nil, false end
	local folder = nil
	local seasonExists = false
	pcall(function()
		local pm = S.ReplicatedStorage:FindFirstChild("PeringkatMusim")
		local pmLagu = pm and pm:FindFirstChild("Lagu")
		seasonExists = (pmLagu ~= nil)
		if useSeason and pmLagu then
			folder = pmLagu
		else
			local pr = S.ReplicatedStorage:FindFirstChild("Peringkat")
			folder = pr and pr:FindFirstChild("Lagu")
		end
	end)
	local sv = folder and folder:FindFirstChild(tostring(songId))
	if sv and sv:IsA("StringValue") and type(sv.Value) == "string" and sv.Value ~= "" then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(sv.Value) end)
		if ok and type(dec) == "table" then
			entries = dec
			local myUid = S.LocalPlayer and S.LocalPlayer.UserId
			for i, e in ipairs(entries) do
				if type(e) == "table" and tonumber(e.id) == myUid then myRank = i; break end
			end
		end
	end
	return entries, myRank, seasonExists
end

-- Set target akurasi timing custom (34..100%) dan sinkronkan engine native / custom
function F.setNgamenAccuracy(pct)
	local v = math.clamp(math.floor((tonumber(pct) or 100) * 10 + 0.5) / 10, 34, 100)
	C.ngamenAccuracyPct = v
	C.ngamenMode = (v >= 99.95) and "perfect" or "natural"
	F.saveConfig()
	F.syncControls()
	if C.autoNgamen then
		F.setNativeOsuAuto((v >= 99.95) and C.ngamenSlider and ST.ngamen.nativeAutoSupported)
	end
	F.pushNgamenLog(("Target akurasi -> %.1f%% (%s)"):format(v, v >= 99.95 and "Native SS" or "Custom Timing"))
	pcall(F.renderNgamenTab)
end

-- Mainkan / kejar skor 1 lagu secara instan (otomatis mulai ngamen dulu bila sedang idle)
function F.playOsuSongNow(songId)
	local sid = tonumber(songId)
	if not sid then return false end
	local rem = F.getNgamenRemote()
	if not rem then F.notify("Auto Ngamen", "Remotes.Ngamen belum ditemukan!", 3); return false end
	local lp = S.LocalPlayer
	local char = lp and lp.Character
	local alat = char and char:GetAttribute("Ngamen")
	ST.ngamen.selectedSongId = sid
	ST.ngamen.lastSongId = sid
	task.spawn(function()
		if not alat then
			local pakai = lp and lp:GetAttribute("NgamenPakai")
			if not pakai or pakai == "" then
				F.notify("Auto Ngamen", "Pegang alat musik dulu di Lemari / Bang Genjreng!", 4)
				return
			end
			pcall(function() rem:FireServer("mulai") end)
			task.wait(0.7)
		end
		if lp and lp:GetAttribute("Set_NgamenGampang") == true then
			pcall(function()
				lp:SetAttribute("Set_NgamenGampang", false)
				local sr = S.ReplicatedStorage:FindFirstChild("Remotes") and S.ReplicatedStorage.Remotes:FindFirstChild("SimpanSetelan")
				if sr then sr:FireServer("NgamenGampang", false) end
			end)
			task.wait(0.25)
		end
		pcall(function() rem:FireServer("lagu", sid) end)
		local osuData = F.getNgamenOsuData()
		local info = osuData and type(osuData.lagu) == "function" and osuData.lagu(sid)
		F.pushNgamenLog("Memainkan lagu: " .. tostring(info and info.judul or sid))
	end)
	return true
end

-- Cari fungsi genjreng() asli milik NgamenUI dari GenjrengN.InputBegan agar animasi + audio + FireServer sinkron 100%
local function getClassicGenjrengFn(btn)
	local ng = ST.ngamen
	if ng.classicGenjrengFn and ng.classicBtnRef == btn and btn and btn.Parent then
		return ng.classicGenjrengFn
	end
	if not btn or not btn.Parent then return nil end
	local getconns = (type(getconnections) == "function") and getconnections or nil
	local getupFn = (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues)
		or (type(getupvalues) == "function" and getupvalues)
	if not getconns or not getupFn then return nil end
	local okC, conns = pcall(getconns, btn.InputBegan)
	if okC and type(conns) == "table" then
		for i = 1, #conns do
			local okF, fn = pcall(function() return conns[i].Function end)
			if okF and type(fn) == "function" then
				local okU, ups = pcall(getupFn, fn)
				if okU and type(ups) == "table" then
					for _, uv in pairs(ups) do
						if type(uv) == "function" then
							ng.classicGenjrengFn = uv
							ng.classicBtnRef = btn
							return uv
						end
					end
				end
			end
		end
	end
	return nil
end

-- Pilih ID lagu berikutnya dari Playlist (Urut/Loop), filter Boombox terkunci (dump_NgamenOsuUI.lua:3203)
local function pickPlayableSongId(advancePlaylist)
	local ng = ST.ngamen
	local hasBoombox = S.LocalPlayer and S.LocalPlayer:GetAttribute("Boombox") == true
	local osuData = F.getNgamenOsuData()
	local function isAllowedId(id)
		if not id then return false end
		if not osuData or type(osuData.lagu) ~= "function" then return true end
		local okL, info = pcall(osuData.lagu, id)
		if not okL or type(info) ~= "table" then return false end
		return (info.boombox ~= true) or hasBoombox
	end

	-- Bangun antrean playlist valid dari pilihan user
	local queue = {}
	if type(C.ngamenPlaylist) == "table" then
		for _, sid in ipairs(C.ngamenPlaylist) do
			if isAllowedId(sid) then table.insert(queue, tonumber(sid)) end
		end
	end

	if C.ngamenPlaylistMode == "loop" then
		if ng.selectedSongId and isAllowedId(ng.selectedSongId) then return ng.selectedSongId end
		if #queue > 0 then return queue[1] end
		if ng.lastSongId and isAllowedId(ng.lastSongId) then return ng.lastSongId end
	elseif #queue > 0 then
		if advancePlaylist then
			ng.playlistCursor = (ng.playlistCursor % #queue) + 1
		elseif ng.playlistCursor < 1 or ng.playlistCursor > #queue then
			ng.playlistCursor = 1
		end
		return queue[ng.playlistCursor]
	end

	if ng.selectedSongId and isAllowedId(ng.selectedSongId) then return ng.selectedSongId end
	if ng.lastSongId and isAllowedId(ng.lastSongId) then return ng.lastSongId end
	if ng.osuGui and ng.osuGui.Parent then
		local panel = ng.osuGui:FindFirstChild("PanelPilih") or ng.osuGui:FindFirstChild("PanelGelap")
		local pilihan = panel and panel:GetAttribute("Pilihan")
		if pilihan and isAllowedId(pilihan) then return pilihan end
	end
	if osuData and type(osuData.LAGU) == "table" then
		for _, lg in ipairs(osuData.LAGU) do
			if lg and lg.id and ((lg.boombox ~= true) or hasBoombox) then return lg.id end
		end
	end
	return nil
end

-- Classic Ngamen Beat-Sync (GenjrengN tepat irama server) + Auto Mulai + Auto Playlist/Replay Osu
function F.stepClassicNgamen(now)
	local ng = ST.ngamen
	local rem = F.getNgamenRemote()
	if not rem then return false end
	local lp = S.LocalPlayer
	local char = lp and lp.Character
	local alat = char and char:GetAttribute("Ngamen")
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	local ngGui = pg and pg:FindFirstChild("NgamenGui")
	local wadah = ngGui and ngGui:FindFirstChild("Wadah")
	local genjrengBtn = wadah and wadah:FindFirstChild("GenjrengN")

	-- 1. CLASSIC NGAMEN (Mode Gampang / 1 Tombol GenjrengN): ketuk PRESISI tepat pada beat server!
	local inOsuSong = (char and char:GetAttribute("NgamenLagu") ~= nil)
	local isClassicMode = (alat ~= nil) and (not inOsuSong) and (
		(lp and lp:GetAttribute("Set_NgamenGampang") == true)
		or (genjrengBtn and genjrengBtn.Visible and ngGui and ngGui.Enabled)
	)
	if isClassicMode then
		local pd = F.getPengamenData()
		local jeda = CLASSIC_NGAMEN_JEDA[alat]
		if pd and type(pd.jedaSasaran) == "function" then
			local okJ, jv = pcall(pd.jedaSasaran, alat)
			if okJ and type(jv) == "number" and jv > 0.1 then jeda = jv end
		end
		if jeda then
			local srvNow = workspace:GetServerTimeNow()
			local beat = math.floor(srvNow / jeda + 0.5)
			local err = math.abs(srvNow - beat * jeda)
			local win = ((tonumber(C.ngamenAccuracyPct) or 100) < 99.95) and 0.065 or 0.045
			if (alat ~= ng.lastClassicAlat or beat > ng.lastClassicBeat) and err <= win then
				ng.lastClassicBeat = beat
				ng.lastClassicAlat = alat
				local gFn = genjrengBtn and getClassicGenjrengFn(genjrengBtn)
				if gFn then
					pcall(gFn)
				else
					pcall(function() rem:FireServer("ketuk", beat, 2) end)
				end
				ng.classicHits += 1
				ng.hitsPas += 1
				ng.totalHits += 1
				ng.status = ("CLASSIC BEAT-SYNC (%s • Jeda %.2fd • PAS #%d)"):format(tostring(alat), jeda, ng.classicHits)
				return true
			end
			ng.status = ("CLASSIC SIAGA (%s • Jeda %.2fd • Semangat %.0f%%)"):format(
				tostring(alat), jeda, ((char and tonumber(char:GetAttribute("Semangat")) or 0) * 100))
			return true
		end
	end

	-- 2. AUTO MULAI & AUTO PLAYLIST / REPLAY LAGU OSU (hanya bila switch C.autoNgamenGuiTap aktif)
	if not C.autoNgamenGuiTap then return false end
	if not alat then
		local pakai = lp and lp:GetAttribute("NgamenPakai")
		if pakai and pakai ~= "" and ngGui and ngGui.Enabled and (now - ng.lastAutoAction) >= 2.2 then
			local b1 = wadah and wadah:FindFirstChild("NgamenBesarN")
			local b2 = wadah and wadah:FindFirstChild("NgamenN")
			if (b1 and b1.Visible) or (b2 and b2.Visible) then
				ng.lastAutoAction = now
				pcall(function() rem:FireServer("mulai") end)
				ng.status = "Auto-Mulai Ngamen dikirim (" .. tostring(pakai) .. ")..."
				F.pushNgamenLog("Auto-Mulai Ngamen (" .. tostring(pakai) .. ")")
				return true
			end
		end
	elseif not inOsuSong and (lp and lp:GetAttribute("Set_NgamenGampang") ~= true) then
		local mode = ng.osuMode
		if mode == "hasil" then
			if ng.hasilEnteredAt == 0 then ng.hasilEnteredAt = now end
			if (now - ng.hasilEnteredAt) >= 2.2 and (now - ng.lastAutoAction) >= 2.0 then
				local sid = pickPlayableSongId(true)
				if sid then
					ng.lastAutoAction = now
					ng.hasilEnteredAt = 0
					ng.selectedSongId = sid
					pcall(function() rem:FireServer("lagu", sid) end)
					local osuData = F.getNgamenOsuData()
					local lg = osuData and type(osuData.lagu) == "function" and osuData.lagu(sid)
					ng.status = "Auto-Playlist berikutnya: " .. tostring(lg and lg.judul or sid)
					F.pushNgamenLog("Auto-Playlist -> " .. tostring(lg and lg.judul or sid))
					return true
				end
			end
		elseif mode == "pilih" then
			ng.hasilEnteredAt = 0
			if (now - ng.lastAutoAction) >= 1.8 then
				local sid = pickPlayableSongId(false)
				if sid then
					ng.lastAutoAction = now
					ng.selectedSongId = sid
					pcall(function() rem:FireServer("lagu", sid) end)
					local osuData = F.getNgamenOsuData()
					local lg = osuData and type(osuData.lagu) == "function" and osuData.lagu(sid)
					ng.status = "Auto-Mulai lagu: " .. tostring(lg and lg.judul or sid)
					F.pushNgamenLog("Auto-Mulai -> " .. tostring(lg and lg.judul or sid))
					return true
				end
			end
		end
	end
	return false
end

function F.findNgamenSession(forceScan)
	local ng = ST.ngamen
	local now = os.clock()
	F.bindOsuEngine(forceScan)

	local getupVal = (type(debug) == "table" and type(debug.getupvalue) == "function" and debug.getupvalue)
		or (type(getupvalue) == "function" and getupvalue)
	local best = nil

	-- Jalur 1 (O(1) instan): baca langsung upvalue v_u_346 (st) & v_u_347 (mode) dari RenderStepped NgamenOsuUI!
	if ng.renderFn and getupVal then
		local okM, md = pcall(getupVal, ng.renderFn, ng.modeUpIdx or 2)
		if okM then ng.osuMode = (type(md) == "string") and md or nil end
		local okS, st = pcall(getupVal, ng.renderFn, ng.stUpIdx or 1)
		if okS and type(st) == "table" and type(rawget(st, "daftar")) == "table" and #rawget(st, "daftar") > 0 then
			best = st
		end
	end

	-- Jalur 2 fallback: scan getgc(true) bila getconnections tidak tersedia
	if not best and (forceScan or (now - ng.lastGcScan) >= 0.75) then
		ng.lastGcScan = now
		local getgcFn = (type(getgc) == "function") and getgc or nil
		if getgcFn then
			local bestMulai = -1
			local okGc, objs = pcall(getgcFn, true)
			if okGc and type(objs) == "table" then
				for i = 1, #objs do
					local t = objs[i]
					if type(t) == "table" then
						local daftar = rawget(t, "daftar")
						local aktif = rawget(t, "aktif")
						local nilai = rawget(t, "nilai")
						local kepala = rawget(t, "kepala")
						local jPas = rawget(t, "jPas")
						local lagu = rawget(t, "l")
						local mulai = tonumber(rawget(t, "mulai"))
						if type(daftar) == "table" and #daftar > 0
							and type(aktif) == "table" and type(nilai) == "table" and type(kepala) == "table"
							and type(jPas) == "number" and type(lagu) == "table" and mulai then
							local dur = tonumber(rawget(lagu, "dur")) or 999
							local jamEst = getOsuJam(t)
							if jamEst >= -5 and jamEst <= (dur + 4) and mulai >= bestMulai then
								best = t; bestMulai = mulai
							end
						end
					end
				end
			end
		end
	end

	if best then
		local l = best.l or {}
		local sid = best.id or l.id
		if sid then
			ng.lastSongId = sid
			if not ng.selectedSongId then ng.selectedSongId = sid end
		end
		local key = tostring(sid or "0") .. ":" .. tostring(math.floor(tonumber(best.mulai) or 0))
		if key ~= ng.songKey then
			F.clearNgamenFakeTouch()
			ng.session = best
			ng.songKey = key
			ng.sent = {}
			ng.tapped = {}
			ng.offsets = {}
			ng.scanIdx = 1
			ng.simPas = 0
			ng.simOke = 0
			ng.hasilEnteredAt = 0
			ng.lastJam = getOsuJam(best)
			ng.lastJamClock = now
			ng.status = ("OSU AKTIF: %s (BPM %.0f • %d not)"):format(tostring(l.judul or "Lagu"), tonumber(l.bpm) or 0, #best.daftar)
			F.pushNgamenLog(("Terhubung Osu: %s (%d not, Lv.%s)"):format(tostring(l.judul or "Lagu"), #best.daftar, tostring(best.tingkat or l.tingkat or 1)))
		else
			ng.session = best
		end
	else
		F.clearNgamenFakeTouch()
		ng.session = nil
		if not C.autoNgamenGuiTap then
			ng.status = "Siaga Osu (" .. ng.engineLabel .. ")..."
		end
	end
	return ng.session
end

function F.stepAutoNgamen()
	local ng = ST.ngamen
	if not C.autoNgamen then
		F.releaseNgamenPointer()
		return
	end
	local now = os.clock()
	local st = F.findNgamenSession(false)
	local targetAcc = math.clamp(tonumber(C.ngamenAccuracyPct) or 100, 34, 100)

	-- Target 100% + Slider ON + Native Engine tersedia -> aktifkan flag auto-play native NgamenOsuUI (v_u_1068)!
	local wantNative = (targetAcc >= 99.95) and (C.ngamenSlider == true) and ng.nativeAutoSupported
	F.setNativeOsuAuto(wantNative)

	if not st or st.selesai then
		F.clearNgamenFakeTouch()
		F.stepClassicNgamen(now)
		if ST.activePage == "ngamen" and (now - ng.lastUiRefresh) >= 0.35 then
			ng.lastUiRefresh = now
			pcall(F.renderNgamenTab)
		end
		return
	end

	-- Jika Native Auto-Play Engine aktif -> NgamenOsuUI sendiri mengeksekusi 100% Tap, Slider & Spinner tiap RenderStepped!
	if ng.nativeAutoOn then
		ng.status = ("NATIVE 100%% SS: %s (Skor %s • x%d)"):format(
			tostring(st.l and st.l.judul or "Lagu"), F.formatScoreDot(tonumber(st.skor) or 0), tonumber(st.combo) or 0)
		ng.scanIdx = math.max(1, tonumber(st.iLewat) or 1)
		if ST.activePage == "ngamen" and (now - ng.lastUiRefresh) >= 0.25 then
			ng.lastUiRefresh = now
			pcall(F.renderNgamenTab)
		end
		return
	end

	-- Jalur Custom Akurasi (34..99.9%) atau Fallback bila setupvalue tidak tersedia:
	-- Rumus resmi NgamenOsuData.akurasi: (pas*300 + oke*100) / (total*300) -> pPas = clamp((1.5*targetAcc - 50)/100, 0, 1)
	local rem = F.getNgamenRemote()
	local osuData = F.getNgamenOsuData()
	local jam = getOsuJam(st)
	local daftar = st.daftar
	local total = #daftar
	local jPas = math.max(0.05, tonumber(st.jPas) or 0.12)
	local jOke = math.max(jPas + 0.04, tonumber(st.jOke) or 0.22)
	local mel  = math.max(jOke + 0.04, tonumber(st.mel) or 0.27)
	local pPasTarget = math.clamp((1.5 * targetAcc - 50) / 100, 0, 1)

	if tonumber(st.iLewat) and st.iLewat > ng.scanIdx then ng.scanIdx = st.iLewat end
	while ng.scanIdx <= total do
		local n0 = daftar[ng.scanIdx]
		local endT = n0 and ((tonumber(n0.t) or 0) + (tonumber(n0.dur) or 0)) or 0
		if (ng.sent[ng.scanIdx] or st.nilai[ng.scanIdx] ~= nil) and jam > (endT + 0.1) then
			ng.scanIdx += 1
		elseif jam > (endT + mel + 0.15) then
			ng.scanIdx += 1
		else
			break
		end
	end

	local wantTouchPos = nil
	local hiScan = math.min(total, ng.scanIdx + 8)
	for idx = ng.scanIdx, hiScan do
		local note = daftar[idx]
		if note and st.nilai[idx] == nil then
			local tHit = tonumber(note.t) or 0
			local dur  = tonumber(note.dur) or 0
			local tEnd = tHit + dur
			local jenis = tonumber(note.jenis) or 0

			-- 1. Closed-loop timing controller agar akurasi akhir lagu presisi mendekati targetAcc (Full Combo!)
			local off = ng.offsets[idx]
			if not off then
				local wantOke = false
				if targetAcc < 99.95 and jenis == 0 then
					local doneN = ng.simPas + ng.simOke
					local liveAcc = doneN > 0 and ((ng.simPas * 300 + ng.simOke * 100) / (doneN * 300) * 100) or targetAcc
					if liveAcc > (targetAcc + 0.45) then
						wantOke = true
					elseif liveAcc < (targetAcc - 0.45) then
						wantOke = false
					else
						wantOke = (math.random() > pPasTarget)
					end
				end
				if wantOke then
					ng.simOke += 1
					local sign = math.random() < 0.5 and -1 or 1
					off = { grade = 1, delta = sign * (jPas + 0.014 + math.random() * math.max(0.01, (jOke - jPas) * 0.52)) }
				else
					ng.simPas += 1
					local maxJ = (targetAcc < 99.95) and math.min(0.036, jPas * 0.30) or math.min(0.012, jPas * 0.12)
					off = { grade = 2, delta = (math.random() * 2 - 1) * maxJ }
				end
				ng.offsets[idx] = off
			end
			local fireAt = tHit + off.delta

			-- 2. JALUR NATIVE KETUK() untuk Tap (jenis 0) & Kepala Slider (jenis 1)
			if jenis ~= 2 and not ng.tapped[idx] and not st.kepala[idx] and jam >= fireAt and jam <= (tHit + jOke) then
				ng.tapped[idx] = true
				if ng.ketukFn and ng.bidang then
					local pos = getOsuNotePos(ng.bidang, note)
					if pos then
						pcall(ng.ketukFn, pos, nil)
					end
				end
			end

			-- 3. NATIVE TOUCH-TRACKING (v_u_881) untuk Slider Body (jenis 1) & Spinner (jenis 2)
			if C.ngamenSlider and ng.touchTbl and ng.bidang and jam >= (tHit - 0.01) and jam <= (tEnd + 0.04) then
				local act = st.aktif and st.aktif[idx]
				if jenis == 1 and type(act) == "table" and act.bola and act.bola.Parent then
					local okB, bp, bs = pcall(function() return act.bola.AbsolutePosition, act.bola.AbsoluteSize end)
					if okB and bp and bs then
						wantTouchPos = bp + bs * 0.5
					end
				elseif jenis == 2 and type(act) == "table" and act.pusat then
					local okA, bPos = pcall(function() return ng.bidang.AbsolutePosition end)
					if okA and bPos then
						ng.spinAng = (ng.spinAng + 0.55) % (math.pi * 2)
						local ctr = bPos + act.pusat
						wantTouchPos = ctr + Vector2.new(math.cos(ng.spinAng) * 90, math.sin(ng.spinAng) * 90)
					end
				end
			end

			-- 4. EXACT PROTOCOL FALLBACK (hanya bila ng.ketukFn gagal/tidak tersedia di executor)
			if not ng.sent[idx] and rem then
				if st.nilai[idx] ~= nil then
					ng.sent[idx] = true
					ng.totalHits += 1
					if st.nilai[idx] == 2 then ng.hitsPas += 1 elseif st.nilai[idx] == 1 then ng.hitsOke += 1 end
				elseif not ng.ketukFn then
					if jenis == 0 and jam >= fireAt and jam <= (tHit + jOke) then
						local err = math.clamp(jam - tHit, -jOke, jOke)
						local gr = math.abs(err) <= jPas and 2 or 1
						ng.sent[idx] = true; st.kepala[idx] = true; st.nilai[idx] = gr
						pcall(function() rem:FireServer("ketukOsu", idx, gr, err) end)
						ng.totalHits += 1
						if gr == 2 then ng.hitsPas += 1 else ng.hitsOke += 1 end
					elseif jenis == 1 and C.ngamenSlider and jam >= (tEnd - 0.01) then
						local act = st.aktif and st.aktif[idx]
						local nBag = (type(act) == "table" and type(act.bagian) == "table" and #act.bagian)
							or (osuData and type(osuData.bagianSlider) == "function" and #osuData.bagianSlider(note, st.bpm or 120)) or 2
						ng.sent[idx] = true; st.kepala[idx] = true; st.nilai[idx] = 2
						pcall(function() rem:FireServer("ketukOsu", idx, 2, string.rep("1", math.max(2, nBag))) end)
						ng.totalHits += 1; ng.hitsPas += 1
					elseif jenis == 2 and C.ngamenSlider and jam >= (tEnd - 0.01) then
						local act = st.aktif and st.aktif[idx]
						local perlu = (type(act) == "table" and tonumber(act.perlu))
							or (osuData and type(osuData.putaranPerlu) == "function" and osuData.putaranPerlu(note, st.tingkat or 1)) or 4
						local putaran = math.floor(perlu * 1.3 * 100) / 100
						ng.sent[idx] = true; st.kepala[idx] = true; st.nilai[idx] = 2
						pcall(function() rem:FireServer("ketukOsu", idx, 2, putaran) end)
						ng.totalHits += 1; ng.hitsPas += 1
					end
				end
			end
		end
	end

	-- Update virtual touch di tabel v_u_881 milik NgamenOsuUI (untuk Natural/Custom Slider & Spinner)
	if wantTouchPos and ng.touchTbl then
		if not ng.fakeTouch then
			ng.fakeTouch = { UserInputState = Enum.UserInputState.Change, Position = Vector3.new(wantTouchPos.X, wantTouchPos.Y, 0) }
		else
			ng.fakeTouch.UserInputState = Enum.UserInputState.Change
			ng.fakeTouch.Position = Vector3.new(wantTouchPos.X, wantTouchPos.Y, 0)
		end
		pcall(function() ng.touchTbl[ng.fakeTouch] = true end)
		ng.fakeTouchActive = true
	elseif ng.fakeTouchActive then
		F.clearNgamenFakeTouch()
	end

	ng.status = ("CUSTOM %.0f%%: %s (Skor %s • x%d)"):format(
		targetAcc, tostring(st.l and st.l.judul or "Lagu"), F.formatScoreDot(tonumber(st.skor) or 0), tonumber(st.combo) or 0)
	if ST.activePage == "ngamen" and (now - ng.lastUiRefresh) >= 0.25 then
		ng.lastUiRefresh = now
		pcall(F.renderNgamenTab)
	end
end

------------------- UI HELPERS -------------------
local function New(cls, props, children)
	local o = Instance.new(cls)
	if props then for k, v in pairs(props) do o[k] = v end end
	if children then for _, c in ipairs(children) do c.Parent = o end end
	return o
end

-- Helper tombol universal Mobile Touch & PC Mouse (.Activated seperti FlopApp asli — anti batal tap di ScrollingFrame!)
local function bindClick(btn, fn)
	if not btn or type(fn) ~= "function" then return end
	pcall(function() btn.Active = true; btn.Selectable = true end)
	btn.Activated:Connect(fn)
end

local function tw(obj, dur, props)
	S.TweenService:Create(obj, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

local function makeGlassCard(parent, props)
	local p = { BackgroundColor3 = T.Card, BackgroundTransparency = 0.24, BorderSizePixel = 0, Parent = parent }
	if props then for k, v in pairs(props) do p[k] = v end end
	local f = New("Frame", p, {
		New("UICorner", { CornerRadius = UDim.new(0, 12) }),
		New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.72 }),
	})
	New("UIGradient", {
		Rotation = 135,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 190, 255)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.88), NumberSequenceKeypoint.new(1, 0.96) }),
		Parent = f,
	})
	return f
end

function F.switchPage(id)
	ST.activePage = id
	for k, pg in pairs(UI.pages) do pg.Visible = (k == id) end
	for k, b in pairs(UI.navBtns) do
		local on = (k == id)
		b.BackgroundColor3 = on and T.Lime or T.Card
		b.BackgroundTransparency = on and 0.05 or 0.30
		b.TextColor3 = on and T.Ink or T.Text
	end
	if F.isGuiAlive() then
		if next(ST.hargaMap) == nil then
			pcall(function() F.readMarketSnapshot(); F.evaluateAll(false) end)
		end
		if id == "dompet" and not C.paperTrade and ST.akunData == nil then
			F.scheduleAkunSync(true)
		end
		ST.dirtyTabs[id] = true
		local okR, errR = pcall(F.refreshAllUI, false)
		if not okR then F.pushLog("Render tab " .. tostring(id) .. " err: " .. tostring(errR)) end
		if id == "market" then
			task.defer(function()
				if ST.alive and ST.activePage == "market" then
					pcall(F.drawChart, ST.selectedAsset, ST.hargaMap[ST.selectedAsset])
				end
			end)
		end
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
	local tag = C.paperTrade and "[LATIHAN] " or ""
	UI.btnExecOrder.Text = tag .. (ST.orderMode == "beli" and "BELI " or "JUAL ") .. ST.selectedAsset

	local buyP, sellP = F.getBuySellPrice(ST.selectedAsset)
	local fee = F.getFeeRate()
	if ST.orderMode == "beli" then
		local qty = (buyP and buyP > 0) and (ST.orderNominalRp * (1 - fee) / buyP) or 0
		UI.estLbl.Text = ("Perkiraan dapat: %s %s (biaya %.1f%%)"):format(F.formatQty(qty), ST.selectedAsset, fee * 100)
	else
		local acc = F.getActiveAccount()
		local owned = (acc and acc.aset and acc.aset[ST.selectedAsset]) or 0
		local qtySell = ST.sellAllFlag and owned or ((sellP and sellP > 0) and (ST.orderNominalRp / sellP) or 0)
		local estRp = qtySell * (sellP or 0) * (1 - fee)
		UI.estLbl.Text = ("Perkiraan terima: %s (%s %s%s)"):format(F.formatRp(estRp), F.formatQty(qtySell), ST.selectedAsset, ST.sellAllFlag and " SEMUA" or "")
	end
end

function F.syncControls()
	for _, fn in pairs(UI.toggles) do fn() end
	for k, tb in pairs(UI.numBoxes) do if C[k] ~= nil then tb.Text = tostring(C[k]) end end
	for k, tb in pairs(UI.rpBoxes) do if C[k] ~= nil then tb.Text = F.formatRpBox(C[k]) end end
	for m, b in pairs(UI.brainBtns) do
		local on = (C.brainMode == m)
		b.BackgroundColor3 = on and T.Cyan or T.CardSoft; b.TextColor3 = on and T.Ink or T.Text
	end
	for sk, b in pairs(UI.styleBtns) do
		local on = (C.stylePreset == sk)
		b.BackgroundColor3 = on and T.Lime or T.CardSoft; b.TextColor3 = on and T.Ink or T.Text
	end
	for gk, b in pairs(UI.groupBtns) do
		local on = (C.assetGroup == gk)
		b.BackgroundColor3 = on and T.Amber or T.CardSoft; b.TextColor3 = on and T.Ink or T.Text
	end
	for key, b in pairs(UI.sizeBtns) do
		local on = (key == "agentic" and C.sizingMode == "agentic") or (C.sizingMode == "manual" and key == tostring(C.orderPct))
		b.BackgroundColor3 = on and (key == "agentic" and T.Purple or T.Lime) or T.CardSoft
		b.TextColor3 = on and (key == "agentic" and Color3.new(1, 1, 1) or T.Ink) or T.Text
	end
	local accNow = math.clamp(tonumber(C.ngamenAccuracyPct) or 100, 34, 100)
	for mk, b in pairs(UI.ngamenModeBtns) do
		local on = (mk == "100" and accNow >= 99.95) or (mk == "92" and math.abs(accNow - 92) < 0.05)
		b.BackgroundColor3 = on and (mk == "100" and T.Lime or T.Cyan) or T.CardSoft
		b.TextColor3 = on and T.Ink or T.Text
	end
	if UI.ngamenAccBox and UI.ngamenAccBox.Parent then
		UI.ngamenAccBox.Text = tostring(math.floor(accNow * 10 + 0.5) / 10)
	end
	if UI.ngamenAccInfoLbl and UI.ngamenAccInfoLbl.Parent then
		if accNow >= 99.95 then
			UI.ngamenAccInfoLbl.Text = "Target: 100% -> Native SS Engine (100% PAS • Full Combo)"
			UI.ngamenAccInfoLbl.TextColor3 = T.Lime
		else
			local pPas = math.floor(math.clamp((1.5 * accNow - 50), 0, 100) + 0.5)
			UI.ngamenAccInfoLbl.Text = ("Target: %.1f%% -> ~%d%% PAS / %d%% OKE (Full Combo)"):format(accNow, pPas, 100 - pPas)
			UI.ngamenAccInfoLbl.TextColor3 = T.Cyan
		end
	end
	if UI.ngamenPlaylistModeBtn and UI.ngamenPlaylistModeBtn.Parent then
		local isLoop = (C.ngamenPlaylistMode == "loop")
		UI.ngamenPlaylistModeBtn.Text = isLoop and "LOOP 1" or "URUT"
		UI.ngamenPlaylistModeBtn.BackgroundColor3 = isLoop and T.Amber or T.Purple
		UI.ngamenPlaylistModeBtn.TextColor3 = isLoop and T.Ink or Color3.new(1, 1, 1)
	end
	for bk, b in pairs(UI.ngamenBoardBtns) do
		local on = (C.ngamenBoardMode == bk)
		b.BackgroundColor3 = on and T.Amber or T.CardSoft
		b.TextColor3 = on and T.Ink or T.Text
	end
	if UI.paperBadge then UI.paperBadge.Visible = C.paperTrade end
end

function F.applyStyle(key)
	local s = STYLES[key]
	if not s then return end
	C.stylePreset   = key
	C.orderPct      = s.orderPct
	C.takeProfitPct = s.takeProfitPct
	C.stopLossPct   = s.stopLossPct
	C.maxPositions  = s.maxPositions
	F.saveConfig(); F.syncControls()
	F.pushLog(("Gaya main -> %s (Modal %d%%, Batas Rugi -%d%%)"):format(s.label, s.orderPct, s.stopLossPct))
	F.notify("Gaya Auto-Trade", "Mode " .. s.label .. " aktif!", 3)
end

------------------- 4 TAB SEDERHANA -------------------
function F.buildMarketPage(pMarket)
	local leftCol = New("Frame", { Size = UDim2.new(0.41, -5, 1, 0), BackgroundTransparency = 1, Parent = pMarket })
	local filterRow = New("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, ZIndex = 4, Parent = leftCol })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = filterRow })

	for _, fn in ipairs({ "Semua", "Kripto", "Saham", "Global", "Valas", "Punyaku" }) do
		local fb = New("TextButton", {
			Size = UDim2.new(1 / 6, -3, 1, 0), BackgroundColor3 = T.Card, BackgroundTransparency = 0.22,
			BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = fn, ZIndex = 5, Parent = filterRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(fb, function()
			ST.activeFilter = fn
			UI.assetRowOrderSig = ""
			if fn == "Punyaku" and not C.paperTrade and ST.akunData == nil then
				task.spawn(function() F.refreshAkun(false); if ST.alive then F.refreshAllUI(false) end end)
			end
			F.refreshAllUI(false)
		end)
		UI.filterBtns[fn] = fb
	end

	local sortRow = New("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, ZIndex = 4, Parent = leftCol })
	New("TextLabel", { Size = UDim2.fromOffset(42, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "URUT:", Parent = sortRow })
	for idx, sn in ipairs({ "Peluang", "Diskon", "12 Jam", "Nilai" }) do
		local sb = New("TextButton", {
			Position = UDim2.fromOffset(42 + (idx - 1) * 60, 0), Size = UDim2.fromOffset(56, 21),
			BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.25, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = sn, ZIndex = 5, Parent = sortRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		bindClick(sb, function() ST.activeSort = sn; UI.assetRowOrderSig = ""; F.refreshAllUI(false) end)
		UI.sortBtns[sn] = sb
	end

	local listFrame = makeGlassCard(leftCol, { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56) })
	UI.assetScroll = New("ScrollingFrame", {
		Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0), Parent = listFrame,
	}, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local rightCard = makeGlassCard(pMarket, { Position = UDim2.new(0.41, 5, 0, 0), Size = UDim2.new(0.59, -5, 1, 0) })
	local detScroll = New("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Cyan,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = rightCard,
	}, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local detHead = New("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = detScroll })
	UI.detTitle    = New("TextLabel", { Size = UDim2.new(0.72, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "SNDL — Sandal Swap", Parent = detHead })
	UI.detPrice    = New("TextLabel", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(0.78, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Green, Text = "Memuat...", Parent = detHead })
	UI.detRiskPill = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(88, 18), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Amber, Text = "CEPAT", Parent = detHead }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local chartCard = New("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 106), BackgroundColor3 = Color3.fromRGB(13, 17, 30), BackgroundTransparency = 0.12, BorderSizePixel = 0, ClipsDescendants = true, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.78 }) })
	UI.chartCanvas = New("Frame", { Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -16, 1, -30), BackgroundTransparency = 1, ClipsDescendants = true, Parent = chartCard })
	UI.chartHiLbl  = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(0.56, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Tertinggi: - | Terendah: -", Parent = chartCard })
	UI.chartLegLbl = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Size = UDim2.new(0.44, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Cyan, Text = "Biru=Normal • Kuning=Modal", Parent = chartCard })
	UI.chartLoLbl  = New("TextLabel", { Position = UDim2.new(0, 8, 1, -13), Size = UDim2.new(1, -16, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "12j (49 titik)", Parent = chartCard })

	local posGrid = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	UI.posLbl = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Punya kamu: -", Parent = posGrid })

	local aiBox = New("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 136), BackgroundColor3 = Color3.fromRGB(22, 32, 58), BackgroundTransparency = 0.18, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Cyan, Transparency = 0.6 }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	UI.rekomBadge   = New("TextLabel", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "REKOMENDASI: MEMUAT...", Parent = aiBox })
	UI.humanInfoLbl = New("TextLabel", { Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, Text = "-", Parent = aiBox })
	UI.aiVerdictLbl = New("TextLabel", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Cyan, Text = "Klik 'Analisa Fisika FLOP' (0ms murni pasar) atau 'Tanya AI 9Router'.", Parent = aiBox })

	local aiBtnRow = New("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = detScroll })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = aiBtnRow })
	UI.btnPhysicsOne = New("TextButton", { Size = UDim2.new(0.38, -3, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "Analisa Fisika FLOP", Parent = aiBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnAskOne     = New("TextButton", { Size = UDim2.new(0.35, -3, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Ink, Text = "Tanya AI 9Router", Parent = aiBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnScanTop3   = New("TextButton", { Size = UDim2.new(0.27, -4, 1, 0), BackgroundColor3 = T.Purple, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "Top 3 (AI)", Parent = aiBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	local shareRow = New("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = detScroll })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = shareRow })
	UI.btnShareDiscord = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = Color3.fromRGB(114, 137, 218), BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "Kirim Sinyal ke Discord", Parent = shareRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	UI.btnCopySignal   = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Ink, Text = "Copy Sinyal (Bagikan Teman)", Parent = shareRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })

	local orderCard = New("Frame", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 114), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.32, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	local modeRow = New("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = orderCard })
	UI.btnModeBeli = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Ink, Text = "BELI MANUAL", Parent = modeRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	UI.btnModeJual = New("TextButton", { Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, Text = "JUAL MANUAL", Parent = modeRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })

	UI.nominalBox = New("TextBox", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(0.54, -4, 0, 24), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, PlaceholderText = "Nominal (cth 500M / 1T)", Text = F.formatRpBox(ST.orderNominalRp), ClearTextOnFocus = false, Parent = orderCard }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }), New("UIPadding", { PaddingLeft = UDim.new(0, 8) }) })
	local pctH = New("Frame", { Position = UDim2.new(0.54, 2, 0, 30), Size = UDim2.new(0.46, -2, 0, 24), BackgroundTransparency = 1, Parent = orderCard })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = pctH })
	for _, pct in ipairs({ 25, 50, 75, 100 }) do
		local pb = New("TextButton", { Size = UDim2.new(0.25, -3, 1, 0), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Lime, Text = pct .. "%", Parent = pctH }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		bindClick(pb, function()
			local acc = F.getActiveAccount()
			if ST.orderMode == "beli" then
				ST.orderNominalRp = math.floor(((acc and acc.saldo) or 0) * pct / 100)
				ST.sellAllFlag = false
			else
				local owned = (acc and acc.aset and acc.aset[ST.selectedAsset]) or 0
				local _, sp = F.getBuySellPrice(ST.selectedAsset)
				ST.orderNominalRp = math.floor(owned * (sp or 0) * pct / 100)
				ST.sellAllFlag = (pct == 100)
			end
			UI.nominalBox.Text = F.formatRpBox(ST.orderNominalRp)
			F.updateOrderPreview()
		end)
	end

	UI.estLbl       = New("TextLabel", { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Perkiraan: -", Parent = orderCard })
	UI.btnExecOrder = New("TextButton", { Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = T.Ink, Text = "BELI SNDL", Parent = orderCard }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	UI.nominalBox.FocusLost:Connect(function()
		local v = F.parseRpInput(UI.nominalBox.Text) or 0
		ST.orderNominalRp = math.max(0, v)
		UI.nominalBox.Text = F.formatRpBox(ST.orderNominalRp)
		ST.sellAllFlag = false
		F.updateOrderPreview()
	end)
	bindClick(UI.btnModeBeli, function() ST.orderMode = "beli"; ST.sellAllFlag = false; F.updateOrderPreview() end)
	bindClick(UI.btnModeJual, function() ST.orderMode = "jual"; ST.sellAllFlag = false; F.updateOrderPreview() end)
end

function F.buildAutoPage(pAuto)
	local leftCard = makeGlassCard(pAuto, { Size = UDim2.new(0.54, -5, 1, 0) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = leftCard }, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local ord = 0
	local function addSwitch(title, sub, key, colOn, onChange)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = sc }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -74, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title, Parent = row })
		New("TextLabel", { Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -74, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = sub, Parent = row })
		local btn = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(58, 22), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local function paint()
			btn.BackgroundColor3 = C[key] and colOn or T.Card
			btn.TextColor3 = C[key] and T.Ink or T.Muted
			btn.Text = C[key] and "AKTIF" or "MATI"
		end
		paint()
		UI.toggles[key] = paint
		bindClick(btn, function()
			C[key] = not C[key]; paint(); F.saveConfig()
			F.pushLog(title .. ": " .. (C[key] and "AKTIF" or "MATI"))
			if onChange then onChange(C[key]) end
		end)
	end

	addSwitch("SMART AUTO-TRADE BUY & SELL", "Beli otomatis, cek NAIK->HOLD / DROP->JUAL!", "autoTrade", T.Lime, function(on)
		if on then
			F.pushLog("Bot aktif -> langsung scan pasar sekarang...")
			task.spawn(function() F.runAutoTrade(true); if ST.alive then F.refreshAllUI() end end)
		end
	end)
	addSwitch("ANTI-JUAL MINUS (WAJIB UNTUNG)", "Dilarang auto-jual saat rugi/mines — tahan sampai hijau!", "noSellAtLoss", T.Green)
	addSwitch("MODE LATIHAN (SIMULASI 5T)", "Coba strategi 500M-1T pakai uang simulasi", "paperTrade", T.Amber, function(on)
		ST.sessionStartNet = nil
		if on then F.loadPaper() else task.spawn(F.refreshAkun) end
		F.syncControls(); F.refreshAllUI()
	end)

	ord += 1
	UI.btnRunNow = New("TextButton", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "SCAN & BELI/JUAL SEKARANG (TANPA TUNGGU 60D)", Parent = sc }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	-- Cara Analisa (2 tombol)
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "CARA ANALISA BOT:", Parent = sc })
	ord += 1
	local bRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = bRow })
	for _, bDef in ipairs({ { id = "fast", lbl = "Otomatis Cepat (Gratis)" }, { id = "ai", lbl = "Pakai AI 9Router" } }) do
		local b = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = bDef.lbl, Parent = bRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
		bindClick(b, function() C.brainMode = bDef.id; F.saveConfig(); F.syncControls(); F.pushLog("Analisa -> " .. bDef.lbl) end)
		UI.brainBtns[bDef.id] = b
	end

	-- Target Aset (4 tombol)
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "TARGET ASET YANG DIBELI BOT:", Parent = sc })
	ord += 1
	local gRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = gRow })
	for _, gd in ipairs({ { id = "cepat", lbl = "6 Aset Cepat" }, { id = "kripto", lbl = "Kripto" }, { id = "saham", lbl = "Saham/Global" }, { id = "semua", lbl = "Semua" } }) do
		local b = New("TextButton", { Size = UDim2.new(0.25, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = gd.lbl, Parent = gRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() C.assetGroup = gd.id; F.saveConfig(); F.syncControls(); F.refreshAllUI() end)
		UI.groupBtns[gd.id] = b
	end

	-- Gaya Kejar Untung (3 tombol)
	ord += 1
	local sRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = sRow })
	for _, sk in ipairs({ "aman", "seimbang", "sultan" }) do
		local b = New("TextButton", { Size = UDim2.new(1 / 3, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = "Gaya: " .. STYLES[sk].label, Parent = sRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.applyStyle(sk) end)
		UI.styleBtns[sk] = b
	end

	-- Modal Beli Agentic Smart (25/50/75/100%) atau Manual %
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Purple, Text = "MODAL BELI (AGENTIC OTOMATIS / PILIH MANUAL %):", Parent = sc })
	ord += 1
	local szRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = szRow })
	for _, sd in ipairs({ { id = "agentic", lbl = "Agentic", w = 0.28 }, { id = "25", lbl = "25%", w = 0.18 }, { id = "50", lbl = "50%", w = 0.18 }, { id = "75", lbl = "75%", w = 0.18 }, { id = "100", lbl = "100%", w = 0.18 } }) do
		local b = New("TextButton", { Size = UDim2.new(sd.w, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = sd.lbl, Parent = szRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function()
			if sd.id == "agentic" then
				C.sizingMode = "agentic"
				F.pushLog("Modal Beli -> Agentic Smart (Tier HIGH > MED > LOW)")
			else
				C.sizingMode = "manual"
				C.orderPct = tonumber(sd.id) or 25
				F.pushLog("Modal Beli -> Manual " .. C.orderPct .. "%")
			end
			F.saveConfig(); F.syncControls(); F.refreshAllUI()
		end)
		UI.sizeBtns[sd.id] = b
	end

	-- Target Untung Rupiah (500M - 1T) & Pengaturan Sederhana
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "TARGET UNTUNG SMART (ketik 500M, 1T, 50JT, atau 0 = pakai %):", Parent = sc })

	local function addRpBox(label, key)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(0.64, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local tb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 20), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Lime, Text = F.formatRpBox(C[key]), ClearTextOnFocus = false, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		UI.rpBoxes[key] = tb
		tb.FocusLost:Connect(function()
			local v = F.parseRpInput(tb.Text)
			if v ~= nil then
				C[key] = math.clamp(v, 0, 1e16)
				tb.Text = F.formatRpBox(C[key])
				F.saveConfig()
				if UI.subTitleLbl and UI.subTitleLbl.Parent then
					local maxTxt = (C.maxProfitRp or 0) > 0 and F.formatRpBox(C.maxProfitRp) or "UNL"
					UI.subTitleLbl.Text = ("Refresh %02dd • Bot: %s • Target: %s-%s"):format(F.getSisaDetik(), C.autoTrade and "AKTIF" or "MATI", F.formatRpBox(C.minProfitRp), maxTxt)
				end
				F.pushLog(label .. " -> " .. (C[key] > 0 and F.formatRp(C[key]) or "Pakai %"))
			else
				tb.Text = F.formatRpBox(C[key])
			end
		end)
	end
	local function addNum(label, key, lo, hi)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(0.64, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local tb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 20), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Cyan, Text = tostring(C[key]), ClearTextOnFocus = false, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		UI.numBoxes[key] = tb
		tb.FocusLost:Connect(function()
			local n = tonumber(tb.Text)
			if n then
				C[key] = math.clamp(n, lo, hi); tb.Text = tostring(C[key])
				if key == "orderPct" then C.sizingMode = "manual"; F.syncControls() end
				F.saveConfig()
			else
				tb.Text = tostring(C[key])
			end
		end)
	end

	addRpBox("Mulai Cek Smart Hold/Drop (cth 500M)", "minProfitRp")
	addRpBox("Target Max (0=Tanpa Batas/Unlimited)", "maxProfitRp")
	addNum("Modal Manual Custom (% Saldo, maks 100)", "orderPct", 5, 100)
	addNum("Target Untung % (jika Min Rp = 0)", "takeProfitPct", 2, 200)
	addNum("Batas Rugi / Stop Loss (%)", "stopLossPct", 2, 60)
	addNum("Maksimal Aset Dipegang (0 = Semua 18)", "maxPositions", 0, 18)
	addSwitch("SEROK ANJLOK MODAL RATA2 (AVG-DOWN)", "Beli % besar saat aset milikmu turun >=15% dr modal avg", "allowDca", T.Purple)
	addSwitch("AUTO-ROTASI ASET MACET (>15 mnt)", "Jual aset datar & pindah ke aset diskon", "autoRotateStale", T.Cyan)
	addSwitch("AUTO-TOPUP DARI DOMPET", "Isi saldo FLOP otomatis jika habis", "autoTopUp", T.Cyan)
	addRpBox("Nominal sekali Auto-TopUp (cth 500M)", "autoTopUpAmountRp")

	-- Kanan: Target Sultan + Smart Decision Monitor + Peluang Terbaik + Log
	local rightCard = makeGlassCard(pAuto, { Position = UDim2.new(0.54, 5, 0, 0), Size = UDim2.new(0.46, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "TARGET SULTAN & MONITOR SMART", Parent = rightCard })

	UI.rankSummaryLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 44), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamSemibold, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text, Text = "Memuat papan Sultan...", Parent = rightCard }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	local barBg = New("Frame", { Position = UDim2.fromOffset(10, 70), Size = UDim2.new(1, -20, 0, 6), BackgroundColor3 = T.BgDeep, BorderSizePixel = 0, ClipsDescendants = true, Parent = rightCard }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	UI.rankBarFill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Parent = barBg }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	UI.smartMonitorLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 80), Size = UDim2.new(1, -20, 0, 66), BackgroundColor3 = Color3.fromRGB(22, 34, 60), BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamSemibold, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Cyan, Text = "SMART HOLD/DROP: Belum ada aset dipegang.", Parent = rightCard }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	UI.btnSendReport = New("TextButton", { Position = UDim2.fromOffset(10, 150), Size = UDim2.new(1, -20, 0, 22), BackgroundColor3 = Color3.fromRGB(114, 137, 218), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "KIRIM LAPORAN UNTUNG KE DISCORD", Parent = rightCard }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })

	UI.logBox = New("TextLabel", { Position = UDim2.fromOffset(10, 176), Size = UDim2.new(1, -20, 1, -184), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.18, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(195, 225, 255), Text = "Bot siap! Nyalakan SMART AUTO-TRADE di kiri.", Parent = rightCard }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
end

function F.buildNgamenPage(pNgamen)
	-- KIRI: Kontrol Auto Ngamen + Akurasi Custom (Quick 100% / 92% + Input %) + Playlist Lagu
	local leftCard = makeGlassCard(pNgamen, { Size = UDim2.new(0.52, -5, 1, 0) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = leftCard }, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local ord = 0
	local function addNgSwitch(title, sub, key, colOn, onChange)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 31), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = sc }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -72, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title, Parent = row })
		New("TextLabel", { Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -72, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = sub, Parent = row })
		local btn = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(56, 20), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local function paint()
			btn.BackgroundColor3 = C[key] and colOn or T.Card
			btn.TextColor3 = C[key] and T.Ink or T.Muted
			btn.Text = C[key] and "AKTIF" or "MATI"
		end
		paint()
		UI.toggles[key] = paint
		bindClick(btn, function()
			C[key] = not C[key]; paint(); F.saveConfig()
			F.pushNgamenLog(title .. " -> " .. (C[key] and "AKTIF" or "MATI"))
			if onChange then onChange(C[key]) end
			pcall(F.renderNgamenTab)
		end)
	end

	addNgSwitch("AUTO NGAMEN OSU + CLASSIC (100% SYNC)", "Native engine NgamenOsuUI (Tap/Slider/Spinner) + Beat-Sync GenjrengN", "autoNgamen", T.Lime, function(on)
		if on then
			ST.ngamen.status = "Menghubungkan engine NgamenOsuUI..."
			F.findNgamenSession(true)
			local wantNative = ((tonumber(C.ngamenAccuracyPct) or 100) >= 99.95) and (C.ngamenSlider == true) and ST.ngamen.nativeAutoSupported
			F.setNativeOsuAuto(wantNative)
			F.notify("Auto Ngamen v6.4", "AKTIF! Engine: " .. tostring(ST.ngamen.engineLabel), 4)
		else
			F.releaseNgamenPointer()
			ST.ngamen.status = "MATI (aktifkan switch di atas)"
		end
	end)
	addNgSwitch("AUTO SLIDER & SPINNER (FULL BITSTRING)", "Ikuti bola slider (tick/balik/ekor 100%) + putar spinner 1.3x bonus", "ngamenSlider", T.Cyan, function(on)
		if C.autoNgamen then
			F.setNativeOsuAuto(((tonumber(C.ngamenAccuracyPct) or 100) >= 99.95) and on and ST.ngamen.nativeAutoSupported)
		end
	end)
	addNgSwitch("AUTO MULAI & AUTO PLAYLIST LAGU", "Otomatis mulai ngamen + lanjut lagu sesuai playlist / loop di bawah", "autoNgamenGuiTap", T.Amber)
	addNgSwitch("ANTI-HIDE UI SAAT NGAMEN", "Jaga menu & dock tetap muncul di atas layar saat lagu Osu berjalan", "ngamenKeepGui", T.Purple, function()
		F.protectGuiFromOsu()
	end)

	-- PERSEN AKURASI TIMING: Quick 100% & 92% + Input Custom Manual
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "PERSEN AKURASI TIMING (QUICK 100% / 92% ATAU CUSTOM %):", Parent = sc })
	ord += 1
	local accRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = accRow })
	for _, qp in ipairs({
		{ id = "100", val = 100, lbl = "100% (SS)" },
		{ id = "92",  val = 92,  lbl = "92% (Pro)" },
	}) do
		local b = New("TextButton", { Size = UDim2.new(0.28, -2, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = qp.lbl, Parent = accRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
		bindClick(b, function() F.setNgamenAccuracy(qp.val) end)
		UI.ngamenModeBtns[qp.id] = b
	end
	UI.ngamenAccBox = New("TextBox", {
		Size = UDim2.new(0.26, -2, 1, 0), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.15, BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Lime, PlaceholderText = "34-100%",
		Text = tostring(C.ngamenAccuracyPct or 100), ClearTextOnFocus = false, Parent = accRow,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.6 }) })
	local btnSetAcc = New("TextButton", { Size = UDim2.new(0.18, -2, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "SET %", Parent = accRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	local function applyAccBox()
		local raw = tostring(UI.ngamenAccBox.Text or ""):gsub("%%", ""):gsub(",", ".")
		local v = tonumber(raw)
		if v then
			F.setNgamenAccuracy(v)
		else
			UI.ngamenAccBox.Text = tostring(C.ngamenAccuracyPct or 100)
		end
	end
	bindClick(btnSetAcc, applyAccBox)
	UI.ngamenAccBox.FocusLost:Connect(function() applyAccBox() end)

	ord += 1
	UI.ngamenAccInfoLbl = New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "Target: 100% -> Native SS Engine (100% PAS • Full Combo)", Parent = sc })

	-- PLAYLIST LAGU AUTO NGAMEN (toolbar + daftar lagu pooled)
	ord += 1
	local plHead = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	UI.ngamenPlaylistHdrLbl = New("TextLabel", { Size = UDim2.new(0.42, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "PLAYLIST LAGU (0 dipilih)", Parent = plHead })
	local plBtns = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Parent = plHead })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), Parent = plBtns })
	local btnPlAll = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Lime, Text = "SEMUA", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	local btnPlClr = New("TextButton", { Size = UDim2.fromOffset(44, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Red, Text = "RESET", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	UI.ngamenPlaylistModeBtn = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.Purple, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = Color3.new(1, 1, 1), Text = "URUT", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	local btnPlScan = New("TextButton", { Size = UDim2.fromOffset(44, 20), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Ink, Text = "SCAN", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })

	bindClick(btnPlAll, function()
		local songs = F.getOsuSongList()
		local pl = {}
		for _, lg in ipairs(songs) do
			if F.isSongAllowed(lg) then table.insert(pl, tonumber(lg.id)) end
		end
		C.ngamenPlaylist = pl; ST.ngamen.playlistCursor = 1; F.saveConfig()
		F.pushNgamenLog(("Playlist -> pilih semua (%d lagu)"):format(#pl))
		pcall(F.renderNgamenTab, true)
	end)
	bindClick(btnPlClr, function()
		C.ngamenPlaylist = {}; ST.ngamen.playlistCursor = 1; F.saveConfig()
		F.pushNgamenLog("Playlist dikosongkan")
		pcall(F.renderNgamenTab, true)
	end)
	bindClick(UI.ngamenPlaylistModeBtn, function()
		C.ngamenPlaylistMode = (C.ngamenPlaylistMode == "loop") and "urut" or "loop"
		F.saveConfig(); F.syncControls()
		F.pushNgamenLog("Mode playlist -> " .. (C.ngamenPlaylistMode == "loop" and "LOOP 1 LAGU" or "URUT PLAYLIST"))
	end)
	bindClick(btnPlScan, function()
		local st = F.findNgamenSession(true)
		F.protectGuiFromOsu()
		pcall(F.renderNgamenTab, true)
		F.notify("Auto Ngamen v6.4", st and ("Terhubung: " .. tostring(st.l and st.l.judul or "Lagu")) or ("Engine: " .. tostring(ST.ngamen.engineLabel)), 3)
	end)

	ord += 1
	UI.ngamenSongListBox = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 120), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = sc }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	-- KANAN: Monitor Live + PAPAN SKOR TOP 10 Tiap Lagu + Log Kompak
	local rightCard = makeGlassCard(pNgamen, { Position = UDim2.new(0.52, 5, 0, 0), Size = UDim2.new(0.48, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "MONITOR LIVE & PAPAN SKOR LAGU", Parent = rightCard })

	UI.ngamenStatusLbl = New("TextLabel", {
		Position = UDim2.fromOffset(8, 20), Size = UDim2.new(1, -16, 0, 22), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = T.Cyan,
		Text = "Status: MATI (aktifkan switch di kiri)", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }), New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	UI.ngamenStatsLbl = New("TextLabel", {
		Position = UDim2.fromOffset(8, 45), Size = UDim2.new(1, -16, 0, 52), BackgroundColor3 = Color3.fromRGB(22, 34, 60), BackgroundTransparency = 0.2, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.Text,
		Text = "Lagu   : -\nProgres: 0/0 | PAS 0 OKE 0 MISS 0\nCombo  : x0 | Skor: 0 | Uang: Rp0", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }), New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	-- Papan Skor Card (Top 10 lagu terpilih agar mudah dikejar!)
	local lbCard = New("Frame", { Position = UDim2.fromOffset(8, 102), Size = UDim2.new(1, -16, 1, -172), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.16, BorderSizePixel = 0, Parent = rightCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIStroke", { Thickness = 1, Color = T.Amber, Transparency = 0.65 }),
	})
	UI.ngamenBoardTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(7, 4), Size = UDim2.new(1, -142, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "PAPAN SKOR: -", Parent = lbCard })
	local lbBtns = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 3), Size = UDim2.fromOffset(136, 18), BackgroundTransparency = 1, Parent = lbCard })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), Parent = lbBtns })
	for _, bm in ipairs({ { id = "semua", lbl = "ALL" }, { id = "musim", lbl = "SEASON" } }) do
		local b = New("TextButton", { Size = UDim2.fromOffset(bm.id == "semua" and 30 or 44, 17), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Text, Text = bm.lbl, Parent = lbBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		bindClick(b, function()
			C.ngamenBoardMode = bm.id; F.saveConfig(); F.syncControls()
			pcall(F.renderNgamenTab, true)
		end)
		UI.ngamenBoardBtns[bm.id] = b
	end
	local btnPlaySong = New("TextButton", { Size = UDim2.fromOffset(52, 17), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Ink, Text = "KEJAR!", Parent = lbBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(btnPlaySong, function()
		local sid = ST.ngamen.selectedSongId or ST.ngamen.lastSongId
		if sid then F.playOsuSongNow(sid) else F.notify("Auto Ngamen", "Pilih lagu di Playlist kiri dulu!", 3) end
	end)

	UI.ngamenBoardGapLbl = New("TextLabel", { Position = UDim2.fromOffset(7, 21), Size = UDim2.new(1, -14, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "Rekor: BELUM MAIN | Target #10: - | #1: -", Parent = lbCard })
	UI.ngamenBoardScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(5, 37), Size = UDim2.new(1, -10, 1, -41), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Amber, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = lbCard }, { New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

	UI.ngamenLogLbl = New("TextLabel", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, 60), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.18, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 8, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(195, 225, 255),
		Text = "Log Auto Ngamen v6.4 siap.", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
end

function F.renderNgamenTab(forceLists)
	local ng = ST.ngamen
	local st = ng.session
	local now = os.clock()

	if UI.ngamenStatusLbl and UI.ngamenStatusLbl.Parent then
		UI.ngamenStatusLbl.Text = "Status: " .. tostring(C.autoNgamen and ng.status or "MATI (aktifkan switch di kiri)")
		UI.ngamenStatusLbl.TextColor3 = (C.autoNgamen and (st or ng.nativeAutoOn)) and T.Green or (C.autoNgamen and T.Amber or T.Muted)
	end
	if UI.ngamenStatsLbl and UI.ngamenStatsLbl.Parent then
		if st and type(st.daftar) == "table" then
			local l = st.l or {}
			local jam = math.max(0, getOsuJam(st))
			local dur = tonumber(l.dur) or 0
			local total = #st.daftar
			local done = math.min(total, math.max(0, (tonumber(st.iLewat) or ng.scanIdx) - 1))
			local pas, oke, miss = tonumber(st.pas) or 0, tonumber(st.oke) or 0, tonumber(st.meleset) or 0
			local totN = pas + oke + miss
			local liveAcc = totN > 0 and ((pas * 300 + oke * 100) / (totN * 300) * 100) or 100
			UI.ngamenStatsLbl.Text = ("Lagu   : %s (Lv.%s • %.1f%%) [%s]\nProgres: %d/%d (%.0f/%.0fd) | PAS %d OKE %d MISS %d\nCombo  : x%d (Max %d) | Skor: %s | %s"):format(
				tostring(l.judul or "-"), tostring(st.tingkat or l.tingkat or 1), liveAcc,
				ng.nativeAutoOn and "NATIVE SS" or (("%.0f%%"):format(tonumber(C.ngamenAccuracyPct) or 100)),
				done, total, jam, dur, pas, oke, miss,
				tonumber(st.combo) or 0, tonumber(st.comboMaks) or 0,
				F.formatScoreDot(tonumber(st.skor) or 0), F.formatRp(tonumber(st.uang) or 0)
			)
		else
			local lp = S.LocalPlayer
			local char = lp and lp.Character
			local alat = char and char:GetAttribute("Ngamen")
			UI.ngamenStatsLbl.Text = ("Engine : %s | Anti-Hide: %s\nAlat   : %s | Osu: %s | Target: %.1f%%\nClassic: %d PAS | Remote: %s"):format(
				tostring(ng.engineLabel), C.ngamenKeepGui and "ON" or "OFF",
				tostring(alat or (lp and lp:GetAttribute("NgamenPakai")) or "-"),
				tostring(ng.osuMode or "Idle"), tonumber(C.ngamenAccuracyPct) or 100,
				ng.classicHits, F.getNgamenRemote() and "SIAP" or "Belum"
			)
		end
	end

	-- Refresh Playlist Lagu & Papan Skor tiap lagu (throttle 1.2d kecuali forceLists)
	if not forceLists and (now - ng.lastSongUiRefresh) < 1.2 then
		ST.dirtyTabs.ngamen = false
		return
	end
	ng.lastSongUiRefresh = now

	local songs = F.getOsuSongList()
	if not ng.selectedSongId and #songs > 0 then
		ng.selectedSongId = tonumber(songs[1].id)
	end

	-- 1. Render Playlist Lagu (Row Pooling aman Mobile Touch)
	if UI.ngamenPlaylistHdrLbl and UI.ngamenPlaylistHdrLbl.Parent then
		UI.ngamenPlaylistHdrLbl.Text = ("PLAYLIST LAGU (%d/%d dipilih)"):format(type(C.ngamenPlaylist) == "table" and #C.ngamenPlaylist or 0, #songs)
	end
	if UI.ngamenSongListBox and UI.ngamenSongListBox.Parent then
		for i, lg in ipairs(songs) do
			local row = UI.ngamenSongRows[i]
			if not row then
				local f = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = UI.ngamenSongListBox }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
				local chk = New("TextButton", { Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Muted, Text = "", Parent = f }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				local sel = New("TextButton", { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "", Parent = f })
				row = { frame = f, chk = chk, sel = sel, songId = nil }
				bindClick(chk, function()
					if not row.songId then return end
					local added = F.toggleSongInPlaylist(row.songId)
					F.pushNgamenLog((added and "+ Playlist: " or "- Playlist: ") .. tostring(row.judul or row.songId))
					pcall(F.renderNgamenTab, true)
				end)
				bindClick(sel, function()
					if not row.songId then return end
					ST.ngamen.selectedSongId = row.songId
					pcall(F.renderNgamenTab, true)
				end)
				UI.ngamenSongRows[i] = row
			end
			local sid = tonumber(lg.id)
			local allowed = F.isSongAllowed(lg)
			local inPl = F.isSongInPlaylist(sid)
			local isSel = (tonumber(ng.selectedSongId) == sid)
			local mySkor, myHuruf = F.getMySongRecord(lg, C.ngamenBoardMode == "musim")
			local recTxt = mySkor and (F.formatScoreDot(mySkor) .. (myHuruf and (" " .. tostring(myHuruf)) or "")) or "Belum"
			local stars = string.rep("*", math.clamp(tonumber(lg.tingkat) or 1, 1, 3))
			row.songId = sid
			row.judul = lg.judul
			row.frame.Visible = true
			row.frame.BackgroundColor3 = isSel and Color3.fromRGB(58, 72, 118) or T.CardSoft
			row.frame.BackgroundTransparency = isSel and 0.12 or 0.48
			row.chk.BackgroundColor3 = not allowed and Color3.fromRGB(55, 36, 48) or (inPl and T.Lime or T.Card)
			row.chk.TextColor3 = not allowed and T.Red or (inPl and T.Ink or T.Muted)
			row.chk.Text = not allowed and "X" or (inPl and "V" or "")
			row.sel.TextColor3 = not allowed and T.Muted or (isSel and T.Lime or T.Text)
			row.sel.Text = ("%d. %s [%s • %s%s] • %s"):format(
				i, tostring(lg.judul or sid), stars, F.formatDurMMSS(lg.dur),
				lg.boombox and " • BB" or "", recTxt
			)
		end
		for i = #songs + 1, #UI.ngamenSongRows do
			UI.ngamenSongRows[i].frame.Visible = false
		end
	end

	-- 2. Render PAPAN SKOR Top 10 untuk lagu terpilih (ng.selectedSongId)
	local selSong = nil
	for _, lg in ipairs(songs) do
		if tonumber(lg.id) == tonumber(ng.selectedSongId) then selSong = lg; break end
	end
	if UI.ngamenBoardTitleLbl and UI.ngamenBoardTitleLbl.Parent then
		local useSeason = (C.ngamenBoardMode == "musim")
		UI.ngamenBoardTitleLbl.Text = "PAPAN SKOR: " .. tostring(selSong and selSong.judul or "-")
		local entries, myRank = F.readSongLeaderboard(selSong and selSong.id, useSeason)
		local mySkor, myHuruf = selSong and F.getMySongRecord(selSong, useSeason) or nil, nil
		local top1 = entries[1] and (tonumber(entries[1].nilai or entries[1].skor) or 0) or 0
		local top10 = entries[math.min(10, #entries)] and (tonumber(entries[math.min(10, #entries)].nilai or entries[math.min(10, #entries)].skor) or 0) or 0
		if UI.ngamenBoardGapLbl and UI.ngamenBoardGapLbl.Parent then
			local recStr = mySkor and (F.formatScoreDot(mySkor) .. (myHuruf and (" (" .. myHuruf .. ")") or "")) or "BELUM MAIN"
			local rankStr = myRank and ("#" .. tostring(myRank)) or "Belum Top 10"
			local gap10 = math.max(0, top10 - (mySkor or 0))
			UI.ngamenBoardGapLbl.Text = ("Kamu: %s [%s] | #10: %s (+%s) | #1: %s"):format(
				recStr, rankStr, top10 > 0 and F.formatScoreDot(top10) or "-",
				top10 > 0 and F.formatScoreDot(gap10) or "0", top1 > 0 and F.formatScoreDot(top1) or "-"
			)
		end
		if UI.ngamenBoardScroll and UI.ngamenBoardScroll.Parent then
			local myUid = S.LocalPlayer and S.LocalPlayer.UserId
			local count = math.min(10, #entries)
			for i = 1, math.max(count, 1) do
				local br = UI.ngamenBoardRows[i]
				if not br then
					local rf = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = UI.ngamenBoardScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
					local lft = New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.68, -6, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "", Parent = rf })
					local rgt = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0.32, -4, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Amber, Text = "", Parent = rf })
					br = { frame = rf, left = lft, right = rgt }
					UI.ngamenBoardRows[i] = br
				end
				if count == 0 and i == 1 then
					br.frame.Visible = true
					br.frame.BackgroundColor3 = T.CardSoft
					br.frame.BackgroundTransparency = 0.65
					br.left.TextColor3 = T.Muted
					br.left.Text = "Belum ada data Papan Skor untuk lagu ini."
					br.right.Text = ""
				elseif i <= count then
					local e = entries[i]
					local isMe = (tonumber(e.id) == myUid)
					local val = tonumber(e.nilai or e.skor) or 0
					br.frame.Visible = true
					br.frame.BackgroundColor3 = isMe and Color3.fromRGB(36, 82, 54) or (i <= 3 and Color3.fromRGB(58, 48, 28) or T.CardSoft)
					br.frame.BackgroundTransparency = isMe and 0.15 or (i <= 3 and 0.35 or 0.55)
					br.left.TextColor3 = isMe and T.Lime or (i == 1 and T.Amber or (i == 2 and Color3.fromRGB(220, 230, 245) or (i == 3 and Color3.fromRGB(240, 175, 115) or T.Text)))
					br.left.Text = ("#%d %s%s"):format(i, tostring(e.nama or e.name or ("User" .. tostring(e.id or "?"))), isMe and " (KAMU)" or "")
					br.right.TextColor3 = isMe and T.Lime or T.Amber
					br.right.Text = F.formatScoreDot(val)
				else
					br.frame.Visible = false
				end
			end
			for i = math.max(count, 1) + 1, #UI.ngamenBoardRows do
				UI.ngamenBoardRows[i].frame.Visible = false
			end
		end
	end
	ST.dirtyTabs.ngamen = false
end

function F.buildWalletHistoryPage(pDom)
	local leftCol = New("Frame", { Size = UDim2.new(0.52, -5, 1, 0), BackgroundTransparency = 1, Parent = pDom })
	local portoCard = makeGlassCard(leftCol, { Size = UDim2.new(1, 0, 0.56, -4) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0.6, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "ASET YANG KAMU PEGANG", Parent = portoCard })
	UI.btnPanicSell = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5), Size = UDim2.fromOffset(88, 20), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "JUAL SEMUA", Parent = portoCard }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	UI.holdingsScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 1, -34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = portoCard }, { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local walCard = makeGlassCard(leftCol, { Position = UDim2.new(0, 0, 0.56, 4), Size = UDim2.new(1, 0, 0.44, -4) })
	UI.walletBalanceLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "Dompet: Rp0 | Saldo FLOP: Rp0", Parent = walCard })
	UI.walletBox = New("TextBox", { Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 0, 24), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Text, PlaceholderText = "Ketik nominal (cth 500M, 1T, atau angka)...", Text = "", ClearTextOnFocus = false, Parent = walCard }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingLeft = UDim.new(0, 8) }) })
	local wBtnRow = New("Frame", { Position = UDim2.fromOffset(10, 64), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1, Parent = walCard })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = wBtnRow })
	UI.btnTopUp      = New("TextButton", { Size = UDim2.new(0.36, -3, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "TOP UP", Parent = wBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnWithdraw   = New("TextButton", { Size = UDim2.new(0.34, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = "TARIK", Parent = wBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnResetPaper = New("TextButton", { Size = UDim2.new(0.30, -3, 1, 0), BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "RESET LATIHAN", Parent = wBtnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	local rightCol = New("Frame", { Position = UDim2.new(0.52, 5, 0, 0), Size = UDim2.new(0.48, -5, 1, 0), BackgroundTransparency = 1, Parent = pDom })
	local hCard = makeGlassCard(rightCol, { Size = UDim2.new(1, 0, 0.36, -3) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "RIWAYAT TRANSAKSI", Parent = hCard })
	UI.historyScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(6, 21), Size = UDim2.new(1, -12, 1, -25), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = hCard }, { New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local bCard = makeGlassCard(rightCol, { Position = UDim2.new(0, 0, 0.36, 3), Size = UDim2.new(1, 0, 0.30, -3) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "BERITA PASAR (KLIK UNTUK LIHAT)", Parent = bCard })
	UI.beritaScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(6, 21), Size = UDim2.new(1, -12, 1, -25), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = bCard }, { New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local sCard = makeGlassCard(rightCol, { Position = UDim2.new(0, 0, 0.66, 3), Size = UDim2.new(1, 0, 0.34, -3) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "TOP 10 SULTAN TRADER", Parent = sCard })
	UI.sultanScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(6, 21), Size = UDim2.new(1, -12, 1, -25), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sCard }, { New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

function F.buildConfigPage(pCfg)
	local card = makeGlassCard(pCfg, { Size = UDim2.fromScale(1, 1) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = card }, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local ord = 0
	local function addInp(label, init, ph)
		ord += 1
		local wrap = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = label, Parent = wrap })
		return New("TextBox", { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, ClipsDescendants = true, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, PlaceholderText = ph or "", Text = init or "", ClearTextOnFocus = false, Parent = wrap }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	end
	local function addTog(label, key)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(1, -72, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local btn = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(62, 20), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local function paint()
			btn.BackgroundColor3 = C[key] and T.Lime or T.CardSoft
			btn.TextColor3 = C[key] and T.Ink or T.Muted
			btn.Text = C[key] and "AKTIF" or "MATI"
		end
		paint()
		UI.toggles[key] = paint
		bindClick(btn, function()
			C[key] = not C[key]; paint(); F.saveConfig()
			if key == "autoExecEnabled" then
				if C[key] then F.installAutoExec(true) else F.removeAutoExec(true) end
			end
		end)
	end

	UI.cfgUrlBox       = addInp("9ROUTER URL (Sudah terisi)", C.baseUrl, "https://9router.dentsweb.my.id/v1")
	UI.cfgKeyBox       = addInp("9ROUTER API KEY (Tempel di sini lalu klik SIMPAN)", C.apiKey, "sk-...")
	UI.cfgModelBox     = addInp("URUTAN MODEL AI (Utama, Cadangan 1, Cadangan 2)", table.concat(C.models, ","), "axyz-combos,hermes-combos,bemfkgumi-combos")
	UI.cfgHookBox      = addInp("DISCORD WEBHOOK URL (Nama: " .. C.webhookName .. ")", C.webhookUrl, "https://discord.com/api/webhooks/...")
	UI.cfgWebUrlBox    = addInp("WEB MONITOR API URL (Vercel /api/ingest)", C.webMonitorUrl, "https://flpmonitr.vercel.app/api/ingest")
	UI.cfgWebKeyBox    = addInp("WEB MONITOR BOT KEY (x-bot-key)", C.webMonitorKey, "Tempel BOT_INGEST_KEY dari Vercel...")
	UI.cfgWebIntBox    = addInp("INTERVAL SYNC WEB MONITOR (20 - 120 DETIK, HEMAT KUOTA)", tostring(C.webSyncIntervalSec or 45), "45")
	UI.cfgReconnectBox = addInp("FILE / URL AUTO-EXEC & RECONNECT (cth: AxaHub/FlopAI_Standalone.lua atau https://...)", C.reconnectSource, DEFAULT_SCRIPT)
	UI.cfgBlurBox      = addInp("TINGKAT BLUR KACA (0 - 20)", tostring(C.glassBlur), "8")

	addTog("Aktifkan Sinkronisasi Web Monitor 24/7 (Eco 2-Arah)", "webMonitorEnabled")
	addTog("Auto-Execute Permanen (Relogin / Tutup App / Crash / Reconnect)", "autoExecEnabled")
	addTog("Auto-Run Script saat Reconnect / Pindah Server", "autoRunReconnect")
	addTog("Otomatis Masuk Ulang Map Jika Terputus (Disconnect)", "autoRejoinOnError")
	addTog("Kirim Laporan Beli/Jual ke Discord", "webhookEnabled")

	ord += 1
	local autoExecRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = autoExecRow })
	UI.btnInstallAutoExec = New("TextButton", { Size = UDim2.new(0.40, -3, 1, 0), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "PASANG AUTO-EXEC", Parent = autoExecRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnRemoveAutoExec  = New("TextButton", { Size = UDim2.new(0.32, -3, 1, 0), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "HAPUS AUTO-EXEC", Parent = autoExecRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnCheckSrc        = New("TextButton", { Size = UDim2.new(0.28, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Cyan, Text = "CEK SUMBER", Parent = autoExecRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	ord += 1
	local btnRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = btnRow })
	UI.btnSaveCfg      = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "SIMPAN", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnTest9R       = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "TEST AI", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnTestHook     = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = Color3.fromRGB(114, 137, 218), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = "TEST DISCORD", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.btnArmReconnect = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "AKTIFKAN RECONNECT", Parent = btnRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	ord += 1
	UI.cfgStatusLbl = New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Pengaturan tersimpan otomatis ke " .. CONFIG_FILE, Parent = sc })
end

function F.buildUI()
	UI.blur = New("BlurEffect", { Name = "FlopAI_GlassBlur", Size = C.glassBlur, Enabled = true, Parent = S.Lighting })
	UI.gui  = New("ScreenGui", { Name = "FlopAI_GlassTerminal", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100, Parent = F.getGuiParent() })
	-- Anti-Hide UI saat NgamenOsuUI menjalankan matikanHud()
	ST.conns[#ST.conns + 1] = UI.gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if ST.alive and C.ngamenKeepGui and UI.gui and UI.gui.Parent and not UI.gui.Enabled then
			task.defer(function()
				if ST.alive and C.ngamenKeepGui and UI.gui and UI.gui.Parent then
					UI.gui.Enabled = true
				end
			end)
		end
	end)
	task.defer(F.protectGuiFromOsu)

	UI.dockBtn = New("TextButton", {
		Name = "FlopAIDock", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(124, 36), BackgroundColor3 = T.Glass, BackgroundTransparency = 0.14,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, Parent = UI.gui,
	}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Thickness = 1.4, Color = T.Lime, Transparency = 0.25 }) })
	UI.dockLabel = New("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Lime, Text = "FLOP BOT • 60s", Parent = UI.dockBtn })

	local BASE_W, BASE_H = 755, 490
	UI.mainWin = New("Frame", {
		Name = "GlassWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = T.BgDeep, BackgroundTransparency = C.glassAlpha,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = UI.gui,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 18) }) })

	UI.mainScale = New("UIScale", { Scale = 1, Parent = UI.mainWin })
	local mStroke = New("UIStroke", { Thickness = 1.5, Color = T.Stroke, Transparency = 0.52, Parent = UI.mainWin })
	New("UIGradient", { Rotation = 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, T.Cyan), ColorSequenceKeypoint.new(0.5, T.Lime), ColorSequenceKeypoint.new(1, T.Purple) }), Parent = mStroke })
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
	New("TextLabel", { Position = UDim2.fromOffset(16, 4), Size = UDim2.fromOffset(220, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "FLOP SMART AUTO-TRADE", Parent = header })
	UI.paperBadge = New("TextLabel", { Position = UDim2.fromOffset(224, 5), Size = UDim2.fromOffset(96, 16), BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "MODE LATIHAN", Visible = C.paperTrade, Parent = header }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	UI.subTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(16, 22), Size = UDim2.fromOffset(420, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Harga baru 60d • Bot: MATI", Parent = header })
	local tickBg = New("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, ZIndex = 5, Parent = header })
	UI.tickBarFill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Lime, BorderSizePixel = 0, ZIndex = 6, Parent = tickBg })

	local function mkHBtn(rOff, w, txt, bg, tc)
		return New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rOff, 0.5, 0), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = bg, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = tc or T.Text, Text = txt, ZIndex = 8, Active = true, Parent = header }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	end
	UI.btnClose   = mkHBtn(12, 26, "X", T.Red, Color3.new(1, 1, 1))
	UI.btnHide    = mkHBtn(44, 26, "-", T.CardSoft, T.Text)
	UI.btnMask    = mkHBtn(76, 66, "TUTUP Rp", T.CardSoft, T.Cyan)
	UI.btnRefresh = mkHBtn(148, 68, "REFRESH", T.CardSoft, T.Lime)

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

	-- 5 Kartu Ringkas HP > FLOP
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
	UI.kpiAsetVal,  UI.kpiAsetSub  = mkKpi(3, "ASET DIMILIKI",    T.Purple)
	UI.kpiPnl12Val, UI.kpiPnl12Sub = mkKpi(4, "UNTUNG/RUGI 12J",  T.Green)
	UI.kpiNetVal,   UI.kpiNetSub   = mkKpi(5, "UNTUNG BERSIH",    T.Amber)

	-- 5 Tab Sederhana (Pasar & Analisa | Auto-Trade | Auto Ngamen | Dompet & Riwayat | Pengaturan)
	local navRow = New("Frame", { Position = UDim2.fromOffset(12, 110), Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, Parent = UI.mainWin })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = navRow })
	local pHost = New("Frame", { Position = UDim2.fromOffset(12, 144), Size = UDim2.new(1, -24, 1, -156), BackgroundTransparency = 1, Parent = UI.mainWin })

	for idx, def in ipairs({
		{ id = "market", label = "Pasar & Analisa" },
		{ id = "auto",   label = "Auto-Trade" },
		{ id = "ngamen", label = "Auto Ngamen" },
		{ id = "dompet", label = "Dompet & Riwayat" },
		{ id = "config", label = "Pengaturan" },
	}) do
		local b = New("TextButton", { LayoutOrder = idx, Size = UDim2.new(0.20, -4, 1, 0), BackgroundColor3 = T.Card, BackgroundTransparency = 0.30, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = def.label, ZIndex = 5, Parent = navRow }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.78 }) })
		local pg = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = pHost })
		bindClick(b, function() F.switchPage(def.id) end)
		UI.navBtns[def.id] = b
		UI.pages[def.id] = pg
	end

	-- Isolasi tiap sub-builder dalam pcall agar 1 error kecil TIDAK PERNAH mematikan Heartbeat / Init / Tab lain!
	for _, step in ipairs({
		{ "MarketPage", function() F.buildMarketPage(UI.pages.market) end },
		{ "AutoPage",   function() F.buildAutoPage(UI.pages.auto) end },
		{ "NgamenPage", function() F.buildNgamenPage(UI.pages.ngamen) end },
		{ "DompetPage", function() F.buildWalletHistoryPage(UI.pages.dompet) end },
		{ "ConfigPage", function() F.buildConfigPage(UI.pages.config) end },
		{ "BindAct",    F.bindActions },
		{ "SyncCtrl",   F.syncControls },
		{ "SwitchInit", function() F.switchPage("auto") end },
	}) do
		local okS, errS = pcall(step[2])
		if not okS then
			warn("[FlopAI] UI step " .. step[1] .. " err:", errS)
			ST.lastSyncErr = step[1] .. ": " .. tostring(errS):sub(1, 45)
		end
	end
end

------------------- RENDERER GRAFIK & HALAMAN -------------------
function F.drawChart(id, hist)
	UI.chartCanvas:ClearAllChildren()
	if type(hist) ~= "table" or #hist < 2 then return end
	local meta  = ST.ASET_BY_ID[id] or {}
	local acc   = F.getActiveAccount()
	local owned = (acc and acc.aset and acc.aset[id]) or 0
	local modal = (acc and acc.modal and acc.modal[id]) or 0
	local avgM  = owned > 0 and (modal / owned) or nil

	local info  = ST.analysisById[id]
	local aiV   = ST.aiVerdictById[id]
	local useAi = aiV and aiV.jam and (ST.currentJam - aiV.jam) <= 3 and aiV.price60s and aiV.price10m
	local p1m   = useAi and aiV.price60s or (info and info.projPrice1m)
	local p3m   = useAi and aiV.price3m  or (info and info.projPrice3m)
	local p5m   = useAi and aiV.price5m  or (info and info.projPrice5m)
	local p10m  = useAi and aiV.price10m or (info and info.projPrice10m)

	-- Skala Y MURNI 12 jam pasar (sinkron 100% dengan FlopApp.lua: hi12/lo12 + padding 12%, anti gepeng!)
	local lo12, hi12 = math.huge, -math.huge
	for _, v in ipairs(hist) do
		if v < lo12 then lo12 = v end
		if v > hi12 then hi12 = v end
	end
	local span = math.max(hi12 - lo12, hi12 * 0.002, 1e-6)
	local lo, hi = lo12 - span * 0.12, hi12 + span * 0.12
	local rawW, rawH = UI.chartCanvas.AbsoluteSize.X, UI.chartCanvas.AbsoluteSize.Y
	local w = rawW >= 40 and rawW or 380
	local h = rawH >= 24 and rawH or 76
	local function yOf(val) return h - ((val - lo) / (hi - lo)) * h end
	local function yClamp(val) return math.clamp(yOf(val), 2, h - 2) end

	-- 3 garis grid tipis (atas/tengah/bawah) seperti FlopApp resmi
	for g = 0, 2 do
		New("Frame", { BorderSizePixel = 0, BackgroundColor3 = T.Stroke, BackgroundTransparency = 0.84, Position = UDim2.new(0, 0, g / 2, 0), Size = UDim2.new(1, 0, 0, 1), Parent = UI.chartCanvas })
	end

	-- Garis Biru (Normal/dasar) & Kuning (Modal): digambar akurat jika di dalam rentang 12j; jika di luar, tempel indikator tepi tanpa menggepengkan grafik!
	local legParts = {}
	local function drawRefLine(val, label, col, alphaIn)
		if not val or val <= 0 then return end
		if val >= lo and val <= hi then
			New("Frame", { BorderSizePixel = 0, BackgroundColor3 = col, BackgroundTransparency = alphaIn, Position = UDim2.fromOffset(0, yOf(val)), Size = UDim2.new(1, 0, 0, 1), Parent = UI.chartCanvas })
			table.insert(legParts, label .. ":" .. F.formatRp(val))
		else
			local isAbove = val > hi
			local edgeY = isAbove and 1 or (h - 2)
			New("Frame", { BorderSizePixel = 0, BackgroundColor3 = col, BackgroundTransparency = 0.68, Position = UDim2.fromOffset(0, edgeY), Size = UDim2.new(0.28, 0, 0, 1), Parent = UI.chartCanvas })
			table.insert(legParts, (isAbove and "▲" or "▼") .. label .. ":" .. F.formatRp(val))
		end
	end
	drawRefLine(meta.dasar, "Biru(Normal)", T.Cyan, 0.45)
	drawRefLine(avgM, "Kuning(Modal)", T.Amber, 0.25)

	-- 80% kiri = grafik historis 12 jam (49 titik = 15 mnt/titik); 20% kanan = proyeksi (+60d..+10m) di-clamp aman
	local histW = w * 0.80
	local n = #hist
	local chg12 = (hist[1] and hist[1] > 0) and ((hist[n] / hist[1] - 1) * 100) or 0
	local lineCol = chg12 > 0.005 and T.Green or (chg12 < -0.005 and T.Red or T.Muted)
	for i = 2, n do
		local x1, y1 = (i - 2) / (n - 1) * histW, yOf(hist[i - 1])
		local x2, y2 = (i - 1) / (n - 1) * histW, yOf(hist[i])
		local dx, dy = x2 - x1, y2 - y1
		New("Frame", {
			BorderSizePixel = 0, BackgroundColor3 = lineCol, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
			Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1.4, 2.4),
			Rotation = math.deg(math.atan2(dy, dx)), Parent = UI.chartCanvas,
		})
	end
	local curY = yOf(hist[n])
	New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(histW, curY), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = lineCol, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	if p1m and p3m and p5m and p10m then
		local goingUp = p10m >= hist[n]
		local pCol = useAi and (goingUp and T.Cyan or T.Red) or (goingUp and T.Purple or T.Amber)
		local pts = {
			{ histW, curY },
			{ w * 0.85, yClamp(p1m) },
			{ w * 0.90, yClamp(p3m) },
			{ w * 0.95, yClamp(p5m) },
			{ w,        yClamp(p10m) },
		}
		for k = 2, #pts do
			local x1, y1 = pts[k - 1][1], pts[k - 1][2]
			local x2, y2 = pts[k][1], pts[k][2]
			local dx, dy = x2 - x1, y2 - y1
			New("Frame", {
				BorderSizePixel = 0, BackgroundColor3 = pCol, BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
				Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 2),
				Rotation = math.deg(math.atan2(dy, dx)), Parent = UI.chartCanvas,
			})
		end
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w, pts[#pts][2]), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = pCol, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end

	UI.chartHiLbl.Text = "Tertinggi: " .. F.formatRp(hi12) .. " | Terendah: " .. F.formatRp(lo12)
	if UI.chartLegLbl then
		UI.chartLegLbl.Text = #legParts > 0 and table.concat(legParts, " • ") or "Biru=Normal • Kuning=Modal"
	end
	local fcTxt = (p1m and p5m and p10m)
		and (" • %s+60d %s | +5m %s | +10m %s"):format(useAi and "AI " or "", F.formatRp(p1m), F.formatRp(p5m), F.formatRp(p10m))
		or ""
	UI.chartLoLbl.Text = ("12j (%d titik)%s"):format(n, fcTxt)
end

function F.refreshDetail()
	local info = ST.analysisById[ST.selectedAsset]
	if not info then return end
	UI.detTitle.Text = ("%s — %s (%s)"):format(info.id, info.nama, info.jenis)
	UI.detPrice.Text = ("%s  |  12 Jam: %+.2f%%  |  %s"):format(F.formatRp(info.price), info.chg12h, info.diskonPct >= 1 and ("Diskon " .. string.format("%.1f%%", info.diskonPct)) or ("Di atas normal +" .. string.format("%.1f%%", math.abs(info.diskonPct))))
	UI.detPrice.TextColor3 = info.chg12h > 0.005 and T.Green or (info.chg12h < -0.005 and T.Red or T.Muted)
	UI.detRiskPill.Text = info.sifat == "liar" and "HIGH RISK" or (info.sifat == "sedang" and "MEDIUM RISK" or "LOW RISK")
	UI.detRiskPill.TextColor3 = info.sifat == "liar" and T.Red or (info.sifat == "sedang" and T.Amber or T.Green)

	F.drawChart(ST.selectedAsset, ST.hargaMap[ST.selectedAsset])

	local acc = F.getActiveAccount()
	local owned = (acc and acc.aset and tonumber(acc.aset[ST.selectedAsset])) or 0
	if owned > 0 then
		local _, sellP = F.getBuySellPrice(ST.selectedAsset)
		local val = owned * (sellP or 0)
		local modal = (acc and acc.modal and tonumber(acc.modal[ST.selectedAsset])) or val
		local avgM = modal / owned
		local pnl = val - modal
		local pct = modal > 0 and (pnl / modal * 100) or 0
		UI.posLbl.Text = ("Punya: %s %s (Avg %s) | Nilai: %s | %s (%+.1f%%)"):format(F.formatQty(owned), ST.selectedAsset, F.formatRp(avgM), F.maskOr(F.formatRp(val)), pnl >= 0 and ("+" .. F.maskOr(F.formatRp(pnl))) or F.maskOr(F.formatRp(pnl)), pct)
		UI.posLbl.TextColor3 = pnl >= 0 and T.Green or T.Red
	else
		UI.posLbl.Text = "Belum punya " .. ST.selectedAsset .. " • Saldo siap beli: " .. F.maskOr(F.formatRp(acc and acc.saldo or 0))
		UI.posLbl.TextColor3 = T.Muted
	end

	local fwd, fwdConf = F.predictForward(ST.selectedAsset)
	local tag = info.forecastTag or (fwd == "NAIK" and "NAIK" or (fwd == "DROP" and "DROP" or "DATAR"))
	local hrPct, hrN = F.getAi60sHitRate()
	local b = ST.hermesBrain
	local lCnt = (b and b.lessons) and #b.lessons or 0
	local hrBadge = hrPct and (" | 60d %.0f%%(%d)"):format(hrPct, hrN) or ""
	local regTag = (info.regime or "CHOP") .. " • " .. (info.signalQuality or "-")
	UI.rekomBadge.Text = ("%s (%d%%) [%s]%s • Hermes:%d"):format(tag, fwdConf, regTag, hrBadge, lCnt)
	UI.rekomBadge.TextColor3 = (fwd == "NAIK" or info.isBottomRebound) and T.Green or ((fwd == "DROP" or info.isFallingKnife) and T.Red or T.Amber)
	UI.humanInfoLbl.Text = info.humanReason .. " | Pasar: " .. tostring(ST.marketBreadth.regime or "-")

	local aiV = ST.aiVerdictById[ST.selectedAsset]
	local pv = F.computePhysicsVerdict(ST.selectedAsset, acc)
	if ST.analysisViewMode == "ai" and aiV and aiV.price60s then
		local aiLbl = (aiV.action == "BUY" and "BELI" or (aiV.action == "SELL" and "JUAL" or "TAHAN")) .. (aiV.isBottom and " [DASAR]" or "")
		UI.aiVerdictLbl.Text = ("AI (%s): %s [%s|%s] • 60d %s %s (%+.1f%% | Rng %s-%s | Prob %d%%)\nProyeksi: +3m %s | +5m %s | +10m %s\nEntry: %s | TP: %s — %s"):format(
			aiV.model or "AI", aiLbl, aiV.signalQuality or "-", aiV.regime or "-", aiV.next60sDir or "-",
			F.formatRp(aiV.price60s), aiV.pct60s or 0, F.formatRp(aiV.range60Low or aiV.price60s), F.formatRp(aiV.range60High or aiV.price60s), aiV.probUp60 or 50,
			F.formatRp(aiV.price3m or aiV.price60s), F.formatRp(aiV.price5m or aiV.price60s), F.formatRp(aiV.price10m or aiV.price60s),
			F.formatRp(aiV.entryRp or info.price), F.formatRp(aiV.tpRp or aiV.price10m or info.price), aiV.reason
		)
		UI.aiVerdictLbl.TextColor3 = (aiV.action == "BUY" or aiV.next60sDir == "NAIK") and T.Green or ((aiV.action == "SELL" or aiV.next60sDir == "DROP") and T.Red or T.Cyan)
	elseif ST.physicsReportById[ST.selectedAsset] and ST.physicsReportById[ST.selectedAsset].jam == ST.currentJam then
		local pr = ST.physicsReportById[ST.selectedAsset]
		UI.aiVerdictLbl.Text = pr.text
		UI.aiVerdictLbl.TextColor3 = pr.color
	elseif pv then
		local actTxt = pv.canBuy and ("BELI %d%% (%s)"):format(pv.allocPct, F.formatRp(pv.estOrderRp)) or (pv.action .. " (0%)")
		local line4 = pv.posNote ~= "" and pv.posNote or "Klik 'Analisa Fisika FLOP' untuk audit lengkap + Top 3 Pasar (0ms, non-AI)."
		UI.aiVerdictLbl.Text = ("FISIKA FLOP [%s | Skor %d/100] -> %s • Suasana %s (Span %.1f%%)\n%s\nEntry <=%s | TP Cepat %s | TP Normal %s | +10m %s (Net %+.2f%%)\n%s"):format(
			pv.tierTag, pv.physScore, actTxt, pv.suasana, pv.span12Pct,
			pv.why,
			F.formatRp(pv.idealEntry), F.formatRp(pv.tpFast), F.formatRp(pv.tpNormal),
			F.formatRp(info.projPrice10m or info.price), pv.bestNetUpside, line4
		)
		UI.aiVerdictLbl.TextColor3 = pv.canBuy and T.Green or (pv.rPos >= 0.82 and T.Amber or T.Cyan)
	else
		UI.aiVerdictLbl.Text = "Klik 'Analisa Fisika FLOP' (0ms murni pasar) atau 'Tanya AI 9Router'."
		UI.aiVerdictLbl.TextColor3 = T.Cyan
	end
	F.updateOrderPreview()
end

function F.refreshWalletAndHistory(kpi)
	kpi = kpi or F.computeKPIs()
	local acc = F.getActiveAccount()
	if UI.walletBalanceLbl and UI.walletBalanceLbl.Parent then
		local flopTxt = kpi.isSynced and F.maskOr(F.formatRp(kpi.saldo)) or ("Sync... (" .. tostring(ST.lastSyncErr or "tunggu") .. ")")
		UI.walletBalanceLbl.Text = ("%s | Dompet: %s | Saldo FLOP: %s"):format(
			C.paperTrade and "[LATIHAN]" or "AKUN ASLI", F.maskOr(F.formatRp(F.getWalletUang())), flopTxt
		)
	end

	-- 1. Aset yang dipegang (explicit CanvasSize agar 100% tampil di Mobile!)
	if UI.holdingsScroll and UI.holdingsScroll.Parent then
		for _, ch in ipairs(UI.holdingsScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
		local count = 0
		if acc and type(acc.aset) == "table" then
			for id, qtyRaw in pairs(acc.aset) do
				local qty = tonumber(qtyRaw) or 0
				if qty > 0 then
					count += 1
					local _, sp = F.getBuySellPrice(id)
					local val = qty * (sp or 0)
					local modal = (acc.modal and tonumber(acc.modal[id])) or val
					local pnl = val - modal
					local pct = modal > 0 and (pnl / modal * 100) or 0
					local row = New("Frame", { LayoutOrder = count, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.42, BorderSizePixel = 0, Parent = UI.holdingsScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
					New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(0.55, 0, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = id .. "  " .. F.maskOr(F.formatRp(val)), Parent = row })
					New("TextLabel", { Position = UDim2.fromOffset(8, 17), Size = UDim2.new(0.68, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = pnl >= 0 and T.Green or T.Red, Text = ("%s%s (%+.1f%%)"):format(pnl >= 0 and "+" or "", F.maskOr(F.formatRp(pnl)), pct), Parent = row })
					local sb = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(48, 22), BackgroundColor3 = T.Red, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "JUAL", ZIndex = 4, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
					bindClick(sb, function()
						task.spawn(function()
							local ok, msg = F.executeSellUnit(id, qty, true, "Jual Manual")
							F.notify("Jual " .. id, ok and "Berhasil dijual!" or tostring(msg), 3)
							if ST.alive then F.refreshAllUI() end
						end)
					end)
				end
			end
		end
		if count == 0 then
			local emptyMsg = (not kpi.isSynced)
				and ("Menyinkronkan aset akun FLOP... " .. (ST.lastSyncErr and ("(" .. ST.lastSyncErr .. ")") or "Klik REFRESH"))
				or "Belum ada aset yang dipegang."
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextColor3 = T.Muted, Text = emptyMsg, Parent = UI.holdingsScroll })
		end
		UI.holdingsScroll.CanvasSize = UDim2.fromOffset(0, math.max(36, count * 38 + 8))
	end

	-- 2. Riwayat transaksi
	if UI.historyScroll and UI.historyScroll.Parent then
		for _, ch in ipairs(UI.historyScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
		local riw = (acc and acc.riwayat) or {}
		if #riw == 0 then
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = T.Muted, Text = kpi.isSynced and "Belum ada transaksi." or "Menunggu sinkronisasi akun...", Parent = UI.historyScroll })
			UI.historyScroll.CanvasSize = UDim2.fromOffset(0, 28)
		else
			local showN = math.min(20, #riw)
			for i = 1, showN do
				local tx = riw[i]
				local j = tx.j or "?"
				local title = (j == "beli" and ("Beli " .. tostring(tx.id))) or (j == "jual" and ("Jual " .. tostring(tx.id))) or (j == "isi" and "Top Up") or (j == "tarik" and "Tarik") or tostring(j)
				local isIn = (j == "jual" or j == "isi" or j == "kerja")
				local row = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = UI.historyScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title .. " • " .. F.formatRelTime(tx.t), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0.40, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = isIn and T.Green or T.Text, Text = F.maskOr((isIn and "+" or "-") .. F.formatRp(tx.rp or 0)), Parent = row })
			end
			UI.historyScroll.CanvasSize = UDim2.fromOffset(0, showN * 25 + 6)
		end
	end

	-- 3. Berita pasar (klik langsung buka aset)
	if UI.beritaScroll and UI.beritaScroll.Parent then
		for _, ch in ipairs(UI.beritaScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
		if #ST.beritaList == 0 then
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextColor3 = T.Muted, Text = "Belum ada berita dari server saat ini (auto-muncul saat berita keluar).", Parent = UI.beritaScroll })
			UI.beritaScroll.CanvasSize = UDim2.fromOffset(0, 32)
		else
			local showB = math.min(12, #ST.beritaList)
			for i = 1, showB do
				local b = ST.beritaList[i]
				local up = (b.a or 0) > 0
				local alasan = F.getBeritaAlasan(b)
				local btn = New("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.5, BorderSizePixel = 0, Text = "", ZIndex = 4, Parent = UI.beritaScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = up and T.Green or T.Red, Text = ("%s %s%.1f%% — %s"):format(tostring(b.id), up and "+" or "-", math.abs(b.p or 0), alasan), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
				bindClick(btn, function() ST.selectedAsset = b.id; F.switchPage("market"); F.refreshAllUI(false) end)
			end
			UI.beritaScroll.CanvasSize = UDim2.fromOffset(0, showB * 27 + 6)
		end
	end

	-- 4. Top 10 Sultan Trader (auto-lookup Peringkat.Trader!)
	if UI.sultanScroll and UI.sultanScroll.Parent then
		for _, ch in ipairs(UI.sultanScroll:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
		local board = F.readSultanBoard()
		if #board == 0 then
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = T.Muted, Text = "Papan Sultan belum termuat.", Parent = UI.sultanScroll })
			UI.sultanScroll.CanvasSize = UDim2.fromOffset(0, 26)
		else
			for i, r in ipairs(board) do
				local isMe = (r.id == S.LocalPlayer.UserId)
				local f = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = isMe and T.Lime or T.CardSoft, BackgroundTransparency = isMe and 0.78 or 0.55, BorderSizePixel = 0, Parent = UI.sultanScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = isMe and T.Lime or T.Text, Text = ("#%d %s"):format(i, tostring(r.nama or "?")), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
				New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0.40, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Green, Text = "+" .. F.formatRp(r.nilai or 0), Parent = f })
			end
			UI.sultanScroll.CanvasSize = UDim2.fromOffset(0, #board * 23 + 6)
		end
	end
end

local function safeNum(x, def)
	local n = tonumber(x)
	if n == nil or n ~= n then return def or 0 end
	return n
end

-- Row Pooling v5.5: JANGAN hancurkan tombol tiap refresh agar tap jari di Mobile TIDAK PERNAH batal/hilang!
function F.renderMarketTab(acc)
	for fn, b in pairs(UI.filterBtns) do
		local on = (fn == ST.activeFilter); b.BackgroundColor3 = on and T.Lime or T.Card; b.TextColor3 = on and T.Ink or T.Text
	end
	for sn, b in pairs(UI.sortBtns) do
		local on = (sn == ST.activeSort); b.BackgroundColor3 = on and T.Cyan or T.CardSoft; b.TextColor3 = on and T.Ink or T.Text
	end

	local activeList = F.getActiveAssets()
	local sourceList = #activeList > 0 and activeList or ST.ASET_LIST
	local list = {}
	if ST.activeFilter == "Punyaku" then
		local seen = {}
		if acc and type(acc.aset) == "table" then
			for id, qtyRaw in pairs(acc.aset) do
				local qty = tonumber(qtyRaw) or 0
				if qty > 0 and not seen[id] then
					seen[id] = true
					table.insert(list, ST.ASET_BY_ID[id] or { id = id, nama = id, jenis = "Aset", dasar = 0, sifat = "sedang" })
				end
			end
		end
	else
		for _, a in ipairs(sourceList) do
			if ST.activeFilter == "Semua" or a.jenis == ST.activeFilter then
				table.insert(list, a)
			end
		end
	end
	table.sort(list, function(a, b)
		local ia, ib = ST.analysisById[a.id], ST.analysisById[b.id]
		if ST.activeSort == "Diskon" then return safeNum(ia and ia.diskonPct, -999) > safeNum(ib and ib.diskonPct, -999)
		elseif ST.activeSort == "12 Jam" then return safeNum(ia and ia.chg12h, -999) > safeNum(ib and ib.chg12h, -999)
		elseif ST.activeSort == "Nilai" or ST.activeFilter == "Punyaku" then
			local qa = (acc and acc.aset and tonumber(acc.aset[a.id])) or 0
			local qb = (acc and acc.aset and tonumber(acc.aset[b.id])) or 0
			local pa = safeNum(ia and ia.price, F.getAssetPrice(a.id) or a.dasar or 0)
			local pb = safeNum(ib and ib.price, F.getAssetPrice(b.id) or b.dasar or 0)
			if (qa * pa) ~= (qb * pb) then return (qa * pa) > (qb * pb) end
		end
		return safeNum(ia and ia.score, 0) > safeNum(ib and ib.score, 0)
	end)

	local ids = {}
	for i, a in ipairs(list) do ids[i] = a.id end
	local orderSig = ST.activeFilter .. "|" .. table.concat(ids, ",")
	local needRebuild = (orderSig ~= UI.assetRowOrderSig) or (#list == 0)
	if not needRebuild then
		for _, a in ipairs(list) do
			local p = UI.assetRowPool[a.id]
			if not p or not p.row or not p.row.Parent then needRebuild = true; break end
		end
	end

	if needRebuild then
		for _, ch in ipairs(UI.assetScroll:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		UI.assetRowPool = {}
		UI.assetRowOrderSig = orderSig
		if #list == 0 then
			local emptyTxt = ST.activeFilter == "Punyaku"
				and (acc == nil and ("Menyinkronkan akun FLOP... " .. (ST.lastSyncErr or "(klik REFRESH)")) or "Belum ada aset yang dibeli di akun FLOP.")
				or "Menunggu data harga pasar..."
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextColor3 = T.Muted, Text = emptyTxt, Parent = UI.assetScroll })
			UI.assetScroll.CanvasSize = UDim2.fromOffset(0, 40)
		else
			for idx, a in ipairs(list) do
				local stroke = New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.82 })
				local row = New("TextButton", {
					LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 38),
					BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Text = "", ZIndex = 3, Parent = UI.assetScroll,
				}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), stroke })
				New("Frame", { Position = UDim2.fromOffset(6, 14), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = ASSET_COLORS[a.id] or T.Lime, BorderSizePixel = 0, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
				local titleLbl = New("TextLabel", { Position = UDim2.fromOffset(20, 3), Size = UDim2.new(0.64, -16, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = a.id, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				local subLbl   = New("TextLabel", { Position = UDim2.fromOffset(20, 20), Size = UDim2.new(0.66, -16, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "-", TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				local sigLbl   = New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(56, 20), BackgroundColor3 = T.Amber, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "HOLD", Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
				local aid = a.id
				bindClick(row, function() ST.selectedAsset = aid; F.refreshAllUI(false) end)
				UI.assetRowPool[aid] = { row = row, stroke = stroke, titleLbl = titleLbl, subLbl = subLbl, sigLbl = sigLbl }
			end
			UI.assetScroll.CanvasSize = UDim2.fromOffset(0, #list * 43 + 8)
		end
	end

	-- Update isi setiap baris in-place (0 Destroy -> klik mobile 100% tembus & super ringan!)
	for idx, a in ipairs(list) do
		local p = UI.assetRowPool[a.id]
		if p and p.row and p.row.Parent then
			local info = ST.analysisById[a.id]
			local isSel = (a.id == ST.selectedAsset)
			local owned = (acc and acc.aset and tonumber(acc.aset[a.id])) or 0
			p.row.LayoutOrder = idx
			p.row.BackgroundColor3 = isSel and Color3.fromRGB(40, 56, 98) or T.CardSoft
			p.row.BackgroundTransparency = isSel and 0.12 or 0.45
			p.stroke.Color = isSel and T.Lime or (owned > 0 and T.Cyan or T.Stroke)
			p.stroke.Transparency = isSel and 0.2 or (owned > 0 and 0.55 or 0.82)

			local showPrice = (info and info.price) or F.getAssetPrice(a.id) or a.dasar or 0
			p.titleLbl.Text = owned > 0 and (a.id .. " [MILIKMU]  " .. F.formatRp(showPrice)) or (a.id .. "  " .. F.formatRp(showPrice))
			p.titleLbl.TextColor3 = owned > 0 and T.Lime or T.Text

			if owned > 0 then
				local _, sp = F.getBuySellPrice(a.id)
				local val = owned * (sp or showPrice)
				local modal = (acc and acc.modal and tonumber(acc.modal[a.id])) or val
				local pnl = val - modal
				p.subLbl.Text = ("Nilai %s (%s%s)"):format(F.maskOr(F.formatRp(val)), pnl >= 0 and "+" or "", F.maskOr(F.formatRp(pnl)))
				p.subLbl.TextColor3 = pnl >= 0 and T.Green or T.Red
			else
				local c12 = info and info.chg12h or 0
				local disk = info and info.diskonPct or 0
				p.subLbl.Text = ("12J: %+.2f%% • %s"):format(c12, disk >= 1 and ("Diskon " .. string.format("%.0f%%", disk)) or (F.isBreakoutValid(info) and "Breakout!" or "Normal"))
				p.subLbl.TextColor3 = c12 > 0.005 and T.Green or (c12 < -0.005 and T.Red or T.Muted)
			end
			local fwd = F.predictForward(a.id)
			local sigTxt = fwd == "NAIK" and "NAIK" or (fwd == "DROP" and "DROP" or "HOLD")
			p.sigLbl.BackgroundColor3 = fwd == "NAIK" and T.Green or (fwd == "DROP" and T.Red or T.Amber)
			p.sigLbl.Text = ("%s %d%%"):format(sigTxt, info and info.confidence or 50)
		end
	end
	F.refreshDetail()
	ST.dirtyTabs.market = false
end

function F.renderAutoTab(acc, kpi, ri)
	local pct10 = ri.top10Val > 0 and math.clamp(kpi.netProfit / ri.top10Val, 0, 1) or (kpi.netProfit > 0 and 1 or 0)
	UI.rankBarFill.Size = UDim2.fromScale(pct10, 1)
	UI.rankSummaryLbl.Text = ("Rank: %s | Untung Sesi: %s%s (%dW/%dL)\nKurang Top 10: %s | Kurang #1 (%s): %s"):format(
		ri.myRank and ("#" .. ri.myRank) or "Belum Top 10",
		kpi.sessionDelta >= 0 and "+" or "", F.maskOr(F.formatRp(kpi.sessionDelta)), ST.sessionWins, ST.sessionLosses,
		F.maskOr(F.formatRp(ri.top10Gap)), ri.top1Name, F.maskOr(F.formatRp(ri.top1Gap))
	)

	local monLines = { "AGEN: " .. tostring(ST.agentThought) }
	for id, msg in pairs(ST.smartStatusById) do
		if #monLines < 3 then table.insert(monLines, "• " .. id .. ": " .. msg) end
	end
	local topCands = F.getBestBuyCandidates(acc, F.getStyle())
	local inc = {}
	for i = 1, math.min(2, #topCands) do
		local cPct, cScore = F.decideAgenticBuy(topCands[i], ST.aiVerdictById[topCands[i].id], kpi)
		inc[#inc + 1] = ("%s (%d/5 -> %d%%)"):format(topCands[i].id, cScore, cPct)
	end
	table.insert(monLines, "Incaran: " .. (#inc > 0 and table.concat(inc, " | ") or "Menunggu sinyal valid..."))
	UI.smartMonitorLbl.Text = table.concat(monLines, "\n")
	UI.logBox.Text = #ST.activityLogs > 0 and table.concat(ST.activityLogs, "\n", 1, math.min(14, #ST.activityLogs)) or "Bot siap! Nyalakan SMART AUTO-TRADE di kiri."
	ST.dirtyTabs.auto = false
end

function F.refreshAllUI(forceAll)
	if not F.isGuiAlive() then return end
	if not ST.panelVisible and not forceAll then return end -- Ringan: 0 beban render UI saat diminimize!
	local kpi = F.computeKPIs()
	local ri = F.computeRankInfo(kpi)

	-- 5 Kartu KPI & Terminal Log selalu update (Anti-Rp0: tampilkan "Sync..." bila akun belum terbaca!)
	if kpi.isSynced then
		UI.kpiTotalVal.Text = F.maskOr(F.formatRp(kpi.totalVal))
		local modalHint = (not C.paperTrade and kpi.masuk == 0 and kpi.totalVal > 0) and " (profit murni)" or ""
		UI.kpiTotalSub.Text = (C.paperTrade and "[LATIHAN] Modal: " or "Modal masuk: ") .. F.maskOr(F.formatRp(kpi.masuk)) .. modalHint
		UI.kpiTunaiVal.Text = F.maskOr(F.formatRp(kpi.saldo))
		UI.kpiAsetVal.Text  = F.maskOr(F.formatRp(kpi.assetVal))
		local maxLbl = (C.maxPositions or 0) <= 0 and "UNL(18)" or tostring(F.getMaxPositions())
		UI.kpiAsetSub.Text  = kpi.posCount .. "/" .. maxLbl .. " slot dipegang"
		UI.kpiPnl12Val.Text = F.maskOr((kpi.pnl12h >= 0 and "+" or "") .. F.formatRp(kpi.pnl12h))
		UI.kpiPnl12Val.TextColor3 = kpi.pnl12h >= 0 and T.Green or T.Red
		UI.kpiPnl12Sub.Text = ("%+.1f%% (12 jam)"):format(kpi.pnl12hPct)
		UI.kpiPnl12Sub.TextColor3 = UI.kpiPnl12Val.TextColor3
	else
		UI.kpiTotalVal.Text = "Sync..."
		UI.kpiTotalSub.Text = ST.lastSyncErr and ("Err: " .. tostring(ST.lastSyncErr):sub(1, 28)) or "Menyinkronkan akun FLOP..."
		UI.kpiTunaiVal.Text = "Sync..."
		UI.kpiAsetVal.Text  = "Sync..."
		UI.kpiAsetSub.Text  = "Klik REFRESH jika lama"
		UI.kpiPnl12Val.Text = "Sync..."
		UI.kpiPnl12Val.TextColor3 = T.Muted
		UI.kpiPnl12Sub.Text = "Menunggu data akun"
		UI.kpiPnl12Sub.TextColor3 = T.Muted
	end
	UI.kpiTunaiSub.Text = "Dompet: " .. F.maskOr(F.formatRp(F.getWalletUang()))
	UI.kpiNetVal.Text   = F.maskOr((kpi.netProfit >= 0 and "+" or "") .. F.formatRp(kpi.netProfit))
	UI.kpiNetVal.TextColor3 = kpi.netProfit >= 0 and T.Lime or T.Red
	UI.kpiNetSub.Text   = ("%+.1f%% • Peringkat %s"):format(kpi.netPct, ri.myRank and ("#" .. ri.myRank) or "-")
	if UI.logBox and UI.logBox.Parent and #ST.activityLogs > 0 then
		UI.logBox.Text = table.concat(ST.activityLogs, "\n", 1, math.min(14, #ST.activityLogs))
	end

	local acc = F.getActiveAccount()

	-- Saat boot / forceAll: isi SEMUA tab sekaligus agar tidak ada tab kosong; selain itu render tab aktif saja (ringan!)
	if forceAll or ST.activePage == "market" then
		local okM, errM = pcall(F.renderMarketTab, acc)
		if not okM then F.pushLog("Market UI err: " .. tostring(errM)) end
	else
		ST.dirtyTabs.market = true
	end
	if forceAll or ST.activePage == "auto" then
		local okA, errA = pcall(F.renderAutoTab, acc, kpi, ri)
		if not okA then F.pushLog("Auto UI err: " .. tostring(errA)) end
	else
		ST.dirtyTabs.auto = true
	end
	if forceAll or ST.activePage == "ngamen" then
		local okN, errN = pcall(F.renderNgamenTab, true)
		if not okN then F.pushLog("Ngamen UI err: " .. tostring(errN)) end
	else
		ST.dirtyTabs.ngamen = true
	end
	if forceAll or ST.activePage == "dompet" then
		local okD, errD = pcall(F.refreshWalletAndHistory, kpi)
		if not okD then F.pushLog("Dompet UI err: " .. tostring(errD)) end
		ST.dirtyTabs.dompet = false
	else
		ST.dirtyTabs.dompet = true
	end
end

------------------- ACTIONS & LIFECYCLE -------------------
-- Analisa Fisika FLOP Murni (0ms, 100% rumus pasar in-game + Top 3 peluang Saham/Kripto/Global, BUKAN AI!)
function F.runPhysicsAudit(assetId)
	local acc = F.getActiveAccount()
	local kpi = F.computeKPIs()
	local pv = F.computePhysicsVerdict(assetId, acc, kpi)
	if not pv then
		F.notify("Analisa Fisika FLOP", "Data pasar " .. tostring(assetId) .. " belum siap.", 3)
		return nil
	end

	-- Pindai seluruh Saham/Kripto/Global untuk Top 3 peluang Fisika FLOP saat ini
	local ranked = {}
	for _, a in ipairs(F.getActiveAssets()) do
		if a.jenis ~= "Valas" then
			local p = F.computePhysicsVerdict(a.id, acc, kpi)
			if p then table.insert(ranked, p) end
		end
	end
	table.sort(ranked, function(x, y)
		if x.canBuy ~= y.canBuy then return x.canBuy end
		local sx = x.physScore + x.tier * 12
		local sy = y.physScore + y.tier * 12
		return sx > sy
	end)
	local topStrs = {}
	for i = 1, math.min(3, #ranked) do
		local r = ranked[i]
		local tag = r.canBuy and ("BELI " .. r.allocPct .. "%") or ("<= " .. F.formatRp(r.idealEntry))
		table.insert(topStrs, ("%d.%s(%d|%s)"):format(i, r.id, r.physScore, tag))
	end

	local actTxt = pv.canBuy
		and ("BELI %d%% (%s)"):format(pv.allocPct, F.formatRp(pv.estOrderRp))
		or (pv.action .. " (0%)")
	local newsLine = (pv.qI and pv.qI.newsText) and ("Berita: " .. pv.qI.newsText) or ("Suasana: " .. pv.suasana)
	local lastLine = (pv.posNote ~= "" and (pv.posNote .. " | ") or "") .. "Top Fisika: " .. table.concat(topStrs, " • ")

	local reportTxt = ("FISIKA FLOP [%s | Skor %d/100] -> %s • %s (Span %.1f%%, Z %.2f)\n%s\nEntry <=%s | TP 12J %s | TP Normal %s | Net %+.2f%% (Fee %.2f%%)\n%s"):format(
		pv.tierTag, pv.physScore, actTxt, newsLine, pv.span12Pct, pv.qI and pv.qI.zScore or 0,
		pv.why,
		F.formatRp(pv.idealEntry), F.formatRp(pv.tpFast), F.formatRp(pv.tpNormal),
		pv.bestNetUpside, pv.rtFeePct, lastLine
	)
	local col = pv.canBuy and T.Green or (pv.rPos >= 0.82 and T.Amber or T.Lime)
	ST.physicsReportById[assetId] = { jam = ST.currentJam, text = reportTxt, color = col, pv = pv }
	ST.analysisViewMode = "physics"

	F.pushLog(("Fisika FLOP %s: %s [Skor %d/100] — %s"):format(assetId, actTxt, pv.physScore, pv.why))
	if ST.alive then F.refreshDetail() end
	F.notify("Fisika FLOP (" .. assetId .. ")", ("%s [Skor %d/100] • %s"):format(actTxt, pv.physScore, pv.why), 6)
	return pv
end

function F.fetchAiSync(assetId, intentLabel)
	if ST.aiBusy then return nil end
	ST.aiBusy = true
	if UI.btnAskOne then UI.btnAskOne.Text = "Analisa " .. assetId .. "..." end
	local v, err = F.query9Router(assetId, intentLabel)
	ST.aiBusy = false
	if UI.btnAskOne then UI.btnAskOne.Text = "Tanya AI 9Router" end
	if v then
		ST.aiVerdictById[assetId] = v
		ST.analysisViewMode = "ai"
		local lbl = v.action == "BUY" and "BELI" or (v.action == "SELL" and "JUAL" or "TAHAN")
		F.pushLog(("AI (%s): %s -> %s | 60d: %s %s (%+.1f%%) | +5m %s"):format(
			v.model, assetId, lbl, v.next60sDir or "-", F.formatRp(v.price60s or 0), v.pct60s or 0, F.formatRp(v.price5m or 0)
		))
	else
		F.pushLog("AI gagal (" .. assetId .. "): " .. tostring(err))
		F.notify("AI 9Router", tostring(err), 4)
	end
	if ST.alive then F.refreshAllUI(false) end
	return v
end

function F.applyConfig()
	C.baseUrl         = F.trim(UI.cfgUrlBox.Text)
	C.apiKey          = F.trim(UI.cfgKeyBox.Text)
	C.webhookUrl      = F.trim(UI.cfgHookBox.Text)
	if UI.cfgWebUrlBox then C.webMonitorUrl = F.trim(UI.cfgWebUrlBox.Text) end
	if UI.cfgWebKeyBox then C.webMonitorKey = F.trim(UI.cfgWebKeyBox.Text) end
	if UI.cfgWebIntBox then
		local wi = tonumber(UI.cfgWebIntBox.Text)
		if wi then C.webSyncIntervalSec = math.clamp(math.floor(wi), 20, 120) end
	end
	C.reconnectSource = F.trim(UI.cfgReconnectBox.Text) ~= "" and F.trim(UI.cfgReconnectBox.Text) or DEFAULT_SCRIPT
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
	F.saveConfig()
	if C.autoExecEnabled then pcall(F.installAutoExec, false) end
	UI.cfgStatusLbl.Text = ("Tersimpan! Sync Web: %dd | Auto-Exec: %s"):format(C.webSyncIntervalSec or 45, C.autoExecEnabled and "AKTIF" or "MATI")
	F.notify("Pengaturan", "Semua pengaturan berhasil disimpan.", 3)
end

function F.cleanup()
	ST.alive = false
	pcall(F.releaseNgamenPointer)
	_G.__FlopAIBooted = nil
	for _, c in ipairs(ST.conns) do pcall(function() c:Disconnect() end) end
	ST.conns = {}
	F.saveMemory(); F.saveHermesBrain(); F.savePaper()
	pcall(function() if UI.blur and UI.blur.Parent then UI.blur:Destroy() end end)
	pcall(function() if UI.gui and UI.gui.Parent then UI.gui:Destroy() end end)
	_G.__FlopAIStandaloneCleanup = nil
end

function F.bindActions()
	bindClick(UI.btnRunNow, function()
		task.spawn(function()
			F.pushLog("Scan manual dijalankan sekarang...")
			F.runAutoTrade(true)
			if ST.alive then F.refreshAllUI() end
			F.notify("Smart Auto-Trade", "Scan & eksekusi selesai! Cek catatan bot.", 3)
		end)
	end)
	bindClick(UI.btnPhysicsOne, function()
		F.runPhysicsAudit(ST.selectedAsset)
	end)
	bindClick(UI.btnAskOne, function()
		task.spawn(function()
			ST.analysisViewMode = "ai"
			local v = F.fetchAiSync(ST.selectedAsset)
			if v then
				F.notify("Sinyal AI (" .. ST.selectedAsset .. ")", ("60d: %s %s (%+.1f%%) | +5m %s | %s"):format(v.next60sDir or "-", F.formatRp(v.price60s or 0), v.pct60s or 0, F.formatRp(v.price5m or 0), v.reason), 6)
			end
		end)
	end)
	bindClick(UI.btnShareDiscord, function()
		task.spawn(function()
			local sig, err = F.buildSignalPackage(ST.selectedAsset)
			if not sig then F.notify("Sinyal Discord", tostring(err), 3); return end
			local col = sig.act == "BUY" and 3066993 or (sig.act == "SELL" and 15158332 or 16766720)
			local ok, msg = F.sendDiscord(("SINYAL FLOP v5.5 — %s (%s)"):format(sig.id, sig.riskLbl), ("**%s** (%d%%) • Kualitas: **%s** • Rezim: **%s**\nSumber: %s\n%s"):format(sig.act == "BUY" and "BELI / NAIK" or (sig.act == "SELL" and "JUAL / DROP" or "TAHAN"), sig.conf, sig.qual or "-", sig.regime or "-", sig.srcTag, sig.why), col, {
				{ name = "Harga Sekarang", value = F.formatRp(sig.curP), inline = true },
				{ name = "Prediksi 60d (Prob " .. tostring(sig.prob or 50) .. "%)", value = ("%s -> **%s** (%+.1f%%)\nKoridor: %s - %s"):format(sig.d60, F.formatRp(sig.p60), sig.pct60, F.formatRp(sig.rLo or sig.p60), F.formatRp(sig.rHi or sig.p60)), inline = true },
				{ name = "Akurasi 60d", value = sig.hrStr, inline = true },
				{ name = "Tangga Harga (+3m / +5m / +10m)", value = ("%s -> %s (%+.1f%%) -> %s (%+.1f%%)"):format(F.formatRp(sig.p3m), F.formatRp(sig.p5m), sig.pct5m, F.formatRp(sig.p10m), sig.pct10), inline = false },
				{ name = "Zona Beli (Entry)", value = F.formatRp(sig.entP), inline = true },
				{ name = "Target Jual (TP)", value = F.formatRp(sig.tpP), inline = true },
			})
			F.pushLog("Kirim sinyal Discord (" .. sig.id .. "): " .. (ok and "Terkirim!" or tostring(msg)))
			F.notify("Sinyal Discord", ok and ("Sinyal " .. sig.id .. " terkirim ke Discord!") or ("Gagal: " .. tostring(msg)), 4)
		end)
	end)
	bindClick(UI.btnCopySignal, function()
		local sig, err = F.buildSignalPackage(ST.selectedAsset)
		if not sig then F.notify("Copy Sinyal", tostring(err), 3); return end
		local ok, cErr = F.copyToClipboard(sig.clipText)
		F.pushLog("Copy sinyal " .. sig.id .. (ok and " -> siap Paste ke teman!" or (" gagal: " .. tostring(cErr))))
		F.notify("Copy Sinyal " .. sig.id, ok and "Tersalin! Tinggal Paste ke teman (WA/Discord)." or tostring(cErr), 4)
	end)
	bindClick(UI.btnScanTop3, function()
		if ST.aiBusy then F.notify("AI 9Router", "Sedang menganalisa..."); return end
		task.spawn(function()
			local cands = {}
			for _, a in ipairs(F.getActiveAssets()) do
				if a.jenis ~= "Valas" and ST.analysisById[a.id] then table.insert(cands, ST.analysisById[a.id]) end
			end
			table.sort(cands, function(a, b) return (a.score or 0) > (b.score or 0) end)
			for i = 1, math.min(3, #cands) do
				if not ST.alive then break end
				F.fetchAiSync(cands[i].id)
				task.wait(0.4)
			end
			F.notify("AI 9Router", "Analisa 3 aset terbaik selesai!", 4)
		end)
	end)
	bindClick(UI.btnExecOrder, function()
		task.spawn(function()
			local ok, msg
			if ST.orderMode == "beli" then
				ok, msg = F.executeBuy(ST.selectedAsset, ST.orderNominalRp, "Beli Manual", false)
			else
				local _, sp = F.getBuySellPrice(ST.selectedAsset)
				ok, msg = F.executeSellUnit(ST.selectedAsset, (sp and sp > 0) and (ST.orderNominalRp / sp) or 0, ST.sellAllFlag, "Jual Manual")
			end
			F.notify("Order FLOP", ok and "Transaksi berhasil!" or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	bindClick(UI.btnPanicSell, function()
		task.spawn(function()
			F.refreshAkun()
			local acc = F.getActiveAccount()
			local sold = 0
			for id, qty in pairs((acc and acc.aset) or {}) do
				if type(qty) == "number" and qty > 0 then
					if F.executeSellUnit(id, qty, true, "Jual Semua") then sold += 1 end
					task.wait(0.3)
				end
			end
			F.notify("Jual Semua", "Berhasil jual " .. sold .. " aset.", 4)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	bindClick(UI.btnTopUp, function()
		task.spawn(function()
			local rp = F.parseRpInput(UI.walletBox.Text) or 0
			local ok, msg = F.executeWallet("isi", rp)
			F.notify("Top Up", ok and ("+" .. F.formatRp(rp) .. " masuk FLOP!") or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	bindClick(UI.btnWithdraw, function()
		task.spawn(function()
			local rp = F.parseRpInput(UI.walletBox.Text) or 0
			local ok, msg = F.executeWallet("tarik", rp)
			F.notify("Tarik Saldo", ok and (F.formatRp(rp) .. " kembali ke dompet!") or tostring(msg), 3)
			if ST.alive then F.refreshAllUI() end
		end)
	end)
	bindClick(UI.btnResetPaper, function()
		ST.paperAkun = F.makeFreshPaper(); F.savePaper()
		ST.sessionStartNet = nil; ST.sessionWins = 0; ST.sessionLosses = 0; ST.smartStatusById = {}
		F.pushLog("Uang latihan di-reset jadi " .. F.formatRp(C.paperStartRp))
		F.notify("Mode Latihan", "Uang latihan di-reset ke " .. F.formatRp(C.paperStartRp), 3)
		F.refreshAllUI()
	end)
	bindClick(UI.btnSendReport, function()
		task.spawn(function()
			local kpi = F.computeKPIs()
			local ri = F.computeRankInfo(kpi)
			local ok, msg = F.sendDiscord("LAPORAN UNTUNG FLOP", ("Gaya: **%s** | Peringkat: **%s**"):format(F.getStyle().label, ri.myRank and ("#" .. ri.myRank) or "Belum Top 10"), 5763719, {
				{ name = "Untung Bersih", value = F.formatRp(kpi.netProfit), inline = true },
				{ name = "Untung Sesi", value = (kpi.sessionDelta >= 0 and "+" or "") .. F.formatRp(kpi.sessionDelta), inline = true },
				{ name = "Kurang Top 10 / #1", value = F.formatRp(ri.top10Gap) .. " / " .. F.formatRp(ri.top1Gap), inline = false },
			})
			F.notify("Discord", ok and "Laporan terkirim ke Trading Notifier!" or ("Gagal: " .. tostring(msg)), 4)
		end)
	end)

	bindClick(UI.btnSaveCfg, F.applyConfig)
	bindClick(UI.btnArmReconnect, function() F.applyConfig(); F.armAutoReconnect(true) end)
	bindClick(UI.btnInstallAutoExec, function() F.applyConfig(); F.installAutoExec(true) end)
	bindClick(UI.btnRemoveAutoExec, function() F.removeAutoExec(true) end)
	bindClick(UI.btnCheckSrc, function()
		F.applyConfig()
		local ok, msg = F.validateReconnectSource()
		if UI.cfgStatusLbl then UI.cfgStatusLbl.Text = (ok and "[OK] " or "[PERLU FILE/URL] ") .. msg end
		F.notify("Cek Sumber Auto-Exec", msg, 5)
	end)
	bindClick(UI.btnTest9R, function()
		F.applyConfig()
		task.spawn(function()
			local v = F.fetchAiSync(ST.selectedAsset)
			if v then F.notify("AI 9Router OK", ST.selectedAsset .. " -> " .. v.action .. " (" .. v.confidence .. "%)", 4) end
		end)
	end)
	bindClick(UI.btnTestHook, function()
		F.applyConfig()
		task.spawn(function()
			local kpi = F.computeKPIs()
			local ok, msg = F.sendDiscord("TEST DISCORD — FLOP SMART AUTO-TRADE", "Webhook **Trading Notifier** terhubung!", 5763719, {
				{ name = "Total Aset", value = F.formatRp(kpi.totalVal), inline = true },
				{ name = "Untung Bersih", value = F.formatRp(kpi.netProfit), inline = true },
			})
			F.notify("Discord", ok and "Test webhook terkirim!" or ("Gagal: " .. tostring(msg)), 4)
		end)
	end)
	bindClick(UI.btnRefresh, function()
		task.spawn(function()
			ST.rawHargaCache = nil
			ST.lastSyncErr = nil
			ST.lastHpPulseTs = 0
			UI.assetRowOrderSig = ""
			F.initGameRefs()
			F.readMarketSnapshot()
			F.evaluateAll(false)
			if ST.alive then F.refreshAllUI(true) end
			local ok = F.refreshAkun(false)
			local kpi = F.computeKPIs()
			F.pushLog("Refresh manual: " .. (ok and ("Akun OK (Total " .. F.formatRp(kpi.totalVal) .. ", " .. kpi.posCount .. " aset)") or ("Sync gagal: " .. tostring(ST.lastSyncErr or "server"))))
			if ST.alive then F.refreshAllUI(true) end
		end)
	end)
	bindClick(UI.btnMask, function()
		ST.hideBalance = not ST.hideBalance
		UI.btnMask.Text = ST.hideBalance and "BUKA Rp" or "TUTUP Rp"
		F.refreshAllUI()
	end)
	local function setVis(vis)
		ST.panelVisible = vis; UI.mainWin.Visible = vis
		if UI.blur then UI.blur.Enabled = vis and (C.glassBlur > 0) end
		if vis then
			F.refreshAllUI()
			F.scheduleAkunSync(true)
		end
	end
	bindClick(UI.btnHide, function() setVis(false) end)
	bindClick(UI.dockBtn, function() setVis(not ST.panelVisible) end)
	bindClick(UI.btnClose, F.cleanup)
end

-- Sinkron akun realtime ringan (debounced, agar 100% klop dengan HP > FLOP tanpa spam remote)
function F.scheduleAkunSync(immediate)
	if C.paperTrade or not ST.alive or ST.syncQueued then return end
	if not immediate and (os.clock() - ST.lastAkunSyncTs) < 3.0 then return end
	ST.syncQueued = true
	task.delay(immediate and 0.05 or 0.35, function()
		ST.syncQueued = false
		if not ST.alive or C.paperTrade then return end
		ST.lastAkunSyncTs = os.clock()
		local ok = F.refreshAkun(not immediate)
		if ST.alive and (ok or ST.akunData == nil) then
			F.refreshAllUI(false)
		end
	end)
end

function F.scheduleMarketTick(forceNew)
	if not ST.alive or ST.tickQueued then return end
	ST.tickQueued = true
	task.delay(0.18, function()
		ST.tickQueued = false
		if ST.alive then pcall(F.onMarketTick, forceNew) end
	end)
end

function F.onMarketTick(forceNew)
	if not ST.alive then return end
	local jam = F.readMarketSnapshot()
	local isNew = forceNew or (ST.lastProcessedJam > 0 and jam > ST.lastProcessedJam)
	ST.lastProcessedJam = jam

	F.evaluateAll(isNew)
	local act = F.getActiveAssets()
	if not ST.analysisById[ST.selectedAsset] and act[1] then
		ST.selectedAsset = act[1].id
	end
	if not ST.bootLoggedMarket and #act > 0 then
		ST.bootLoggedMarket = true
		F.pushLog(("Pasar siap: %d aset aktif (Tick #%d)"):format(#act, jam))
	end
	F.refreshAllUI(false)

	if isNew then
		task.spawn(function()
			if not C.paperTrade then
				ST.lastAkunSyncTs = os.clock()
				F.refreshAkun(true)
			end
			if C.autoTrade then
				F.runAutoTrade(false)
			end
			if ST.alive then
				F.checkRankMilestones(F.computeKPIs())
				F.refreshAllUI(false)
			end
		end)
	end
end

------------------- BOOT SEQUENCE (UI FIRST, HEARTBEAT ANTI-BEKU & SINKRON REALTIME) -------------------
F.loadConfig()
F.loadMemory()
F.loadPaper()
_G.__FlopAIStandaloneCleanup = F.cleanup

local okBuild, errBuild = pcall(F.buildUI)
if not okBuild then
	warn("[FlopAI] Build UI gagal:", errBuild)
	F.notify("FlopAI Error", tostring(errBuild), 6)
	return
end

print("[FlopAI] Pure FLOP Physics + Auto Ngamen v6.4 (Playlist + Papan Skor + Custom % + Anti-Hide UI) loaded!")
F.pushLog("Terminal v6.4 aktif — Fisika FLOP + Auto Ngamen Playlist, Papan Skor & Custom Akurasi siap...")
F.notify("FLOP Smart AI v6.4", "Aktif! Auto Ngamen Playlist, Papan Skor, Custom % & Anti-Hide UI siap.", 4)

-- Timer 60d berbasis RunService.Heartbeat (anti-beku, 0 Tween, 0.5d throttle, otomatis putus saat close)
do
	local lastBeat = 0
	local lastSyncTick = os.clock()
	local prevSisa = 60
	ST.conns[#ST.conns + 1] = S.RunService.Heartbeat:Connect(function()
		if not ST.alive then return end
		-- Auto Ngamen Osu berjalan presisi tiap frame (~16ms) HANYA saat C.autoNgamen aktif
		if C.autoNgamen then pcall(F.stepAutoNgamen) end
		local now = os.clock()
		if (now - lastBeat) < 0.5 then return end
		lastBeat = now
		local okT, errT = pcall(function()
			local sisa = F.getSisaDetik()
			local ratio = math.clamp((60 - sisa) / 60, 0.02, 1)
			if UI.tickBarFill and UI.tickBarFill.Parent then
				UI.tickBarFill.Size = UDim2.fromScale(ratio, 1)
			end
			if UI.subTitleLbl and UI.subTitleLbl.Parent then
				local maxTxt = (C.maxProfitRp or 0) > 0 and F.formatRpBox(C.maxProfitRp) or "UNL"
				UI.subTitleLbl.Text = ("Refresh %02dd • Bot: %s • Target: %s-%s"):format(sisa, C.autoTrade and "AKTIF" or "MATI", F.formatRpBox(C.minProfitRp), maxTxt)
			end
			if UI.dockLabel and UI.dockLabel.Parent then
				UI.dockLabel.Text = ("%s • %02ds"):format(C.paperTrade and "LATIHAN" or (C.autoTrade and "SMART ON" or "FLOP"), sisa)
			end
			-- Fallback saat ganti menit 60 detik (jika event FlopJam sempat terlewat)
			if prevSisa <= 2 and sisa >= 55 then
				F.scheduleMarketTick(true)
			end
			prevSisa = sisa

			-- Retry cepat tiap 4 detik jika ST.akunData masih nil; jika sudah sinkron, cek ringan tiap 20 detik saat panel terbuka
			local syncInterval = (not C.paperTrade and ST.akunData == nil) and 4 or 20
			if (now - lastSyncTick) >= syncInterval then
				lastSyncTick = now
				if (ST.akunData == nil or ST.panelVisible) and not C.paperTrade then
					F.scheduleAkunSync(ST.akunData == nil)
				end
			end

			-- Web Monitor 2-Arah (Eco Mode): push rutin sesuai C.webSyncIntervalSec (default 45d) agar aman di Free Tier!
			local webInt = math.clamp(tonumber(C.webSyncIntervalSec) or 45, 20, 120)
			if C.webMonitorEnabled and (now - (ST.lastWebSyncTs or 0)) >= webInt then
				ST.lastWebSyncTs = now
				F.scheduleWebSync(false)
			end
		end)
		if not okT then warn("[FlopAI] Heartbeat timer err:", errT) end
	end)
end

-- Thread Init (NON-BLOCKING): Pasang semua listener, muat data pasar & akun INSTAN, lalu render SEMUA tab!
_G.__FlopAIBooted = true
task.spawn(function()
	F.initGameRefs()
	F.loadOptionalModulesAsync() -- require() dipisah ke thread sendiri agar TIDAK PERNAH nge-hang boot!

	local okH, errH = pcall(F.setupReconnectHooks)
	if not okH then warn("[FlopAI] Reconnect hook err:", errH) end
	if C.autoRunReconnect then pcall(F.armAutoReconnect, false) end
	if C.autoExecEnabled then pcall(F.installAutoExec, false) end

	-- Pasang listener realtime (semua non-blocking!)
	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopJam"):Connect(function() F.scheduleMarketTick(true) end)
	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopHarga"):Connect(function() F.scheduleMarketTick(false) end)
	ST.conns[#ST.conns + 1] = S.LocalPlayer:GetAttributeChangedSignal("FlopUntung"):Connect(function() F.scheduleAkunSync(false) end)
	ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal("FlopBerita"):Connect(function()
		local okB, errB = pcall(function()
			F.readMarketSnapshot(); F.evaluateAll(false)
			if #ST.beritaList > 0 then
				local top = ST.beritaList[1]
				local sig = tostring(top.id) .. ":" .. tostring(top.n)
				if sig ~= ST.lastNewsSig then
					ST.lastNewsSig = sig
					task.spawn(F.handleNewsShock, top)
				end
			end
			if ST.alive then F.refreshAllUI(false) end
		end)
		if not okB then warn("[FlopAI] Berita err:", errB) end
	end)
	if ST.PeringkatTrader then
		ST.conns[#ST.conns + 1] = ST.PeringkatTrader.Changed:Connect(function()
			if ST.alive then
				local okP, errP = pcall(function() F.checkRankMilestones(F.computeKPIs()); F.refreshAllUI(false) end)
				if not okP then warn("[FlopAI] Peringkat err:", errP) end
			end
		end)
	end

	-- Listener leaderstats.Uang: HANYA update teks Dompet (JANGAN spam InvokeServer saat Mode AFK!)
	task.spawn(function()
		pcall(function()
			local ls = S.LocalPlayer:WaitForChild("leaderstats", 15)
			local u = ls and ls:WaitForChild("Uang", 15)
			if u and ST.alive then
				local function paintDompet()
					if not ST.alive or not ST.panelVisible then return end
					local dTxt = F.maskOr(F.formatRp(F.getWalletUang()))
					if UI.kpiTunaiSub and UI.kpiTunaiSub.Parent then UI.kpiTunaiSub.Text = "Dompet: " .. dTxt end
					if ST.activePage == "dompet" and UI.walletBalanceLbl and UI.walletBalanceLbl.Parent then
						local kpiNow = F.computeKPIs()
						UI.walletBalanceLbl.Text = ("%s | Dompet: %s | Saldo FLOP: %s"):format(C.paperTrade and "[LATIHAN]" or "AKUN ASLI", dTxt, F.maskOr(F.formatRp(kpiNow.saldo)))
					end
				end
				ST.conns[#ST.conns + 1] = u.Changed:Connect(paintDompet)
				paintDompet()
			end
		end)
	end)

	-- Listener RemoteEvent FlopBerita (berita live langsung dari server seperti HpClient/FlopApp!)
	task.spawn(function()
		pcall(function()
			local bRem = ST.FlopBeritaRemote
			if not bRem then
				local rem = S.ReplicatedStorage:WaitForChild("Remotes", 10)
				if rem then bRem = rem:WaitForChild("FlopBerita", 15) end
			end
			if bRem and bRem:IsA("RemoteEvent") and ST.alive then
				ST.FlopBeritaRemote = bRem
				ST.conns[#ST.conns + 1] = bRem.OnClientEvent:Connect(function(newsArr)
					if not ST.alive or type(newsArr) ~= "table" then return end
					pcall(function()
						for i = #newsArr, 1, -1 do
							local b = newsArr[i]
							if type(b) == "table" and b.id then
								table.insert(ST.beritaList, 1, b)
							end
						end
						while #ST.beritaList > 18 do table.remove(ST.beritaList) end
						local top = newsArr[1]
						if top and top.id then
							local sig = tostring(top.id) .. ":" .. tostring(top.n)
							if sig ~= ST.lastNewsSig then
								ST.lastNewsSig = sig
								F.pushLog(("BERITA LIVE: %s %s%.1f%% — %s"):format(tostring(top.id), (top.a or 0) > 0 and "+" or "-", math.abs(tonumber(top.p) or 0), F.getBeritaAlasan(top)))
								task.spawn(F.handleNewsShock, top)
							end
						end
						F.evaluateAll(false)
						if ST.alive then F.refreshAllUI(false) end
					end)
				end)
			end
		end)
	end)

	-- 1. ISI SEMUA TAB DULUAN SECARA INSTAN (0ms, NON-BLOCKING: Pasar, Auto-Trade, Dompet, Berita, Papan Sultan!)
	local okM, errM = pcall(F.onMarketTick, false)
	if not okM then warn("[FlopAI] onMarketTick err:", errM); F.pushLog("Tick err: " .. tostring(errM)) end

	local okU, errU = pcall(F.refreshAllUI, true)
	if not okU then warn("[FlopAI] refreshAllUI err:", errU); F.pushLog("UI err: " .. tostring(errU)) end

	-- 2. Tarik akun FLOP di thread terpisah ber-timeout 5d agar TIDAK PERNAH membekukan boot / Dompet & Riwayat!
	task.spawn(function()
		if not S.LocalPlayer:GetAttribute("DataSiap") then
			local t0 = os.clock()
			while ST.alive and not S.LocalPlayer:GetAttribute("DataSiap") and (os.clock() - t0) < 2.5 do
				task.wait(0.15)
			end
		end
		local okA, errA = pcall(F.refreshAkun, false)
		if not okA then warn("[FlopAI] refreshAkun err:", errA); F.pushLog("Akun err: " .. tostring(errA)) end
		if ST.alive then pcall(F.refreshAllUI, true) end

		-- 3. Jika Auto-Trade sudah AKTIF dari config tersimpan, jalankan 1x setelah akun & pasar siap
		if C.autoTrade and ST.alive then
			local okR, errR = pcall(F.runAutoTrade, false)
			if not okR then warn("[FlopAI] AutoTrade err:", errR); F.pushLog("AutoTrade err: " .. tostring(errR)) end
			if ST.alive then pcall(F.refreshAllUI, false) end
		end
	end)
end)
