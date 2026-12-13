--==========================================================
--  FlopTradingAI_Standalone.lua (v7.8 — V2 FAIR-VALUE ANCHOR + AKUN.TK SYNC + NET PNL 0.3% + CHART CALIBRATION + FLOP X MICIN)
--  Modern Website-Style 12-Tab + Sub-Tab Terminal (Blue-Cyan Soft Dark & Soft Light + Font Selector)
--  + 12 Tab Lengkap & 100% Sinkron Dump Resmi:
--    FLOP (Pasar/Auto-Trade/Dompet) | NGAMEN | BADUT | SEMIR | AMPLOP | KARIER | MISI | RONGSOK
--    | BUFF TAS & UPGRADE | GELAS BOLA | REBIRTH & BUFF | PENGATURAN (Tema & Font + Sistem)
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
	webhookUrl        = "", -- Isi di Pengaturan (tersimpan lokal di AxaHub/FlopAI_Config.json; jangan hardcode di repo publik)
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
	ngamenKeepGui      = true,          -- Anti-Hide UI: cegah NgamenOsuUI/BadutUI menyembunyikan terminal/dock kita!
	ngamenPlaylistMode = "urut",        -- "urut" (putar bergantian semua lagu terpilih) | "loop" (ulang 1 lagu)
	ngamenPlaylist     = {},            -- Daftar ID lagu pilihan user untuk auto-playlist
	ngamenBoardMode    = "semua",       -- "semua" (Peringkat.Lagu) | "musim" (PeringkatMusim.Lagu)

	-- Auto Badut v7.0 (5-Lane Native Bot + Whammy + Auto HEBOH x2 + Mode Gampang + Playlist + Top 10 Ahli)
	autoBadut          = false,
	badutAutoHeboh     = true,
	badutAutoWhammy    = true,
	badutAutoStart     = true,
	badutPlaylistMode  = "urut",
	badutPlaylist      = {},

	-- Auto Semir v7.0 (3-Tahap Native Sempurna: Sikat -> Oles Zona Hijau -> Gosok 5 tap/dtk = 3 Bintang)
	autoSemir          = false,
	semirAutoMulai     = true,

	-- Auto Amplop Event (Admin Abuse Magnet — prioritas AMPLOP JUMBO)
	autoAmplop         = false,
	amplopReturnPos    = true,

	-- Auto Karier & Auto Klaim Misi
	autoKlaimKarier    = false,
	autoKlaimMisi      = false,

	-- Auto Mulung Rongsok (+ Setor Cak Pul)
	autoRongsok        = false,
	rongsokAutoSetor   = true,

	-- Auto Buff Tas (Amplop Aktif & Jimat) + Auto Upgrade Skill Tree
	autoBuffAmplop     = false,
	autoUpgrade        = false,

	-- Auto Gelas Bola (Suika Merge AI di HP)
	autoGelasBola      = false,
	gelasAutoLanjut    = true,

	-- FLOP X (Koin Micin Rebirth 10 — Live Radar & Rugpull Filter)
	micinAutoRadar     = true,
	micinMaxDevPct     = 20,           -- Tolak koin micin jika dev > 20% (rawan rugpull)
	micinMinReserveRp  = 1000000000,   -- Minimal likuiditas R >= 1 Miliar
	micinBlockMintable = true,         -- Tolak keras koin dengan cetak == true
	micinRequireLock   = false,        -- Opsional: hanya terima koin dengan kunci == true

	-- Visual, Tema & Font v7.1
	uiTheme            = "light",       -- Default: "light" (Blue-Cyan Soft Light) | "dark" (Blue-Cyan Soft Dark)
	themeVer           = 2,
	uiFont             = "fredoka",     -- "fredoka" | "gotham" | "nunito" | "ubuntu" | "source" | "code"
	glassBlur          = 8,
	glassAlpha         = 0.12,
}

local STYLES = {
	aman = {
		label = "Aman", orderPct = 15, takeProfitPct = 3, stopLossPct = 3, maxPositions = 4,
		minConf = 66, maxZ = -0.95, allowLiar = false, useDca = false, crashPct = 10,
	},
	seimbang = {
		label = "Seimbang", orderPct = 25, takeProfitPct = 5, stopLossPct = 5, maxPositions = 6,
		minConf = 60, maxZ = -0.70, allowLiar = true, useDca = true, crashPct = 8,
	},
	sultan = {
		label = "Kejar Sultan", orderPct = 25, takeProfitPct = 8, stopLossPct = 7, maxPositions = 8,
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
	{ id = "USD",  nama = "US Dollar",          jenis = "Valas",  dasar = 20000, vol = 0.0035, tarik = 0.02,  sifat = "stabil", spread = 0.025 },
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

local THEMES = {
	dark = {
		BgDeep   = Color3.fromRGB(14, 30, 52),     -- Blue-Cyan Soft Dark (ocean soft, bukan hitam pekat)
		Glass    = Color3.fromRGB(20, 44, 74),
		Card     = Color3.fromRGB(26, 56, 92),
		CardSoft = Color3.fromRGB(36, 74, 118),
		Stroke   = Color3.fromRGB(98, 214, 255),
		Text     = Color3.fromRGB(242, 250, 255),
		Muted    = Color3.fromRGB(172, 214, 242),
		Lime     = Color3.fromRGB(96, 224, 255),   -- Soft Light Blue-Cyan accent
		Cyan     = Color3.fromRGB(142, 236, 255),
		Green    = Color3.fromRGB(68, 224, 168),
		Red      = Color3.fromRGB(252, 128, 128),
		Amber    = Color3.fromRGB(253, 204, 64),
		Purple   = Color3.fromRGB(182, 158, 255),
		Ink      = Color3.fromRGB(10, 24, 44),     -- Navy gelap kontras >11:1 di atas tombol soft-cyan
		CodeBg   = Color3.fromRGB(16, 36, 62),
		CodeText = Color3.fromRGB(206, 240, 255),
	},
	light = {
		BgDeep   = Color3.fromRGB(224, 242, 254),  -- Blue-Cyan Soft Light (Default)
		Glass    = Color3.fromRGB(238, 248, 255),
		Card     = Color3.fromRGB(255, 255, 255),
		CardSoft = Color3.fromRGB(206, 234, 252),
		Stroke   = Color3.fromRGB(96, 182, 236),
		Text     = Color3.fromRGB(12, 30, 56),     -- Navy gelap (kontras >13:1, anti tertimbun!)
		Muted    = Color3.fromRGB(48, 82, 118),    -- Ocean slate gelap (kontras >7:1)
		Lime     = Color3.fromRGB(2, 110, 174),    -- Ocean Blue-Cyan (kontras 5.46:1 dengan Ink putih!)
		Cyan     = Color3.fromRGB(3, 105, 161),
		Green    = Color3.fromRGB(5, 150, 105),
		Red      = Color3.fromRGB(220, 38, 38),
		Amber    = Color3.fromRGB(180, 83, 9),
		Purple   = Color3.fromRGB(109, 40, 217),
		Ink      = Color3.fromRGB(255, 255, 255),  -- Putih bersih di atas tombol ocean-cyan
		CodeBg   = Color3.fromRGB(218, 238, 252),
		CodeText = Color3.fromRGB(14, 40, 72),
	},
}

local FONT_PRESETS = {
	fredoka = { label = "Fredoka",  bold = Enum.Font.FredokaOne,     regular = Enum.Font.Nunito,       mono = Enum.Font.Code },
	gotham  = { label = "Gotham",   bold = Enum.Font.GothamBlack,    regular = Enum.Font.Gotham,       mono = Enum.Font.Code },
	nunito  = { label = "Nunito",   bold = Enum.Font.Nunito,         regular = Enum.Font.Nunito,       mono = Enum.Font.Code },
	ubuntu  = { label = "Ubuntu",   bold = Enum.Font.Ubuntu,         regular = Enum.Font.Ubuntu,       mono = Enum.Font.Code },
	source  = { label = "Source",   bold = Enum.Font.SourceSansBold, regular = Enum.Font.SourceSans,   mono = Enum.Font.Code },
	code    = { label = "Mono Pro", bold = Enum.Font.RobotoMono,     regular = Enum.Font.RobotoMono,   mono = Enum.Font.RobotoMono },
}

local T = {}
for k, v in pairs(THEMES.light) do T[k] = v end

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
	kabarList        = {},
	agendaList       = {},
	suasanaData      = nil,
	rawKabarCache    = nil,
	rawAgendaCache   = nil,
	rawSuasanaCache  = nil,
	FlopKabarRemote  = nil,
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
	badut            = {
		remote = nil, data = nil, peta = nil, session = nil,
		hebohFn = nil, gampangFn = nil, gampangBtn = nil,
		selectedSongId = nil, lastSongId = nil, playlistCursor = 1,
		lastScan = 0, lastGampangBeat = -1, lastAutoAction = 0, hasilAt = 0,
		hebohCount = 0, gampangHits = 0,
		status = "MATI", logs = {}, lastUiRefresh = 0, lastListRefresh = 0,
	},
	semir            = {
		remote = nil, data = nil, stateTbl = nil, sikatFn = nil, tahanFn = nil, gosokFn = nil,
		lastScan = 0, lastMulai = 0, lastStep = 0, sikatSide = -1, tahanStart = 0,
		doneCount = 0, status = "MATI", logs = {}, lastUiRefresh = 0,
	},
	amplop           = {
		collected = 0, jumbo = 0, lastStep = 0, savedCF = nil,
		status = "MATI", logs = {}, lastUiRefresh = 0,
	},
	karier           = {
		remote = nil, data = nil, claimed = 0, lastCheck = 0,
		status = "Siap", logs = {}, lastUiRefresh = 0,
	},
	misi             = {
		remote = nil, snap = nil, claimed = 0, lastCheck = 0, busy = false,
		status = "Siap", logs = {}, lastUiRefresh = 0,
	},
	rongsok          = {
		data = nil, picked = 0, setors = 0, lastStep = 0,
		status = "MATI", logs = {}, lastUiRefresh = 0,
	},
	tas              = {
		remote = nil, upgRemote = nil, upgData = nil, amplopUsed = 0, upgBought = 0,
		lastCheck = 0, busy = false, status = "Siap", logs = {}, lastUiRefresh = 0,
	},
	gelas            = {
		remote = nil, data = nil, appDropFn = nil, appState = nil, readerFn = nil,
		upSim = nil, upMode = nil, upT1 = nil, upT2 = nil, upCd = nil, upX = nil,
		curT = 1, nextT = 1, lastMode = "awal", lastPlan = "-", lastAimX = 180,
		drops = 0, lastScan = 0, lastDrop = 0, lastStep = 0, lastStartTry = 0,
		status = "MATI", logs = {}, lastUiRefresh = 0,
	},
	rebirth          = {
		cfgMod = nil, status = "Siap", lastUiRefresh = 0,
	},
	micin            = {
		remote = nil, tick = 0, coins = {}, byTicker = {}, newCoins = {}, analyses = {}, logs = {},
		lastUpdateTs = 0, lastAlertSig = "",
		-- Ground-truth gate: remote [OUT] beli/jual FLOP X belum teramati di dump -> aman di mode Radar sampai diverifikasi
		protocol = { verified = false, remoteName = nil, buyAction = nil, sellAction = nil },
	},
	activeMainTab    = "flop",
	activeSubTab     = "auto",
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
	liveVal          = {
		queue = {},
		stats = {
			h1  = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 },
			h5  = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 },
			h10 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 },
		},
		byId = {},
		biasLog = 0,
		lastRecJam = -1,
		seeded = false,
	},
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
	navBtns          = {},
	mainNavBtns      = {},
	subNavBtns       = {},
	pages            = {},
	themeNodes       = {},
	fontNodes        = {},
	themeBtns        = {},
	fontBtns         = {},
	filterBtns       = {},
	sortBtns         = {},
	brainBtns        = {},
	styleBtns        = {},
	groupBtns        = {},
	sizeBtns         = {},
	ngamenModeBtns   = {},
	ngamenSongRows   = {},
	ngamenBoardRows  = {},
	ngamenBoardBtns  = {},
	badutSongRows    = {},
	badutBoardRows   = {},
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

	for _, k in ipairs({
		"webhookEnabled", "webhookOnTrade", "webhookOnRank", "webMonitorEnabled",
		"autoRunReconnect", "autoRejoinOnError", "autoExecEnabled", "autoTrade", "paperTrade",
		"autoTopUp", "autoRotateStale", "noSellAtLoss", "allowDca",
		"autoNgamen", "ngamenSlider", "autoNgamenGuiTap", "ngamenKeepGui",
		"autoBadut", "badutAutoHeboh", "badutAutoWhammy", "badutAutoStart",
		"autoSemir", "semirAutoMulai", "autoAmplop", "amplopReturnPos",
		"autoKlaimKarier", "autoKlaimMisi", "autoRongsok", "rongsokAutoSetor",
		"autoBuffAmplop", "autoUpgrade", "autoGelasBola", "gelasAutoLanjut",
		"micinAutoRadar", "micinBlockMintable", "micinRequireLock",
	}) do
		if type(sv[k]) == "boolean" then C[k] = sv[k] end
	end
	if sv.uiTheme == "dark" or sv.uiTheme == "light" then C.uiTheme = sv.uiTheme end
	if type(sv.uiFont) == "string" and FONT_PRESETS[sv.uiFont] then C.uiFont = sv.uiFont end
	if sv.ngamenPlaylistMode == "urut" or sv.ngamenPlaylistMode == "loop" then C.ngamenPlaylistMode = sv.ngamenPlaylistMode end
	if sv.ngamenBoardMode == "semua" or sv.ngamenBoardMode == "musim" then C.ngamenBoardMode = sv.ngamenBoardMode end
	if sv.badutPlaylistMode == "urut" or sv.badutPlaylistMode == "loop" then C.badutPlaylistMode = sv.badutPlaylistMode end
	for _, plKey in ipairs({ "ngamenPlaylist", "badutPlaylist" }) do
		if type(sv[plKey]) == "table" then
			local pl = {}
			for _, sid in ipairs(sv[plKey]) do
				local n = tonumber(sid)
				if n then table.insert(pl, n) end
			end
			C[plKey] = pl
		end
	end
	local bounds = {
		reportIntervalMin = { 0, 120 }, webSyncIntervalSec = { 20, 120 }, paperStartRp = { 1000, 1e16 },
		minProfitRp = { 0, 1e16 }, maxProfitRp = { 0, 1e16 },
		orderPct = { 5, 100 }, takeProfitPct = { 2, 200 }, stopLossPct = { 2, 60 },
		maxPositions = { 0, 18 }, autoTopUpAmountRp = { 1000, 1e16 }, glassBlur = { 0, 20 },
		ngamenAccuracyPct = { 34, 100 },
		micinMaxDevPct = { 1, 100 }, micinMinReserveRp = { 0, 1e15 },
	}
	for k, b in pairs(bounds) do
		if type(sv[k]) == "number" then C[k] = math.clamp(sv[k], b[1], b[2]) end
	end
	C.ngamenMode = (C.ngamenAccuracyPct >= 99.95) and "perfect" or "natural"
	-- Migrasi 1x default tema ke Light Blue-Cyan Soft (setelah itu pilihan user 100% disimpan)
	if (tonumber(sv and sv.themeVer) or 0) < 2 then
		C.uiTheme = "light"
		C.themeVer = 2
		F.saveConfig()
	end
	-- Sinkronkan palet awal T sesuai C.uiTheme sebelum UI dibangun!
	local pal = THEMES[C.uiTheme] or THEMES.light
	for tk, tv in pairs(pal) do T[tk] = tv end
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
			probUp60 = (aiV and aiV.probUp60) or (info and info.probUp1m) or 50,
			probUp5m = (info and info.probUp5m) or 50,
			probUp10m = (info and info.probUp10m) or 50,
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
			agentThought = ST.agentThought, lastSyncErr = ST.lastSyncErr, scriptVersion = "v7.6",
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

local function pickIndoText(v)
	if type(v) == "string" then return v end
	if type(v) == "table" then return tostring(v.id or v.en or "") end
	return ""
end

function F.getBeritaAlasan(b)
	if type(b) ~= "table" then return "" end
	local isi = pickIndoText(b.isi)
	if isi ~= "" then return isi end
	local jdl = pickIndoText(b.judul)
	if jdl ~= "" then return jdl end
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
	-- Baca data FLOP V2 (Pasar2): FlopKabar, FlopAgenda, FlopSuasana!
	local rawK = S.ReplicatedStorage:GetAttribute("FlopKabar")
	if type(rawK) == "string" and rawK ~= ST.rawKabarCache then
		local okK, decK = pcall(function() return S.HttpService:JSONDecode(rawK) end)
		if okK and type(decK) == "table" then ST.kabarList = decK; ST.rawKabarCache = rawK end
	end
	local rawAg = S.ReplicatedStorage:GetAttribute("FlopAgenda")
	if type(rawAg) == "string" and rawAg ~= ST.rawAgendaCache then
		local okAg, decAg = pcall(function() return S.HttpService:JSONDecode(rawAg) end)
		if okAg and type(decAg) == "table" then
			table.sort(decAg, function(a, b) return (tonumber(a.s) or 0) < (tonumber(b.s) or 0) end)
			ST.agendaList = decAg; ST.rawAgendaCache = rawAg
		end
	end
	local rawSua = S.ReplicatedStorage:GetAttribute("FlopSuasana")
	if type(rawSua) == "string" and rawSua ~= ST.rawSuasanaCache then
		local okS, decS = pcall(function() return S.HttpService:JSONDecode(rawSua) end)
		if okS and type(decS) == "table" then ST.suasanaData = decS; ST.rawSuasanaCache = rawSua end
	end

	-- Sinkronkan ST.beritaList: utamakan FlopKabar V2 bila FlopBerita lama kosong []
	local rawB = S.ReplicatedStorage:GetAttribute("FlopBerita")
	local oldBerita = nil
	if type(rawB) == "string" and #rawB > 2 then
		local okB, decB = pcall(function() return S.HttpService:JSONDecode(rawB) end)
		if okB and type(decB) == "table" and #decB > 0 then oldBerita = decB end
	end
	if #ST.kabarList > 0 then
		local norm = {}
		for i = 1, math.min(20, #ST.kabarList) do
			local k = ST.kabarList[i]
			if type(k) == "table" then
				local pv = tonumber(k.p) or 0
				table.insert(norm, {
					id = k.id or (tostring(k.j or "PASAR"):upper()),
					j = k.j, p = pv, a = pv >= 0 and 1 or -1, n = tonumber(k.n) or ST.currentJam, s = tonumber(k.s),
					judul = k.judul, isi = k.isi, catatan = k.catatan,
				})
			end
		end
		ST.beritaList = norm
	elseif oldBerita then
		ST.beritaList = oldBerita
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

-- Konteks FLOP V2 (Pasar2): gabungkan FlopSuasana + Dunia (Cuaca/Musim/LB/Gurun) + FlopAgenda + FlopKabar (gosip/sektor/minyak/ambil_untung/luncur)!
function F.getPasar2Context(id, jam)
	local meta = ST.ASET_BY_ID[id] or {}
	local nowJam = tonumber(jam) or ST.currentJam or 0
	local bias = 0
	local bonusScore = 0
	local blockReason = nil
	local notes = {}
	local agendaNote, agendaRem, agendaF = nil, nil, nil
	local luncurTick, luncurRecent = nil, false
	local suaV, suaNama = 3, "Normal"

	-- 1. Suasana Pasar & Kondisi Dunia (RS.FlopSuasana)
	local sua = ST.suasanaData
	if type(sua) == "table" then
		if type(sua.sua) == "table" then
			suaV = tonumber(sua.sua.v) or 3
			suaNama = pickIndoText(sua.sua.nama)
			if suaNama == "" then suaNama = ({ "Panik", "Lesu", "Normal", "Ramai" })[suaV] or "Normal" end
			if suaV == 1 then bias -= 0.30; table.insert(notes, "Pasar PANIK")
			elseif suaV == 2 then bias -= 0.12
			elseif suaV == 4 then bias += 0.18; bonusScore += 6 end
		end
		for _, d in ipairs(sua.dunia or {}) do
			local dk, dv = d.k, tonumber(d.v) or 1
			if dk == "gurun" and dv == 2 and (id == "CRVN" or id == "DUNE") then
				bias -= 0.45; blockReason = blockReason or "Cuaca Badai Pasir Sultan Sands (menekan " .. id .. ")"
				table.insert(notes, "Badai Pasir!")
			elseif dk == "cuaca" and dv == 3 then
				if id == "SNDL" then bias += 0.25; bonusScore += 6; table.insert(notes, "Banjir (SNDL+)")
				elseif id == "LELE" or id == "JALI" then bias -= 0.30; table.insert(notes, "Banjir (-)") end
			elseif dk == "musim" and dv == 2 and (id == "TRMN" or id == "ANGK") then
				bias += 0.28; bonusScore += 7; table.insert(notes, "Musim Mudik (+)")
			elseif dk == "lb" and dv == 2 and (id == "YCHT" or id == "HTDG" or id == "RAMN") then
				bias += 0.22; bonusScore += 5; table.insert(notes, "Liberty Bay Panas (+)")
			end
		end
	end

	-- 2. Agenda Terdekat (RS.FlopAgenda): harga sering bergerak MENJELANG tick s!
	for _, ag in ipairs(ST.agendaList or {}) do
		if ag.id == id and tonumber(ag.s) then
			local rem = tonumber(ag.s) - nowJam
			if rem >= -2 and rem <= 150 then
				local f = tonumber(ag.f) or 2
				local fLbl = f == 1 and "Bagus" or (f == 3 and "Jelek" or "Biasa")
				agendaRem = math.max(0, rem); agendaF = f
				agendaNote = ("Agenda %s (%dm lagi • Ramalan: %s)"):format(id, agendaRem, fLbl)
				table.insert(notes, agendaNote)
				if f == 1 and rem >= 2 and rem <= 75 then
					bias += 0.35; bonusScore += 10
				elseif f == 3 and rem >= 0 and rem <= 90 then
					bias -= 0.42
					blockReason = blockReason or ("Agenda ramalan JELEK (%dm lagi)"):format(math.max(0, rem))
				end
				break
			end
		end
	end

	-- 3. Kabar Live (RS.FlopKabar): gosip, ambil_untung, sektor, minyak, berita, luncur!
	local resolvedGosip = false
	for _, k in ipairs(ST.kabarList or {}) do
		local age = nowJam - (tonumber(k.n) or 0)
		if age >= 0 and age <= 180 then
			local j = tostring(k.j or "")
			local p = tonumber(k.p) or 0
			local txtLow = (pickIndoText(k.judul) .. " " .. pickIndoText(k.isi)):lower()
			if k.id == id then
				if j == "gosip_benar" or j == "gosip_bantah" then
					if age <= 90 then resolvedGosip = true end
					if age <= 20 then
						bias += math.clamp(p / 10, -0.4, 0.4)
						table.insert(notes, ("%s %+.1f%% (%dm)"):format(j == "gosip_benar" and "Gosip Benar" or "Gosip Bantah", p, age))
					end
				elseif j == "gosip" and age <= 95 and not resolvedGosip then
					if p < -0.5 then
						bias -= 0.40
						blockReason = blockReason or ("Gosip negatif aktif (%.1f%%, %dm lalu — rawan lanjut turun)"):format(p, age)
						table.insert(notes, ("Gosip %.1f%% (%dm)"):format(p, age))
					elseif p > 0.5 then
						bias += 0.28; bonusScore += 6
						table.insert(notes, ("Gosip +%.1f%% (%dm)"):format(p, age))
					end
				elseif j == "ambil_untung" and age <= 30 then
					bias -= 0.35
					if age <= 15 then
						blockReason = blockReason or ("Baru Ambil Untung besar (%.1f%%, %dm lalu)"):format(p, age)
					end
					table.insert(notes, ("Ambil Untung %.1f%% (%dm)"):format(p, age))
				elseif j == "luncur" then
					local kTick = tonumber(k.n) or 0
					if not luncurTick or kTick > luncurTick then luncurTick = kTick end
					if age <= 120 then luncurRecent = true end
					if age <= 15 then
						blockReason = blockReason or "Baru Diluncurkan Ulang (tunggu stabil)"
						table.insert(notes, "Baru Luncur Ulang")
					end
				elseif (j == "berita" or j == "agenda_hasil") and age <= 25 then
					bias += math.clamp(p / 12, -0.35, 0.35)
					table.insert(notes, ("%s %+.1f%% (%dm)"):format(j == "agenda_hasil" and "Hasil Agenda" or "Berita", p, age))
				end
			elseif j == "sektor" and age <= 120 then
				if meta.jenis == "Kripto" and txtLow:find("kripto") then
					if txtLow:find("lesu") or txtLow:find("jual") or txtLow:find("turun") then
						bias -= 0.35
						blockReason = blockReason or "Sektor Kripto sedang lesu"
						table.insert(notes, "Sektor Kripto Lesu")
					elseif txtLow:find("ramai") or txtLow:find("naik") or txtLow:find("borong") then
						bias += 0.25; bonusScore += 5; table.insert(notes, "Sektor Kripto Ramai")
					end
				elseif meta.jenis == "Saham" and txtLow:find("saham") then
					if txtLow:find("lesu") or txtLow:find("jual") or txtLow:find("turun") then
						bias -= 0.30; table.insert(notes, "Sektor Saham Lesu")
					elseif txtLow:find("ramai") or txtLow:find("naik") then
						bias += 0.22; bonusScore += 5
					end
				end
			elseif j == "minyak" and age <= 180 and (id == "GRNG" or id == "IJAH") then
				if txtLow:find("naik") or txtLow:find("pusing") or txtLow:find("mahal") then
					bias -= 0.35
					blockReason = blockReason or "Harga Minyak Goreng naik (menekan " .. id .. ")"
					table.insert(notes, "Minyak Naik (-)")
				elseif txtLow:find("turun") or txtLow:find("murah") then
					bias += 0.28; bonusScore += 7; table.insert(notes, "Minyak Turun (+)")
				end
			end
		end
	end

	return {
		suaV = suaV, suaNama = suaNama,
		bias = math.clamp(bias, -1, 1),
		bonusScore = bonusScore,
		blockReason = blockReason,
		agendaNote = agendaNote, agendaRem = agendaRem, agendaF = agendaF,
		luncurTick = luncurTick, luncurRecent = luncurRecent,
		summary = ("Suasana: %s%s"):format(suaNama, #notes > 0 and (" • " .. table.concat(notes, " | ", 1, math.min(2, #notes))) or ""),
	}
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
	local hi12, lo12, sum12, cnt12 = -math.huge, math.huge, 0, 0
	for i = 1, endIdx do
		local v = hist[i]
		if v > hi12 then hi12 = v end
		if v < lo12 then lo12 = v end
		sum12 += v
		cnt12 += 1
	end
	local mean12 = cnt12 > 0 and (sum12 / cnt12) or price
	local var12 = 0
	for i = 1, endIdx do
		local d = hist[i] - mean12
		var12 += d * d
	end
	local std12 = cnt12 > 1 and math.sqrt(var12 / cnt12) or (price * 0.002)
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
	local diskonV1Pct = dasar > 0 and ((1 - price / dasar) * 100) or 0
	local diskonPct = diskonV1Pct
	local isBottomRebound = (not isFallingKnife)
		and (rangePos <= 0.28 or diskonPct >= 8.0)
		and (diskonPct >= 4.5 or zScore <= -1.0 or (newsTxt and newsTxt:sub(1, 1) == "-"))
		and (accel > 0 or chg1t >= -0.45 or rsi10 <= 38 or price > lo3 * 1.001)

	-- Quant Telemetry v7.8 (Kalibrasi Nyata PasarMesin2 + Pasar2: jangkar Mean 49-tick V2, bukan dasar V1!)
	local qSrc = (endIdx == #hist) and (F.getChartHist(id) or hist) or hist
	local qs = F.computeQuantStats(qSrc, (endIdx == #hist) and #qSrc or endIdx, vol)
	local chg5t = (#qSrc > 5 and qSrc[#qSrc - 5] > 0) and ((price / qSrc[#qSrc - 5] - 1) * 100) or chg3t
	local span12Pct = lo12 > 0 and ((hi12 / lo12 - 1) * 100) or 0
	local isV2 = ((jam or ST.currentJam or 0) > 84239) or (ST.suasanaData ~= nil) or (#ST.kabarList > 0) or (qs.realVol > 0 and qs.realVol < vol * 0.35)
	local p2 = (endIdx == #hist) and F.getPasar2Context(id, jam) or { suaV = 3, suaNama = "Normal", bias = 0, bonusScore = 0, summary = "Suasana: Normal" }
	local effVol = isV2 and math.max(qs.realVol, 0.00045) or math.max(qs.realVol, vol)
	local fairAnchor = isV2 and mean12 or dasar
	if isV2 then
		-- Di Pasar V2, zScore/diskon/expectedEdge mengacu pada rolling mean 49 tick (bukan dasar V1 yg bisa meleset >70%!)
		zScore = (price - mean12) / math.max(std12, price * 0.002, 1e-6)
		f_ou = math.clamp(-zScore / 2.2, -1, 1)
		diskonPct = mean12 > 0 and ((1 - price / mean12) * 100) or 0
		local toMeanPct = price > 0 and ((mean12 / price - 1) * 100) or 0
		expectedEdge = math.max(toMeanPct * 0.75, 0) + (effVol * 100 * math.max(0, -zScore) * 0.85)
	end

	-- Deteksi Pantulan 12J nyata (tidak lagi tertipu diskon palsu dari dasar V1!)
	local isChartLowBounce = (not isFallingKnife)
		and (rangePos <= 0.30 or (qs.distS1Pct or 99) <= 1.2)
		and (accel > 0 or chg1t >= -0.25 or (qs.rsi7 or rsi10) <= 36 or price > lo3 * 1.0005)
		and (span12Pct >= 0.8)
	if isV2 then
		isBottomRebound = isChartLowBounce and (p2.blockReason == nil) and (p2.bias >= -0.20)
	end

	local regime = "RANDOM_CHOP"
	local shockTh = isV2 and math.max(1.2, effVol * 100 * 3.5) or 3.0
	local trendTh = isV2 and math.max(0.45, effVol * 100 * 1.8) or 2.5
	if isFallingKnife or (qs.volRatio >= 1.55 and chg3t <= -shockTh) then regime = "SHOCK_DOWN"
	elseif qs.volRatio >= 1.55 and chg3t >= shockTh then regime = "SHOCK_UP"
	elseif ema3 > ema10 and ema10 > qs.ema20 and (qs.acf1 >= 0.08 or chg5t >= trendTh) then regime = "TRENDING_UP"
	elseif ema3 < ema10 and ema10 < qs.ema20 and (qs.acf1 >= 0.08 or chg5t <= -trendTh) then regime = "TRENDING_DOWN"
	elseif (not isV2 and math.abs(zScore) >= 1.35) or (isV2 and (rangePos <= 0.14 or rangePos >= 0.86) and span12Pct >= 1.0) or qs.acf1 <= -0.18 then
		regime = "MEAN_REVERT"
	end

	-- Proyeksi Ke Depan Resmi v7.5 (Rumus PasarData V2 skala //60 + Sektor Cross-Market + Agenda Shock + Probabilitas Normal):
	-- Bukti regresi 19 aset nyata: RealVol / PasarData.vol ≈ 0.046 (Lesu), ~0.062 (Normal), ~0.085 (Ramai/Panik); tarik_tick = tarik / 60!
	local suaVolMult = ({ [1] = 0.088, [2] = 0.046, [3] = 0.062, [4] = 0.082 })[p2.suaV or 3] or 0.062
	local modelVolV2 = vol * suaVolMult
	if isV2 then
		effVol = math.max(qs.realVol * 0.65 + modelVolV2 * 0.35, 0.00045)
	end
	-- v7.8: Tarikan mean-reversion V2 memakai log(price / mean12), BUKAN dasar V1!
	local xLogV2 = math.log(math.max(1e-6, price) / math.max(1e-6, mean12))
	local ouV2PerTick = isV2 and (-(tarik / 60) * xLogV2) or 0
	local trendActive = (qs.acf1 > 0.04) or (math.abs(chg5t) >= trendTh * 0.55) or (math.abs(chg1t) >= effVol * 100 * 0.85)
	local localSlope = trendActive
		and math.clamp(qs.avgRet5 * 0.55 + (chg1t / 100) * 0.25, -effVol * 1.05, effVol * 1.05) or 0
	local secRaw = (isV2 and endIdx == #hist and meta.jenis ~= "Valas" and ST.marketBreadth and ST.marketBreadth.sectors)
		and tonumber(ST.marketBreadth.sectors[meta.jenis]) or 0
	local secDrift = math.clamp((secRaw / 300) * 0.25, -effVol * 0.45, effVol * 0.45)
	local catDrift = isV2 and (p2.bias * effVol * 0.85) or 0
	local liveBias = (ST.liveVal and tonumber(ST.liveVal.biasLog)) or 0
	liveBias = math.clamp(liveBias, -effVol * 0.35, effVol * 0.35)
	local stepDrift = localSlope + secDrift + catDrift + liveBias
	local agRemV2 = (isV2 and p2.agendaRem and p2.agendaRem >= 1 and p2.agendaRem <= 10) and p2.agendaRem or nil
	local agShiftV2 = agRemV2 and (p2.agendaF == 1 and (effVol * 1.15) or (p2.agendaF == 3 and (-effVol * 1.35) or 0)) or 0
	local function projK(k)
		local pK, totLog
		local sigK = math.max(1e-5, effVol * math.sqrt(k))
		if isV2 then
			local agHit = agRemV2 and (k >= agRemV2)
			if agHit then
				sigK = math.sqrt(sigK * sigK + (effVol * 0.85) ^ 2)
			end
			-- Tarikan OU resmi PasarData skala //60 + peluruhan eksponensial mulus tren/sektor/katalis + lonjakan Agenda (100% konsisten!)
			local decaySum = (1 - (0.86 ^ k)) / 0.14
			local rawLog = ouV2PerTick * k + stepDrift * decaySum * 0.55 + (agHit and agShiftV2 or 0)
			local maxMove = math.clamp(sigK * 1.55, 0.002, 0.065)
			totLog = math.clamp(rawLog, -maxMove, maxMove)
			pK = price * math.exp(totLog)
		else
			local ouLog = xLog * ((1 - tarik) ^ k)
			pK = dasar * math.exp(ouLog + localSlope * math.min(k, 4) * 0.55)
			totLog = math.log(math.max(1e-6, pK) / math.max(1e-6, price))
		end
		-- Probabilitas normal analitik P(Naik) = Phi(totLog / sigK)
		local pUpPct = math.clamp(math.floor(sigmoid(1.702 * (totLog / sigK)) * 100 + 0.5), 10, 90)
		return pK, price > 0 and ((pK / price - 1) * 100) or 0, pUpPct, sigK
	end
	local projP1,  fc1m,  pUp1m,  sig1  = projK(1)
	local projP3,  fc3m,  _,      _     = projK(3)
	local projP5,  fc5m,  pUp5m,  sig5  = projK(5)
	local projP10, fc10m, pUp10m, sig10 = projK(10)
	local range60Low  = math.max(0.01, projP1  * math.exp(-sig1 * 1.35))
	local range60High = projP1  * math.exp(sig1 * 1.35)
	local projLo5m    = math.max(0.01, projP5  * math.exp(-sig5 * 1.35))
	local projHi5m    = projP5  * math.exp(sig5 * 1.35)
	local projLo10m   = math.max(0.01, projP10 * math.exp(-sig10 * 1.40))
	local projHi10m   = projP10 * math.exp(sig10 * 1.40)
	local snr5m = math.abs(fc5m) / math.max(0.15, effVol * 100 * math.sqrt(5) * 0.65)
	local signalQuality = "NOISE_SKIP"
	if isBottomRebound or math.abs(p2.bias) >= 0.30 or snr5m >= 0.75 or regime == "TRENDING_UP" or regime == "SHOCK_DOWN" then
		signalQuality = "KUAT"
	elseif snr5m >= 0.35 or regime == "MEAN_REVERT" or regime == "TRENDING_DOWN" or math.abs(p2.bias) >= 0.15 then
		signalQuality = "SEDANG"
	end
	local entryRp = isBottomRebound and price or math.min(price, math.max(qs.s1 * 1.003, lo12 * 1.005))
	local tpRp = isV2 and math.max(hi12, projHi10m, price * 1.015) or math.max(projP10, qs.r1 * 0.99, price * 1.04, dasar * 1.02)

	local fcTag = "DATAR"
	if isFallingKnife or p2.blockReason then fcTag = p2.blockReason and "WASPADA" or "PISAU JATUH"
	elseif isBottomRebound and fc5m >= 0.35 then fcTag = "PANTUL NAIK"
	elseif fc10m >= 1.2 or (p2.bias >= 0.30 and fc5m > 0.2) then fcTag = "NAIK KUAT"
	elseif fc5m >= 0.25 then fcTag = "NAIK TIPIS"
	elseif fc5m <= -0.35 or (rangePos >= 0.85 and chg1t < -0.2) then fcTag = "RAWAN DROP"
	end

	return {
		vec = { f_ou, f_mom, f_rsi, f_pat, f_news, 1.0 },
		price = price, dasar = dasar, mean12 = mean12, fairAnchor = fairAnchor, vol = vol, tarik = tarik, zScore = zScore, rsi = rsi10, ema3 = ema3, ema10 = ema10,
		patKey = patKey, hi12 = hi12, lo12 = lo12, lo3 = lo3, rangePos = rangePos,
		newsText = newsTxt, expectedEdge = expectedEdge, diskonPct = diskonPct, diskonV1Pct = diskonV1Pct,
		chg12h = (hist[1] and hist[1] > 0) and ((price / hist[1] - 1) * 100) or 0,
		chg1t = chg1t, chg3t = chg3t, chg5t = chg5t, accel = accel,
		isFallingKnife = isFallingKnife, isBottomRebound = isBottomRebound, isChartLowBounce = isChartLowBounce,
		forecast1m = fc1m, forecast3m = fc3m, forecast5m = fc5m, forecast10m = fc10m,
		projPrice1m = projP1, projPrice3m = projP3, projPrice5m = projP5, projPrice10m = projP10,
		projLo5m = projLo5m, projHi5m = projHi5m, projLo10m = projLo10m, projHi10m = projHi10m,
		probUp1m = pUp1m, probUp5m = pUp5m, probUp10m = pUp10m,
		range60Low = range60Low, range60High = range60High, snr5m = snr5m,
		regime = regime, signalQuality = signalQuality, qs = qs, pasar2 = p2, isV2 = isV2,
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

	-- Skor prediksi jujur V2 (anti double-counting dasar lama! Sinkron Pasar2 + tren 12J nyata!)
	local p2 = qI.pasar2 or { bias = 0, suaV = 3 }
	local dropRisk, upPower = 0, 0

	if qI.regime == "TRENDING_UP" then upPower += 2
	elseif qI.regime == "TRENDING_DOWN" or qI.regime == "SHOCK_DOWN" then dropRisk += 3 end

	if p2.bias >= 0.25 then upPower += 2 elseif p2.bias <= -0.25 then dropRisk += 2 end
	if p2.blockReason then dropRisk += 2 end
	if qI.isBottomRebound and not p2.blockReason then upPower += 2 end
	if (qI.rangePos or 0.5) >= 0.86 then dropRisk += 2 end
	if (qI.forecast5m or 0) >= 0.30 then upPower += 1 elseif (qI.forecast5m or 0) <= -0.30 then dropRisk += 1 end
	if qI.ema3 > qI.ema10 and qI.chg3t > 0.15 then upPower += 1
	elseif qI.ema3 < qI.ema10 and qI.chg3t < -0.15 then dropRisk += 1 end

	-- Jika RANDOM_CHOP tanpa katalis kuat -> JUJUR katakan HOLD / DATAR (JANGAN palsu 90%!)
	if qI.regime == "RANDOM_CHOP" and math.abs(p2.bias or 0) < 0.25 and not p2.blockReason then
		local flatConf = math.clamp(math.floor(((qI.confidence or 52) + 50) * 0.5), 50, 58)
		return "HOLD", flatConf, ("Pasar datar / RANDOM_CHOP (+5m: %+.2f%%)"):format(qI.forecast5m or 0)
	end

	if dropRisk >= upPower + 2 then
		local c = math.clamp(54 + (dropRisk - upPower) * 6, 56, 86)
		return "DROP", c, ("Rawan DROP (+5m: %+.2f%% • %s)"):format(qI.forecast5m or 0, p2.summary or "-")
	elseif upPower >= dropRisk + 2 then
		local c = math.clamp(54 + (upPower - dropRisk) * 6, 56, 86)
		return "NAIK", c, ("Cenderung NAIK (+5m: %+.2f%% • %s)"):format(qI.forecast5m or 0, p2.summary or "-")
	end
	return "HOLD", math.clamp(qI.confidence or 54, 50, 60), ("Netral / Tunggu (+5m: %+.2f%%)"):format(qI.forecast5m or 0)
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
				id = a.id, nama = a.nama, jenis = a.jenis, sifat = a.sifat, dasar = ft.dasar, mean12 = ft.mean12, fairAnchor = ft.fairAnchor, vol = ft.vol, tarik = ft.tarik,
				price = curP, chg12h = ft.chg12h, chg1t = ft.chg1t, chg3t = ft.chg3t, chg5t = ft.chg5t, accel = ft.accel,
				hi12 = ft.hi12, lo12 = ft.lo12, lo3 = ft.lo3, rangePos = ft.rangePos,
				ema3 = ft.ema3, ema10 = ft.ema10,
				diskonPct = ft.diskonPct, diskonV1Pct = ft.diskonV1Pct, zScore = ft.zScore, rsi = ft.rsi, newsText = ft.newsText,
				expectedEdge = ft.expectedEdge, score = score,
				isFallingKnife = ft.isFallingKnife, isBottomRebound = ft.isBottomRebound, isChartLowBounce = ft.isChartLowBounce,
				forecast1m = ft.forecast1m, forecast3m = ft.forecast3m, forecast5m = ft.forecast5m, forecast10m = ft.forecast10m,
				projPrice1m = ft.projPrice1m, projPrice3m = ft.projPrice3m, projPrice5m = ft.projPrice5m, projPrice10m = ft.projPrice10m,
				projLo5m = ft.projLo5m, projHi5m = ft.projHi5m, projLo10m = ft.projLo10m, projHi10m = ft.projHi10m,
				probUp1m = ft.probUp1m, probUp5m = ft.probUp5m, probUp10m = ft.probUp10m,
				range60Low = ft.range60Low, range60High = ft.range60High, snr5m = ft.snr5m,
				regime = ft.regime, signalQuality = ft.signalQuality, qs = ft.qs, pasar2 = ft.pasar2, isV2 = ft.isV2,
				entryRp = ft.entryRp, tpRp = ft.tpRp, forecastTag = ft.forecastTag,
				direction = dir, action = act, confidence = conf, winrate = wr,
				humanReason = F.makeHumanReason(a, curP, ft.fairAnchor or ft.dasar, ft.zScore, ft.rsi, ft.chg1t, act, ft.newsText),
			}
		end
	end
	if isNewTick and F.gradePending60sSignals() then dirty = true end
	pcall(F.updateLiveValidator, isNewTick)
	if dirty then F.saveMemory() end
end

-- Live Multi-Horizon Validator (+1m / +5m / +10m): menguji prediksi nyata & kalibrasi bias otomatis!
local function lvAddStat(bucket, baseP, predP, loP, hiP, actP)
	if not bucket or not baseP or baseP <= 0 or not actP or actP <= 0 or not predP or predP <= 0 then return end
	bucket.n += 1
	local errPct = math.abs(actP - predP) / actP * 100
	bucket.errSum += errPct
	if loP and hiP and actP >= loP and actP <= hiP then
		bucket.bandHit += 1
	end
	local pChg = (predP - baseP) / baseP
	local aChg = (actP - baseP) / baseP
	local tol = 0.0012 -- +-0.12% zona datar wajar PasarMesin2
	local dirOk = (math.abs(pChg) <= tol and math.abs(aChg) <= tol * 2.2)
		or (pChg > 0 and aChg >= -tol * 0.5)
		or (pChg < 0 and aChg <= tol * 0.5)
	if dirOk then bucket.dirHit += 1 end
end

function F.getLiveValSummary(assetId)
	local lv = ST.liveVal
	if not lv then return nil end
	local src = (assetId and lv.byId[assetId] and (lv.byId[assetId].h1.n >= 3)) and lv.byId[assetId] or lv.stats
	local s1, s5, s10 = src.h1, src.h5, src.h10
	if (s1.n or 0) <= 0 then return nil end
	local function fmtH(s)
		if (s.n or 0) <= 0 then return "-" end
		return ("%d%%"):format(math.floor((s.bandHit / s.n) * 100 + 0.5))
	end
	local mae10 = (s10.n or 0) > 0 and (s10.errSum / s10.n) or (s1.errSum / math.max(1, s1.n))
	local scope = (src == lv.stats) and "Pasar" or tostring(assetId)
	return ("Val %s [Koridor +1m:%s +5m:%s +10m:%s | MAE %.2f%% | n=%d]"):format(
		scope, fmtH(s1), fmtH(s5), fmtH(s10), mae10, s1.n
	)
end

function F.updateLiveValidator(isNewTick)
	local lv = ST.liveVal
	local jam = tonumber(ST.currentJam) or 0
	if not lv or jam <= 0 then return end

	-- 1. Seed awal 1x dari walk-forward 12 tick terakhir di buffer 49 titik (agar bukti validasi langsung tampil saat boot!)
	if not lv.seeded then
		local seededCount = 0
		for _, a in ipairs(ST.ASET_LIST) do
			local h = ST.hargaMap[a.id]
			if a.jenis ~= "Valas" and type(h) == "table" and #h >= 35 then
				local mem = F.getAssetMem(a.id)
				local bId = lv.byId[a.id]
				if not bId then
					bId = { h1 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 }, h5 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 }, h10 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 } }
					lv.byId[a.id] = bId
				end
				for idx = #h - 14, #h - 10 do
					local ft = F.extractFeatures(a.id, h, idx, jam - (#h - idx), mem)
					if ft then
						lvAddStat(lv.stats.h1,  ft.price, ft.projPrice1m,  ft.range60Low, ft.range60High, h[idx + 1])
						lvAddStat(lv.stats.h5,  ft.price, ft.projPrice5m,  ft.projLo5m,   ft.projHi5m,    h[idx + 5])
						lvAddStat(lv.stats.h10, ft.price, ft.projPrice10m, ft.projLo10m,  ft.projHi10m,   h[idx + 10])
						lvAddStat(bId.h1,       ft.price, ft.projPrice1m,  ft.range60Low, ft.range60High, h[idx + 1])
						lvAddStat(bId.h5,       ft.price, ft.projPrice5m,  ft.projLo5m,   ft.projHi5m,    h[idx + 5])
						lvAddStat(bId.h10,      ft.price, ft.projPrice10m, ft.projLo10m,  ft.projHi10m,   h[idx + 10])
						seededCount += 1
					end
				end
			end
		end
		if seededCount > 0 then lv.seeded = true end
	end

	-- 2. Evaluasi antrean prediksi live yang sudah mencapai +1m, +5m, atau +10m!
	local keep = {}
	for i = 1, #lv.queue do
		local q = lv.queue[i]
		local dt = jam - (q.jam or 0)
		local curP = F.getAssetPrice(q.id)
		local bId = lv.byId[q.id]
		if not bId then
			bId = { h1 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 }, h5 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 }, h10 = { n = 0, dirHit = 0, bandHit = 0, errSum = 0 } }
			lv.byId[q.id] = bId
		end
		if curP and curP > 0 then
			if not q.done1 and dt >= 1 then
				q.done1 = true
				lvAddStat(lv.stats.h1, q.baseP, q.p1, q.lo1, q.hi1, curP)
				lvAddStat(bId.h1, q.baseP, q.p1, q.lo1, q.hi1, curP)
				-- Auto-kalibrasi bias EMA lembut dari error +1m nyata
				local logErr = math.log(curP / math.max(1e-6, q.p1))
				lv.biasLog = math.clamp((lv.biasLog or 0) * 0.90 + math.clamp(logErr, -0.01, 0.01) * 0.10, -0.0025, 0.0025)
			end
			if not q.done5 and dt >= 5 then
				q.done5 = true
				lvAddStat(lv.stats.h5, q.baseP, q.p5, q.lo5, q.hi5, curP)
				lvAddStat(bId.h5, q.baseP, q.p5, q.lo5, q.hi5, curP)
			end
			if not q.done10 and dt >= 10 then
				q.done10 = true
				lvAddStat(lv.stats.h10, q.baseP, q.p10, q.lo10, q.hi10, curP)
				lvAddStat(bId.h10, q.baseP, q.p10, q.lo10, q.hi10, curP)
			end
		end
		if not q.done10 and dt < 16 then
			table.insert(keep, q)
		end
	end
	lv.queue = keep

	-- 3. Catat snapshot prediksi baru 1x per tick jam baru untuk seluruh aset aktif!
	if (isNewTick or lv.lastRecJam < 0) and lv.lastRecJam ~= jam then
		lv.lastRecJam = jam
		for _, a in ipairs(ST.ASET_LIST) do
			local info = ST.analysisById[a.id]
			if a.jenis ~= "Valas" and info and info.price and info.projPrice1m and info.projPrice10m then
				table.insert(lv.queue, {
					id = a.id, jam = jam, baseP = info.price,
					p1 = info.projPrice1m, lo1 = info.range60Low, hi1 = info.range60High,
					p5 = info.projPrice5m, lo5 = info.projLo5m, hi5 = info.projHi5m,
					p10 = info.projPrice10m, lo10 = info.projLo10m, hi10 = info.projHi10m,
					done1 = false, done5 = false, done10 = false,
				})
			end
		end
		while #lv.queue > 260 do table.remove(lv.queue, 1) end
	end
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
	local prob = useAi and aiV.probUp60 or (info.probUp1m or math.clamp(math.floor(50 + pct60 * 10), 20, 80))
	local entP = useAi and aiV.entryRp or (info.entryRp or curP)
	local tpP  = useAi and aiV.tpRp or (info.tpRp or p10m)
	local why  = useAi and aiV.reason or info.humanReason
	local srcTag = useAi and ("AI 9Router (" .. (aiV.model or "AI") .. ")") or "Quant Telemetry FLOP V2"
	local hrPct, hrN = F.getAi60sHitRate()
	local b = ST.hermesBrain
	local rngPct = (b and (b.rangeTotal or 0) > 0) and ((b.rangeHits / b.rangeTotal) * 100) or nil
	local hrStr = hrPct and ("Arah %.0f%% (%d)%s"):format(hrPct, hrN, rngPct and (" | Koridor %.0f%%"):format(rngPct) or "") or "Belum dinilai"
	local riskLbl = info.sifat == "liar" and "HIGH RISK" or (info.sifat == "sedang" and "MEDIUM RISK" or "LOW RISK")

	local clipText = table.concat({
		("SINYAL FLOP v7.6 — %s (%s | %s)"):format(info.id, info.nama, riskLbl),
		("Aksi: %s (%d%%) | Kualitas: %s | Rezim: %s"):format(act == "BUY" and "BELI/NAIK" or (act == "SELL" and "JUAL/DROP" or "TAHAN"), conf, qual, reg),
		("Harga Sekarang: %s (Normal: %s) | Pasar: %s"):format(F.formatRp(curP), F.formatRp(info.dasar), tostring(ST.marketBreadth.regime or "-")),
		("Prediksi 60d: %s -> %s (%+.2f%%) | Koridor: %s - %s | Prob Naik: %d%%"):format(d60, F.formatRp(p60), pct60, F.formatRp(rLo), F.formatRp(rHi), prob),
		("Proyeksi Harga: +3m %s | +5m %s (%+.2f%% | Naik %d%%) | +10m %s (%+.2f%% | Naik %d%%)"):format(F.formatRp(p3m), F.formatRp(p5m), pct5m, info.probUp5m or 50, F.formatRp(p10m), pct10, info.probUp10m or 50),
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
	local p2 = qI.pasar2 or F.getPasar2Context(id, ST.currentJam)
	local suasana = p2.suaNama or (span12Pct < 1.0 and "Lesu" or (span12Pct < 3.0 and "Normal" or "Ramai"))
	local hasBadNews = (qI.newsText and qI.newsText:sub(1, 1) == "-")
	-- v7.8: Deteksi bahaya luncur V2 dari FlopKabar (j=="luncur") atau crash 12j ekstrem (<= -18%), BUKAN dari jarak dasar V1!
	local luncurRisk = (p2.luncurRecent == true)
		or ((qI.chg12h or 0) <= -18.0 and (p2.bias < -0.15 or p2.suaV == 1))

	-- Ruang cuan bersih NYATA (V2): diukur dari grafik 12J nyata (hi12) & proyeksi V2 terkalibrasi (TIDAK lagi berhalusinasi balik ke dasar lama!)
	local upside12hNet = (price > 0 and hi12 > price) and ((hi12 / price - 1) * 100 - rtFeePct) or -rtFeePct
	local proj10mNet = (tonumber(qI.forecast10m) or 0) - rtFeePct
	local bestNetUpside = qI.isV2 and math.max(upside12hNet, math.min(proj10mNet, upside12hNet + 1.2)) or math.max(upside12hNet, proj10mNet)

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
	local churnBlocked = (lastSellP ~= nil) and (ticksSinceSell < 5) and (price > lastSellP * 0.988)

	-- Evaluasi Hard Gates Sniper Dasar FLOP V2 (v7.6: WAJIB titik terendah 12J + rem/pantul + prediksi +5m/+10m positif!)
	local fwd, fwdConf = F.predictForward(id, true)
	local fc5m  = tonumber(qI.forecast5m) or 0
	local fc10m = tonumber(qI.forecast10m) or 0
	local pUp10 = tonumber(qI.probUp10m) or 50
	local strongCat = (p2.bias or 0) >= 0.30 and (p2.blockReason == nil)

	local rejectWhy = nil
	local maxRPos = (p2.suaV == 1) and 0.15 or ((p2.suaV == 4 or (p2.bonusScore or 0) >= 8) and 0.35 or 0.25)
	local inBuyZone12h = (rPos <= maxRPos)
	local minSpanReq = (p2.suaV <= 2) and 1.25 or 0.95
	local alive12h = (span12Pct >= minSpanReq) or ((p2.bonusScore or 0) >= 8)
	local braking = ((qI.chg1t or 0) >= 0)
		or ((qI.accel or 0) >= 0.08)
		or (((qI.rsi or 50) <= 33) and (qI.isChartLowBounce or qI.isBottomRebound))
	local idealEntry = math.min(price, lo12 + math.max(0, hi12 - lo12) * 0.20)
	local minUpsideReq = (p2.bonusScore or 0) >= 8 and 0.80 or 1.15

	if meta.jenis == "Valas" then
		rejectWhy = "Valas (spread 2.5%, bukan target auto-trade)"
	elseif luncurRisk then
		rejectWhy = ("RAWAN LUNCUR / CRASH EKSTREM (12j %+.1f%% • %s) — DILARANG BELI!"):format(qI.chg12h or 0, p2.luncurRecent and "kabar luncur" or "crash berat")
	elseif p2.blockReason then
		rejectWhy = "Blokir Pasar2: " .. p2.blockReason
	elseif p2.suaV == 1 and rPos > 0.15 then
		rejectWhy = "Suasana PANIK — hanya serok di dasar ekstrem (<=15%)"
	elseif qI.isFallingKnife or qI.regime == "SHOCK_DOWN" then
		rejectWhy = "Pisau jatuh / SHOCK_DOWN — tunggu rem dulu"
	elseif qI.regime == "TRENDING_DOWN" and not strongCat then
		rejectWhy = "Masih TRENDING_DOWN — dilarang lawan tren turun!"
	elseif fwd == "DROP" then
		rejectWhy = ("Prediksi V2 masih DROP (%d%%) — tunda beli"):format(fwdConf or 60)
	elseif (fc5m < 0 or fc10m < 0 or pUp10 < 51) and not strongCat then
		rejectWhy = ("Proyeksi V2 belum naik (+5m %+.2f%% | +10m %+.2f%% | Naik %d%%)"):format(fc5m, fc10m, pUp10)
	elseif churnBlocked then
		rejectWhy = ("Pasca-jual (%d mnt lalu @%s) — tunggu <=%s"):format(ticksSinceSell, F.formatRp(lastSellP), F.formatRp(lastSellP * 0.988))
	elseif not inBuyZone12h then
		rejectWhy = ("Belum di titik terendah 12J (posisi %.0f%% > %.0f%%) — tunggu <=%s"):format(rPos * 100, maxRPos * 100, F.formatRp(idealEntry))
	elseif not alive12h then
		rejectWhy = ("Rentang 12J terlalu sempit (span %.2f%% < %.2f%%, suasana %s)"):format(span12Pct, minSpanReq, suasana)
	elseif bestNetUpside < minUpsideReq then
		rejectWhy = ("Ruang cuan 12J tipis (%+.2f%% < +%.2f%% setelah fee %.2f%%)"):format(bestNetUpside, minUpsideReq, rtFeePct)
	elseif not braking then
		rejectWhy = ("Candle masih merah/turun (1t %+.2f%%) — tunggu mulai mantul"):format(qI.chg1t or 0)
	end

	-- Skor Fisika FLOP V2 (0..100): Dasar 12J (35) + Ruang Cuan Nyata (25) + Katalis & Prob Naik V2 (25) + Konfirmasi Pantul (15)
	local fBot  = math.clamp((0.45 - rPos) / 0.45, 0, 1) * 35
	local fEdge = math.clamp(bestNetUpside / 3.5, 0, 1) * 25
	local fCat  = math.clamp(8 + (pUp10 - 50) * 0.45 + (p2.bias or 0) * 14 + (p2.bonusScore or 0) * 0.5, 0, 25)
	local fMom  = (qI.isBottomRebound and 7 or 0)
		+ ((qI.chg1t or 0) > 0.05 and 5 or ((qI.accel or 0) >= 0.08 and 3 or 0))
		+ ((qI.regime == "TRENDING_UP" or fwd == "NAIK") and 3 or 0)
	local physScore = math.clamp(math.floor(fBot + fEdge + fCat + fMom + 0.5), 0, 100)

	local canBuy = (rejectWhy == nil) and (physScore >= 60)
	if not rejectWhy and physScore < 60 then
		rejectWhy = ("Skor Sniper V2 belum kuat (%d/100 < 60)"):format(physScore)
	end

	-- Alokasi % TERUKUR langsung dari Skor Sniper V2 (60..100) & Tier (anti all-in!)
	local allocPct = 0
	if canBuy then
		local edgeFrac = math.clamp((physScore - 55) / 40, 0, 1)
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
	local tpNormal = qI.isV2 and math.max(hi12, tpFast) or math.max(dasar, tpFast)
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
		ouPull10mNet = proj10mNet, proj10mNet = proj10mNet, bestNetUpside = bestNetUpside,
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
				local dasar = (qI.isV2 and tonumber(qI.mean12)) or tonumber(meta.dasar) or 0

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

					local p2d = qI.pasar2 or {}
					local luncurDca = (p2d.luncurRecent == true) or ((qI.chg12h or 0) <= -18.0 and ((p2d.bias or 0) < -0.15 or (p2d.suaV or 3) == 1))
					local dcaZoneOk = (not p2d.blockReason) and (not luncurDca) and (((qI.rangePos or 0.5) <= 0.55) or (dropFromAvgPct >= 25))
					if triggerOk and readyBounce and dcaZoneOk and (cooled or fellAgain) then
						-- Batas konsentrasi total per aset (termasuk modal lama!) agar tidak ALL-IN 1 koin nyangkut
						local maxEqCapPct = tier == 3 and 0.35 or (tier == 2 and 0.24 or 0.09)
						local curVal = qty * (sellP or curP)
						local curExposure = math.max(modal, curVal)
						local roomRp = math.floor(totalEq * maxEqCapPct - curExposure)

						if roomRp >= minO then
							-- v7.7: Pada Pasar V2, target pantulan WAJIB mengacu pada grafik 12J nyata (hi12 & projPrice10m), BUKAN dasar V1!
							local proj10 = qI.isV2
								and math.max(tonumber(qI.hi12) or 0, tonumber(qI.projPrice10m) or 0, curP * 1.03)
								or math.max(tonumber(qI.projPrice10m) or 0, dasar, curP * 1.08)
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
					local srvTk = (acc.tk and tonumber(acc.tk[id])) or nil
					if srvTk and srvTk > 0 then
						ST.entryTickById[id] = srvTk
					elseif not ST.entryTickById[id] then
						ST.entryTickById[id] = ST.currentJam
					end
					local heldTicks = math.max(0, ST.currentJam - ST.entryTickById[id])

					local useRpMode = (C.minProfitRp or 0) > 0
					local tpPctTarget = math.max(3, tonumber(C.takeProfitPct) or 10)
					-- FIX v5.8: OR (bukan AND-only Rp!) agar aset bermodal kecil/menengah tetap panen saat >= takeProfitPct, aset besar tetap panen di >= minProfitRp!
					local inProfitZone = (useRpMode and pnlRp >= C.minProfitRp) or (pnlPct >= tpPctTarget)
					local hitMaxRp = useRpMode and (C.maxProfitRp or 0) > 0 and (pnlRp >= C.maxProfitRp)
					local qI = ST.analysisById[id]
					local curDasar = (qI and qI.isV2 and tonumber(qI.mean12)) or (meta and tonumber(meta.dasar)) or 0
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

					-- Peak-12J Range Harvest v7.7: kalibrasi khusus Pasar V2 (panen bersih >= +1.2% di range >= 78%) & V1 (>= +1.5% di range >= 85%)
					local minPeakPct = (qI and qI.isV2) and 1.2 or 1.5
					local minPeakPos = (qI and qI.isV2) and 0.78 or 0.85
					local peakDropGap = (qI and qI.isV2) and 0.55 or 0.80
					local peak12hHarvest = pnlRp > 0 and pnlPct >= minPeakPct
						and qI and (qI.rangePos or 0) >= minPeakPos
						and (fwd == "DROP" or (qI.chg1t or 0) <= -0.10 or peakPct >= (pnlPct + peakDropGap))

					-- V2 Trailing Profit Lock: kunci untung bersih >= +2.0% jika harga turun >= 0.70% dari puncak
					local v2TrailingLock = pnlRp > 0 and qI and qI.isV2 and pnlPct >= 2.0 and peakPct >= (pnlPct + 0.70)

					-- Deteksi DROP JAUH (Pure Physics Big Drop Protection): langsung kunci untung sebelum berbalik rugi!
					local isBigDropWarning = pnlRp > 0 and (
						overNormalHarvest
						or peak12hHarvest
						or v2TrailingLock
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
							or (v2TrailingLock
								and ("V2 Trailing Lock +%s (%+.1f%%, peak %.1f%%)"):format(F.formatRp(pnlRp), pnlPct, peakPct)
								or (peak12hHarvest
									and ("Panen Puncak 12J +%s (%+.1f%%, range %.0f%%)"):format(F.formatRp(pnlRp), pnlPct, (qI and qI.rangePos or 0) * 100)
									or ("Kunci Untung +%s SEBELUM DROP JAUH (+5m: %+.1f%%)"):format(F.formatRp(pnlRp), qI and qI.forecast5m or 0)))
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
		local kpi = F.computeKPIs()
		local maxPos = F.getMaxPositions()
		local usedSlots = kpi.tradePosCount or kpi.posCount
		-- v7.6: Snipe berita crash WAJIB lolos F.computePhysicsVerdict (tutup bypass beli buta!)
		if F.isAssetInGroup(meta, st) and usedSlots < maxPos then
			local pv = F.computePhysicsVerdict(id, acc, kpi)
			if pv and pv.canBuy and pv.allocPct > 0 then
				local snipePct = C.sizingMode == "agentic" and pv.allocPct or C.orderPct
				local rp = F.calcOrderRp(kpi, snipePct, (maxPos - usedSlots) <= 1, false, meta and meta.sifat)
				if rp >= 1000 then
					ST.agentThought = ("Berita %s -%.1f%% LOLOS Sniper V2 (%d/100) -> beli %d%%!"):format(id, pct, pv.physScore, snipePct)
					F.executeBuy(id, rp, ("Sniper Crash -%.1f%% [Skor %d/100]"):format(pct, pv.physScore), false)
				end
			else
				F.pushLog(("Berita %s anjlok -%.1f%% -> DITAHAN (%s)"):format(id, pct, pv and pv.why or "belum aman"))
			end
		end
	end
end

------------------- FLOP X — KOIN MICIN (REBIRTH 10) LIVE RADAR & RUGPULL FILTER v7.7 -------------------
function F.pushMicinLog(msg)
	local mc = ST.micin
	local line = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
	table.insert(mc.logs, 1, line)
	while #mc.logs > 25 do table.remove(mc.logs) end
	if UI.micinLogLbl and UI.micinLogLbl.Parent then
		UI.micinLogLbl.Text = table.concat(mc.logs, "\n", 1, math.min(8, #mc.logs))
	end
end

function F.analyzeMicinCoin(c, tickN)
	if type(c) ~= "table" then return nil end
	local ticker = tostring(c.ticker or "?")
	local nama = tostring(c.nama or ticker)
	local price = tonumber(c.h) or 0
	local reserve = tonumber(c.R) or 0
	local devPct = (tonumber(c.dev) or 0) * 100
	local cetak = c.cetak == true
	local kunci = c.kunci == true
	local lahir = tonumber(c.lahir) or 0
	local umur = (tonumber(tickN) or 0) > 0 and math.max(0, (tonumber(tickN) or 0) - lahir) or 0
	local riw = type(c.riw) == "table" and c.riw or {}
	local nRiw = #riw

	local chg1t, chg3t, chgLaunch, hi, lo = 0, 0, 0, price, price
	if nRiw >= 2 and riw[nRiw - 1] > 0 then
		chg1t = (price / riw[nRiw - 1] - 1) * 100
	end
	if nRiw >= 4 and riw[nRiw - 3] > 0 then
		chg3t = (price / riw[nRiw - 3] - 1) * 100
	end
	if nRiw >= 1 and riw[1] > 0 then
		chgLaunch = (price / riw[1] - 1) * 100
	end
	for i = 1, nRiw do
		local v = tonumber(riw[i]) or price
		if v > hi then hi = v end
		if v < lo then lo = v end
	end
	local spanPct = lo > 0 and ((hi / lo - 1) * 100) or 0
	local rangePos = (hi - lo) > 1e-9 and math.clamp((price - lo) / (hi - lo), 0, 1) or 0.5
	local velPrev = (nRiw >= 3 and riw[nRiw - 2] > 0) and ((riw[nRiw - 1] / riw[nRiw - 2] - 1) * 100) or chg1t
	local accel = chg1t - velPrev

	-- Evaluasi Risiko Rugpull & Kelayakan Koin Micin (100% dari field terukur FlopMicin)
	local rejectWhy = nil
	if C.micinBlockMintable and cetak then
		rejectWhy = "BAHAYA: cetak=true (bisa cetak suplai)"
	elseif devPct > (tonumber(C.micinMaxDevPct) or 20) then
		rejectWhy = ("BAHAYA: Dev %.1f%% > %.0f%% (rawan dump)"):format(devPct, tonumber(C.micinMaxDevPct) or 20)
	elseif reserve < (tonumber(C.micinMinReserveRp) or 0) then
		rejectWhy = ("Likuiditas R %s < %s"):format(F.formatRp(reserve), F.formatRp(C.micinMinReserveRp))
	elseif C.micinRequireLock and not kunci then
		rejectWhy = "LP belum dikunci (kunci=false)"
	elseif chg1t < -3.5 and accel < -0.5 then
		rejectWhy = ("Pisau jatuh (1t %+.1f%%)"):format(chg1t)
	end

	-- Skor Keamanan & Peluang (0..100)
	local sDev = math.clamp((35 - devPct) / 35, 0, 1) * 35
	local sLiq = math.clamp(math.log10(math.max(1, reserve)) / 10.5, 0, 1) * 25
	local sSafe = (cetak and 0 or 15) + (kunci and 10 or 0)
	local sEntry = (rangePos <= 0.42 and (accel >= 0 or chg1t >= -0.4)) and 15 or (rangePos <= 0.60 and 8 or 0)
	local score = math.clamp(math.floor(sDev + sLiq + sSafe + sEntry + 0.5), 0, 100)

	local status = "PANTAU"
	if rejectWhy then
		status = "BAHAYA"
	elseif score >= 65 and rangePos <= 0.48 and (accel >= -0.1 or chg1t >= 0) then
		status = "AMAN BELI"
	elseif rangePos >= 0.82 and chg1t < 0 then
		status = "RAWAN DROP"
	end

	return {
		ticker = ticker, nama = nama, j = c.j, price = price, reserve = reserve,
		devPct = devPct, cetak = cetak, kunci = kunci, lahir = lahir, umur = umur,
		chg1t = chg1t, chg3t = chg3t, chgLaunch = chgLaunch, hi = hi, lo = lo,
		spanPct = spanPct, rangePos = rangePos, accel = accel, nRiw = nRiw,
		score = score, status = status, rejectWhy = rejectWhy,
	}
end

function F.onMicinTick(payload)
	if type(payload) ~= "table" then return end
	local mc = ST.micin
	mc.tick = tonumber(payload.n) or mc.tick
	mc.coins = type(payload.koin) == "table" and payload.koin or {}
	mc.newCoins = type(payload.baru) == "table" and payload.baru or {}
	mc.byTicker = {}
	mc.analyses = {}
	mc.lastUpdateTs = os.time()

	for _, c in ipairs(mc.coins) do
		local a = F.analyzeMicinCoin(c, mc.tick)
		if a then
			mc.byTicker[a.ticker] = a
			table.insert(mc.analyses, a)
		end
	end
	table.sort(mc.analyses, function(a, b) return (a.score or 0) > (b.score or 0) end)

	if C.micinAutoRadar then
		if #mc.newCoins > 0 then
			F.pushMicinLog(("KOIN BARU RILIS (%d) di tick #%d!"):format(#mc.newCoins, mc.tick))
		end
		local top = mc.analyses[1]
		if top and top.status == "AMAN BELI" then
			local sig = ("%s:%d"):format(top.ticker, math.floor(mc.tick / 3))
			if sig ~= mc.lastAlertSig then
				mc.lastAlertSig = sig
				F.pushMicinLog(("SINYAL %s (%s) | Skor %d/100 | Dev %.1f%% | R %s | 12J %.0f%%"):format(
					top.ticker, F.formatRp(top.price), top.score, top.devPct, F.formatRp(top.reserve), top.rangePos * 100
				))
			end
		end
	end

	if ST.alive and ST.panelVisible and ST.activePage == "micin" then
		pcall(F.renderMicinTab)
	end
end

function F.bindMicinRemote()
	local mc = ST.micin
	if mc.remote and mc.remote.Parent then return true end
	local ok, rem = pcall(function()
		local rf = S.ReplicatedStorage:FindFirstChild("Remotes")
		return rf and rf:FindFirstChild("FlopMicin")
	end)
	if ok and rem and rem:IsA("RemoteEvent") then
		mc.remote = rem
		ST.conns[#ST.conns + 1] = rem.OnClientEvent:Connect(function(payload)
			if not ST.alive then return end
			pcall(F.onMicinTick, payload)
		end)
		F.pushMicinLog("Terhubung ke Remotes.FlopMicin (Realtime FLOP X aktif)")
		return true
	end
	return false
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

-- Anti-Hide UI saat Ngamen Osu maupun Badut berlangsung: whitelist ScreenGui kita di tabel v_u_28 (Osu) & v_u_65 (Badut)
function F.protectGuiFromOsu()
	local ng = ST.ngamen
	if not UI.gui or not UI.gui.Parent then return false end
	pcall(function() UI.gui.DisplayOrder = 100 end)
	local getgcFn = (type(getgc) == "function") and getgc or nil
	if getgcFn then
		local okG, objs = pcall(getgcFn, true)
		if okG and type(objs) == "table" then
			for i = 1, #objs do
				local t = objs[i]
				if type(t) == "table" and rawget(t, "IntroGui") == true and (rawget(t, "NgamenOsuGui") == true or rawget(t, "BadutGui") == true) then
					t[UI.gui.Name] = C.ngamenKeepGui and true or nil
					ng.hudWhitelistTbl = t
					ng.guiWhitelisted = C.ngamenKeepGui == true
				end
			end
		end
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
	if (ST.activePage == "ngamen" or ST.activePage == "ngamen_list") and (now - ng.lastUiRefresh) >= 0.25 then
		ng.lastUiRefresh = now
		pcall(F.renderNgamenTab)
	end
end

------------------- AXAHUB v7.0 ALL-IN-ONE ENGINES (BADUT, SEMIR, AMPLOP, KARIER, MISI, RONGSOK, TAS, GELAS BOLA, REBIRTH) -------------------
function F.pushModLog(modTbl, msg, lblObj)
	local line = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
	table.insert(modTbl.logs, 1, line)
	while #modTbl.logs > 18 do table.remove(modTbl.logs) end
	if lblObj and lblObj.Parent then
		lblObj.Text = table.concat(modTbl.logs, "\n", 1, math.min(9, #modTbl.logs))
	end
end

local function getModuleCached(tbl, field, modName)
	if tbl[field] then return tbl[field] end
	local mod = S.ReplicatedStorage:FindFirstChild(modName)
	if mod and mod:IsA("ModuleScript") then
		local ok, data = pcall(require, mod)
		if ok and type(data) == "table" then tbl[field] = data end
	end
	return tbl[field]
end

local function getRemoteCached(tbl, field, remName)
	if tbl[field] and tbl[field].Parent then return tbl[field] end
	local rf = S.ReplicatedStorage:FindFirstChild("Remotes")
	local r = rf and rf:FindFirstChild(remName)
	if r then tbl[field] = r end
	return r
end

-- === 1. AUTO BADUT ENGINE (Native jalanBot + Auto HEBOH x2 + Auto Whammy + Mode Gampang + Playlist + Top 10 Ahli) ===
function F.getBadutSongList()
	local peta = getModuleCached(ST.badut, "peta", "BadutPeta")
	local data = getModuleCached(ST.badut, "data", "BadutData")
	if peta and type(peta.LAGU) == "table" then
		if data and type(data.daftarLagu) == "function" then
			local ok, list = pcall(data.daftarLagu, peta.LAGU)
			if ok and type(list) == "table" and #list > 0 then return list end
		end
		return peta.LAGU
	end
	return {}
end

function F.getMyBadutRecord(songId)
	if not songId or not S.LocalPlayer then return nil end
	local raw = S.LocalPlayer:GetAttribute("BadutRekor")
	if type(raw) ~= "string" or raw == "" then return nil end
	local ok, dec = pcall(function() return S.HttpService:JSONDecode(raw) end)
	if not ok or type(dec) ~= "table" then return nil end
	local rec = dec["Ahli_" .. tostring(songId)]
	if type(rec) == "table" then return tonumber(rec.s) end
	return nil
end

function F.readBadutLeaderboard(songId)
	local entries, myRank = {}, nil
	if not songId then return entries, nil end
	local folder = nil
	pcall(function()
		local pr = S.ReplicatedStorage:FindFirstChild("Peringkat")
		folder = pr and pr:FindFirstChild("Badut")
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
	return entries, myRank
end

function F.isBadutSongInPlaylist(songId)
	local idNum = tonumber(songId)
	if not idNum or type(C.badutPlaylist) ~= "table" then return false end
	for _, v in ipairs(C.badutPlaylist) do if tonumber(v) == idNum then return true end end
	return false
end

function F.toggleBadutPlaylist(songId)
	local idNum = tonumber(songId)
	if not idNum then return false end
	if type(C.badutPlaylist) ~= "table" then C.badutPlaylist = {} end
	for i, v in ipairs(C.badutPlaylist) do
		if tonumber(v) == idNum then table.remove(C.badutPlaylist, i); F.saveConfig(); return false end
	end
	table.insert(C.badutPlaylist, idNum); F.saveConfig(); return true
end

local function pickBadutSongId(advance)
	local bd = ST.badut
	local hasBb = S.LocalPlayer and S.LocalPlayer:GetAttribute("Boombox") == true
	local songs = F.getBadutSongList()
	local byId = {}
	for _, s in ipairs(songs) do if s and s.id then byId[tonumber(s.id)] = s end end
	local function allowed(id)
		local s = byId[tonumber(id)]
		return s ~= nil and ((s.boombox ~= true) or hasBb)
	end
	local q = {}
	if type(C.badutPlaylist) == "table" then
		for _, sid in ipairs(C.badutPlaylist) do if allowed(sid) then table.insert(q, tonumber(sid)) end end
	end
	if C.badutPlaylistMode == "loop" then
		if bd.selectedSongId and allowed(bd.selectedSongId) then return bd.selectedSongId end
		if #q > 0 then return q[1] end
	elseif #q > 0 then
		if advance then bd.playlistCursor = (bd.playlistCursor % #q) + 1
		elseif bd.playlistCursor < 1 or bd.playlistCursor > #q then bd.playlistCursor = 1 end
		return q[bd.playlistCursor]
	end
	if bd.selectedSongId and allowed(bd.selectedSongId) then return bd.selectedSongId end
	if bd.lastSongId and allowed(bd.lastSongId) then return bd.lastSongId end
	for _, s in ipairs(songs) do if allowed(s.id) then return tonumber(s.id) end end
	return nil
end

function F.playBadutSongNow(songId)
	local sid = tonumber(songId)
	if not sid then return false end
	local rem = getRemoteCached(ST.badut, "remote", "Badut")
	if not rem then F.notify("Auto Badut", "Remotes.Badut belum ditemukan!", 3); return false end
	ST.badut.selectedSongId = sid
	ST.badut.lastSongId = sid
	task.spawn(function()
		local lp = S.LocalPlayer
		local char = lp and lp.Character
		if lp and lp:GetAttribute("KerjaPilih") ~= "Badut" then
			local kr = getRemoteCached(ST.karier, "remote", "Kerja")
			if kr then pcall(function() kr:FireServer("pilih", "Badut") end); task.wait(0.35) end
		end
		if not (char and char:GetAttribute("Badut")) then
			pcall(function() rem:FireServer("mulai") end)
			task.wait(0.75)
		end
		pcall(function() rem:FireServer("lagu", sid) end)
		F.pushModLog(ST.badut, "Memainkan lagu Badut ID " .. tostring(sid), UI.badutLogLbl)
	end)
	return true
end

function F.releaseBadut()
	local bd = ST.badut
	if bd.session and type(bd.session) == "table" then
		pcall(function()
			bd.session.bot = false
			bd.session.goyangTahan = false
		end)
	end
end

function F.stepAutoBadut()
	local bd = ST.badut
	if not C.autoBadut then F.releaseBadut(); return end
	local now = os.clock()
	local lp = S.LocalPlayer
	local char = lp and lp.Character
	local rem = getRemoteCached(bd, "remote", "Badut")
	local data = getModuleCached(bd, "data", "BadutData")
	local peta = getModuleCached(bd, "peta", "BadutPeta")

	-- 1. Cek sesi aktif Badut Pro (v1082: botK + m + S + daftar)
	if bd.session and (bd.session.beres == true or type(bd.session.m) ~= "table") then
		bd.session = nil
	end
	if not bd.session and (now - bd.lastScan) >= 0.65 then
		bd.lastScan = now
		local getgcFn = (type(getgc) == "function") and getgc or nil
		if getgcFn then
			local okG, objs = pcall(getgcFn, true)
			if okG and type(objs) == "table" then
				for i = 1, #objs do
					local t = objs[i]
					if type(t) == "table" and rawget(t, "beres") ~= true
						and type(rawget(t, "botK")) == "table" and type(rawget(t, "m")) == "table"
						and type(rawget(t, "S")) == "table" and type(rawget(t, "daftar")) == "table" then
						bd.session = t
						F.protectGuiFromOsu()
						local lid = rawget(t, "id") or (type(rawget(t, "l")) == "table" and t.l.id)
						if lid then bd.lastSongId = tonumber(lid) end
						F.pushModLog(bd, "Terhubung Badut Pro Native Bot (jalanBot)!", UI.badutLogLbl)
						break
					end
				end
			end
			if not bd.hebohFn then
				local getinfoFn = (type(debug) == "table" and type(debug.getinfo) == "function" and debug.getinfo) or nil
				if getinfoFn then
					local okF, fns = pcall(getgcFn, false)
					if okF and type(fns) == "table" then
						for i = 1, #fns do
							local fn = fns[i]
							if type(fn) == "function" then
								local okI, inf = pcall(getinfoFn, fn)
								if okI and type(inf) == "table" and inf.name == "nyalakanHeboh" then
									bd.hebohFn = fn; break
								end
							end
						end
					end
				end
			end
		end
	end

	-- 2. Eksekusi Badut Pro Native Bot (jalanBot + Whammy + Auto HEBOH x2)
	if bd.session then
		local st = bd.session
		st.bot = true
		st.botTelat = 0
		st.pernahBot = true
		if C.badutAutoWhammy and type(st.m) == "table" and type(st.m.tahan) == "table" then
			st.goyangTahan = (#st.m.tahan > 0)
		end
		if C.badutAutoHeboh and type(st.S) == "table" and not st.S.gagal and not st.S.aktif then
			local thr = (data and data.HEBOH and data.HEBOH.nyala) or 0.5
			if (tonumber(st.S.heboh) or 0) >= thr then
				local jam = st.bekuT or ((st.jam and (st.jam + (os.clock() - (st.jamOs or os.clock()))) or (workspace:GetServerTimeNow() - (st.mulai or 0))) - (st.geser or 0))
				if bd.hebohFn then
					pcall(bd.hebohFn, st, jam)
				elseif rem and type(st.m) == "table" then
					pcall(function() rem:FireServer("heboh", st.m.t) end)
				end
				bd.hebohCount += 1
				F.pushModLog(bd, "MODE HEBOH x2 DIAKTIFKAN!", UI.badutLogLbl)
			end
		end
		local sObj = st.S or {}
		bd.status = ("NATIVE BOT AKTIF • Skor %s • x%d%s"):format(
			F.formatScoreDot(tonumber(sObj.skor) or 0), tonumber(sObj.combo) or 0, sObj.aktif and " [HEBOH x2]" or "")
		return
	end

	-- 3. Badut Mode Gampang (beat-sync sasaranTerdekat / sasaranGampang -> FireServer("joget", idx, 2))
	local inLagu = char and char:GetAttribute("BadutLagu")
	local mulaiT = char and char:GetAttribute("BadutMulai")
	if inLagu and mulaiT and lp and lp:GetAttribute("Set_BadutGampang") == true and data and peta and peta.PER_ID then
		local lg = peta.PER_ID[tonumber(inLagu)]
		if lg then
			local tNow = workspace:GetServerTimeNow() - tonumber(mulaiT)
			local idx = data.sasaranTerdekat(lg, tNow)
			local target = data.sasaranGampang(lg, idx)
			if target >= lg.mulai and target <= data.akhirGampang(lg) and idx > bd.lastGampangBeat then
				if math.abs(tNow - target) <= 0.045 then
					bd.lastGampangBeat = idx
					if rem then pcall(function() rem:FireServer("joget", idx, 2) end) end
					bd.gampangHits += 1
					bd.status = ("BADUT GAMPANG PAS #%d (%s)"):format(bd.gampangHits, tostring(lg.judul or inLagu))
					return
				end
			end
			bd.status = "BADUT GAMPANG SIAGA (" .. tostring(lg.judul or inLagu) .. ")"
			return
		end
	end

	-- 4. Auto Mulai & Auto Playlist Badut (saat di layar Pilih / Hasil)
	if C.badutAutoStart and rem and (now - bd.lastAutoAction) >= 2.2 then
		local sedangBadut = char and char:GetAttribute("Badut") ~= nil
		if not sedangBadut then
			if lp and lp:GetAttribute("BadutKenal") == true and lp:GetAttribute("KerjaPilih") == "Badut" then
				bd.lastAutoAction = now
				pcall(function() rem:FireServer("mulai") end)
				bd.status = "Auto-Mulai Badut dikirim..."
				F.pushModLog(bd, "Auto-Mulai Badut", UI.badutLogLbl)
			else
				bd.status = "Siaga Badut (pilih kerja Badut / klik KEJAR di Sub-Tab 2)"
			end
		elseif not inLagu then
			local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
			local bGui = pg and pg:FindFirstChild("BadutGui")
			if bGui and bGui.Enabled then
				local pPilih = bGui:FindFirstChild("PanelPilih")
				local pHasil = bGui:FindFirstChild("PanelHasil")
				if pHasil and pHasil.Visible then
					if bd.hasilAt == 0 then bd.hasilAt = now end
					if (now - bd.hasilAt) >= 2.3 then
						local sid = pickBadutSongId(true)
						if sid then
							bd.lastAutoAction = now; bd.hasilAt = 0; bd.selectedSongId = sid
							pcall(function() rem:FireServer("lagu", sid) end)
							bd.status = "Auto-Playlist Badut berikutnya..."
							F.pushModLog(bd, "Auto-Playlist Badut -> " .. tostring(sid), UI.badutLogLbl)
						end
					end
				elseif pPilih and pPilih.Visible then
					bd.hasilAt = 0
					local sid = pickBadutSongId(false)
					if sid then
						bd.lastAutoAction = now; bd.selectedSongId = sid
						pcall(function() rem:FireServer("lagu", sid) end)
						bd.status = "Auto-Mulai lagu Badut..."
						F.pushModLog(bd, "Auto-Mulai lagu Badut -> " .. tostring(sid), UI.badutLogLbl)
					end
				end
			end
		end
	end
end

-- === 2. AUTO SEMIR ENGINE (3-Tahap Native Sempurna: Sikat 12x -> Oles Zona Hijau -> Gosok 5.5 tap/dtk = 3 Bintang!) ===
local function bindSemirButtons()
	local sm = ST.semir
	local pg = S.LocalPlayer and S.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local gui = pg and pg:FindFirstChild("SemirGui")
	local wadah = gui and gui:FindFirstChild("Wadah")
	local panel = wadah and wadah:FindFirstChild("PanelGosok")
	if not panel then return nil end

	local getconns = (type(getconnections) == "function") and getconnections or nil
	local getupFn = (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues)
		or (type(getupvalues) == "function" and getupvalues)
	if not getconns or not getupFn then return panel end

	local function extractAction(btn, sigName)
		if not btn then return nil end
		local okS, sig = pcall(function() return btn[sigName] end)
		if not okS or not sig then return nil end
		local okC, conns = pcall(getconns, sig)
		if not okC or type(conns) ~= "table" then return nil end
		for _, cn in ipairs(conns) do
			local okF, fn = pcall(function() return cn.Function end)
			if okF and type(fn) == "function" then
				local okU, ups = pcall(getupFn, fn)
				if okU and type(ups) == "table" then
					for _, uv in pairs(ups) do
						if type(uv) == "function" then return uv end
					end
				end
			end
		end
		return nil
	end

	if not sm.sikatKiriFn then sm.sikatKiriFn = extractAction(panel:FindFirstChild("TombolKiriN"), "InputBegan") end
	if not sm.sikatKananFn then sm.sikatKananFn = extractAction(panel:FindFirstChild("TombolKananN"), "InputBegan") end
	if not sm.tahanStartFn then sm.tahanStartFn = extractAction(panel:FindFirstChild("TombolTahanN"), "InputBegan") end
	if not sm.tahanEndFn then sm.tahanEndFn = extractAction(panel:FindFirstChild("TombolTahanN"), "InputEnded") end
	if not sm.gosokFn then sm.gosokFn = extractAction(panel:FindFirstChild("TombolGosokN"), "InputBegan") end
	return panel
end

function F.stepAutoSemir()
	local sm = ST.semir
	if not C.autoSemir then sm.tahanStart = 0; return end
	local now = os.clock()
	local lp = S.LocalPlayer
	local char = lp and lp.Character
	local rem = getRemoteCached(sm, "remote", "Semir")
	local sedangSemir = char and char:GetAttribute("Semir") ~= nil
	local adaPelanggan = char and char:GetAttribute("Pelanggan") ~= nil

	-- Auto buka lapak semir bila sedang idle
	if not sedangSemir then
		sm.tahanStart = 0
		if C.semirAutoMulai and rem and (now - sm.lastMulai) >= 2.5 then
			if lp and lp:GetAttribute("SemirKenal") == true then
				if lp:GetAttribute("KerjaPilih") ~= "Semir" then
					local kr = getRemoteCached(ST.karier, "remote", "Kerja")
					if kr then pcall(function() kr:FireServer("pilih", "Semir") end) end
				end
				sm.lastMulai = now
				pcall(function() rem:FireServer("mulai") end)
				sm.status = "Auto-Buka Lapak Semir..."
				F.pushModLog(sm, "Auto-Mulai Semir dikirim", UI.semirLogLbl)
			else
				sm.status = "Semir belum terbuka (butuh kenalan Bang Kilap di Terminal)"
			end
		else
			sm.status = "Menunggu mulai nyemir..."
		end
		return
	end

	if not adaPelanggan then
		sm.tahanStart = 0
		sm.status = "Lapak terbuka • Menunggu pelanggan datang..."
		return
	end

	local panel = bindSemirButtons()
	if not panel or not panel.Visible then
		sm.status = "Pelanggan tiba • Menyiapkan PanelGosok..."
		return
	end

	local bKiri  = panel:FindFirstChild("TombolKiriN")
	local bKanan = panel:FindFirstChild("TombolKananN")
	local bTahan = panel:FindFirstChild("TombolTahanN")
	local bGosok = panel:FindFirstChild("TombolGosokN")

	-- Tahap 1: Sikat Lumpur (12 ayunan kiri-kanan bergantian, 0.11d -> ~1.3d <= 2.6d = MANTAP!)
	if bKiri and bKiri.Visible and bKanan and bKanan.Visible then
		sm.tahanStart = 0
		if (now - sm.lastStep) >= 0.11 then
			sm.lastStep = now
			sm.sikatSide = -sm.sikatSide
			local fn = (sm.sikatSide < 0) and sm.sikatKiriFn or sm.sikatKananFn
			if fn then pcall(fn) end
			sm.status = "Tahap 1/3: Sikat Lumpur (Kiri-Kanan Presisi)..."
		end
	-- Tahap 2: Oles Semir (tahan lalu lepas tepat 1.15d = 0.767 di tengah zona hijau 0.68..0.86 = MANTAP!)
	elseif bTahan and bTahan.Visible then
		if sm.tahanStart == 0 then
			sm.tahanStart = now
			if sm.tahanStartFn then pcall(sm.tahanStartFn) end
			sm.status = "Tahap 2/3: Oles Semir (menahan menuju zona hijau)..."
		elseif (now - sm.tahanStart) >= 1.15 then
			sm.tahanStart = 0
			if sm.tahanEndFn then pcall(sm.tahanEndFn) end
			sm.status = "Tahap 2/3: Lepas tepat zona hijau (MANTAP!)..."
		end
	-- Tahap 3: Gosok Kinclong (ketuk 5.5 tap/dtk -> jarum stabil di tengah zona hijau 3.2..7.5 = MANTAP!)
	elseif bGosok and bGosok.Visible then
		sm.tahanStart = 0
		if (now - sm.lastStep) >= 0.18 then
			sm.lastStep = now
			if sm.gosokFn then pcall(sm.gosokFn) end
			sm.status = "Tahap 3/3: Gosok Kinclong 5.5 tap/dtk (3 Bintang!)..."
		end
	else
		if sm.tahanStart ~= -1 then
			sm.tahanStart = -1
			sm.doneCount += 1
			F.pushModLog(sm, ("Pelanggan #%d selesai — KINCLONG 3 Bintang!"):format(sm.doneCount), UI.semirLogLbl)
		end
		sm.status = ("Pelanggan #%d selesai! Menunggu pelanggan berikutnya..."):format(sm.doneCount)
	end
end

-- === 3. AUTO AMPLOP EVENT (Admin Abuse Magnet — prioritas AMPLOP JUMBO!) ===
function F.stepAutoAmplop()
	local am = ST.amplop
	if not C.autoAmplop then return end
	local now = os.clock()
	if (now - am.lastStep) < 0.25 then return end
	am.lastStep = now

	local okCS, cs = pcall(function() return game:GetService("CollectionService") end)
	if not okCS or not cs then return end
	local okT, list = pcall(function() return cs:GetTagged("AmplopAbuse") end)
	if not okT or type(list) ~= "table" then return end

	local char = S.LocalPlayer and S.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local best, bestJumbo, bestDist = nil, false, math.huge
	for _, part in ipairs(list) do
		if part and part.Parent and part:IsA("BasePart") then
			local isJumbo = part:GetAttribute("Jumbo") == true
			local d = (part.Position - hrp.Position).Magnitude
			if (isJumbo and not bestJumbo) or (isJumbo == bestJumbo and d < bestDist) then
				best = part; bestJumbo = isJumbo; bestDist = d
			end
		end
	end

	if best then
		if not am.savedCF and C.amplopReturnPos then am.savedCF = hrp.CFrame end
		local ft = (type(firetouchinterest) == "function") and firetouchinterest or nil
		if ft then
			pcall(ft, hrp, best, 0)
			pcall(ft, hrp, best, 1)
		end
		pcall(function() hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 1.5, 0)) end)
		am.collected += 1
		if bestJumbo then am.jumbo += 1 end
		am.status = ("MENYEDOT %s (%d total, %d Jumbo)"):format(bestJumbo and "AMPLOP JUMBO!" or "Amplop", am.collected, am.jumbo)
		F.pushModLog(am, ("Ambil %s (jarak %.0fm)"):format(bestJumbo and "AMPLOP JUMBO!" or "Amplop", bestDist), UI.amplopLogLbl)
	else
		if am.savedCF and C.amplopReturnPos then
			pcall(function() hrp.CFrame = am.savedCF end)
			am.savedCF = nil
		end
		am.status = ("Siaga Event Admin Abuse (%d diambil, %d Jumbo)"):format(am.collected, am.jumbo)
	end
end

-- === 4. AUTO KARIER MANAGER (+ Klaim Hadiah LV 2-20) ===
function F.switchJobNow(jobId)
	local kr = getRemoteCached(ST.karier, "remote", "Kerja")
	if not kr then F.notify("Karier", "Remotes.Kerja tidak ditemukan!", 3); return false end
	pcall(function() kr:FireServer("pilih", jobId) end)
	ST.karier.status = "Pindah pekerjaan -> " .. tostring(jobId)
	F.pushModLog(ST.karier, "Pindah karier -> " .. tostring(jobId), UI.karierLogLbl)
	return true
end

function F.claimAllKarierRewards(manual)
	local k = ST.karier
	local kr = getRemoteCached(k, "remote", "Kerja")
	local kd = getModuleCached(k, "data", "KerjaData")
	local lp = S.LocalPlayer
	if not kr or not kd or not lp then return 0 end

	local claimedMap = {}
	local rawK = lp:GetAttribute("KerjaKlaim")
	if type(rawK) == "string" and rawK ~= "" then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(rawK) end)
		if ok and type(dec) == "table" then claimedMap = dec end
	end

	local sent = 0
	for _, job in ipairs(kd.PILIHAN or { "Pengemis", "Pengamen", "Semir", "Badut" }) do
		local lv = tonumber(lp:GetAttribute("KerjaLv_" .. job)) or 1
		local got = type(claimedMap[job]) == "table" and claimedMap[job] or {}
		local hTbl = kd.HADIAH and kd.HADIAH[job]
		if hTbl then
			for reqLv = 2, lv do
				if hTbl[reqLv] and not got[reqLv] and not got[tostring(reqLv)] then
					pcall(function() kr:FireServer("klaim", job, reqLv) end)
					sent += 1; k.claimed += 1
					F.pushModLog(k, ("Klaim %s LV %d (%s)"):format(job, reqLv, tostring(hTbl[reqLv].jenis or "hadiah")), UI.karierLogLbl)
					task.wait(0.25)
				end
			end
		end
	end
	if sent > 0 then
		k.status = ("Berhasil klaim %d hadiah karier (Total %d)"):format(sent, k.claimed)
	elseif manual then
		k.status = "Semua hadiah karier terbuka sudah diklaim!"
	end
	return sent
end

function F.stepAutoKarier(now)
	local k = ST.karier
	if not C.autoKlaimKarier or (now - k.lastCheck) < 15 then return end
	k.lastCheck = now
	task.spawn(F.claimAllKarierRewards, false)
end

-- === 5. AUTO KLAIM MISI (Harian, Bonus Peti, Login, Grup) ===
function F.runClaimMisiNow(manual)
	local ms = ST.misi
	if ms.busy then return 0 end
	local rem = getRemoteCached(ms, "remote", "Misi")
	if not rem then ms.status = "Remotes.Misi tidak ditemukan"; return 0 end
	ms.busy = true
	local okI, snap = pcall(function() return rem:InvokeServer("info") end)
	if not okI or type(snap) ~= "table" then
		ms.busy = false; ms.status = "Gagal membaca info misi"; return 0
	end
	ms.snap = snap
	local claimed = 0

	-- 1. Misi Harian / Mingguan
	if type(snap.harian) == "table" then
		for idx, item in pairs(snap.harian) do
			if type(item) == "table" and not item.klaim and (tonumber(item.progres) or 0) >= (tonumber(item.target) or 1) then
				local okC, res = pcall(function() return rem:InvokeServer("klaim", "misi", "harian", item.id or idx) end)
				if okC and type(res) == "table" and res.ok then
					claimed += 1; ms.claimed += 1
					F.pushModLog(ms, "Klaim Misi Harian #" .. tostring(item.id or idx), UI.misiLogLbl)
				end
				task.wait(0.2)
			end
		end
	end
	-- 2. Peti Bonus
	if type(snap.bonus) == "table" then
		for idx, b in pairs(snap.bonus) do
			if type(b) == "table" and b.siap and not b.klaim then
				local okC, res = pcall(function() return rem:InvokeServer("klaim", "bonus", b.id or idx) end)
				if okC and type(res) == "table" and res.ok then
					claimed += 1; ms.claimed += 1
					F.pushModLog(ms, "Klaim Peti Bonus #" .. tostring(b.id or idx), UI.misiLogLbl)
				end
				task.wait(0.2)
			end
		end
	end
	-- 3. Login Harian & Grup
	if type(snap.login) == "table" and snap.login.siap and not snap.login.klaim then
		local okC, res = pcall(function() return rem:InvokeServer("klaim", "login") end)
		if okC and type(res) == "table" and res.ok then claimed += 1; ms.claimed += 1; F.pushModLog(ms, "Klaim Hadiah Login Harian!", UI.misiLogLbl) end
	end
	if type(snap.grup) == "table" and snap.grup.siap and not snap.grup.klaim then
		local okC, res = pcall(function() return rem:InvokeServer("klaim", "grup") end)
		if okC and type(res) == "table" and res.ok then claimed += 1; ms.claimed += 1; F.pushModLog(ms, "Klaim Hadiah Grup!", UI.misiLogLbl) end
	end

	ms.busy = false
	ms.status = claimed > 0 and ("Klaim %d misi berhasil (Total %d)"):format(claimed, ms.claimed)
		or (manual and "Belum ada misi siap klaim saat ini." or ("Siaga Auto-Klaim (Total %d)"):format(ms.claimed))
	return claimed
end

function F.stepAutoMisi(now)
	local ms = ST.misi
	if not C.autoKlaimMisi or (now - ms.lastCheck) < 25 then return end
	ms.lastCheck = now
	task.spawn(F.runClaimMisiNow, false)
end

-- === 6. AUTO MULUNG RONGSOK + SETOR CAK PUL ===
function F.setorRongsokNow()
	local rg = ST.rongsok
	local char = S.LocalPlayer and S.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local fpp = (type(fireproximityprompt) == "function") and fireproximityprompt or nil
	if not hrp or not fpp then return false end
	-- Cari ProximityPrompt milik Cak Pul / Setor di workspace
	local bestP, bestPos = nil, nil
	pcall(function()
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled then
				local txt = (tostring(d.ObjectText) .. " " .. tostring(d.ActionText) .. " " .. tostring(d.Parent and d.Parent.Name)):lower()
				if txt:find("pul", 1, true) or txt:find("setor", 1, true) or txt:find("loak", 1, true) then
					local par = d.Parent
					local pos = par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition) or (par:IsA("Model") and par:GetPivot().Position)
					if pos then bestP = d; bestPos = pos; break end
				end
			end
		end
	end)
	if bestP and bestPos then
		pcall(function() hrp.CFrame = CFrame.new(bestPos + Vector3.new(0, 2, 2)) end)
		task.wait(0.2)
		pcall(fpp, bestP)
		rg.setors += 1
		rg.status = "Setor karung ke Cak Pul (#" .. rg.setors .. ")"
		F.pushModLog(rg, "Setor Rongsok ke Cak Pul (#" .. rg.setors .. ")", UI.rongsokLogLbl)
		return true
	end
	rg.status = "NPC Cak Pul belum ditemukan di area ini."
	return false
end

function F.stepAutoRongsok(now)
	local rg = ST.rongsok
	if not C.autoRongsok or (now - rg.lastStep) < 0.55 then return end
	rg.lastStep = now
	local lp = S.LocalPlayer
	local char = lp and lp.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local fpp = (type(fireproximityprompt) == "function") and fireproximityprompt or nil
	if not hrp or not fpp then rg.status = "Executor butuh fireproximityprompt"; return end

	local rd = getModuleCached(rg, "data", "RongsokData")
	local karung = tonumber(lp:GetAttribute("Karung")) or 0
	local maks = (rd and type(rd.maks) == "function" and rd.maks(lp)) or (10 + (tonumber(lp:GetAttribute("BonusKarung")) or 0))
	if karung >= maks then
		if C.rongsokAutoSetor then
			task.spawn(F.setorRongsokNow)
		else
			rg.status = ("Karung PENUH (%d/%d)! Setor ke Cak Pul."):format(karung, maks)
		end
		return
	end

	local rFolder = workspace:FindFirstChild("Rongsok")
	if not rFolder then rg.status = "Folder workspace.Rongsok tidak ditemukan"; return end
	local bestP, bestPos, bestD = nil, nil, math.huge
	pcall(function()
		for _, d in ipairs(rFolder:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled then
				local par = d.Parent
				local pos = par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition) or (par:IsA("Model") and par:GetPivot().Position)
				if pos then
					local dist = (pos - hrp.Position).Magnitude
					if dist < bestD then bestD = dist; bestP = d; bestPos = pos end
				end
			end
		end
	end)
	if bestP and bestPos then
		pcall(function() hrp.CFrame = CFrame.new(bestPos + Vector3.new(0, 2.2, 0)) end)
		pcall(fpp, bestP)
		rg.picked += 1
		rg.status = ("Mulung #%d (Karung %d/%s)"):format(rg.picked, karung, maks == math.huge and "UNL" or tostring(maks))
	else
		rg.status = ("Menunggu rongsok spawn... (Karung %d/%s)"):format(karung, maks == math.huge and "UNL" or tostring(maks))
	end
end

-- === 7. AUTO BUFF TAS (AMPLOP & JIMAT) + AUTO UPGRADE SKILL TREE ===
function F.useJimatNow(jimatId)
	local rem = getRemoteCached(ST.tas, "remote", "Tas")
	if not rem then return false end
	local ok, res = pcall(function() return rem:InvokeServer("jimat", jimatId) end)
	if ok and type(res) == "table" then
		F.pushModLog(ST.tas, ("Jimat %s: %s"):format(tostring(jimatId), tostring(res.pesan or (res.ok and "AKTIF" or "Gagal"))), UI.tasLogLbl)
		return res.ok == true
	end
	return false
end

function F.buyAllUpgradesNow(manual)
	local ts = ST.tas
	local uRem = getRemoteCached(ts, "upgRemote", "Upgrade")
	local uData = getModuleCached(ts, "upgData", "UpgradeData")
	local lp = S.LocalPlayer
	if not uRem or not uData or not lp then return 0 end
	local owned = {}
	local rawU = lp:GetAttribute("Upgrade") or lp:GetAttribute("Upg") or ""
	if type(rawU) == "string" and rawU ~= "" then
		local ok, dec = pcall(function() return S.HttpService:JSONDecode(rawU) end)
		if ok and type(dec) == "table" then
			for k, v in pairs(dec) do if v then owned[tostring(k)] = true end end
		else
			for tok in string.gmatch(rawU, "[^,]+") do owned[tok] = true end
		end
	end
	owned["Start"] = true
	local uang = tonumber(lp:GetAttribute("Uang")) or 0
	local tutup = tonumber(lp:GetAttribute("Tutup")) or 0
	local bought = 0
	for _, nid in ipairs(uData.URUT or {}) do
		local nd = uData.NODE and uData.NODE[nid]
		if nd and not owned[nid] and (not nd.syarat or owned[nd.syarat]) then
			local canPay = (nd.tutup and tutup >= nd.tutup) or (nd.harga and uang >= nd.harga)
			if canPay then
				local okB, res = pcall(function() return uRem:InvokeServer("beli", nid) end)
				if okB and type(res) == "table" and res.ok then
					owned[nid] = true; bought += 1; ts.upgBought += 1
					uang = tonumber(lp:GetAttribute("Uang")) or uang
					tutup = tonumber(lp:GetAttribute("Tutup")) or tutup
					F.pushModLog(ts, "Beli Upgrade: " .. tostring(nd.nama or nid), UI.tasLogLbl)
				end
				task.wait(0.2)
			end
		end
	end
	if manual and bought == 0 then
		F.pushModLog(ts, "Belum ada node upgrade yang bisa dibeli saat ini.", UI.tasLogLbl)
	end
	return bought
end

function F.stepAutoTasUpgrade(now)
	local ts = ST.tas
	if not (C.autoBuffAmplop or C.autoUpgrade) or ts.busy or (now - ts.lastCheck) < 6 then return end
	ts.lastCheck = now
	ts.busy = true
	task.spawn(function()
		local lp = S.LocalPlayer
		if C.autoBuffAmplop and lp then
			local amp = tonumber(lp:GetAttribute("Amplop")) or 0
			if amp > 0 and lp:GetAttribute("AmplopAktif") ~= true then
				local rem = getRemoteCached(ts, "remote", "Tas")
				if rem then
					local ok, res = pcall(function() return rem:InvokeServer("amplop", true) end)
					if ok and type(res) == "table" and res.ok then
						ts.amplopUsed += 1
						ts.status = "Amplop Buff AKTIF otomatis (Sisa " .. tostring(amp - 1) .. ")"
						F.pushModLog(ts, "Auto-Aktifkan Amplop Buff!", UI.tasLogLbl)
					end
				end
			end
		end
		if C.autoUpgrade then
			F.buyAllUpgradesNow(false)
		end
		ts.busy = false
	end)
end

-- === 8. AUTO GELAS BOLA (100% Synced GelasBolaApp + Suika Physics Merge AI) ===
local GELAS_BALL_FALLBACK = {
	[1]  = { nama = "Merah",   r = 12, tingkat = 1 },
	[2]  = { nama = "Jingga",  r = 16, tingkat = 2 },
	[3]  = { nama = "Kuning",  r = 21, tingkat = 3 },
	[4]  = { nama = "Hijau",   r = 36, tingkat = 4 },
	[5]  = { nama = "Biru",    r = 25, tingkat = 5 },
	[6]  = { nama = "Ungu",    r = 30, tingkat = 6 },
	[7]  = { nama = "Pelangi", r = 44, tingkat = 7 },
}

function F.getGelasBallInfo(tIdx)
	local gd = getModuleCached(ST.gelas, "data", "GelasBolaData")
	if gd and type(gd.BOLA) == "table" and gd.BOLA[tIdx] then
		local b = gd.BOLA[tIdx]
		return tostring(b.nama or b.id or ("Bola #" .. tostring(tIdx))), tonumber(b.r) or 18, tonumber(b.tingkat) or tIdx
	end
	local fb = GELAS_BALL_FALLBACK[tIdx]
	if fb then return fb.nama, fb.r, fb.tingkat end
	return "Kristal #" .. tostring(tIdx), 44, math.min(11, tonumber(tIdx) or 8)
end

local function isGelasSimTable(v)
	return type(v) == "table"
		and type(rawget(v, "bola")) == "table"
		and type(rawget(v, "sGelas")) == "number"
		and type(rawget(v, "yJatuh")) == "number"
		and type(rawget(v, "dinding")) == "table"
end

local function isGelasModeStr(v)
	return v == "awal" or v == "minta" or v == "main" or v == "tawar" or v == "selesai"
end

-- Temukan closure asli GelasBolaApp (v_u_429 / GelasBolaUji / Sentuh.InputBegan) agar selalu membaca sim v_u_214 LIVE tiap ronde
function F.bindGelasBolaApp()
	local gl = ST.gelas
	local getupAll = (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues)
		or (type(getupvalues) == "function" and getupvalues)
	if not getupAll then return false end

	local function inspectFn(fn)
		if type(fn) ~= "function" then return false end
		local okU, ups = pcall(getupAll, fn)
		if not okU or type(ups) ~= "table" then return false end
		local simIdx, modeIdx, simRef, xIdx, cdIdx, t1Idx, t2Idx, dropFnRef = nil, nil, nil, nil, nil, nil, nil, nil
		local intNums = {}
		local nowClk = os.clock()
		for k, v in pairs(ups) do
			if isGelasSimTable(v) then
				simIdx = k; simRef = v
			elseif isGelasModeStr(v) then
				modeIdx = k
			elseif type(v) == "function" and v ~= fn then
				-- Cek apakah upvalue ini adalah v_u_429 (fungsi drop utama)
				local okS, subU = pcall(getupAll, v)
				if okS and type(subU) == "table" then
					local hasSim, hasMode, hasData = false, false, false
					for _, sv in pairs(subU) do
						if isGelasSimTable(sv) then hasSim = true
						elseif isGelasModeStr(sv) then hasMode = true
						elseif type(sv) == "table" and type(rawget(sv, "BOLA")) == "table" and type(rawget(sv, "MUNCUL")) == "table" then hasData = true end
					end
					if hasSim and hasMode and hasData then dropFnRef = v end
				end
			end
		end
		if not simIdx then return false end
		local targetFn = dropFnRef or fn
		local targetUps = ups
		if dropFnRef then
			local okD, du = pcall(getupAll, dropFnRef)
			if okD and type(du) == "table" then
				targetUps = du; simIdx = nil; modeIdx = nil
				for k, v in pairs(du) do
					if isGelasSimTable(v) then simIdx = k; simRef = v
					elseif isGelasModeStr(v) then modeIdx = k end
				end
			end
		end
		if not simIdx or not modeIdx then return false end
		for k, v in pairs(targetUps) do
			if type(v) == "number" then
				if math.abs(v - nowClk) < 36000 and v > 5 and (not cdIdx or math.abs(v - nowClk) < math.abs(targetUps[cdIdx] - nowClk)) then
					-- Cooldown v_u_219 adalah timestamp os.clock() (dekat dengan nowClk)
					if math.abs(v - nowClk) < 600 then cdIdx = k end
				end
				if v >= 40 and v <= 340 and math.abs(v - nowClk) > 2 then
					xIdx = k
				elseif v >= 1 and v <= 19 and math.floor(v) == v then
					table.insert(intNums, k)
				end
			end
		end
		table.sort(intNums)
		-- Di v_u_429 (dump_GelasBolaApp:1878): v_u_216 (t1) selalu muncul lebih awal daripada v_u_217 (t2)
		if #intNums >= 1 then t1Idx = intNums[1] end
		if #intNums >= 2 then t2Idx = intNums[2] end

		gl.readerFn = targetFn
		gl.appDropFn = dropFnRef or targetFn
		gl.appState = simRef
		gl.upSim = simIdx; gl.upMode = modeIdx; gl.upT1 = t1Idx; gl.upT2 = t2Idx; gl.upCd = cdIdx; gl.upX = xIdx
		F.pushModLog(gl, "Terhubung ke GelasBolaApp (Live Sim + Native Drop siap)!", UI.gelasLogLbl)
		return true
	end

	-- 1. Jalur tercepat: AttributeChangedSignal("GelasBolaUji") milik GelasBolaApp
	local getConns = (type(getconnections) == "function") and getconnections or nil
	if getConns and S.LocalPlayer then
		local okC, conns = pcall(getConns, S.LocalPlayer:GetAttributeChangedSignal("GelasBolaUji"))
		if okC and type(conns) == "table" then
			for _, cn in ipairs(conns) do
				if cn and type(cn.Function) == "function" and inspectFn(cn.Function) then return true end
			end
		end
		-- 2. Jalur cadangan: Sentuh.InputBegan di PlayerGui.HpGui
		local pg = S.LocalPlayer:FindFirstChild("PlayerGui")
		local hpGui = pg and pg:FindFirstChild("HpGui")
		local layar = hpGui and hpGui:FindFirstChild("HP") and hpGui.HP:FindFirstChild("Layar")
		local gb = layar and (layar:FindFirstChild("GelasBola") or (layar:FindFirstChild("AppGelasBola") and layar.AppGelasBola:FindFirstChild("GelasBola")))
		local sentuh = gb and gb:FindFirstChild("Sentuh")
		if sentuh then
			local okS, sConns = pcall(getConns, sentuh.InputBegan)
			if okS and type(sConns) == "table" then
				for _, cn in ipairs(sConns) do
					if cn and type(cn.Function) == "function" and inspectFn(cn.Function) then return true end
				end
			end
		end
	end

	-- 3. Jalur terakhir: scan getgc(false) khusus fungsi v_u_429 (punya sim + mode + GelasBolaData)
	local getgcFn = (type(getgc) == "function") and getgc or nil
	if getgcFn then
		local okG, fns = pcall(getgcFn, false)
		if okG and type(fns) == "table" then
			for i = 1, #fns do
				local fn = fns[i]
				if type(fn) == "function" then
					local okU, ups = pcall(getupAll, fn)
					if okU and type(ups) == "table" then
						local hSim, hMode, hData = false, false, false
						for _, v in pairs(ups) do
							if isGelasSimTable(v) then hSim = true
							elseif isGelasModeStr(v) then hMode = true
							elseif type(v) == "table" and type(rawget(v, "BOLA")) == "table" and type(rawget(v, "MUNCUL")) == "table" then hData = true end
						end
						if hSim and hMode and hData and inspectFn(fn) then return true end
					end
				end
			end
		end
	end
	return false
end

-- Baca tipe bola jatuh saat ini langsung dari GUI BolaPenjatuh:GetAttribute("t") (100% akurat & kebal geser upvalue!)
local function readLiveDropperGui()
	local pg = S.LocalPlayer and S.LocalPlayer:FindFirstChild("PlayerGui")
	local hpGui = pg and pg:FindFirstChild("HpGui")
	local hp = hpGui and hpGui:FindFirstChild("HP")
	local layar = hp and hp:FindFirstChild("Layar")
	if not hp or not hp.Visible or not layar then return false, nil end
	local gb = layar:FindFirstChild("GelasBola")
	local appGB = layar:FindFirstChild("AppGelasBola")
	local active = (gb ~= nil and gb.Visible) or (appGB ~= nil and appGB.Visible)
	local root = gb or (appGB and appGB:FindFirstChild("GelasBola"))
	local dunia = root and root:FindFirstChild("Dunia")
	local bp = dunia and dunia:FindFirstChild("BolaPenjatuh")
	local tAttr = bp and tonumber(bp:GetAttribute("t")) or nil
	return active, tAttr
end

-- Simulasi Raycast Fisika Suika (GelasBolaFisika): cari kolom X terbaik -> Merge warna sama + Chain Combo + Anti-Tumpuk!
function F.chooseBestGelasDropX(sim, curT, nextT)
	local _, r, curTier = F.getGelasBallInfo(curT)
	local xMin = (tonumber(sim.xMin) or 80) + r
	local xMaks = (tonumber(sim.xMaks) or 280) - r
	if type(sim.batasX) == "function" then
		local okB, bx1, bx2 = pcall(sim.batasX, sim, curT)
		if okB and tonumber(bx1) and tonumber(bx2) then xMin, xMaks = bx1, bx2 end
	end
	if xMaks <= xMin then return (xMin + xMaks) * 0.5, "TENGAH" end

	local yDasar = 528 - 6 -- Y_DASAR - TEBAL
	local yBibir = tonumber(sim.yBibir) or 220
	local yJatuh = tonumber(sim.yJatuh) or (yBibir - 90)
	local sGelas = tonumber(sim.sGelas) or 0.66
	local xTengah = 180
	local wMulut = 142 * sGelas - 6
	local wDasar = 110 * sGelas - 6

	-- Kumpulkan daftar bola aktif di dalam gelas
	local balls = {}
	local bigSideBias = 0
	for _, b in ipairs(sim.bola or {}) do
		if type(b) == "table" and not b.mati and tonumber(b.x) and tonumber(b.y) and tonumber(b.t) then
			local _, br, bt = F.getGelasBallInfo(b.t)
			local rad = tonumber(b.r) or br
			table.insert(balls, { x = b.x, y = b.y, r = rad, t = b.t, tier = bt })
			if b.t >= 4 then bigSideBias += (b.x - xTengah) * b.t end
		end
	end

	-- Bangun daftar kandidat X: 33 kolom merata + titik tengah & pinggir semua bola aktif (prioritas bola warna sama)
	local cands = {}
	local N_GRID = 33
	for i = 0, N_GRID - 1 do
		table.insert(cands, xMin + (xMaks - xMin) * (i / (N_GRID - 1)))
	end
	for _, b in ipairs(balls) do
		table.insert(cands, math.clamp(b.x, xMin, xMaks))
		if b.t == curT or math.abs(b.t - curT) == 1 then
			local off = (r + b.r) * 0.62
			table.insert(cands, math.clamp(b.x - off, xMin, xMaks))
			table.insert(cands, math.clamp(b.x + off, xMin, xMaks))
		end
	end

	-- Cek apakah titik (mx, my) hasil merge memicu chain combo ke bola tier berikutnya (curT+1, curT+2)
	local function chainBonusAt(mx, my, baseT)
		local bonus = 0
		local nt1 = baseT + 1
		local _, r1 = F.getGelasBallInfo(nt1)
		for _, b2 in ipairs(balls) do
			if b2.t == nt1 then
				local d = math.sqrt((mx - b2.x) ^ 2 + (my - b2.y) ^ 2)
				if d <= (r1 + b2.r + 20) then
					bonus = math.max(bonus, 520 + nt1 * 80)
					-- Cek chain tingkat-2 (curT+2)
					local nt2 = nt1 + 1
					local _, r2 = F.getGelasBallInfo(nt2)
					local m2x, m2y = (mx + b2.x) * 0.5, (my + b2.y) * 0.5
					for _, b3 in ipairs(balls) do
						if b3.t == nt2 and math.sqrt((m2x - b3.x) ^ 2 + (m2y - b3.y) ^ 2) <= (r2 + b3.r + 24) then
							bonus += 260 + nt2 * 50
							break
						end
					end
				end
			end
		end
		return bonus
	end

	local bestX = (xMin + xMaks) * 0.5
	local bestScore = -1e12
	local bestPlan = "LEMBAH AMAN"

	for _, cx in ipairs(cands) do
		-- 1. Anti-meluap keras: jangan pernah jatuhkan di tempat terhalang!
		local blocked = false
		if type(sim.penghalang) == "function" then
			local okP, blk = pcall(sim.penghalang, sim, curT, cx)
			if okP and blk ~= nil then blocked = true end
		end
		if not blocked then
			-- 2. Hitung tinggi jatuh sebenarnya (landY) terhadap lantai, dinding miring gelas, dan semua bola!
			local landY = yDasar - r
			local hitBall = nil
			-- Batas dinding trapesium gelas (semakin ke bawah semakin menyempit)
			local distCenter = math.abs(cx - xTengah)
			if distCenter > (wDasar - r) and wMulut > wDasar then
				local frac = math.clamp((wMulut - (distCenter + r)) / (wMulut - wDasar), 0, 1)
				local wallY = yBibir + frac * (yDasar - yBibir)
				if wallY < landY then landY = wallY end
			end
			for _, b in ipairs(balls) do
				local dx = cx - b.x
				local sumR = r + b.r
				if math.abs(dx) < sumR then
					local cy = b.y - math.sqrt(math.max(0, sumR * sumR - dx * dx))
					if cy < landY then
						landY = cy
						hitBall = b
					end
				end
			end

			-- 3. Evaluasi skor taktis Suika
			local sc = (landY - yBibir) * 1.85 -- Semakin dalam/rendah di gelas, semakin aman!
			local plan = "LEMBAH AMAN"

			-- Penalti keras bila mendekati bibir gelas (anti kalah meluap)
			local marginTop = (landY - r) - yBibir
			if marginTop < 60 then
				sc -= (60 - marginTop) * 22
			end

			local merged = false
			-- A. MERGE LANGSUNG (mendarat langsung di atas bola warna/tier SAMA!)
			if hitBall and hitBall.t == curT then
				merged = true
				local cb = chainBonusAt((cx + hitBall.x) * 0.5, (landY + hitBall.y) * 0.5, curT)
				sc += 1250 + curTier * 110 + cb - math.abs(cx - hitBall.x) * 1.6
				plan = cb > 0 and "COMBO CHAIN!" or "MERGE LANGSUNG!"
			else
				-- B. MERGE SENTUH SAMPING (saat mendarat langsung menyentuh bola warna SAMA)
				for _, b in ipairs(balls) do
					if b.t == curT then
						local d = math.sqrt((cx - b.x) ^ 2 + (landY - b.y) ^ 2)
						if d <= (r + b.r + 6.5) then
							merged = true
							local cb = chainBonusAt((cx + b.x) * 0.5, (landY + b.y) * 0.5, curT)
							sc += 1120 + curTier * 100 + cb
							plan = cb > 0 and "COMBO SAMPING!" or "MERGE SAMPING!"
							break
						end
					end
				end
			end

			-- C. ROLL-MERGE (mendarat miring di bola lain lalu menggelinding menuju bola warna SAMA!)
			if not merged and hitBall then
				local rollDir = (cx >= hitBall.x) and 1 or -1
				for _, b in ipairs(balls) do
					if b.t == curT and (b.x - cx) * rollDir > 0 and math.abs(b.x - cx) <= (r + b.r + 36) and b.y >= landY - 10 then
						sc += 420 + curTier * 45
						plan = "GULING MERGE"
						break
					end
				end
			end

			-- D. DEKAT TIER SEBELAHAN (+1 / -1 agar mudah memicu chain combo)
			if not merged then
				local bestAdj = 0
				for _, b in ipairs(balls) do
					local diff = math.abs(b.t - curT)
					if diff == 1 then
						local d = math.sqrt((cx - b.x) ^ 2 + (landY - b.y) ^ 2)
						if d <= (r + b.r + 18) then
							bestAdj = math.max(bestAdj, (b.t == curT + 1) and 220 or 150)
						end
					end
				end
				if bestAdj > 0 then
					sc += bestAdj
					if plan == "LEMBAH AMAN" then plan = "SUSUN TIER" end
				end
			end

			-- E. ANTI-KUBUR BOLA KECIL (jangan menindih bola lebih kecil dengan bola lebih besar!)
			if not merged then
				if hitBall and hitBall.t < curT then
					sc -= 360 + (curT - hitBall.t) * 65
				end
				for _, b in ipairs(balls) do
					if b.t < curT and b.y > landY and math.abs(cx - b.x) < (r + b.r * 0.72) then
						sc -= 150
					end
				end
			end

			-- F. SINERGI BOLA BERIKUTNYA (nextT == curT -> taruh di tempat terbuka agar drop selanjutnya langsung merge)
			if not merged and nextT == curT and marginTop > 80 then
				sc += 110
			end

			-- G. PIRAMIDA MONOTONIK (dorong bola besar ke satu sisi dominan agar gelas rapi)
			if bigSideBias ~= 0 then
				local preferRight = bigSideBias > 0
				local normX = (cx - xTengah) / math.max(1, (xMaks - xMin) * 0.5)
				if curT >= 4 then
					sc += (preferRight and normX or -normX) * 28
				else
					sc += (preferRight and -normX or normX) * 14
				end
			end

			if sc > bestScore then
				bestScore = sc
				bestX = cx
				bestPlan = plan
			end
		end
	end
	return bestX, bestPlan
end

function F.stepAutoGelasBola(now)
	local gl = ST.gelas
	if not C.autoGelasBola then return end
	if (now - gl.lastStep) < 0.14 then return end
	gl.lastStep = now

	local isOpen, guiCurT = readLiveDropperGui()
	if not isOpen then
		gl.status = "Buka HP > aplikasi Gelas Bola dulu!"
		return
	end

	-- Bind ke closure asli GelasBolaApp bila belum terhubung
	if not gl.readerFn and (now - gl.lastScan) >= 1.2 then
		gl.lastScan = now
		F.bindGelasBolaApp()
	end

	local getupVal = (type(debug) == "table" and type(debug.getupvalue) == "function" and debug.getupvalue) or getupvalue
	local setupVal = (type(debug) == "table" and type(debug.setupvalue) == "function" and debug.setupvalue) or setupvalue

	local sim, mode, curT, nextT, cd = nil, nil, guiCurT, nil, nil
	if gl.readerFn and getupVal then
		if gl.upSim then local ok, v = pcall(getupVal, gl.readerFn, gl.upSim); if ok and isGelasSimTable(v) then sim = v end end
		if gl.upMode then local ok, v = pcall(getupVal, gl.readerFn, gl.upMode); if ok and type(v) == "string" then mode = v end end
		if not curT and gl.upT1 then local ok, v = pcall(getupVal, gl.readerFn, gl.upT1); if ok and tonumber(v) then curT = tonumber(v) end end
		if gl.upT2 then local ok, v = pcall(getupVal, gl.readerFn, gl.upT2); if ok and tonumber(v) then nextT = tonumber(v) end end
		if gl.upCd then local ok, v = pcall(getupVal, gl.readerFn, gl.upCd); if ok and tonumber(v) then cd = tonumber(v) end end
	end
	if sim then gl.appState = sim else sim = gl.appState end
	if mode then gl.lastMode = mode end
	if curT then gl.curT = curT end
	if nextT then gl.nextT = nextT end

	-- Tangani popup Robux "LANJUT?" (tawar) -> tolak otomatis agar AMAN 0 Robux & klaim hadiah Rp!
	if mode == "tawar" then
		if (now - gl.lastStartTry) >= 0.8 then
			gl.lastStartTry = now
			pcall(function() S.LocalPlayer:SetAttribute("GelasBolaUji", "tolak") end)
			gl.status = "Menolak lanjut Robux -> klaim hadiah Rp..."
		end
		return
	end

	-- Auto klik MAIN / LANJUTKAN / ULANG saat di layar awal atau selesai
	if mode == "awal" or mode == "selesai" or (sim and sim.selesai) then
		if C.gelasAutoLanjut and (now - gl.lastStartTry) >= 1.8 then
			gl.lastStartTry = now
			pcall(function() S.LocalPlayer:SetAttribute("GelasBolaUji", "mulai") end)
			gl.status = "Auto mulai ronde Gelas Bola..."
			F.pushModLog(gl, "Auto mulai/lanjut ronde Gelas Bola", UI.gelasLogLbl)
		else
			gl.status = ("Menunggu ronde (%s) • Skor: %s"):format(tostring(mode or "selesai"), F.formatScoreDot(tonumber(sim and sim.skor) or 0))
		end
		return
	end

	if mode and mode ~= "main" then
		gl.status = "Status Gelas Bola: " .. tostring(mode)
		return
	end
	if not sim then
		gl.status = "Menyambungkan fisika GelasBolaApp..."
		return
	end

	-- Tunggu cooldown drop asli (JEDA_JATUH = 0.55s) + tunggu bola tenang sebentar agar raycast akurat
	if cd and now < (cd + 0.03) then return end
	if (now - gl.lastDrop) < 0.60 then return end

	local maxSpdSq = 0
	for _, b in ipairs(sim.bola or {}) do
		if type(b) == "table" and not b.mati then
			local sp2 = (tonumber(b.vx) or 0) ^ 2 + (tonumber(b.vy) or 0) ^ 2
			if sp2 > maxSpdSq then maxSpdSq = sp2 end
		end
	end
	if maxSpdSq > (280 * 280) and (now - gl.lastDrop) < 1.15 then
		gl.status = "Menunggu bola stabil sebelum bidik..."
		return
	end

	local dropT = curT or gl.curT or 1
	local bestX, plan = F.chooseBestGelasDropX(sim, dropT, nextT or gl.nextT)
	gl.lastAimX = bestX
	gl.lastPlan = plan

	local prevNomor = tonumber(sim.nomor) or 0
	-- Jalur 1 (Resmi Native GelasBolaApp): GelasBolaUji = "jatuh:<X>" (set v_u_218 + panggil v_u_429 langsung!)
	pcall(function()
		S.LocalPlayer:SetAttribute("GelasBolaUji", ("jatuh:%.2f"):format(bestX))
	end)
	-- Jalur 2 (Fallback langsung): jika sim.nomor tidak bertambah (mis. attribute belum memicu), panggil v_u_429 langsung
	if (tonumber(sim.nomor) or 0) == prevNomor and gl.appDropFn then
		if setupVal and gl.upX then pcall(setupVal, gl.appDropFn, gl.upX, bestX) end
		pcall(gl.appDropFn)
	end

	local bName = F.getGelasBallInfo(dropT)
	gl.lastDrop = now
	if (tonumber(sim.nomor) or 0) > prevNomor then
		gl.drops += 1
		gl.status = ("%s -> %s (X=%.0f) • Skor %s"):format(bName, plan, bestX, F.formatScoreDot(tonumber(sim.skor) or 0))
		if plan:find("MERGE") or plan:find("COMBO") or (gl.drops % 5 == 0) then
			F.pushModLog(gl, ("#%d %s -> %s (X=%.0f | Skor %s)"):format(gl.drops, bName, plan, bestX, F.formatScoreDot(tonumber(sim.skor) or 0)), UI.gelasLogLbl)
		end
	else
		gl.status = ("Bidik %s X=%.0f (%s)"):format(bName, bestX, plan)
	end
end

-- === 9. MONITOR REBIRTH & BUFF SEGAR RUMAH ===
function F.getRebirthAndBuffInfo()
	local lp = S.LocalPlayer
	local cfg = getModuleCached(ST.rebirth, "cfgMod", "Config")
	local rb = lp and tonumber(lp:GetAttribute("Rebirth")) or 0
	local rbFree = lp and tonumber(lp:GetAttribute("RebirthGratis")) or 0
	local bonusSultan = lp and lp:GetAttribute("BonusSultan")
	local uang = lp and tonumber(lp:GetAttribute("Uang")) or 0
	local tutup = lp and tonumber(lp:GetAttribute("Tutup")) or 0
	local harga = (cfg and type(cfg.hargaRebirth) == "function" and select(2, pcall(cfg.hargaRebirth, rb))) or 0
	local isMax = (cfg and type(cfg.rebirthMaks) == "function" and select(2, pcall(cfg.rebirthMaks, rb))) == true
	local multNow = (cfg and type(cfg.bonusRebirth) == "function" and select(2, pcall(cfg.bonusRebirth, rb, bonusSultan))) or 1
	local multNext = (cfg and type(cfg.bonusRebirth) == "function" and select(2, pcall(cfg.bonusRebirth, rb + 1, bonusSultan))) or multNow
	local buffMult = lp and tonumber(lp:GetAttribute("BuffSegar")) or 1
	local buffEnd = lp and tonumber(lp:GetAttribute("BuffSegarSampai")) or 0
	local buffLeft = math.max(0, buffEnd - workspace:GetServerTimeNow())
	return {
		rb = rb, rbFree = rbFree, uang = uang, tutup = tutup, harga = tonumber(harga) or 0,
		isMax = isMax, multNow = tonumber(multNow) or 1, multNext = tonumber(multNext) or 1,
		buffMult = buffMult, buffLeft = buffLeft,
	}
end

------------------- UI HELPERS, LIVE THEME (DARK/LIGHT BLUE-CYAN) & FONT ENGINE -------------------
local LEGACY_CODE_BG   = Color3.fromRGB(22, 34, 60)
local LEGACY_CODE_TEXT = Color3.fromRGB(195, 225, 255)

local function matchThemeKey(col)
	if typeof(col) ~= "Color3" then return nil end
	if col == LEGACY_CODE_BG then return "CodeBg" end
	if col == LEGACY_CODE_TEXT then return "CodeText" end
	for k, v in pairs(T) do
		if v == col then return k end
	end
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
				else
					o[k] = v
				end
			elseif k == "Font" then
				local role = fontRoleOf(v)
				o.Font = fp[role] or v
				table.insert(UI.fontNodes, { obj = o, role = role })
			else
				o[k] = v
			end
		end
	end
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
	local p = { BackgroundColor3 = T.Card, BackgroundTransparency = (C.uiTheme == "light") and 0.04 or 0.08, BorderSizePixel = 0, Parent = parent }
	if props then for k, v in pairs(props) do p[k] = v end end
	local f = New("Frame", p, {
		New("UICorner", { CornerRadius = UDim.new(0, 12) }),
		New("UIStroke", { Thickness = 1.2, Color = T.Stroke, Transparency = (C.uiTheme == "light") and 0.42 or 0.45 }),
	})
	New("UIGradient", {
		Rotation = 135,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(226, 246, 255)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.0), NumberSequenceKeypoint.new(1, 0.06) }),
		Parent = f,
	})
	return f
end

-- Struktur Website-Style 12 Tab Utama + Sub-Tab Bar
local NAV_SPEC = {
	{ id = "flop",    label = "FLOP",       subs = { { id = "market", label = "Pasar & Analisa" }, { id = "auto", label = "Auto-Trade" }, { id = "micin", label = "FLOP X (Micin)" }, { id = "dompet", label = "Dompet & Riwayat" } } },
	{ id = "ngamen",  label = "NGAMEN",     subs = { { id = "ngamen", label = "Auto Ngamen" }, { id = "ngamen_list", label = "Playlist & Papan Skor" } } },
	{ id = "badut",   label = "BADUT",      subs = { { id = "badut", label = "Auto Badut" }, { id = "badut_list", label = "Playlist & Top 10 Ahli" } } },
	{ id = "semir",   label = "SEMIR",      subs = { { id = "semir", label = "Auto Semir" }, { id = "semir_info", label = "Alat & Statistik" } } },
	{ id = "amplop",  label = "AMPLOP",     subs = { { id = "amplop", label = "Auto Amplop Event" }, { id = "amplop_log", label = "Radar & Riwayat" } } },
	{ id = "karier",  label = "KARIER",     subs = { { id = "karier", label = "Karier Manager" }, { id = "karier_klaim", label = "Klaim LV 2-20" } } },
	{ id = "misi",    label = "MISI",       subs = { { id = "misi", label = "Auto Klaim Misi" }, { id = "misi_info", label = "Status Harian" } } },
	{ id = "rongsok", label = "RONGSOK",    subs = { { id = "rongsok", label = "Auto Mulung + Setor" }, { id = "rongsok_info", label = "Karung & Radar" } } },
	{ id = "tas",     label = "BUFF TAS",   subs = { { id = "tas", label = "Auto Buff Tas" }, { id = "tas_upg", label = "Jimat & Upgrade" } } },
	{ id = "gelas",   label = "GELAS BOLA", subs = { { id = "gelas", label = "Auto Gelas Bola" }, { id = "gelas_info", label = "Skor & Fisika" } } },
	{ id = "rebirth", label = "REBIRTH",    subs = { { id = "rebirth", label = "Monitor Rebirth" }, { id = "rebirth_buff", label = "Buff Segar Rumah" } } },
	{ id = "config",  label = "PENGATURAN", subs = { { id = "config_theme", label = "Tema & Font" }, { id = "config", label = "Sistem & Sync" } } },
}

local function findMainOfSub(subId)
	for _, tab in ipairs(NAV_SPEC) do
		for _, sub in ipairs(tab.subs) do
			if sub.id == subId then return tab end
		end
	end
	return NAV_SPEC[1]
end

function F.paintNavBars()
	for _, tab in ipairs(NAV_SPEC) do
		local b = UI.mainNavBtns[tab.id]
		if b and b.Parent then
			local on = (ST.activeMainTab == tab.id)
			b.BackgroundColor3 = on and T.Lime or T.Card
			b.BackgroundTransparency = on and 0.04 or ((C.uiTheme == "light") and 0.12 or 0.28)
			b.TextColor3 = on and T.Ink or T.Text
		end
	end
	for sid, b in pairs(UI.subNavBtns) do
		if b and b.Parent then
			local on = (ST.activePage == sid)
			b.BackgroundColor3 = on and T.CardSoft or T.Glass
			b.BackgroundTransparency = on and 0.05 or 0.45
			b.TextColor3 = on and T.Lime or T.Muted
			local ind = b:FindFirstChild("SubLine")
			if ind then ind.Visible = on; ind.BackgroundColor3 = T.Lime end
		end
	end
end

function F.applyTheme(themeId)
	local tid = (themeId == "light") and "light" or "dark"
	C.uiTheme = tid
	local pal = THEMES[tid] or THEMES.dark
	for k, v in pairs(pal) do T[k] = v end
	-- Re-paint seluruh node terdaftar (aman anti-crash, pruning otomatis)
	local aliveNodes = {}
	for i = 1, #UI.themeNodes do
		local nd = UI.themeNodes[i]
		if nd.obj and nd.obj.Parent then
			local col = T[nd.key]
			if col then pcall(function() nd.obj[nd.prop] = col end) end
			table.insert(aliveNodes, nd)
		end
	end
	UI.themeNodes = aliveNodes
	if UI.mainWin and UI.mainWin.Parent then
		UI.mainWin.BackgroundColor3 = T.BgDeep
		UI.mainWin.BackgroundTransparency = (tid == "light") and 0.04 or C.glassAlpha
	end
	if UI.btnThemeToggle and UI.btnThemeToggle.Parent then
		UI.btnThemeToggle.Text = (tid == "light") and "DARK" or "LIGHT"
		UI.btnThemeToggle.BackgroundColor3 = T.CardSoft
		UI.btnThemeToggle.TextColor3 = T.Lime
	end
	for tk, b in pairs(UI.themeBtns) do
		if b and b.Parent then
			local on = (tid == tk)
			b.BackgroundColor3 = on and T.Lime or T.CardSoft
			b.TextColor3 = on and T.Ink or T.Text
		end
	end
	F.saveConfig()
	F.paintNavBars()
	pcall(F.syncControls)
	pcall(F.updateOrderPreview)
	if F.isGuiAlive() then
		pcall(F.refreshAllUI, true)
		if ST.activePage == "market" then
			pcall(F.drawChart, ST.selectedAsset, ST.hargaMap[ST.selectedAsset])
		end
	end
end

function F.applyFont(fontId)
	local fid = FONT_PRESETS[fontId] and fontId or "fredoka"
	C.uiFont = fid
	local fp = FONT_PRESETS[fid]
	local aliveFonts = {}
	for i = 1, #UI.fontNodes do
		local nd = UI.fontNodes[i]
		if nd.obj and nd.obj.Parent then
			local f = fp[nd.role] or fp.regular
			pcall(function() nd.obj.Font = f end)
			table.insert(aliveFonts, nd)
		end
	end
	UI.fontNodes = aliveFonts
	for fk, b in pairs(UI.fontBtns) do
		if b and b.Parent then
			local on = (fid == fk)
			b.BackgroundColor3 = on and T.Lime or T.CardSoft
			b.TextColor3 = on and T.Ink or T.Text
		end
	end
	F.saveConfig()
end

function F.rebuildSubBar(mainTab)
	if not UI.subNavRow or not UI.subNavRow.Parent then return end
	for _, ch in ipairs(UI.subNavRow:GetChildren()) do
		if ch:IsA("TextButton") then ch:Destroy() end
	end
	UI.subNavBtns = {}
	for i, sub in ipairs(mainTab.subs) do
		local b = New("TextButton", {
			LayoutOrder = i, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = T.Glass, BackgroundTransparency = 0.45, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Muted,
			Text = sub.label, ZIndex = 6, Parent = UI.subNavRow,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 7) }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
			New("Frame", { Name = "SubLine", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.7, 0, 0, 2), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Visible = false }),
		})
		bindClick(b, function() F.switchPage(sub.id) end)
		UI.subNavBtns[sub.id] = b
	end
end

function F.switchPage(id)
	local mainTab = findMainOfSub(id)
	local changedMain = (ST.activeMainTab ~= mainTab.id)
	ST.activeMainTab = mainTab.id
	ST.activeSubTab  = id
	ST.activePage    = id

	if changedMain or next(UI.subNavBtns) == nil then
		F.rebuildSubBar(mainTab)
	end
	for k, pg in pairs(UI.pages) do pg.Visible = (k == id) end

	-- Tampilkan KPI Strip FLOP hanya di dalam tab FLOP agar tab lain mendapat ruang penuh!
	local showKpi = (mainTab.id == "flop")
	if UI.kpiStrip and UI.kpiStrip.Parent then UI.kpiStrip.Visible = showKpi end
	if UI.pHost and UI.pHost.Parent then
		UI.pHost.Position = UDim2.fromOffset(12, showKpi and 166 or 106)
		UI.pHost.Size = UDim2.new(1, -24, 1, showKpi and -174 or -114)
	end
	F.paintNavBars()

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
		elseif id == "ngamen" or id == "ngamen_list" then
			pcall(F.renderNgamenTab, true)
		elseif F.renderHubTab then
			pcall(F.renderHubTab, id, true)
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
	if UI.badutPlaylistModeBtn and UI.badutPlaylistModeBtn.Parent then
		local isLoop = (C.badutPlaylistMode == "loop")
		UI.badutPlaylistModeBtn.Text = isLoop and "LOOP 1" or "URUT"
		UI.badutPlaylistModeBtn.BackgroundColor3 = isLoop and T.Amber or T.Purple
		UI.badutPlaylistModeBtn.TextColor3 = isLoop and T.Ink or Color3.new(1, 1, 1)
	end
	for tk, b in pairs(UI.themeBtns) do
		if b and b.Parent then
			local on = (C.uiTheme == tk)
			b.BackgroundColor3 = on and T.Lime or T.CardSoft
			b.TextColor3 = on and T.Ink or T.Text
		end
	end
	for fk, b in pairs(UI.fontBtns) do
		if b and b.Parent then
			local on = (C.uiFont == fk)
			b.BackgroundColor3 = on and T.Lime or T.CardSoft
			b.TextColor3 = on and T.Ink or T.Text
		end
	end
	if UI.paperBadge then UI.paperBadge.Visible = C.paperTrade end
	if UI.stopLossRow and UI.stopLossRow.Parent then
		UI.stopLossRow.Visible = not C.noSellAtLoss
	end
	if UI.topUpAmtRow and UI.topUpAmtRow.Parent then
		UI.topUpAmtRow.Visible = C.autoTopUp
	end
	if UI.groupDescLbl and UI.groupDescLbl.Parent then
		local gMap = {
			cepat  = "Fokus 6 aset gerak cepat (HIGH RISK): SNDL, EAGL, GRNG, NEKO, TRMN, YCHT",
			kripto = "Hanya 5 aset Kripto (GRNG, KRDS, RCH, SNDL, ANGK)",
			saham  = "Hanya Saham lokal & Global (tanpa Kripto & Valas USD)",
			semua  = "Semua 18 aset aktif (Kripto + Saham + Global, tanpa Valas USD)",
		}
		UI.groupDescLbl.Text = gMap[C.assetGroup] or gMap.semua
	end
	if UI.sizeDescLbl and UI.sizeDescLbl.Parent then
		UI.sizeDescLbl.Text = C.sizingMode == "agentic"
			and "Otomatis: 10-28% tunai sesuai Skor Sniper V2 & Tier (anti all-in 1 koin)"
			or ("Manual: selalu pakai %d%% tunai FLOP setiap kali beli"):format(math.clamp(math.floor(C.orderPct or 25), 5, 100))
	end
	if UI.autoRuleLbl and UI.autoRuleLbl.Parent then
		local modalTxt = C.sizingMode == "agentic" and "Otomatis (10-28%)" or ("Manual " .. tostring(C.orderPct or 25) .. "%")
		local minRpTxt = (C.minProfitRp or 0) > 0 and (" / >=" .. F.formatRpBox(C.minProfitRp)) or ""
		local slotTxt  = (C.maxPositions or 0) > 0 and ("Max " .. tostring(C.maxPositions) .. " Slot") or "Semua 18 Slot"
		local slTxt    = C.noSellAtLoss and "Anti-Minus ON" or ("StopLoss -" .. tostring(C.stopLossPct or 7) .. "%")
		UI.autoRuleLbl.Text = ("ATURAN AKTIF (Fisika V2 0ms): Sniper Dasar <=25%% + Wajib +10m Hijau • Modal: %s • Panen: >=%d%%%s (Unlimited saat NAIK) • %s • %s"):format(
			modalTxt, tonumber(C.takeProfitPct) or 8, minRpTxt, slTxt, slotTxt
		)
	end
end

function F.applyStyle(key)
	local s = STYLES[key]
	if not s then return end
	C.stylePreset   = key
	if C.sizingMode == "manual" then C.orderPct = s.orderPct end
	C.takeProfitPct = s.takeProfitPct
	C.stopLossPct   = s.stopLossPct
	C.maxPositions  = s.maxPositions
	F.saveConfig(); F.syncControls()
	F.pushLog(("Gaya main -> %s (Panen >=%d%%, Max %d Slot)"):format(s.label, s.takeProfitPct, s.maxPositions))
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

	local chartCard = New("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 106), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0, ClipsDescendants = true, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.78 }) })
	UI.chartCanvas = New("Frame", { Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -16, 1, -30), BackgroundTransparency = 1, ClipsDescendants = true, Parent = chartCard })
	UI.chartHiLbl  = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(0.56, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Tertinggi: - | Terendah: -", Parent = chartCard })
	UI.chartLegLbl = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Size = UDim2.new(0.44, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Cyan, Text = "Biru=Normal • Kuning=Modal", Parent = chartCard })
	UI.chartLoLbl  = New("TextLabel", { Position = UDim2.new(0, 8, 1, -13), Size = UDim2.new(1, -16, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "12j (49 titik)", Parent = chartCard })

	local posGrid = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	UI.posLbl = New("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Punya kamu: -", Parent = posGrid })

	local aiBox = New("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 148), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.14, BorderSizePixel = 0, Parent = detScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIStroke", { Thickness = 1, Color = T.Cyan, Transparency = 0.6 }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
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

	addSwitch("SMART AUTO-TRADE (SNIPER DASAR V2)", "Hanya beli di titik terendah <=25% saat +10m hijau & mulai mantul", "autoTrade", T.Lime, function(on)
		if on then
			F.pushLog("Bot aktif -> scan Sniper Dasar V2 sekarang...")
			task.spawn(function() F.runAutoTrade(true); if ST.alive then F.refreshAllUI() end end)
		end
	end)
	addSwitch("ANTI-JUAL MINUS (WAJIB UNTUNG)", "Dilarang auto-jual saat rugi — tahan sampai hijau!", "noSellAtLoss", T.Green, function()
		F.syncControls()
	end)
	addSwitch("MODE LATIHAN (SIMULASI 5T)", "Coba strategi pakai uang simulasi (tidak menyentuh saldo asli)", "paperTrade", T.Amber, function(on)
		ST.sessionStartNet = nil
		if on then F.loadPaper() else task.spawn(F.refreshAkun) end
		F.syncControls(); F.refreshAllUI()
	end)

	ord += 1
	UI.btnRunNow = New("TextButton", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.Green, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink, Text = "SCAN & BELI/JUAL SEKARANG (TANPA TUNGGU 60D)", Parent = sc }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })

	-- Ringkasan 1 Baris Aturan Aktif (menggantikan tombol pajangan yang membingungkan)
	ord += 1
	UI.autoRuleLbl = New("TextLabel", {
		LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.2,
		BorderSizePixel = 0, Font = Enum.Font.GothamSemibold, TextSize = 9, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		TextColor3 = T.Cyan, Text = "ATURAN AKTIF (Fisika V2 0ms): Sniper Dasar <=25% + Wajib +10m Hijau", Parent = sc,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	-- 1. Target Aset (4 tombol + keterangan langsung di bawahnya)
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "1. TARGET ASET YANG DIBELI BOT:", Parent = sc })
	ord += 1
	local gRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = gRow })
	for _, gd in ipairs({ { id = "cepat", lbl = "6 Aset Liar" }, { id = "kripto", lbl = "Kripto" }, { id = "saham", lbl = "Saham/Global" }, { id = "semua", lbl = "Semua" } }) do
		local b = New("TextButton", { Size = UDim2.new(0.25, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = gd.lbl, Parent = gRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() C.assetGroup = gd.id; F.saveConfig(); F.syncControls(); F.refreshAllUI() end)
		UI.groupBtns[gd.id] = b
	end
	ord += 1
	UI.groupDescLbl = New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Fokus 6 aset gerak cepat (HIGH RISK): SNDL, EAGL, GRNG, NEKO, TRMN, YCHT", TextTruncate = Enum.TextTruncate.AtEnd, Parent = sc })

	-- Preset Gaya Cepat (3 tombol)
	ord += 1
	local sRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = sRow })
	for _, sk in ipairs({ "aman", "seimbang", "sultan" }) do
		local b = New("TextButton", { Size = UDim2.new(1 / 3, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = "Gaya: " .. STYLES[sk].label, Parent = sRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.applyStyle(sk) end)
		UI.styleBtns[sk] = b
	end

	-- 2. Modal Beli (1 baris bersih, tanpa kotak custom redundan!)
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Purple, Text = "2. MODAL PER BELI:", Parent = sc })
	ord += 1
	local szRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), Parent = szRow })
	for _, sd in ipairs({ { id = "agentic", lbl = "Otomatis", w = 0.28 }, { id = "15", lbl = "15%", w = 0.18 }, { id = "25", lbl = "25%", w = 0.18 }, { id = "50", lbl = "50%", w = 0.18 }, { id = "100", lbl = "100%", w = 0.18 } }) do
		local b = New("TextButton", { Size = UDim2.new(sd.w, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Text, Text = sd.lbl, Parent = szRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function()
			if sd.id == "agentic" then
				C.sizingMode = "agentic"
				F.pushLog("Modal Beli -> Otomatis (Agentic 10-28% sesuai Skor V2)")
			else
				C.sizingMode = "manual"
				C.orderPct = tonumber(sd.id) or 25
				F.pushLog("Modal Beli -> Manual " .. C.orderPct .. "%")
			end
			F.saveConfig(); F.syncControls(); F.refreshAllUI()
		end)
		UI.sizeBtns[sd.id] = b
	end
	ord += 1
	UI.sizeDescLbl = New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Otomatis: 10-28% tunai sesuai Skor Sniper V2 & Tier (anti all-in)", TextTruncate = Enum.TextTruncate.AtEnd, Parent = sc })

	-- 3. Target Panen & Slot Sederhana (Hanya 3 Input Inti + Stop Loss muncul otomatis bila Anti-Minus MATI!)
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "3. TARGET PANEN & SLOT (Tahan saat NAIK, jual saat berbalik DROP):", Parent = sc })

	local function addRpBox(label, key)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(0.66, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local tb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.32, 0, 0, 20), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Lime, Text = F.formatRpBox(C[key]), ClearTextOnFocus = false, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		UI.rpBoxes[key] = tb
		tb.FocusLost:Connect(function()
			local v = F.parseRpInput(tb.Text)
			if v ~= nil then
				C[key] = math.clamp(v, 0, 1e16)
				tb.Text = F.formatRpBox(C[key])
				F.saveConfig(); F.syncControls()
				if UI.subTitleLbl and UI.subTitleLbl.Parent then
					local maxTxt = (C.maxProfitRp or 0) > 0 and F.formatRpBox(C.maxProfitRp) or "UNL"
					UI.subTitleLbl.Text = ("Refresh %02dd • Bot: %s • Target: %s-%s"):format(F.getSisaDetik(), C.autoTrade and "AKTIF" or "MATI", F.formatRpBox(C.minProfitRp), maxTxt)
				end
				F.pushLog(label .. " -> " .. (C[key] > 0 and F.formatRp(C[key]) or "Pakai % saja"))
			else
				tb.Text = F.formatRpBox(C[key])
			end
		end)
		return row
	end
	local function addNum(label, key, lo, hi)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = sc })
		New("TextLabel", { Size = UDim2.new(0.66, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = label, Parent = row })
		local tb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.32, 0, 0, 20), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Cyan, Text = tostring(C[key]), ClearTextOnFocus = false, Parent = row }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		UI.numBoxes[key] = tb
		tb.FocusLost:Connect(function()
			local n = tonumber(tb.Text)
			if n then
				C[key] = math.clamp(n, lo, hi); tb.Text = tostring(C[key])
				F.saveConfig(); F.syncControls()
			else
				tb.Text = tostring(C[key])
			end
		end)
		return row
	end

	addNum("Mulai Panen Untung (%)", "takeProfitPct", 2, 200)
	addRpBox("Min Untung Rp (opsional, 0=pakai %)", "minProfitRp")
	addNum("Maksimal Slot Aset (0 = Semua 18)", "maxPositions", 0, 18)
	UI.stopLossRow = addNum("Batas Rugi / Stop Loss (%)", "stopLossPct", 2, 60)
	UI.stopLossRow.Visible = not C.noSellAtLoss

	addSwitch("SEROK ANJLOK MODAL RATA2 (AVG-DOWN)", "Beli lagi saat aset milikmu turun >=13% & mulai mantul", "allowDca", T.Purple)
	addSwitch("AUTO-ROTASI ASET MACET (>15 mnt)", "Jual aset datar yang sudah hijau & pindah ke dasar baru", "autoRotateStale", T.Cyan)
	addSwitch("AUTO-TOPUP DARI DOMPET", "Isi saldo FLOP otomatis jika habis", "autoTopUp", T.Cyan, function()
		F.syncControls()
	end)
	UI.topUpAmtRow = addRpBox("Nominal sekali Auto-TopUp (cth 500M)", "autoTopUpAmountRp")
	UI.topUpAmtRow.Visible = C.autoTopUp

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

function F.buildNgamenPage(pNgamen, pNgamenList)
	-- SUBTAB 1 (pNgamen): Kontrol Auto Ngamen + Akurasi Custom + Live Monitor & Log
	local leftCard = makeGlassCard(pNgamen, { Size = UDim2.new(0.54, -5, 1, 0) })
	local sc = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = leftCard }, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local ord = 0
	local function addNgSwitch(title, sub, key, colOn, onChange)
		ord += 1
		local row = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = sc }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		New("TextLabel", { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -72, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title, Parent = row })
		New("TextLabel", { Position = UDim2.fromOffset(8, 17), Size = UDim2.new(1, -72, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = sub, Parent = row })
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
			F.notify("Auto Ngamen v7.0", "AKTIF! Engine: " .. tostring(ST.ngamen.engineLabel), 4)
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
	addNgSwitch("AUTO MULAI & AUTO PLAYLIST LAGU", "Otomatis mulai ngamen + lanjut lagu sesuai playlist di Sub-Tab 2", "autoNgamenGuiTap", T.Amber)
	addNgSwitch("ANTI-HIDE UI SAAT NGAMEN / BADUT", "Jaga menu & dock tetap muncul di atas layar saat lagu berjalan", "ngamenKeepGui", T.Purple, function()
		F.protectGuiFromOsu()
	end)

	-- PERSEN AKURASI TIMING: Quick 100% & 92% + Input Custom Manual
	ord += 1
	New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "PERSEN AKURASI TIMING (QUICK 100% / 92% ATAU CUSTOM %):", Parent = sc })
	ord += 1
	local accRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = sc })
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
		if v then F.setNgamenAccuracy(v) else UI.ngamenAccBox.Text = tostring(C.ngamenAccuracyPct or 100) end
	end
	bindClick(btnSetAcc, applyAccBox)
	UI.ngamenAccBox.FocusLost:Connect(function() applyAccBox() end)

	ord += 1
	UI.ngamenAccInfoLbl = New("TextLabel", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "Target: 100% -> Native SS Engine (100% PAS • Full Combo)", Parent = sc })

	ord += 1
	local ngActRow = New("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = sc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = ngActRow })
	local btnNgScan = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "SCAN ENGINE OSU", Parent = ngActRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	local btnNgToList = New("TextButton", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.Purple, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = Color3.new(1, 1, 1), Text = "BUKA PLAYLIST & TOP 10 >", Parent = ngActRow }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	bindClick(btnNgScan, function()
		local st = F.findNgamenSession(true)
		F.protectGuiFromOsu()
		pcall(F.renderNgamenTab, true)
		F.notify("Auto Ngamen v7.0", st and ("Terhubung: " .. tostring(st.l and st.l.judul or "Lagu")) or ("Engine: " .. tostring(ST.ngamen.engineLabel)), 3)
	end)
	bindClick(btnNgToList, function() F.switchPage("ngamen_list") end)

	-- Kanan Subtab 1: Monitor Live & Log Ngamen lega
	local rightCard = makeGlassCard(pNgamen, { Position = UDim2.new(0.54, 5, 0, 0), Size = UDim2.new(0.46, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "MONITOR AUTO NGAMEN LIVE", Parent = rightCard })
	UI.ngamenStatusLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 28), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = T.Cyan,
		Text = "Status: MATI (aktifkan switch di kiri)", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	UI.ngamenStatsLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 58), Size = UDim2.new(1, -20, 0, 66), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.15, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText,
		Text = "Lagu   : -\nProgres: 0/0 | PAS 0 OKE 0 MISS 0\nCombo  : x0 | Skor: 0 | Uang: Rp0", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	UI.ngamenLogLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 130), Size = UDim2.new(1, -20, 1, -138), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.15, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText,
		Text = "Log Auto Ngamen v7.0 siap.", Parent = rightCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })

	-- SUBTAB 2 (pNgamenList): Playlist Lagu Full-Height (kiri) + Papan Skor Top 10 Full-Height (kanan)
	local plHost = pNgamenList or pNgamen
	local plCard = makeGlassCard(plHost, { Size = UDim2.new(0.52, -5, 1, 0) })
	local plHead = New("Frame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1, Parent = plCard })
	UI.ngamenPlaylistHdrLbl = New("TextLabel", { Size = UDim2.new(0.42, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "PLAYLIST LAGU (0 dipilih)", Parent = plHead })
	local plBtns = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, Parent = plHead })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), Parent = plBtns })
	local btnPlAll = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Lime, Text = "SEMUA", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	local btnPlClr = New("TextButton", { Size = UDim2.fromOffset(44, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Red, Text = "RESET", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	UI.ngamenPlaylistModeBtn = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.Purple, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = Color3.new(1, 1, 1), Text = "URUT", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(btnPlAll, function()
		local songs = F.getOsuSongList()
		local pl = {}
		for _, lg in ipairs(songs) do if F.isSongAllowed(lg) then table.insert(pl, tonumber(lg.id)) end end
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
	UI.ngamenSongListBox = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 1, -40), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = plCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local lbCard = makeGlassCard(plHost, { Position = UDim2.new(0.52, 5, 0, 0), Size = UDim2.new(0.48, -5, 1, 0) })
	UI.ngamenBoardTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -148, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "PAPAN SKOR: -", Parent = lbCard })
	local lbBtns = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5), Size = UDim2.fromOffset(138, 20), BackgroundTransparency = 1, Parent = lbCard })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), Parent = lbBtns })
	for _, bm in ipairs({ { id = "semua", lbl = "ALL" }, { id = "musim", lbl = "SEASON" } }) do
		local b = New("TextButton", { Size = UDim2.fromOffset(bm.id == "semua" and 32 or 46, 19), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Text, Text = bm.lbl, Parent = lbBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		bindClick(b, function() C.ngamenBoardMode = bm.id; F.saveConfig(); F.syncControls(); pcall(F.renderNgamenTab, true) end)
		UI.ngamenBoardBtns[bm.id] = b
	end
	local btnPlaySong = New("TextButton", { Size = UDim2.fromOffset(52, 19), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Ink, Text = "KEJAR!", Parent = lbBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(btnPlaySong, function()
		local sid = ST.ngamen.selectedSongId or ST.ngamen.lastSongId
		if sid then F.playOsuSongNow(sid) else F.notify("Auto Ngamen", "Pilih lagu di Playlist kiri dulu!", 3) end
	end)
	UI.ngamenBoardGapLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "Rekor: BELUM MAIN | Target #10: - | #1: -", Parent = lbCard })
	UI.ngamenBoardScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 1, -52), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Amber, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = lbCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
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
			local isLight = (C.uiTheme == "light")
			row.frame.BackgroundColor3 = isSel and (isLight and Color3.fromRGB(186, 226, 250) or Color3.fromRGB(40, 74, 118)) or T.CardSoft
			row.frame.BackgroundTransparency = isSel and 0.10 or 0.44
			row.chk.BackgroundColor3 = not allowed and (isLight and Color3.fromRGB(254, 215, 215) or Color3.fromRGB(55, 36, 48)) or (inPl and T.Lime or T.Card)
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
					local isLightB = (C.uiTheme == "light")
					br.frame.BackgroundColor3 = isMe and (isLightB and Color3.fromRGB(209, 250, 229) or Color3.fromRGB(28, 76, 56)) or (i <= 3 and (isLightB and Color3.fromRGB(254, 243, 199) or Color3.fromRGB(64, 54, 28)) or T.CardSoft)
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

------------------- HUB PAGES v7.0 (TEMA/FONT + 9 MODUL AUTO) -------------------
function F.hubMakeDual(page, leftTitle, leftColor, rightTitle, rightColor, split)
	local sp = split or 0.48
	local lCard = makeGlassCard(page, { Size = UDim2.new(sp, -5, 1, 0) })
	local lSc = New("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = leftColor or T.Lime,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = lCard,
	}, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	New("TextLabel", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = leftColor or T.Lime, Text = leftTitle, Parent = lSc })

	local rCard = makeGlassCard(page, { Position = UDim2.new(sp, 5, 0, 0), Size = UDim2.new(1 - sp, -5, 1, 0) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rightColor or T.Cyan, Text = rightTitle, Parent = rCard })
	return lSc, rCard
end

function F.hubAddSwitch(parent, order, title, desc, key, onChange)
	local box = New("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.28, BorderSizePixel = 0, Parent = parent }, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	New("TextLabel", { Position = UDim2.fromOffset(9, 4), Size = UDim2.new(1, -76, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = title, Parent = box })
	New("TextLabel", { Position = UDim2.fromOffset(9, 19), Size = UDim2.new(1, -76, 0, 19), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = desc, Parent = box })
	local btn = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(58, 22), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, Parent = box }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function paint()
		btn.BackgroundColor3 = C[key] and T.Lime or T.Card
		btn.TextColor3 = C[key] and T.Ink or T.Muted
		btn.Text = C[key] and "AKTIF" or "MATI"
	end
	paint()
	UI.toggles[key] = paint
	bindClick(btn, function()
		C[key] = not C[key]; paint(); F.saveConfig()
		if onChange then pcall(onChange, C[key]) end
	end)
	return btn
end

function F.hubAddBtn(parent, order, text, bg, tc, fn)
	local b = New("TextButton", {
		LayoutOrder = order, Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = bg or T.Lime, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = tc or T.Ink, Text = text, Parent = parent,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	bindClick(b, fn)
	return b
end

function F.hubMakeMonitor(rCard, initStatus, initStats, initLog)
	local stLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = initStatus, Parent = rCard })
	local statLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 0, 68), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.14, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = initStats, Parent = rCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	local logLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 130), Size = UDim2.new(1, -20, 1, -138), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.14, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = initLog, Parent = rCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
	return stLbl, statLbl, logLbl
end

function F.buildThemeFontPage(page)
	local lSc, rCard = F.hubMakeDual(page, "TEMA WARNA (BLUE-CYAN SOFT)", T.Lime, "PILIH FONT & PREVIEW KONTRAS", T.Cyan, 0.48)
	New("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Pilih mode Gelap atau Terang Blue-Cyan Soft. Seluruh teks, tombol & log otomatis ber-kontras tinggi (anti tertimbun warna latar).", Parent = lSc })

	local tRow = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = lSc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tRow })
	for _, td in ipairs({
		{ id = "dark",  lbl = "DARK BLUE-CYAN\nNyaman Malam • Kontras Tinggi" },
		{ id = "light", lbl = "LIGHT BLUE-CYAN\nCerah Soft • Teks Navy Tajam" },
	}) do
		local b = New("TextButton", {
			Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 9, TextWrapped = true, TextColor3 = T.Text, Text = td.lbl, Parent = tRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 9) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.55 }) })
		bindClick(b, function() F.applyTheme(td.id) end)
		UI.themeBtns[td.id] = b
	end

	New("TextLabel", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "CEPAT ATUR BLUR KACA BELAKANG:", Parent = lSc })
	local bRow = New("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = lSc })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = bRow })
	for _, bv in ipairs({ 0, 4, 8, 14 }) do
		local b = New("TextButton", { Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = "Blur " .. bv, Parent = bRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function()
			C.glassBlur = bv
			if UI.blur then UI.blur.Size = bv; UI.blur.Enabled = ST.panelVisible and bv > 0 end
			if UI.cfgBlurBox then UI.cfgBlurBox.Text = tostring(bv) end
			F.saveConfig()
		end)
	end
	F.hubAddBtn(lSc, 6, "BUKA PENGATURAN SISTEM & SYNC ->", T.CardSoft, T.Cyan, function() F.switchPage("config") end)

	-- Kanan: 6 Preset Font + Live Preview Kontras
	local fGrid = New("Frame", { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 74), BackgroundTransparency = 1, Parent = rCard })
	New("UIGridLayout", { CellSize = UDim2.new(0.333, -4, 0, 32), CellPadding = UDim2.fromOffset(5, 5), Parent = fGrid })
	for _, fk in ipairs({ "fredoka", "gotham", "nunito", "ubuntu", "source", "code" }) do
		local fp = FONT_PRESETS[fk]
		local fb = New("TextButton", {
			BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10,
			TextColor3 = T.Text, Text = fp.label, Parent = fGrid,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
		fb.Font = fp.bold
		bindClick(fb, function() F.applyFont(fk) end)
		UI.fontBtns[fk] = fb
	end

	local prev = New("Frame", { Position = UDim2.fromOffset(10, 112), Size = UDim2.new(1, -20, 1, -120), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.10, BorderSizePixel = 0, Parent = rCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 9) }), New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.55 }),
	})
	New("TextLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "AXAHUB v7.0 — PREVIEW TEMA & FONT", Parent = prev })
	New("TextLabel", { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 32), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Teks utama dijamin selalu terbaca tajam di atas kartu Dark maupun Light Blue-Cyan Soft.", Parent = prev })
	New("TextLabel", { Position = UDim2.fromOffset(10, 66), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Subteks / Keterangan: Kontras terjaga (>= 4.5:1)", Parent = prev })
	New("TextLabel", { Position = UDim2.fromOffset(10, 86), Size = UDim2.fromOffset(120, 22), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "TOMBOL AKSEN", Parent = prev }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	New("TextLabel", { Position = UDim2.fromOffset(10, 114), Size = UDim2.new(1, -20, 1, -122), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "[LOG] 10:15 • Semua 12 tab & 9 engine sinkron 100%.\n[TIP] Klik tombol LIGHT / DARK di pojok kanan atas kapan saja!", Parent = prev })
end

function F.buildBadutPages(pMain, pList)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO BADUT (NATIVE BOT + HEBOH x2)", T.Lime, "MONITOR AUTO BADUT", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN AUTO BADUT", "Nyalakan native jalanBot (4 jalur / Mode Gampang) 100% Full Combo.", "autoBadut", function(on)
		if not on then pcall(F.releaseBadut); ST.badut.status = "MATI" else pcall(F.protectGuiFromOsu); ST.badut.status = "Aktif — menunggu panggung Badut..." end
		pcall(F.renderHubTab, "badut", true)
	end)
	F.hubAddSwitch(lSc, 3, "AUTO HEBOH (SKOR x2)", "Otomatis picu nyalakanHeboh saat energi >= 50% untuk skor 2x lipat.", "badutAutoHeboh")
	F.hubAddSwitch(lSc, 4, "AUTO WHAMMY (GOYANG TAHAN)", "Otomatis goyang saat note panjang (tahan) agar energi Heboh cepat penuh.", "badutAutoWhammy")
	F.hubAddSwitch(lSc, 5, "AUTO MULAI & ULANG PLAYLIST", "Otomatis mulai lagu dari Playlist Badut & lanjut otomatis setelah hasil.", "badutAutoStart")
	F.hubAddSwitch(lSc, 6, "ANTI-HIDE UI SAAT MAIN", "Whitelist GUI dari matikanHud() BadutUI & NgamenOsuUI.", "ngamenKeepGui", function(on)
		if on then pcall(F.protectGuiFromOsu) end
	end)
	F.hubAddBtn(lSc, 7, "BUKA PLAYLIST & TOP 10 AHLI ->", T.Amber, T.Ink, function() F.switchPage("badut_list") end)

	UI.badutStatusLbl, UI.badutStatsLbl, UI.badutLogLbl = F.hubMakeMonitor(rCard, "Status: MATI", "Lagu  : -\nMode  : -\nSkor  : 0 | Kombo x0 | Heboh: 0%", "Log Auto Badut v7.0 siap.")

	-- SUBTAB 2: Playlist Lagu Badut + Top 10 Ahli
	local plCard = makeGlassCard(pList, { Size = UDim2.new(0.52, -5, 1, 0) })
	local plHead = New("Frame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1, Parent = plCard })
	UI.badutPlaylistHdrLbl = New("TextLabel", { Size = UDim2.new(0.45, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "PLAYLIST BADUT (0)", Parent = plHead })
	local plBtns = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1, Parent = plHead })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), Parent = plBtns })
	local bAll = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Lime, Text = "SEMUA", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	local bClr = New("TextButton", { Size = UDim2.fromOffset(44, 20), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Red, Text = "RESET", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	UI.badutPlaylistModeBtn = New("TextButton", { Size = UDim2.fromOffset(48, 20), BackgroundColor3 = T.Purple, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = Color3.new(1, 1, 1), Text = "URUT", Parent = plBtns }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(bAll, function()
		local pl = {}
		for _, lg in ipairs(F.getBadutSongList()) do table.insert(pl, tonumber(lg.id)) end
		C.badutPlaylist = pl; ST.badut.playlistCursor = 1; F.saveConfig()
		pcall(F.renderHubTab, "badut_list", true)
	end)
	bindClick(bClr, function()
		C.badutPlaylist = {}; ST.badut.playlistCursor = 1; F.saveConfig()
		pcall(F.renderHubTab, "badut_list", true)
	end)
	bindClick(UI.badutPlaylistModeBtn, function()
		C.badutPlaylistMode = (C.badutPlaylistMode == "loop") and "urut" or "loop"
		F.saveConfig(); F.syncControls()
	end)
	UI.badutSongListBox = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 1, -40), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = plCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local lbCard = makeGlassCard(pList, { Position = UDim2.new(0.52, 5, 0, 0), Size = UDim2.new(0.48, -5, 1, 0) })
	UI.badutBoardTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -76, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "TOP 10 AHLI: -", Parent = lbCard })
	local bKejar = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5), Size = UDim2.fromOffset(58, 19), BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 8, TextColor3 = T.Ink, Text = "KEJAR!", Parent = lbCard }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	bindClick(bKejar, function()
		local sid = ST.badut.selectedSongId or ST.badut.lastSongId
		if sid then F.playBadutSongNow(sid) else F.notify("Auto Badut", "Pilih lagu Badut di kiri dulu!", 3) end
	end)
	UI.badutBoardGapLbl = New("TextLabel", { Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 15), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "Rekor: BELUM MAIN | #10: - | #1: -", Parent = lbCard })
	UI.badutBoardScroll = New("ScrollingFrame", { Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 1, -52), BackgroundColor3 = T.BgDeep, BackgroundTransparency = 0.2, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Amber, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = lbCard }, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

function F.buildSemirPages(pMain, pInfo)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO SEMIR SEPATU (3 BINTANG 6/6)", T.Lime, "MONITOR AUTO SEMIR", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN AUTO SEMIR", "Otomatis Sikat (12x) -> Tahan Zona Hijau (76%) -> Gosok Kinclong (5.5/d).", "autoSemir", function(on)
		if not on then ST.semir.tahanStart = 0; ST.semir.status = "MATI" else ST.semir.status = "Aktif — menunggu pelanggan Semir..." end
		pcall(F.renderHubTab, "semir", true)
	end)
	F.hubAddSwitch(lSc, 3, "AUTO MULAI SEMIR (SIAGA)", "Otomatis panggil Semir:FireServer('mulai') jika belum sedang menyemir.", "semirAutoMulai")
	F.hubAddBtn(lSc, 4, "MULAI SEMIR SEKARANG", T.Cyan, T.Ink, function()
		local rem = getRemoteCached(ST.semir, "remote", "Semir")
		if rem then pcall(function() rem:FireServer("mulai") end); F.pushModLog(ST.semir, "Manual: Semir('mulai')", UI.semirLogLbl)
		else F.notify("Auto Semir", "Remotes.Semir tidak ditemukan!", 3) end
	end)
	UI.semirStatusLbl, UI.semirStatsLbl, UI.semirLogLbl = F.hubMakeMonitor(rCard, "Status: MATI", "Tahap   : -\nSelesai : 0 pelanggan (3 Bintang)\nAlat    : -", "Log Auto Semir v7.0 siap.")

	local iCard = makeGlassCard(pInfo, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "DAFTAR ALAT SEMIR & KALIBRASI 3 BINTANG (6/6)", Parent = iCard })
	UI.semirInfoLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -40), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memuat SemirData...", Parent = iCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildAmplopPages(pMain, pLog)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO AMPLOP EVENT (ADMIN ABUSE)", T.Lime, "MONITOR MAGNET AMPLOP", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN MAGNET AMPLOP", "Deteksi tag AmplopAbuse (prioritas JUMBO!) -> firetouchinterest + sedot.", "autoAmplop", function(on)
		if not on then ST.amplop.status = "MATI" else ST.amplop.status = "Siaga Event Admin Abuse..." end
		pcall(F.renderHubTab, "amplop", true)
	end)
	F.hubAddSwitch(lSc, 3, "KEMBALI KE POSISI SEMULA", "Otomatis kembalikan posisi karakter setelah semua amplop habis.", "amplopReturnPos")
	F.hubAddBtn(lSc, 4, "SEDOT AMPLOP SEKARANG (1x)", T.Amber, T.Ink, function()
		local prev = C.autoAmplop; C.autoAmplop = true; ST.amplop.lastStep = 0
		pcall(F.stepAutoAmplop); C.autoAmplop = prev
		pcall(F.renderHubTab, "amplop", true)
	end)
	UI.amplopStatusLbl, UI.amplopStatsLbl, UI.amplopLogLbl = F.hubMakeMonitor(rCard, "Status: MATI", "Aktif di Map : 0 Amplop (0 Jumbo)\nTerkumpul    : 0 (0 Jumbo)\nPosisi Balik : Tersimpan saat aktif", "Log Auto Amplop Event siap.")

	local r2 = makeGlassCard(pLog, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Amber, Text = "RADAR AMPLOP AKTIF (CollectionService: AmplopAbuse)", Parent = r2 })
	UI.amplopRadarLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -40), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Belum ada Amplop Event aktif di map.", Parent = r2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildKarierPages(pMain, pKlaim)
	local lSc, rCard = F.hubMakeDual(pMain, "KARIER MANAGER (1-KLIK PINDAH)", T.Lime, "STATUS 4 KARIER & LOG", T.Cyan, 0.48)
	New("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Pindah pekerjaan secara instan dari mana saja via Remotes.Kerja('pilih', job).", Parent = lSc })
	local jGrid = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1, Parent = lSc })
	New("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 30), CellPadding = UDim2.fromOffset(5, 5), Parent = jGrid })
	for _, job in ipairs({ "Pengemis", "Pengamen", "Semir", "Badut" }) do
		local b = New("TextButton", { BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = "PILIH: " .. job:upper(), Parent = jGrid }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
		bindClick(b, function() F.switchJobNow(job); pcall(F.renderHubTab, "karier", true) end)
	end
	F.hubAddBtn(lSc, 4, "KLAIM SEMUA HADIAH LV 2-20 SEKARANG", T.Lime, T.Ink, function()
		task.spawn(function() F.claimAllKarierRewards(true); if ST.alive then pcall(F.renderHubTab, ST.activePage, true) end end)
	end)
	F.hubAddBtn(lSc, 5, "BUKA TAB AUTO KLAIM LV 2-20 ->", T.CardSoft, T.Cyan, function() F.switchPage("karier_klaim") end)

	UI.karierStatusLbl, UI.karierBoardLbl, UI.karierLogLbl = F.hubMakeMonitor(rCard, "Status: Siap", "Memuat level 4 karier...", "Log Karier Manager siap.")

	local klCard = makeGlassCard(pKlaim, { Size = UDim2.fromScale(1, 1) })
	local klSc = New("ScrollingFrame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 90), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = klCard }, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	F.hubAddSwitch(klSc, 1, "AUTO KLAIM HADIAH KARIER LV 2-20", "Cek tiap 20 detik & otomatis klaim semua hadiah LV 2-20 yang terbuka.", "autoKlaimKarier")
	F.hubAddBtn(klSc, 2, "SCAN & KLAIM HADIAH SEKARANG", T.Lime, T.Ink, function()
		task.spawn(function() F.claimAllKarierRewards(true); if ST.alive then pcall(F.renderHubTab, "karier_klaim", true) end end)
	end)
	UI.karierKlaimLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 104), Size = UDim2.new(1, -24, 1, -112), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memuat daftar hadiah karier...", Parent = klCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildMisiPages(pMain, pInfo)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO KLAIM MISI HARIAN & LOGIN", T.Lime, "MONITOR KLAIM MISI", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN AUTO KLAIM MISI", "Cek otomatis tiap 15 detik: Misi Harian, Bonus 3/3, Login Streak & Grup.", "autoKlaimMisi")
	F.hubAddBtn(lSc, 3, "CEK & KLAIM SEMUA MISI SEKARANG", T.Lime, T.Ink, function()
		task.spawn(function() F.runClaimMisiNow(true); if ST.alive then pcall(F.renderHubTab, ST.activePage, true) end end)
	end)
	F.hubAddBtn(lSc, 4, "LIHAT DETAIL STATUS HARIAN ->", T.CardSoft, T.Cyan, function() F.switchPage("misi_info") end)

	UI.misiStatusLbl, UI.misiStatsLbl, UI.misiLogLbl = F.hubMakeMonitor(rCard, "Status: Siap", "Harian : -\nLogin  : -\nKlaim  : 0 hadiah", "Log Auto Klaim Misi siap.")

	local m2 = makeGlassCard(pInfo, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -150, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "DETAIL STATUS MISI HARIAN, LOGIN & GRUP", Parent = m2 })
	local bRef = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(126, 22), BackgroundColor3 = T.Cyan, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "REFRESH & KLAIM", Parent = m2 }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bindClick(bRef, function() task.spawn(function() F.runClaimMisiNow(true); if ST.alive then pcall(F.renderHubTab, "misi_info", true) end end) end)
	UI.misiDetailLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 1, -44), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Klik REFRESH & KLAIM untuk membaca snapshot Remotes.Misi('info').", Parent = m2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildRongsokPages(pMain, pInfo)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO MULUNG RONGSOK + SETOR", T.Lime, "MONITOR MULUNG RONGSOK", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN AUTO MULUNG RONGSOK", "Teleport & pungut sampah workspace.Rongsok via fireproximityprompt.", "autoRongsok", function(on)
		if not on then ST.rongsok.status = "MATI" else ST.rongsok.status = "Aktif — mencari rongsok..." end
		pcall(F.renderHubTab, "rongsok", true)
	end)
	F.hubAddSwitch(lSc, 3, "AUTO SETOR KE CAK PUL SAAT PENUH", "Otomatis pindah ke Cak Pul & setor ketika karung mencapai kapasitas maks.", "rongsokAutoSetor")
	F.hubAddBtn(lSc, 4, "SETOR KE CAK PUL SEKARANG", T.Amber, T.Ink, function()
		task.spawn(function() F.setorRongsokNow(); if ST.alive then pcall(F.renderHubTab, ST.activePage, true) end end)
	end)
	UI.rongsokStatusLbl, UI.rongsokStatsLbl, UI.rongsokLogLbl = F.hubMakeMonitor(rCard, "Status: MATI", "Karung : 0/0\nPungut : 0 item | Setor: 0x\nRadar  : 0 sampah aktif", "Log Auto Rongsok siap.")

	local r2 = makeGlassCard(pInfo, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "KARUNG & RADAR SAMPAH (workspace.Rongsok)", Parent = r2 })
	UI.rongsokRadarLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -40), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memindai workspace.Rongsok...", Parent = r2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildTasPages(pMain, pUpg)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO BUFF TAS & UPGRADE SKILL", T.Lime, "MONITOR TAS & UPGRADE", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AUTO AKTIFKAN AMPLOP 2x", "Otomatis pakai Amplop di Tas saat Buff Amplop belum aktif (cek tiap 12d).", "autoBuffAmplop")
	F.hubAddSwitch(lSc, 3, "AUTO BELI UPGRADE SKILL TREE", "Otomatis beli semua node Upgrade yang uang/tutup botolnya mencukupi.", "autoUpgrade")
	F.hubAddBtn(lSc, 4, "BELI SEMUA UPGRADE SEKARANG", T.Lime, T.Ink, function()
		task.spawn(function() F.buyAllUpgradesNow(true); if ST.alive then pcall(F.renderHubTab, ST.activePage, true) end end)
	end)
	F.hubAddBtn(lSc, 5, "BUKA JIMAT & DAFTAR UPGRADE ->", T.CardSoft, T.Cyan, function() F.switchPage("tas_upg") end)
	UI.tasStatusLbl, UI.tasStatsLbl, UI.tasLogLbl = F.hubMakeMonitor(rCard, "Status: Siap", "Amplop : 0 | Tutup Botol: 0\nUang   : Rp0\nAuto   : 0 amplop, 0 upgrade", "Log Auto Buff Tas & Upgrade siap.")

	local uSc, uRight = F.hubMakeDual(pUpg, "PAKAI JIMAT CEPAT (1-KLIK)", T.Amber, "STATUS SKILL TREE UPGRADE", T.Lime, 0.45)
	New("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Daftar Jimat dari atribut Tas kamu. Klik untuk mengaktifkan langsung via Remotes.Tas.", Parent = uSc })
	UI.tasJimatRow = New("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 180), BackgroundTransparency = 1, Parent = uSc }, { New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	UI.tasUpgLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 1, -38), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memuat UpgradeData...", Parent = uRight,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
end

function F.buildGelasPages(pMain, pInfo)
	local lSc, rCard = F.hubMakeDual(pMain, "AUTO GELAS BOLA (SUIKA SMART AI)", T.Lime, "MONITOR SUIKA MERGE AI", T.Cyan, 0.48)
	F.hubAddSwitch(lSc, 2, "AKTIFKAN AUTO GELAS BOLA", "Raycast fisika Suika: bidik bola warna sama + chain combo + anti-kubur.", "autoGelasBola", function(on)
		if not on then ST.gelas.status = "MATI" else ST.gelas.lastScan = 0; ST.gelas.status = "Aktif — menyambungkan GelasBolaApp..." end
		pcall(F.renderHubTab, "gelas", true)
	end)
	F.hubAddSwitch(lSc, 3, "AUTO MULAI & ULANG (0 ROBUX)", "Otomatis klik MAIN/ULANG & tolak popup lanjut Robux agar klaim Rp aman.", "gelasAutoLanjut")
	F.hubAddBtn(lSc, 4, "MULAI / LANJUTKAN RONDE SEKARANG", T.Cyan, T.Ink, function()
		pcall(function() S.LocalPlayer:SetAttribute("GelasBolaUji", "mulai") end)
		F.pushModLog(ST.gelas, "Manual: kirim perintah mulai GelasBola", UI.gelasLogLbl)
	end)
	New("TextLabel", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Cara pakai: Buka HP > Gelas Bola, lalu nyalakan switch di atas. AI memakai GelasBolaUji native + raycast dinding miring gelas.", Parent = lSc })
	UI.gelasStatusLbl, UI.gelasStatsLbl, UI.gelasLogLbl = F.hubMakeMonitor(rCard, "Status: MATI", "Bola   : - -> Berikut: -\nSkor   : 0 | Terbaik: 0\nAksi   : - | Drop: 0", "Log Auto Gelas Bola v7.1 siap.")

	local g2 = makeGlassCard(pInfo, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Lime, Text = "TELEMETRI FISIKA GELAS BOLA", Parent = g2 })
	UI.gelasInfoLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -40), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Buka aplikasi HP > Gelas Bola untuk melihat fisika bola live.", Parent = g2,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildRebirthPages(pMain, pBuff)
	local lSc, rCard = F.hubMakeDual(pMain, "MONITOR REBIRTH & AKSI AMAN", T.Lime, "DETAIL HARGA & MULTIPLIER", T.Amber, 0.46)
	New("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Rebirth TIDAK dijalankan otomatis agar uang tidak hilang tanpa sengaja. Gunakan tombol konfirmasi 2x klik di bawah bila siap.", Parent = lSc })
	local confirmTs = 0
	local rbBtn = nil
	rbBtn = F.hubAddBtn(lSc, 3, "REBIRTH SEKARANG (KLIK 2x)", T.Amber, T.Ink, function()
		local now = os.clock()
		if (now - confirmTs) > 4.0 then
			confirmTs = now
			if rbBtn then rbBtn.Text = "KLIK LAGI UTK KONFIRMASI!"; rbBtn.BackgroundColor3 = T.Red; rbBtn.TextColor3 = Color3.new(1, 1, 1) end
			task.delay(4.1, function()
				if rbBtn and rbBtn.Parent and (os.clock() - confirmTs) >= 4.0 then
					rbBtn.Text = "REBIRTH SEKARANG (KLIK 2x)"; rbBtn.BackgroundColor3 = T.Amber; rbBtn.TextColor3 = T.Ink
				end
			end)
			return
		end
		confirmTs = 0
		if rbBtn then rbBtn.Text = "REBIRTH SEKARANG (KLIK 2x)"; rbBtn.BackgroundColor3 = T.Amber; rbBtn.TextColor3 = T.Ink end
		task.spawn(function()
			local rem = getRemoteCached(ST.rebirth, "remote", "Rebirth")
			if not rem then F.notify("Rebirth", "Remotes.Rebirth tidak ditemukan!", 3); return end
			local ok, res = pcall(function() return rem:InvokeServer() end)
			F.notify("Rebirth", ok and ("Hasil: " .. tostring(res)) or ("Gagal: " .. tostring(res)), 4)
			if ST.alive then pcall(F.renderHubTab, "rebirth", true) end
		end)
	end)
	F.hubAddBtn(lSc, 4, "LIHAT BUFF SEGAR RUMAH ->", T.CardSoft, T.Cyan, function() F.switchPage("rebirth_buff") end)

	UI.rebirthMainLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 1, -38), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memuat data Rebirth...", Parent = rCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })

	local bCard = makeGlassCard(pBuff, { Size = UDim2.fromScale(1, 1) })
	New("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Cyan, Text = "MONITOR BUFF SEGAR RUMAH (TIMER LIVE)", Parent = bCard })
	UI.rebirthBuffLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -40), BackgroundColor3 = T.CodeBg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.CodeText, Text = "Memuat Buff Segar Rumah...", Parent = bCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 8) }), New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function F.buildAllHubPages()
	local steps = {
		{ "ThemeFont", function() F.buildThemeFontPage(UI.pages.config_theme) end },
		{ "Badut",     function() F.buildBadutPages(UI.pages.badut, UI.pages.badut_list) end },
		{ "Semir",     function() F.buildSemirPages(UI.pages.semir, UI.pages.semir_info) end },
		{ "Amplop",    function() F.buildAmplopPages(UI.pages.amplop, UI.pages.amplop_log) end },
		{ "Karier",    function() F.buildKarierPages(UI.pages.karier, UI.pages.karier_klaim) end },
		{ "Misi",      function() F.buildMisiPages(UI.pages.misi, UI.pages.misi_info) end },
		{ "Rongsok",   function() F.buildRongsokPages(UI.pages.rongsok, UI.pages.rongsok_info) end },
		{ "Tas",       function() F.buildTasPages(UI.pages.tas, UI.pages.tas_upg) end },
		{ "Gelas",     function() F.buildGelasPages(UI.pages.gelas, UI.pages.gelas_info) end },
		{ "Rebirth",   function() F.buildRebirthPages(UI.pages.rebirth, UI.pages.rebirth_buff) end },
	}
	for _, s in ipairs(steps) do
		local ok, err = pcall(s[2])
		if not ok then warn("[FlopAI] HubPage " .. s[1] .. " err:", err) end
	end
end

-- Renderer terpisah untuk Badut Playlist & Top 10 Ahli (Row Pooling)
function F.renderBadutList(force)
	local bd = ST.badut
	local now = os.clock()
	if not force and (now - bd.lastListRefresh) < 1.5 then return end
	bd.lastListRefresh = now
	local songs = F.getBadutSongList()
	if not bd.selectedSongId and #songs > 0 then bd.selectedSongId = tonumber(songs[1].id) end
	if UI.badutPlaylistHdrLbl and UI.badutPlaylistHdrLbl.Parent then
		UI.badutPlaylistHdrLbl.Text = ("PLAYLIST BADUT (%d/%d)"):format(type(C.badutPlaylist) == "table" and #C.badutPlaylist or 0, #songs)
	end
	local isLight = (C.uiTheme == "light")
	if UI.badutSongListBox and UI.badutSongListBox.Parent then
		for i, lg in ipairs(songs) do
			local row = UI.badutSongRows[i]
			if not row then
				local f = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = UI.badutSongListBox }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
				local chk = New("TextButton", { Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Card, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Muted, Text = "", Parent = f }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				local sel = New("TextButton", { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "", Parent = f })
				row = { frame = f, chk = chk, sel = sel, songId = nil }
				bindClick(chk, function()
					if not row.songId then return end
					F.toggleBadutPlaylist(row.songId); pcall(F.renderBadutList, true)
				end)
				bindClick(sel, function()
					if not row.songId then return end
					ST.badut.selectedSongId = row.songId; pcall(F.renderBadutList, true)
				end)
				UI.badutSongRows[i] = row
			end
			local sid = tonumber(lg.id)
			local inPl = F.isBadutSongInPlaylist(sid)
			local isSel = (tonumber(bd.selectedSongId) == sid)
			local myS, myH = F.getMyBadutRecord(sid)
			local rec = myS and (F.formatScoreDot(myS) .. (myH and (" " .. tostring(myH)) or "")) or "Belum"
			row.songId = sid; row.frame.Visible = true
			row.frame.BackgroundColor3 = isSel and (isLight and Color3.fromRGB(186, 226, 250) or Color3.fromRGB(40, 74, 118)) or T.CardSoft
			row.frame.BackgroundTransparency = isSel and 0.10 or 0.44
			row.chk.BackgroundColor3 = inPl and T.Lime or T.Card
			row.chk.TextColor3 = inPl and T.Ink or T.Muted
			row.chk.Text = inPl and "V" or ""
			row.sel.TextColor3 = isSel and T.Lime or T.Text
			row.sel.Text = ("%d. %s [%s] • %s"):format(i, tostring(lg.judul or sid), F.formatDurMMSS(lg.dur), rec)
		end
		for i = #songs + 1, #UI.badutSongRows do UI.badutSongRows[i].frame.Visible = false end
	end
	local selSong = nil
	for _, lg in ipairs(songs) do if tonumber(lg.id) == tonumber(bd.selectedSongId) then selSong = lg; break end end
	if UI.badutBoardTitleLbl and UI.badutBoardTitleLbl.Parent then
		UI.badutBoardTitleLbl.Text = "TOP 10 AHLI: " .. tostring(selSong and selSong.judul or "-")
		local entries, myRank = F.readBadutLeaderboard(selSong and selSong.id)
		local myS, myH = selSong and F.getMyBadutRecord(selSong.id) or nil, nil
		local top1 = entries[1] and (tonumber(entries[1].nilai or entries[1].skor) or 0) or 0
		local top10 = entries[math.min(10, #entries)] and (tonumber(entries[math.min(10, #entries)].nilai or entries[math.min(10, #entries)].skor) or 0) or 0
		if UI.badutBoardGapLbl then
			UI.badutBoardGapLbl.Text = ("Kamu: %s [%s] | #10: %s | #1: %s"):format(
				myS and (F.formatScoreDot(myS) .. (myH and (" " .. myH) or "")) or "BELUM MAIN",
				myRank and ("#" .. myRank) or "Belum Top 10",
				top10 > 0 and F.formatScoreDot(top10) or "-", top1 > 0 and F.formatScoreDot(top1) or "-"
			)
		end
		if UI.badutBoardScroll then
			local myUid = S.LocalPlayer and S.LocalPlayer.UserId
			local count = math.min(10, #entries)
			for i = 1, math.max(count, 1) do
				local br = UI.badutBoardRows[i]
				if not br then
					local rf = New("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = T.CardSoft, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = UI.badutBoardScroll }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) })
					local lft = New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.68, -6, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "", Parent = rf })
					local rgt = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0.32, -4, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Amber, Text = "", Parent = rf })
					br = { frame = rf, left = lft, right = rgt }; UI.badutBoardRows[i] = br
				end
				if count == 0 and i == 1 then
					br.frame.Visible = true; br.frame.BackgroundColor3 = T.CardSoft; br.left.TextColor3 = T.Muted
					br.left.Text = "Belum ada data PeringkatBadut untuk lagu ini."; br.right.Text = "-"
				else
					local e = entries[i]
					local isMe = myUid and (tonumber(e.uid or e.id) == myUid)
					br.frame.Visible = true
					br.frame.BackgroundColor3 = isMe and (isLight and Color3.fromRGB(209, 250, 229) or Color3.fromRGB(28, 76, 56)) or (i <= 3 and (isLight and Color3.fromRGB(254, 243, 199) or Color3.fromRGB(64, 54, 28)) or T.CardSoft)
					br.left.TextColor3 = isMe and T.Green or T.Text
					br.left.Text = ("#%d  %s%s"):format(i, tostring(e.nama or e.user or "Pemain"), isMe and " (KAMU)" or "")
					br.right.Text = F.formatScoreDot(tonumber(e.nilai or e.skor) or 0)
				end
			end
			for i = math.max(count, 1) + 1, #UI.badutBoardRows do UI.badutBoardRows[i].frame.Visible = false end
		end
	end
end

-- Renderer dinamis semua tab hub v7.0 (ringan: hanya render tab yang sedang dibuka!)
function F.renderHubTab(pageId, force)
	local lp = S.LocalPlayer
	if pageId == "badut" then
		local bd = ST.badut
		if UI.badutStatusLbl then UI.badutStatusLbl.Text = "Status: " .. tostring(C.autoBadut and bd.status or "MATI") end
		if UI.badutStatsLbl then
			local st = bd.session
			if st and type(st.lagu) == "table" then
				UI.badutStatsLbl.Text = ("Lagu  : %s\nSkor  : %s | Kombo x%d | Bot: %s\nHeboh : %.0f%% (%s) | Total Heboh: %dx"):format(
					tostring(st.lagu.judul or "-"), F.formatScoreDot(tonumber(st.skor) or 0), tonumber(st.kombo) or 0,
					st.bot and "NATIVE ON" or "Standby", (tonumber(st.energi) or 0) * 100, st.heboh and "AKTIF x2" or "Isi", bd.hebohCount
				)
			else
				UI.badutStatsLbl.Text = ("Mode    : %s | Heboh Auto: %s | Whammy: %s\nGampang : %d ketuk | Heboh Aktif: %dx\nRemote  : %s"):format(
					C.autoBadut and "AKTIF" or "MATI", C.badutAutoHeboh and "ON" or "OFF", C.badutAutoWhammy and "ON" or "OFF",
					bd.gampangHits, bd.hebohCount, getRemoteCached(bd, "remote", "Badut") and "SIAP" or "Belum"
				)
			end
		end
	elseif pageId == "badut_list" then
		F.renderBadutList(force)
	elseif pageId == "semir" or pageId == "semir_info" then
		local sm = ST.semir
		local lv = lp and tonumber(lp:GetAttribute("KerjaLv_Semir")) or 1
		local alat = lp and tostring(lp:GetAttribute("SemirPakai") or "Kain Lap") or "-"
		if UI.semirStatusLbl then UI.semirStatusLbl.Text = "Status: " .. tostring(C.autoSemir and sm.status or "MATI") end
		if UI.semirStatsLbl then
			local thp = sm.stateTbl and tostring(sm.stateTbl.tahap or "-") or "Idle"
			UI.semirStatsLbl.Text = ("Tahap   : %s | Pelanggan Selesai: %d\nKarier  : Semir LV %d | Alat: %s\nHook UI : Sikat=%s Tahan=%s Gosok=%s"):format(
				thp, sm.doneCount, lv, alat, sm.sikatFn and "OK" or "-", sm.tahanFn and "OK" or "-", sm.gosokFn and "OK" or "-"
			)
		end
		if pageId == "semir_info" and UI.semirInfoLbl then
			local sd = getModuleCached(sm, "data", "SemirData")
			local lines = { ("Karier Semir: LV %d | Alat Aktif: %s | Selesai Sesi: %d"):format(lv, alat, sm.doneCount), "Kalibrasi 3 Bintang (6/6): Sikat 12x @0.11d -> Tahan 1.15d (76.7%) -> Gosok @0.18d (5.5/d)", "" }
			if sd and type(sd.ALAT) == "table" then
				table.insert(lines, "Daftar Alat SemirData:")
				for _, a in ipairs(sd.ALAT) do
					table.insert(lines, ("• %s | Harga: %s | Bonus: %s"):format(tostring(a.nama or a.id), F.formatRp(tonumber(a.harga) or 0), tostring(a.bonus or a.kali or "-")))
				end
			else
				table.insert(lines, "SemirData belum dimuat di server/client.")
			end
			UI.semirInfoLbl.Text = table.concat(lines, "\n")
		end
	elseif pageId == "amplop" or pageId == "amplop_log" then
		local am = ST.amplop
		local okCS, cs = pcall(function() return game:GetService("CollectionService") end)
		local list = (okCS and cs and select(2, pcall(function() return cs:GetTagged("AmplopAbuse") end))) or {}
		local nAct, nJumbo = 0, 0
		local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local rLines = {}
		if type(list) == "table" then
			for _, p in ipairs(list) do
				if p and p.Parent and p:IsA("BasePart") then
					nAct += 1
					local jb = p:GetAttribute("Jumbo") == true
					if jb then nJumbo += 1 end
					if #rLines < 14 then
						local dist = hrp and math.floor((p.Position - hrp.Position).Magnitude) or 0
						table.insert(rLines, ("• %s (%dm)"):format(jb and "[JUMBO!]" or "Amplop", dist))
					end
				end
			end
		end
		if UI.amplopStatusLbl then UI.amplopStatusLbl.Text = "Status: " .. tostring(C.autoAmplop and am.status or "MATI") end
		if UI.amplopStatsLbl then UI.amplopStatsLbl.Text = ("Aktif di Map : %d Amplop (%d Jumbo)\nTerkumpul    : %d total (%d Jumbo)\nAuto Kembali : %s"):format(nAct, nJumbo, am.collected, am.jumbo, C.amplopReturnPos and "AKTIF" or "MATI") end
		if pageId == "amplop_log" and UI.amplopRadarLbl then
			UI.amplopRadarLbl.Text = #rLines > 0 and table.concat(rLines, "\n") or ("Tidak ada AmplopAbuse aktif di map saat ini.\nTotal disedot sesi ini: %d (%d Jumbo)"):format(am.collected, am.jumbo)
		end
	elseif pageId == "karier" or pageId == "karier_klaim" then
		local k = ST.karier
		if UI.karierStatusLbl then UI.karierStatusLbl.Text = "Status: " .. tostring(k.status) end
		local curJob = lp and tostring(lp:GetAttribute("Kerja") or "-") or "-"
		local lines, kLines = { "Pekerjaan Aktif: " .. curJob }, { "Status Klaim Hadiah LV 2-20 (Total diklaim sesi: " .. k.claimed .. "):" }
		local claimedMap = {}
		local rawK = lp and lp:GetAttribute("KerjaKlaim")
		if type(rawK) == "string" and rawK ~= "" then
			local ok, dec = pcall(function() return S.HttpService:JSONDecode(rawK) end)
			if ok and type(dec) == "table" then claimedMap = dec end
		end
		for _, job in ipairs({ "Pengemis", "Pengamen", "Semir", "Badut" }) do
			local lv = lp and tonumber(lp:GetAttribute("KerjaLv_" .. job)) or 1
			local xp = lp and tonumber(lp:GetAttribute("KerjaXp_" .. job)) or 0
			table.insert(lines, ("• %-9s : LV %2d | XP %s"):format(job, lv, F.formatScoreDot(xp)))
			local got = type(claimedMap[job]) == "table" and claimedMap[job] or {}
			local nGot = 0
			for _ in pairs(got) do nGot += 1 end
			table.insert(kLines, ("• %-9s : LV %2d | Sudah diklaim: %d hadiah"):format(job, lv, nGot))
		end
		if UI.karierBoardLbl then UI.karierBoardLbl.Text = table.concat(lines, "\n") end
		if UI.karierKlaimLbl then UI.karierKlaimLbl.Text = table.concat(kLines, "\n") end
	elseif pageId == "misi" or pageId == "misi_info" then
		local ms = ST.misi
		if UI.misiStatusLbl then UI.misiStatusLbl.Text = "Status: " .. tostring(ms.status) end
		local sn = ms.snap
		if UI.misiStatsLbl then
			local nDone, nTot = 0, 0
			if sn and type(sn.harian) == "table" then
				for _, m in ipairs(sn.harian) do nTot += 1; if (tonumber(m.progres) or 0) >= (tonumber(m.target) or 1) then nDone += 1 end end
			end
			UI.misiStatsLbl.Text = ("Misi Harian : %d/%d selesai | Auto: %s\nLogin Streak: Hari %s | Total Klaim: %d\nBonus Grup  : %s"):format(
				nDone, nTot, C.autoKlaimMisi and "AKTIF" or "MATI",
				tostring((sn and sn.login and sn.login.hari) or "-"), ms.claimed,
				(sn and sn.grup and sn.grup.sudah) and "Sudah" or "Cek/Siap"
			)
		end
		if pageId == "misi_info" and UI.misiDetailLbl then
			if not sn then
				UI.misiDetailLbl.Text = "Belum ada data snapshot Misi. Klik REFRESH & KLAIM di atas."
			else
				local dl = { "=== MISI HARIAN ===" }
				for i, m in ipairs(sn.harian or {}) do
					table.insert(dl, ("%d. %s : %d/%d [%s]"):format(i, tostring(m.judul or m.id or "Misi"), tonumber(m.progres) or 0, tonumber(m.target) or 0, m.sudah and "KLAIM" or "PROGRES"))
				end
				table.insert(dl, "")
				table.insert(dl, ("Bonus 3/3: %s | Login Hari-%s (%s) | Grup: %s"):format(
					(sn.bonus and sn.bonus.sudah) and "Sudah" or "Belum",
					tostring((sn.login and sn.login.hari) or "-"),
					(sn.login and sn.login.bisa) and "SIAP KLAIM!" or "Sudah/Tunggu",
					(sn.grup and sn.grup.sudah) and "Sudah" or "Belum"
				))
				UI.misiDetailLbl.Text = table.concat(dl, "\n")
			end
		end
	elseif pageId == "rongsok" or pageId == "rongsok_info" then
		local rg = ST.rongsok
		local isi = lp and tonumber(lp:GetAttribute("KarungIsi")) or 0
		local kap = lp and tonumber(lp:GetAttribute("KarungKapasitas")) or 10
		local folder = workspace:FindFirstChild("Rongsok")
		local items = folder and folder:GetChildren() or {}
		if UI.rongsokStatusLbl then UI.rongsokStatusLbl.Text = "Status: " .. tostring(C.autoRongsok and rg.status or "MATI") end
		if UI.rongsokStatsLbl then
			UI.rongsokStatsLbl.Text = ("Karung : %d / %d (Auto Setor: %s)\nPungut : %d item | Setor: %dx\nMap    : %d rongsok terdeteksi"):format(
				isi, kap, C.rongsokAutoSetor and "ON" or "OFF", rg.picked, rg.setors, #items
			)
		end
		if pageId == "rongsok_info" and UI.rongsokRadarLbl then
			local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			local rl = { ("Karung: %d / %d | Total Pungut: %d | Total Setor: %dx"):format(isi, kap, rg.picked, rg.setors), "" }
			for i = 1, math.min(12, #items) do
				local it = items[i]
				local pos = it:IsA("BasePart") and it.Position or (it:IsA("Model") and it:GetPivot().Position)
				local d = (hrp and pos) and math.floor((pos - hrp.Position).Magnitude) or 0
				table.insert(rl, ("• %s (%dm)"):format(it.Name, d))
			end
			if #items == 0 then table.insert(rl, "Belum ada sampah di workspace.Rongsok.") end
			UI.rongsokRadarLbl.Text = table.concat(rl, "\n")
		end
	elseif pageId == "tas" or pageId == "tas_upg" then
		local ts = ST.tas
		local amp = lp and tonumber(lp:GetAttribute("Amplop")) or 0
		local ampEnd = lp and tonumber(lp:GetAttribute("BuffAmplopSampai")) or 0
		local ampLeft = math.max(0, ampEnd - workspace:GetServerTimeNow())
		local tutup = lp and tonumber(lp:GetAttribute("Tutup")) or 0
		if UI.tasStatusLbl then UI.tasStatusLbl.Text = "Status: " .. tostring(ts.status) end
		if UI.tasStatsLbl then
			UI.tasStatsLbl.Text = ("Amplop Tas : %d | Buff 2x Sisa: %s\nTutup Botol: %s | Dompet: %s\nAuto Sesi  : %d amplop, %d upgrade"):format(
				amp, ampLeft > 0 and F.formatDurMMSS(ampLeft) or "Mati", F.formatScoreDot(tutup), F.formatRp(F.getWalletUang()), ts.amplopUsed, ts.upgBought
			)
		end
		if pageId == "tas_upg" then
			if UI.tasJimatRow then
				for _, ch in ipairs(UI.tasJimatRow:GetChildren()) do if ch:IsA("TextButton") or ch:IsA("TextLabel") then ch:Destroy() end end
				local rawJ = lp and lp:GetAttribute("Jimat")
				local jMap = {}
				if type(rawJ) == "string" and rawJ ~= "" then
					local ok, dec = pcall(function() return S.HttpService:JSONDecode(rawJ) end)
					if ok and type(dec) == "table" then jMap = dec end
				end
				local cnt = 0
				for jid, qty in pairs(jMap) do
					if (tonumber(qty) or 0) > 0 and cnt < 6 then
						cnt += 1
						local jb = New("TextButton", { LayoutOrder = cnt, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = T.Text, Text = ("PAKAI JIMAT: %s (x%d)"):format(tostring(jid), tonumber(qty) or 0), Parent = UI.tasJimatRow }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
						bindClick(jb, function() task.spawn(function() F.useJimatNow(jid); if ST.alive then pcall(F.renderHubTab, "tas_upg", true) end end) end)
					end
				end
				if cnt == 0 then
					New("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = T.Muted, Text = "Tidak ada stok Jimat di Tas saat ini.", Parent = UI.tasJimatRow })
				end
			end
			if UI.tasUpgLbl then
				local ud = getModuleCached(ts, "upgData", "UpgradeData")
				local owned = {}
				local rawU = lp and lp:GetAttribute("Upgrade")
				if type(rawU) == "string" and rawU ~= "" then
					local ok, dec = pcall(function() return S.HttpService:JSONDecode(rawU) end)
					if ok and type(dec) == "table" then owned = dec end
				end
				local ul = { ("Upgrade Dimiliki | Tutup: %s | Uang: %s"):format(F.formatScoreDot(tutup), F.formatRp(F.getWalletUang())), "" }
				if ud and type(ud.DAFTAR) == "table" then
					for _, node in ipairs(ud.DAFTAR) do
						local lvN = tonumber(owned[node.id]) or 0
						local maks = tonumber(node.maks) or 1
						table.insert(ul, ("• %-18s : %d/%d"):format(tostring(node.nama or node.id):sub(1, 18), lvN, maks))
					end
				else
					table.insert(ul, "UpgradeData belum termuat.")
				end
				UI.tasUpgLbl.Text = table.concat(ul, "\n")
			end
		end
	elseif pageId == "gelas" or pageId == "gelas_info" then
		local gl = ST.gelas
		local sim = gl.appState
		local rek = lp and tonumber(lp:GetAttribute("GelasBolaTerbaik") or lp:GetAttribute("GelasBolaRekor")) or 0
		local curName = F.getGelasBallInfo(gl.curT or 1)
		local nextName = F.getGelasBallInfo(gl.nextT or 1)
		local nBalls = (sim and type(sim.bola) == "table") and #sim.bola or 0
		if UI.gelasStatusLbl then UI.gelasStatusLbl.Text = "Status: " .. tostring(C.autoGelasBola and gl.status or "MATI") end
		if UI.gelasStatsLbl then
			UI.gelasStatsLbl.Text = ("Bola   : %s -> Berikut: %s | Mode: %s\nSkor   : %s | Terbaik: %s | Di Gelas: %d\nTarget : %s (X=%.0f) | Drop Sesi: %d"):format(
				curName, nextName, tostring(gl.lastMode or "-"),
				F.formatScoreDot(tonumber(sim and sim.skor) or 0), F.formatScoreDot(rek), nBalls,
				tostring(gl.lastPlan or "-"), tonumber(gl.lastAimX) or 180, gl.drops
			)
		end
		if pageId == "gelas_info" and UI.gelasInfoLbl then
			local maxT = 0
			local maxName = "-"
			if sim and type(sim.bola) == "table" then
				for _, b in ipairs(sim.bola) do
					local bt = tonumber(b.t) or 0
					if not b.mati and bt > maxT then maxT = bt; maxName = F.getGelasBallInfo(bt) end
				end
			end
			UI.gelasInfoLbl.Text = ("Engine GelasBolaApp : %s\nMode Ronde          : %s | Skala Gelas: %.2f\nSkor Live           : %s | Terbaik: %s\nBola Jatuh -> Next  : %s (#%d) -> %s (#%d)\nBola di Gelas       : %d (Terbesar: %s)\nStrategi Terakhir   : %s (X = %.1f)\nTotal Drop Sesi     : %d\nHeuristik AI        : Raycast dinding miring -> Merge Warna Sama -> Chain Combo (+1/+2) -> Anti-Kubur Bola Kecil -> Lembah Terendah."):format(
				gl.readerFn and "TERHUBUNG (GelasBolaUji + Live Sim)" or "Standby (Buka HP > Gelas Bola)",
				tostring(gl.lastMode or "-"), tonumber(sim and sim.sGelas) or 0.66,
				F.formatScoreDot(tonumber(sim and sim.skor) or 0), F.formatScoreDot(rek),
				curName, tonumber(gl.curT) or 1, nextName, tonumber(gl.nextT) or 1,
				nBalls, maxName, tostring(gl.lastPlan or "-"), tonumber(gl.lastAimX) or 180, gl.drops
			)
		end
	elseif pageId == "rebirth" or pageId == "rebirth_buff" then
		local info = F.getRebirthAndBuffInfo()
		local pct = info.harga > 0 and math.min(100, info.uang / info.harga * 100) or 100
		if UI.rebirthMainLbl then
			UI.rebirthMainLbl.Text = ("Level Rebirth     : %d %s\nMultiplier Sekarang: x%.2f -> Berikutnya: x%.2f\nHarga Rebirth     : %s\nUang Dompet       : %s (%.1f%%)\nRebirth Gratis    : %d tiket\nTutup Botol       : %s\nStatus            : %s"):format(
				info.rb, info.isMax and "(MAKSIMAL)" or "", info.multNow, info.multNext,
				info.isMax and "MAX" or F.formatRp(info.harga), F.formatRp(info.uang), pct,
				info.rbFree, F.formatScoreDot(info.tutup),
				(not info.isMax and (info.uang >= info.harga or info.rbFree > 0)) and "SIAP REBIRTH!" or "Kumpulkan uang dulu"
			)
		end
		if UI.rebirthBuffLbl then
			local aktif = info.buffLeft > 0
			UI.rebirthBuffLbl.Text = ("Status Buff Segar Rumah : %s\nMultiplier Bonus        : x%.2f\nSisa Waktu              : %s\n\nTips: Kunjungi Rumah & gunakan Kasur/Mandi/Makan untuk memperpanjang Buff Segar agar pendapatan Ngamen/Badut/Semir meningkat!"):format(
				aktif and "AKTIF!" or "TIDAK AKTIF (Perlu istirahat di Rumah)",
				info.buffMult, aktif and F.formatDurMMSS(info.buffLeft) or "00:00"
			)
		end
	end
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

	local BASE_W, BASE_H = 780, 512
	UI.mainWin = New("Frame", {
		Name = "GlassWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = T.BgDeep, BackgroundTransparency = (C.uiTheme == "light") and 0.04 or C.glassAlpha,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = UI.gui,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 16) }) })

	UI.mainScale = New("UIScale", { Scale = 1, Parent = UI.mainWin })
	local mStroke = New("UIStroke", { Thickness = 1.5, Color = T.Stroke, Transparency = 0.48, Parent = UI.mainWin })
	New("UIGradient", { Rotation = 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, T.Cyan), ColorSequenceKeypoint.new(0.5, T.Lime), ColorSequenceKeypoint.new(1, T.Purple) }), Parent = mStroke })

	local function rescale()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		UI.mainScale.Scale = math.clamp(math.min((vp.X * 0.94) / BASE_W, (vp.Y * 0.90) / BASE_H), 0.50, 1.08)
	end
	rescale()
	if workspace.CurrentCamera then
		ST.conns[#ST.conns + 1] = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	-- Header Website-Style + 1-Klik Theme Toggle (DARK / LIGHT Blue-Cyan)
	local header = New("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.Glass, BackgroundTransparency = 0.14, BorderSizePixel = 0, Parent = UI.mainWin })
	New("TextLabel", { Position = UDim2.fromOffset(14, 3), Size = UDim2.fromOffset(210, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "AXAHUB v7.6 TERMINAL", Parent = header })
	UI.paperBadge = New("TextLabel", { Position = UDim2.fromOffset(222, 4), Size = UDim2.fromOffset(92, 16), BackgroundColor3 = T.Amber, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = T.Ink, Text = "MODE LATIHAN", Visible = C.paperTrade, Parent = header }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	UI.subTitleLbl = New("TextLabel", { Position = UDim2.fromOffset(14, 21), Size = UDim2.fromOffset(390, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "Harga baru 60d • Bot: MATI", Parent = header })
	local tickBg = New("Frame", { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, ZIndex = 5, Parent = header })
	UI.tickBarFill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Lime, BorderSizePixel = 0, ZIndex = 6, Parent = tickBg })

	local function mkHBtn(rOff, w, txt, bg, tc)
		return New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rOff, 0.5, 0), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = bg, BackgroundTransparency = 0.10, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = tc or T.Text, Text = txt, ZIndex = 8, Active = true, Parent = header }, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	end
	UI.btnClose       = mkHBtn(10, 26, "X", T.Red, Color3.new(1, 1, 1))
	UI.btnHide        = mkHBtn(40, 26, "-", T.CardSoft, T.Text)
	UI.btnMask        = mkHBtn(70, 62, "TUTUP Rp", T.CardSoft, T.Cyan)
	UI.btnRefresh     = mkHBtn(136, 62, "REFRESH", T.CardSoft, T.Lime)
	UI.btnThemeToggle = mkHBtn(202, 54, (C.uiTheme == "light") and "DARK" or "LIGHT", T.CardSoft, T.Lime)
	bindClick(UI.btnThemeToggle, function()
		F.applyTheme((C.uiTheme == "light") and "dark" or "light")
	end)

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

	-- LEVEL 1: Website Main Navbar (12 Tab Horizontal Scrollable — lega & ramah iPad Touch!)
	local mainNav = New("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 28),
		BackgroundColor3 = T.Glass, BackgroundTransparency = 0.25, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Lime,
		AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = UI.mainWin,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 9) }),
		New("UIStroke", { Thickness = 1, Color = T.Stroke, Transparency = 0.72 }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }),
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	-- LEVEL 2: Sub-Tab Bar (dinamis mengikuti tab utama aktif)
	UI.subNavRow = New("Frame", {
		Position = UDim2.fromOffset(12, 76), Size = UDim2.new(1, -24, 0, 24),
		BackgroundColor3 = T.Glass, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = UI.mainWin,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }),
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	-- 5 Kartu Ringkas HP > FLOP (tampil otomatis hanya di dalam tab FLOP agar tab lain mendapat ruang penuh!)
	UI.kpiStrip = New("Frame", { Position = UDim2.fromOffset(12, 106), Size = UDim2.new(1, -24, 0, 54), BackgroundTransparency = 1, Parent = UI.mainWin })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = UI.kpiStrip })
	local function mkKpi(order, title, acc)
		local card = makeGlassCard(UI.kpiStrip, { LayoutOrder = order, Size = UDim2.new(0.2, -6, 1, 0) })
		New("Frame", { Size = UDim2.new(0, 3, 1, -14), Position = UDim2.fromOffset(6, 7), BackgroundColor3 = acc, BorderSizePixel = 0, Parent = card }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		New("TextLabel", { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -18, 0, 12), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = title, Parent = card })
		local vL = New("TextLabel", { Position = UDim2.fromOffset(14, 17), Size = UDim2.new(1, -18, 0, 19), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Text, Text = "Rp0", Parent = card }, { New("UITextSizeConstraint", { MaxTextSize = 15 }) })
		local sL = New("TextLabel", { Position = UDim2.fromOffset(14, 37), Size = UDim2.new(1, -18, 0, 13), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, Text = "-", TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		return vL, sL
	end
	UI.kpiTotalVal, UI.kpiTotalSub = mkKpi(1, "TOTAL NILAI ASET", T.Lime)
	UI.kpiTunaiVal, UI.kpiTunaiSub = mkKpi(2, "TUNAI DI FLOP",    T.Cyan)
	UI.kpiAsetVal,  UI.kpiAsetSub  = mkKpi(3, "ASET DIMILIKI",    T.Purple)
	UI.kpiPnl12Val, UI.kpiPnl12Sub = mkKpi(4, "UNTUNG/RUGI 12J",  T.Green)
	UI.kpiNetVal,   UI.kpiNetSub   = mkKpi(5, "UNTUNG BERSIH",    T.Amber)

	UI.pHost = New("Frame", { Position = UDim2.fromOffset(12, 166), Size = UDim2.new(1, -24, 1, -174), BackgroundTransparency = 1, Parent = UI.mainWin })

	-- Bangun semua tombol Main Navbar & semua kontainer Sub-Page secara deklaratif dari NAV_SPEC
	for idx, tab in ipairs(NAV_SPEC) do
		local b = New("TextButton", {
			LayoutOrder = idx, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = T.Card, BackgroundTransparency = 0.28, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = tab.label, ZIndex = 6, Parent = mainNav,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 7) }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		bindClick(b, function() F.switchPage(tab.subs[1].id) end)
		UI.mainNavBtns[tab.id] = b
		for _, sub in ipairs(tab.subs) do
			local pg = New("Frame", { Name = "Page_" .. sub.id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = UI.pHost })
			UI.pages[sub.id] = pg
		end
	end

	-- Isolasi tiap sub-builder dalam pcall agar 1 error kecil TIDAK PERNAH mematikan Heartbeat / Init / Tab lain!
	for _, step in ipairs({
		{ "MarketPage",  function() F.buildMarketPage(UI.pages.market) end },
		{ "AutoPage",    function() F.buildAutoPage(UI.pages.auto) end },
		{ "MicinPage",   function() F.buildMicinPage(UI.pages.micin) end },
		{ "NgamenPage",  function() F.buildNgamenPage(UI.pages.ngamen, UI.pages.ngamen_list) end },
		{ "DompetPage",  function() F.buildWalletHistoryPage(UI.pages.dompet) end },
		{ "ConfigPage",  function() F.buildConfigPage(UI.pages.config) end },
		{ "HubPages",    function() if F.buildAllHubPages then F.buildAllHubPages() end end },
		{ "BindAct",     F.bindActions },
		{ "SyncCtrl",    F.syncControls },
		{ "SwitchInit",  function() F.switchPage("auto") end },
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

	-- Skala Y adaptif 12J + koridor proyeksi (+1m..+10m) agar garis tengah & bawah (Merah) TIDAK PERNAH terpotong di tepi bawah/atas!
	local lo12, hi12 = math.huge, -math.huge
	for _, v in ipairs(hist) do
		if v < lo12 then lo12 = v end
		if v > hi12 then hi12 = v end
	end
	local span12 = math.max(hi12 - lo12, hi12 * 0.002, 1e-6)
	local loView, hiView = lo12, hi12
	local function expandView(val)
		if type(val) ~= "number" or val <= 0 then return end
		-- v7.8: Batasi ekspansi Y ke ±35% span12 agar kurva 49 titik asli tetap tajam & tidak gepeng!
		local minAllow = lo12 - span12 * 0.35
		local maxAllow = hi12 + span12 * 0.35
		local cv = math.clamp(val, minAllow, maxAllow)
		if cv < loView then loView = cv end
		if cv > hiView then hiView = cv end
	end
	expandView(p1m); expandView(p5m); expandView(p10m)
	if info then expandView(info.projLo10m); expandView(info.projHi10m) end
	local span = math.max(hiView - loView, hi12 * 0.002, 1e-6)
	local lo, hi = loView - span * 0.10, hiView + span * 0.10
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
	local refVal = (info and info.isV2 and info.mean12) or meta.dasar
	local refLbl = (info and info.isV2 and info.mean12) and "Biru(Mean 48m)" or "Biru(Normal)"
	drawRefLine(refVal, refLbl, T.Cyan, 0.45)
	drawRefLine(avgM, "Kuning(Modal)", T.Amber, 0.25)

	-- Sumbu X PROPORSIONAL 100% sesuai FlopApp (1 titik = 15 mnt game = 1 mnt asli):
	-- 48 menit historis (49 titik) = 48/58 lebar (~82.8%), 10 menit proyeksi (+1m,+3m,+5m,+10m) = 10/58 lebar (~17.2%)!
	local histW = w * (48 / 58)
	local futW  = w - histW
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
	-- Garis pemisah vertikal tipis batas NOW (akhir 12j historis vs awal proyeksi +1m..+10m)
	New("Frame", { BorderSizePixel = 0, BackgroundColor3 = T.Stroke, BackgroundTransparency = 0.65, Position = UDim2.fromOffset(histW, 0), Size = UDim2.new(0, 1, 1, 0), Parent = UI.chartCanvas })
	New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(histW, curY), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = lineCol, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	-- Helper gambar polyline tipis
	local function drawPoly(pts, col, thick, alpha)
		for k = 2, #pts do
			local x1, y1 = pts[k - 1][1], pts[k - 1][2]
			local x2, y2 = pts[k][1], pts[k][2]
			local dx, dy = x2 - x1, y2 - y1
			New("Frame", {
				BorderSizePixel = 0, BackgroundColor3 = col, BackgroundTransparency = alpha or 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
				Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, thick or 2),
				Rotation = math.deg(math.atan2(dy, dx)), Parent = UI.chartCanvas,
			})
		end
	end

	if p1m and p3m and p5m and p10m then
		local goingUp = p10m >= hist[n]
		local pCol = useAi and (goingUp and T.Cyan or T.Red) or (goingUp and T.Purple or T.Amber)
		local x1m  = histW + futW * 0.10
		local x3m  = histW + futW * 0.30
		local x5m  = histW + futW * 0.50
		local x10m = w - 3
		-- Gambar koridor probabilitas atas (+1.40 sigma) & bawah (-1.40 sigma) secara UTUH!
		if info and info.projHi5m and info.projHi10m and info.projLo5m and info.projLo10m then
			drawPoly({ { histW, curY }, { x1m, yClamp(info.range60High or p1m) }, { x5m, yClamp(info.projHi5m) }, { x10m, yClamp(info.projHi10m) } }, T.Green, 1.3, 0.38)
			drawPoly({ { histW, curY }, { x1m, yClamp(info.range60Low or p1m) }, { x5m, yClamp(info.projLo5m) }, { x10m, yClamp(info.projLo10m) } }, T.Red, 1.3, 0.38)
		end
		-- Garis proyeksi tengah proporsional (+1m, +3m, +5m, +10m) + titik penanda +5m & +10m
		local pts = { { histW, curY }, { x1m, yClamp(p1m) }, { x3m, yClamp(p3m) }, { x5m, yClamp(p5m) }, { x10m, yClamp(p10m) } }
		drawPoly(pts, pCol, 2.2, 0.08)
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x5m, pts[4][2]), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = pCol, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x10m, pts[5][2]), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = pCol, BorderSizePixel = 0, Parent = UI.chartCanvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		-- Penanda vertikal emas jika ada Agenda FlopAgenda yang keluar dalam 1..10 menit ke depan!
		local agRem = info and info.pasar2 and tonumber(info.pasar2.agendaRem)
		if agRem and agRem >= 1 and agRem <= 10 then
			local agX = histW + futW * (agRem / 10)
			New("Frame", { BorderSizePixel = 0, BackgroundColor3 = T.Amber, BackgroundTransparency = 0.25, Position = UDim2.fromOffset(agX, 0), Size = UDim2.new(0, 1.5, 1, 0), Parent = UI.chartCanvas })
		end
	end

	UI.chartHiLbl.Text = "Tertinggi: " .. F.formatRp(hi12) .. " | Terendah: " .. F.formatRp(lo12)
	if UI.chartLegLbl then
		UI.chartLegLbl.Text = #legParts > 0 and table.concat(legParts, " • ") or "Biru=Normal • Kuning=Modal"
	end
	local rng10Txt = (info and info.projLo10m and info.projHi10m) and (" (%s..%s)"):format(F.formatRp(info.projLo10m), F.formatRp(info.projHi10m)) or ""
	local pUpTxt = (info and info.probUp10m) and (" • Naik %d%%"):format(info.probUp10m) or ""
	local fcTxt = (p1m and p5m and p10m)
		and (" • %s+1m %s | +5m %s | +10m %s%s%s"):format(useAi and "AI " or "", F.formatRp(p1m), F.formatRp(p5m), F.formatRp(p10m), rng10Txt, pUpTxt)
		or ""
	UI.chartLoLbl.Text = ("12j (%d titik=15m)%s"):format(n, fcTxt)
end

function F.refreshDetail()
	local info = ST.analysisById[ST.selectedAsset]
	if not info then return end
	UI.detTitle.Text = ("%s — %s (%s)"):format(info.id, info.nama, info.jenis)
	local refTag = info.isV2 and "mean 48m" or "normal"
	local diskTxt = (info.diskonPct >= 0.05) and ("Diskon " .. string.format("%.2f%%", info.diskonPct) .. " dr " .. refTag)
		or ((info.diskonPct <= -0.05) and ("Di atas " .. refTag .. " +" .. string.format("%.2f%%", math.abs(info.diskonPct)))
		or ("Dekat " .. refTag))
	UI.detPrice.Text = ("%s  |  12 Jam: %+.2f%%  |  %s"):format(F.formatRp(info.price), info.chg12h, diskTxt)
	UI.detPrice.TextColor3 = info.chg12h > 0.005 and T.Green or (info.chg12h < -0.005 and T.Red or T.Muted)
	UI.detRiskPill.Text = info.sifat == "liar" and "HIGH RISK" or (info.sifat == "sedang" and "MEDIUM RISK" or "LOW RISK")
	UI.detRiskPill.TextColor3 = info.sifat == "liar" and T.Red or (info.sifat == "sedang" and T.Amber or T.Green)

	F.drawChart(ST.selectedAsset, ST.hargaMap[ST.selectedAsset])

	local acc = F.getActiveAccount()
	local owned = (acc and acc.aset and tonumber(acc.aset[ST.selectedAsset])) or 0
	if owned > 0 then
		local _, sellP = F.getBuySellPrice(ST.selectedAsset)
		local fee = F.getFeeRate()
		local val = owned * (sellP or 0) * (1 - fee)
		local modal = (acc and acc.modal and tonumber(acc.modal[ST.selectedAsset])) or val
		local avgM = modal / owned
		local bepSell = avgM / math.max(0.01, 1 - fee)
		local pnl = val - modal
		local pct = modal > 0 and (pnl / modal * 100) or 0
		UI.posLbl.Text = ("Punya: %s %s (Avg %s | BEP %s) | Net: %s | %s (%+.1f%%)"):format(F.formatQty(owned), ST.selectedAsset, F.formatRp(avgM), F.formatRp(bepSell), F.maskOr(F.formatRp(val)), pnl >= 0 and ("+" .. F.maskOr(F.formatRp(pnl))) or F.maskOr(F.formatRp(pnl)), pct)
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
	local p2Sum = (info.pasar2 and info.pasar2.summary) and (" • " .. info.pasar2.summary) or ""
	UI.humanInfoLbl.Text = info.humanReason .. p2Sum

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
		local valTxt = F.getLiveValSummary(ST.selectedAsset)
		local agTag = (info.pasar2 and info.pasar2.agendaRem and info.pasar2.agendaRem <= 10)
			and (" • Agenda %dm(%s)"):format(info.pasar2.agendaRem, info.pasar2.agendaF == 1 and "Bagus" or (info.pasar2.agendaF == 3 and "Jelek" or "Biasa")) or ""
		local fcLine = ("Prediksi V2: +1m %s (%+.2f%% | Naik %d%%) • +5m %s (%+.2f%% | Naik %d%%) • +10m %s (%+.2f%% | Naik %d%%)%s"):format(
			F.formatRp(info.projPrice1m or info.price), info.forecast1m or 0, info.probUp1m or 50,
			F.formatRp(info.projPrice5m or info.price), info.forecast5m or 0, info.probUp5m or 50,
			F.formatRp(info.projPrice10m or info.price), info.forecast10m or 0, info.probUp10m or 50, agTag
		)
		local line4 = pv.posNote ~= "" and (pv.posNote .. (valTxt and (" • " .. valTxt) or "")) or (valTxt or "Klik 'Analisa Fisika FLOP' untuk audit lengkap + Top 3 Pasar (0ms, non-AI).")
		UI.aiVerdictLbl.Text = ("FISIKA FLOP [%s | Skor %d/100] -> %s • Suasana %s (Span %.1f%%)\n%s\n%s\nEntry <=%s | TP Cepat %s | TP Normal %s (Net %+.2f%%)\n%s"):format(
			pv.tierTag, pv.physScore, actTxt, pv.suasana, pv.span12Pct,
			fcLine, pv.why,
			F.formatRp(pv.idealEntry), F.formatRp(pv.tpFast), F.formatRp(pv.tpNormal),
			pv.bestNetUpside, line4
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
					local val = qty * (sp or 0) * (1 - F.getFeeRate())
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
			p.row.BackgroundColor3 = isSel and (C.uiTheme == "light" and Color3.fromRGB(186, 226, 250) or Color3.fromRGB(38, 68, 112)) or T.CardSoft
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
			local fwd, fwdConf = F.predictForward(a.id)
			local sigTxt = fwd == "NAIK" and "NAIK" or (fwd == "DROP" and "DROP" or "HOLD")
			p.sigLbl.BackgroundColor3 = fwd == "NAIK" and T.Green or (fwd == "DROP" and T.Red or T.Amber)
			p.sigLbl.Text = ("%s %d%%"):format(sigTxt, fwdConf or (info and info.probUp10m) or 50)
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

function F.buildMicinPage(pMicin)
	if not pMicin then return end
	local left, right = F.hubMakeDual(pMicin)

	-- Kiri: Kontrol Filter Rugpull & Radar FLOP X
	local hdr = mkLbl(left, "FLOP X — KOIN MICIN (REBIRTH 10)", 13, T.Lime, true)
	hdr.Size = UDim2.new(1, 0, 0, 20)
	UI.micinSummaryLbl = mkLbl(left, "Menunggu feed Remotes.FlopMicin.OnClientEvent...", 11, T.Muted, false)
	UI.micinSummaryLbl.Size = UDim2.new(1, 0, 0, 32)
	UI.micinSummaryLbl.TextWrapped = true

	F.hubAddSwitch(left, "Radar Realtime FLOP X", "micinAutoRadar", "Pantau koin baru & sinyal aman secara otomatis")
	F.hubAddSwitch(left, "Blokir cetak=true (Anti-Mint)", "micinBlockMintable", "Tolak keras koin yang masih bisa dicetak")
	F.hubAddSwitch(left, "Wajib kunci=true (LP Lock)", "micinRequireLock", "Hanya terima koin yang likuiditasnya dikunci")

	local protoCard = mkLbl(left, "MODE AMAN (RADAR): Remote [OUT] Beli/Jual FLOP X belum diverifikasi dari dump/SimpleSpy -> eksekusi order digembok agar nol tebak-tebakan. Tangkap 1 klik Beli/Jual FLOP X di SimpleSpy untuk membuka Auto-Order!", 10, T.Amber, false)
	protoCard.Size = UDim2.new(1, 0, 0, 56)
	protoCard.TextWrapped = true

	UI.micinLogLbl = F.hubMakeMonitor(left, "LOG RADAR FLOP X", 110)

	-- Kanan: Daftar Live Koin Micin + Skor Keamanan
	local rHdr = mkLbl(right, "LIVE KOIN MICIN (URUT SKOR AMAN)", 12, T.Text, true)
	rHdr.Size = UDim2.new(1, 0, 0, 20)
	UI.micinListBox = New("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -28), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ClipsDescendants = true, Parent = right,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

function F.renderMicinTab()
	local mc = ST.micin
	if UI.micinSummaryLbl and UI.micinSummaryLbl.Parent then
		if mc.tick > 0 then
			UI.micinSummaryLbl.Text = ("Tick #%d | %d koin aktif | %d baru | Filter: Dev<=%.0f%%, R>=%s"):format(
				mc.tick, #mc.analyses, #mc.newCoins, tonumber(C.micinMaxDevPct) or 20, F.formatRp(C.micinMinReserveRp)
			)
		else
			UI.micinSummaryLbl.Text = "Menunggu feed Remotes.FlopMicin.OnClientEvent (Rebirth 10+)..."
		end
	end
	if UI.micinLogLbl and UI.micinLogLbl.Parent and #mc.logs > 0 then
		UI.micinLogLbl.Text = table.concat(mc.logs, "\n", 1, math.min(8, #mc.logs))
	end
	if not (UI.micinListBox and UI.micinListBox.Parent) then return end
	for _, ch in ipairs(UI.micinListBox:GetChildren()) do
		if not ch:IsA("UIListLayout") then ch:Destroy() end
	end
	if #mc.analyses == 0 then
		local empty = mkLbl(UI.micinListBox, "Belum ada data koin dari Remotes.FlopMicin.\nMasuk ke map & tunggu tick berikutnya.", 11, T.Muted, false)
		empty.Size = UDim2.new(1, 0, 0, 40)
		empty.TextWrapped = true
		return
	end
	for idx, a in ipairs(mc.analyses) do
		local stCol = a.status == "AMAN BELI" and T.Green or (a.status == "BAHAYA" and T.Red or (a.status == "RAWAN DROP" and T.Amber or T.Cyan))
		local card = New("Frame", {
			LayoutOrder = idx, Size = UDim2.new(1, -4, 0, 64), BackgroundColor3 = T.Card,
			BackgroundTransparency = (C.uiTheme == "light") and 0.05 or 0.22, BorderSizePixel = 0, Parent = UI.micinListBox,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
			New("UIStroke", { Color = stCol, Thickness = 1, Transparency = 0.45 }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }),
		})
		local line1 = mkLbl(card, ("%s — %s  |  %s (%d/100)"):format(a.ticker, a.nama, a.status, a.score), 11, stCol, true)
		line1.Size = UDim2.new(1, 0, 0, 17)
		local line2 = mkLbl(card, ("Harga: %s (1t %+.1f%% | Awal %+.1f%%)  •  Pos %.0f%%"):format(
			F.formatRp(a.price), a.chg1t, a.chgLaunch, a.rangePos * 100
		), 10, T.Text, false)
		line2.Position = UDim2.new(0, 0, 0, 18); line2.Size = UDim2.new(1, 0, 0, 16)
		local line3 = mkLbl(card, ("Dev: %.1f%% | R: %s | Cetak:%s Kunci:%s | Umur:%dt%s"):format(
			a.devPct, F.formatRp(a.reserve), a.cetak and "YA!" or "No", a.kunci and "YA" or "No", a.umur,
			a.rejectWhy and (" • " .. a.rejectWhy) or ""
		), 10, a.rejectWhy and T.Red or T.Muted, false)
		line3.Position = UDim2.new(0, 0, 0, 35); line3.Size = UDim2.new(1, 0, 0, 18)
		line3.TextTruncate = Enum.TextTruncate.AtEnd
	end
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
	if forceAll or ST.activePage == "ngamen" or ST.activePage == "ngamen_list" then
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
	if forceAll or ST.activePage == "micin" then
		local okMc, errMc = pcall(F.renderMicinTab)
		if not okMc then F.pushLog("Micin UI err: " .. tostring(errMc)) end
	end
	if F.renderHubTab and ST.activePage ~= "market" and ST.activePage ~= "auto" and ST.activePage ~= "micin" and ST.activePage ~= "dompet" and ST.activePage ~= "ngamen" and ST.activePage ~= "ngamen_list" and ST.activePage ~= "config" and ST.activePage ~= "config_theme" then
		pcall(F.renderHubTab, ST.activePage, forceAll == true)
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
	pcall(F.releaseBadut)
	ST.semir.tahanStart = 0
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
			local ok, msg = F.sendDiscord(("SINYAL FLOP v7.6 — %s (%s)"):format(sig.id, sig.riskLbl), ("**%s** (%d%%) • Kualitas: **%s** • Rezim: **%s**\nSumber: %s\n%s"):format(sig.act == "BUY" and "BELI / NAIK" or (sig.act == "SELL" and "JUAL / DROP" or "TAHAN"), sig.conf, sig.qual or "-", sig.regime or "-", sig.srcTag, sig.why), col, {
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

print("[FlopAI] AXAHUB v7.6 Terminal (Sniper Dasar V2 + Auto-Trade Sederhana + Tema Dark/Light Blue-Cyan + 9 Auto Engine) loaded!")
F.pushLog("AXAHUB v7.6 aktif — Sniper Dasar V2 (<=25% + wajib +10m hijau) & Tab Auto-Trade Sederhana siap!")
F.notify("AXAHUB v7.6 Terminal", "Aktif! Sniper Dasar V2 (anti asal buy) + Tab Auto-Trade lebih simpel siap.", 4)

-- Timer 60d + Dispatcher 9 Engine berbasis RunService.Heartbeat (anti-beku, 0 Tween, otomatis putus saat close)
do
	local lastBeat = 0
	local lastSyncTick = os.clock()
	local prevSisa = 60
	ST.conns[#ST.conns + 1] = S.RunService.Heartbeat:Connect(function()
		if not ST.alive then return end
		-- Engine presisi tinggi (per frame HANYA saat masing-masing switch AKTIF)
		if C.autoNgamen then pcall(F.stepAutoNgamen) end
		if C.autoBadut then pcall(F.stepAutoBadut) end
		if C.autoSemir then pcall(F.stepAutoSemir) end
		local now = os.clock()
		if C.autoGelasBola then pcall(F.stepAutoGelasBola, now) end
		if (now - lastBeat) < 0.5 then return end
		lastBeat = now
		local okT, errT = pcall(function()
			-- Engine periodik ringan (tiap 0.5d hanya ketika switch aktif)
			if C.autoAmplop then pcall(F.stepAutoAmplop) end
			if C.autoRongsok then pcall(F.stepAutoRongsok, now) end
			if C.autoKlaimKarier then pcall(F.stepAutoKarier, now) end
			if C.autoKlaimMisi then pcall(F.stepAutoMisi, now) end
			if C.autoBuffAmplop or C.autoUpgrade then pcall(F.stepAutoTasUpgrade, now) end
			if ST.panelVisible and F.renderHubTab then
				local pg = ST.activePage
				if pg ~= "market" and pg ~= "auto" and pg ~= "dompet" and pg ~= "ngamen" and pg ~= "ngamen_list" and pg ~= "config" and pg ~= "config_theme" then
					pcall(F.renderHubTab, pg, false)
				end
			end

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
	pcall(F.bindMicinRemote)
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

	-- Listener FLOP V2 (Pasar2): FlopKabar, FlopAgenda, FlopSuasana + RemoteEvent FlopKabar
	for _, attrV2 in ipairs({ "FlopKabar", "FlopAgenda", "FlopSuasana" }) do
		ST.conns[#ST.conns + 1] = S.ReplicatedStorage:GetAttributeChangedSignal(attrV2):Connect(function()
			pcall(function()
				F.readMarketSnapshot(); F.evaluateAll(false)
				if ST.alive then F.refreshAllUI(false) end
			end)
		end)
	end
	task.spawn(function()
		pcall(function()
			local rem = S.ReplicatedStorage:WaitForChild("Remotes", 10)
			local kRem = rem and rem:WaitForChild("FlopKabar", 15)
			if kRem and kRem:IsA("RemoteEvent") and ST.alive then
				ST.FlopKabarRemote = kRem
				ST.conns[#ST.conns + 1] = kRem.OnClientEvent:Connect(function(kabarItem)
					if not ST.alive or type(kabarItem) ~= "table" then return end
					pcall(function()
						ST.rawKabarCache = nil
						F.readMarketSnapshot(); F.evaluateAll(false)
						local jdl = pickIndoText(kabarItem.judul)
						local pv = tonumber(kabarItem.p) or 0
						local tag = kabarItem.id and (tostring(kabarItem.id) .. " ") or ""
						F.pushLog(("KABAR V2: %s%s (%+.1f%%)"):format(tag, jdl ~= "" and jdl or tostring(kabarItem.j or "info"), pv))
						if ST.alive then F.refreshAllUI(false) end
					end)
				end)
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
