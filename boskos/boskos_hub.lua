--==========================================================
--  boskos_hub.lua (v1.0 — AXAHUB STANDALONE: SIMULATOR BOS KOS)
--  PlaceId Target: 80903798759215 (Simulator Bos Kos / Juragan Kost Simulator)
--  Standar AXAHUB V3 (AGENTS.md):
--    + Root ScreenGui di PlayerGui (0 error "lacking capability Plugin" di Delta iPad)
--    + Semua tombol pakai .Activated (bindClick) + Touch-Safe Drag
--    + Tema Blue-Cyan Soft Light (Default) & Dark + 6 Font Preset + Auto UIScale
--    + Batas Luau < 200 locals (modular S/C/ST/UI/F)
--    + Tanpa Anti-AFK, 0 hardcoded secret, 0 remote tebakan
--  Status: UI Shell & Helper Aman SIAP — Fitur Remote (Auto Tagih/Bersih/Upgrade/Klaim)
--  menunggu hasil BK_Dump.lua (remotes.txt, candidates.txt, SUMMARY_BK.txt).
--==========================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local S = {
	Players     = game:GetService("Players"),
	RunService  = game:GetService("RunService"),
	UIS         = game:GetService("UserInputService"),
	HttpService = game:GetService("HttpService"),
	StarterGui  = game:GetService("StarterGui"),
}
S.LocalPlayer = S.Players.LocalPlayer or S.Players.PlayerAdded:Wait()

local CONFIG_DIR  = "AxaHub"
local CONFIG_PATH = "AxaHub/boskos_config.json"
local TARGET_PLACE_ID = 80903798759215
local HAS_FIREPROMPT  = typeof(fireproximityprompt) == "function"

local C = {
	uiTheme      = "light",   -- "light" (Blue-Cyan Soft Light) | "dark" (Blue-Cyan Soft Dark)
	uiFont       = "fredoka", -- "fredoka" | "gotham" | "nunito" | "ubuntu" | "source" | "code"
	autoPrompt   = false,
	promptRange  = 22,
	promptDelay  = 0.25,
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

local T = {}
for k, v in pairs(THEMES.light) do T[k] = v end

local ST = {
	alive            = true,
	activeTab        = "home",
	conns            = {},
	logs             = {},
	promptSet        = {},
	promptCount      = 0,
	promptFired      = 0,
	lastPromptScan   = 0,
	lastPromptAction = 0,
}

local UI = {
	navBtns    = {},
	pages      = {},
	toggles    = {},
	themeNodes = {},
	fontNodes  = {},
	themeBtns  = {},
	fontBtns   = {},
	rangeBtns  = {},
}

local F = {}

------------------- CLEANUP INSTANCE LAMA -------------------
if _G.__BosKosHubCleanup then pcall(_G.__BosKosHubCleanup) end
if getgenv and getgenv().__BK_HUB then
	pcall(getgenv().__BK_HUB.destroy)
end
pcall(function()
	local pg = S.LocalPlayer:FindFirstChildOfClass("PlayerGui") or S.LocalPlayer:FindFirstChild("PlayerGui")
	local old = pg and pg:FindFirstChild("BosKos_Hub")
	if old then old:Destroy() end
end)

------------------- CONFIG PERSISTENCE & UTILITIES -------------------
function F.track(c)
	table.insert(ST.conns, c)
	return c
end

function F.notify(title, text, dur)
	pcall(function()
		S.StarterGui:SetCore("SendNotification", { Title = title, Text = tostring(text), Duration = dur or 3.5 })
	end)
end

function F.pushLog(msg)
	local line = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
	table.insert(ST.logs, 1, line)
	while #ST.logs > 50 do table.remove(ST.logs) end
	if UI.logLbl and UI.logLbl.Parent then
		UI.logLbl.Text = table.concat(ST.logs, "\n", 1, math.min(10, #ST.logs))
	end
end

function F.saveConfig()
	if typeof(writefile) ~= "function" then return end
	pcall(function()
		if typeof(makefolder) == "function" then
			local exists = typeof(isfolder) == "function" and select(2, pcall(isfolder, CONFIG_DIR)) == true
			if not exists then pcall(makefolder, CONFIG_DIR) end
		end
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
	if type(data.promptDelay) == "number" then C.promptDelay = math.clamp(data.promptDelay, 0.12, 2.0) end
	-- autoPrompt selalu mulai OFF saat reload demi keamanan
	C.autoPrompt = false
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

------------------- GAME STATE HELPERS (TANPA REMOTE TEBAKAN) -------------------
function F.getRootPart()
	local ch = S.LocalPlayer and S.LocalPlayer.Character
	return ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart) or nil
end

function F.readLiveStats()
	local out = {}
	local ls = S.LocalPlayer and S.LocalPlayer:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			local okV, isVal = pcall(function() return v:IsA("ValueBase") end)
			if okV and isVal then
				local okR, val = pcall(function() return v.Value end)
				if okR then table.insert(out, v.Name .. ": " .. tostring(val)) end
			end
		end
	end
	if #out == 0 and S.LocalPlayer then
		local okA, attrs = pcall(S.LocalPlayer.GetAttributes, S.LocalPlayer)
		if okA and type(attrs) == "table" then
			local keys = {}
			for k in pairs(attrs) do table.insert(keys, k) end
			table.sort(keys)
			for i = 1, math.min(#keys, 5) do
				table.insert(out, keys[i] .. ": " .. tostring(attrs[keys[i]]))
			end
		end
	end
	return #out > 0 and table.concat(out, "  •  ") or "Menunggu leaderstats / hasil BK_Dump.lua"
end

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
			if okI and isP then
				ST.promptSet[inst] = true
				ST.promptCount += 1
			end
		end
	end
	F.track(workspace.DescendantAdded:Connect(function(inst)
		local okI, isP = pcall(function() return inst:IsA("ProximityPrompt") end)
		if okI and isP and not ST.promptSet[inst] then
			ST.promptSet[inst] = true
			ST.promptCount += 1
		end
	end))
	F.track(workspace.DescendantRemoving:Connect(function(inst)
		if ST.promptSet[inst] then
			ST.promptSet[inst] = nil
			ST.promptCount = math.max(0, ST.promptCount - 1)
		end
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
				local pos = F.getPromptWorldPos(inst)
				if pos then
					local dist = (pos - rPos).Magnitude
					if dist <= maxRange then
						table.insert(found, { inst = inst, dist = dist })
					end
				end
			end
		end
	end
	table.sort(found, function(a, b) return a.dist < b.dist end)
	return found
end

function F.stepAutoPrompt(now)
	if not (ST.alive and C.autoPrompt and HAS_FIREPROMPT) then return end
	if (now - ST.lastPromptAction) < C.promptDelay then return end
	local near = F.findNearbyPrompts(C.promptRange)
	if #near == 0 then return end
	local target = near[1].inst
	ST.lastPromptAction = now
	local ok = pcall(fireproximityprompt, target)
	if ok then
		ST.promptFired += 1
		local okTxt, act = pcall(function()
			return (target.ActionText ~= "" and target.ActionText) or target.Name
		end)
		F.pushLog(("Prompt: %s (%.1f stud)"):format(okTxt and act or "Interaksi", near[1].dist))
	end
end

------------------- UI ENGINE (BLUE-CYAN SOFT LIGHT/DARK + 6 FONT + .Activated) -------------------
local function matchThemeKey(col)
	if typeof(col) ~= "Color3" then return nil end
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
		BorderSizePixel = 0,
		Parent = parent,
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
		if dragging and inp == dragInput then
			dragging, dragInput = false, nil
		end
	end))
	return function() return moved end
end

function F.switchTab(tabId)
	ST.activeTab = tabId
	for id, pg in pairs(UI.pages) do pg.Visible = (id == tabId) end
	for id, btn in pairs(UI.navBtns) do
		local on = (id == tabId)
		btn.BackgroundColor3 = on and T.Lime or T.CardSoft
		btn.TextColor3 = on and T.Ink or T.Text
	end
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
	if UI.themeTopBtn and UI.themeTopBtn.Parent then
		UI.themeTopBtn.Text = (C.uiTheme == "light") and "DARK" or "LIGHT"
	end
end

------------------- BUILD UI -------------------
function F.addSwitchRow(parent, order, title, sub, key, colOn, onChange)
	local row = makeCard(parent, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 46) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -80, 0, 16), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = title, Parent = row,
	})
	local subLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1,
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
		C[key] = not C[key]
		paint()
		F.saveConfig()
		F.pushLog(title .. " -> " .. (C[key] and "AKTIF" or "MATI"))
		if onChange then onChange(C[key]) end
	end)
	return subLbl
end

function F.buildUI()
	F.loadConfig()
	local pal = THEMES[C.uiTheme] or THEMES.light
	for k, v in pairs(pal) do T[k] = v end

	local gui = New("ScreenGui", {
		Name = "BosKos_Hub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 55,
		Parent = F.getGuiParent(),
	})
	UI.gui = gui

	local win = New("Frame", {
		Name = "MainWin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(540, 370),
		BackgroundColor3 = T.BgDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = gui,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("UIStroke", { Thickness = 1.5, Color = T.Stroke, Transparency = 0.35 }),
	})
	UI.mainWin = win

	local uiScale = New("UIScale", { Scale = 1, Parent = win })
	local function rescale()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1024, 768)
		local s = math.min((vp.X - 24) / 540, (vp.Y - 28) / 370, 1.05)
		uiScale.Scale = math.clamp(s, 0.62, 1.05)
	end
	rescale()
	if workspace.CurrentCamera then
		F.track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
	end

	-- Header
	local header = New("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = T.Glass,
		BorderSizePixel = 0,
		Parent = win,
	})
	New("TextLabel", {
		Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(260, 17), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = "AXAHUB — SIMULATOR BOS KOS v1.0", Parent = header,
	})
	UI.subLbl = New("TextLabel", {
		Position = UDim2.fromOffset(12, 22), Size = UDim2.fromOffset(320, 13), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted, Text = "Menunggu hasil BK_Dump.lua untuk modul remote", Parent = header,
	})

	local function mkHBtn(rOff, w, txt, bg, tc)
		return New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rOff, 0.5, 0),
			Size = UDim2.fromOffset(w, 24), BackgroundColor3 = bg, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = tc or T.Text,
			Text = txt, Parent = header,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	end
	local closeBtn = mkHBtn(10, 26, "X", T.Red, Color3.new(1, 1, 1))
	local minBtn   = mkHBtn(42, 26, "-", T.CardSoft, T.Text)
	UI.themeTopBtn = mkHBtn(74, 52, C.uiTheme == "light" and "DARK" or "LIGHT", T.CardSoft, T.Lime)

	-- Floating Dock Pill
	local dock = New("TextButton", {
		Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -68, 0.45, 0),
		BackgroundColor3 = T.Lime, BorderSizePixel = 0, Font = Enum.Font.GothamBlack,
		TextSize = 13, TextColor3 = T.Ink, Text = "BOS", Visible = false, Parent = gui,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		New("UIStroke", { Thickness = 1.6, Color = T.Stroke }),
	})

	F.makeDraggable(header, win)
	local dockDragged = F.makeDraggable(dock, dock)

	bindClick(UI.themeTopBtn, function()
		F.applyTheme(C.uiTheme == "light" and "dark" or "light")
		F.saveConfig()
	end)
	bindClick(minBtn, function() win.Visible = false; dock.Visible = true end)
	bindClick(dock, function()
		if dockDragged() then return end
		dock.Visible = false; win.Visible = true
	end)
	bindClick(closeBtn, function() F.destroy() end)

	-- Navbar (4 Tab Utama)
	local navBar = New("Frame", {
		Position = UDim2.fromOffset(10, 46), Size = UDim2.new(1, -20, 0, 28),
		BackgroundColor3 = T.Glass, BorderSizePixel = 0, Parent = win,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }),
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local host = New("Frame", {
		Position = UDim2.fromOffset(10, 80), Size = UDim2.new(1, -20, 1, -90),
		BackgroundTransparency = 1, Parent = win,
	})

	local TABS = {
		{ id = "home",     lbl = "BERANDA" },
		{ id = "auto",     lbl = "OTOMASI" },
		{ id = "quick",    lbl = "AKSI CEPAT" },
		{ id = "settings", lbl = "PENGATURAN" },
	}
	for i, td in ipairs(TABS) do
		local b = New("TextButton", {
			LayoutOrder = i, Size = UDim2.new(0.25, -4, 1, 0), BackgroundColor3 = T.CardSoft,
			BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10,
			TextColor3 = T.Text, Text = td.lbl, Parent = navBar,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(b, function() F.switchTab(td.id) end)
		UI.navBtns[td.id] = b

		local pg = New("ScrollingFrame", {
			Name = "Tab_" .. td.id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Lime,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			Visible = false, Parent = host,
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }),
		})
		UI.pages[td.id] = pg
	end

	-- === TAB 1: BERANDA ===
	local pHome = UI.pages.home
	local statCard = makeCard(pHome, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 56) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Lime, Text = "LIVE STATS PEMAIN (LEADERSTATS / ATTRIBUTES)", Parent = statCard,
	})
	UI.statsLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 28), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Text, Text = "Memuat stats...", Parent = statCard,
	})

	local infoCard = makeCard(pHome, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 68) })
	local placeOk = (game.PlaceId == TARGET_PLACE_ID)
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 15), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = placeOk and T.Green or T.Amber,
		Text = placeOk and ("MAP COCOK — Simulator Bos Kos (PlaceId: " .. tostring(game.PlaceId) .. ")")
			or ("INFO PLACEID — Saat ini: " .. tostring(game.PlaceId) .. " (Target: " .. tostring(TARGET_PLACE_ID) .. ")"),
		Parent = infoCard,
	})
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 38), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted,
		Text = "Jalankan BK_Dump.lua di dalam map Simulator Bos Kos -> kirim file remotes.txt, candidates.txt & SUMMARY_BK.txt dari folder AxaHub/BosKos_Dump/ untuk menyambungkan modul Otomasi asli.",
		Parent = infoCard,
	})

	local logCard = makeCard(pHome, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 132) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "LOG AKTIVITAS", Parent = logCard,
	})
	UI.logLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 1, -30),
		BackgroundColor3 = T.CodeBg, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 9,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = T.CodeText, Text = "BosKos Hub v1.0 siap.", Parent = logCard,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 7) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
	})

	-- === TAB 2: OTOMASI (TERKUNCI SAMPAI REMOTE ASLI TERVERIFIKASI) ===
	local pAuto = UI.pages.auto
	local LOCKED_MODULES = {
		{ "AUTO TAGIH SEWA & KASIR",    "Menunggu path RemoteEvent/RemoteFunction resmi dari remotes.txt" },
		{ "AUTO BERSIH SAMPAH & REPAIR","Menunggu daftar ProximityPrompt / Remote pembersihan dari candidates.txt" },
		{ "AUTO UPGRADE KAMAR & PERABOT","Menunggu struktur kamar/slot & remote upgrade dari tree.txt" },
		{ "AUTO KLAIM HADIAH & MISI",   "Menunggu remote klaim harian/misi dari SUMMARY_BK.txt" },
	}
	for idx, mod in ipairs(LOCKED_MODULES) do
		local c = makeCard(pAuto, { LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 50) })
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -96, 0, 16), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Text, Text = mod[1], Parent = c,
		})
		New("TextLabel", {
			Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -96, 0, 20), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = T.Muted, Text = mod[2], Parent = c,
		})
		New("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(78, 22),
			BackgroundColor3 = T.CardSoft, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 9,
			TextColor3 = T.Amber, Text = "TUNGGU DUMP", Parent = c,
		}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end

	-- === TAB 3: AKSI CEPAT (HELPER AMAN TANPA REMOTE TEBAKAN) ===
	local pQuick = UI.pages.quick
	UI.promptSubLbl = F.addSwitchRow(
		pQuick, 1,
		"AUTO PROMPT TERDEKAT",
		HAS_FIREPROMPT and ("Picu ProximityPrompt <= " .. tostring(C.promptRange) .. " stud (OFF default)")
			or "Executor tidak mendukung fireproximityprompt",
		"autoPrompt", T.Green
	)

	local rngCard = makeCard(pQuick, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 56) })
	New("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Cyan, Text = "JARAK MAKSIMAL AUTO PROMPT (STUD):", Parent = rngCard,
	})
	local rRow = New("Frame", {
		Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Parent = rngCard,
	}, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
	for _, rVal in ipairs({ 12, 22, 30, 40 }) do
		local rb = New("TextButton", {
			Size = UDim2.new(0.25, -5, 1, 0), BackgroundColor3 = T.CardSoft, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Text, Text = tostring(rVal) .. " stud", Parent = rRow,
		}, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
		bindClick(rb, function()
			C.promptRange = rVal
			F.saveConfig(); F.syncControls()
			F.pushLog("Jarak Auto Prompt -> " .. tostring(rVal) .. " stud")
		end)
		UI.rangeBtns[rVal] = rb
	end

	local scanCard = makeCard(pQuick, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 82) })
	local btnScan = New("TextButton", {
		Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = T.Lime,
		BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = T.Ink,
		Text = "CEK PROXIMITY PROMPT TERDEKAT SEKARANG", Parent = scanCard,
	}, { New("UICorner", { CornerRadius = UDim.new(0, 7) }) })
	UI.nearLbl = New("TextLabel", {
		Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 38), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 9, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Muted, Text = "Klik tombol di atas untuk melihat prompt terdekat di sekitarmu.", Parent = scanCard,
	})
	bindClick(btnScan, function()
		local near = F.findNearbyPrompts(C.promptRange)
		if #near == 0 then
			UI.nearLbl.Text = ("Tidak ada ProximityPrompt aktif dalam radius %d stud (total peta: %d)."):format(C.promptRange, ST.promptCount)
		else
			local parts = {}
			for i = 1, math.min(3, #near) do
				local pr = near[i].inst
				local okA, act = pcall(function() return (pr.ActionText ~= "" and pr.ActionText) or pr.Name end)
				table.insert(parts, ("%s (%.1fs)"):format(okA and act or "Prompt", near[i].dist))
			end
			UI.nearLbl.Text = ("Ditemukan %d prompt <= %d stud: %s"):format(#near, C.promptRange, table.concat(parts, " • "))
		end
	end)

	-- === TAB 4: PENGATURAN (TEMA & FONT BLUE-CYAN) ===
	local pSet = UI.pages.settings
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
	}, {
		New("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -4, 0, 22),
			CellPadding = UDim2.fromOffset(5, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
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

	F.switchTab("home")
	F.syncControls()
end

function F.destroy()
	ST.alive = false
	for _, c in ipairs(ST.conns) do pcall(function() c:Disconnect() end) end
	table.clear(ST.conns)
	if UI.gui and UI.gui.Parent then pcall(function() UI.gui:Destroy() end) end
	if _G.__BosKosHubCleanup == F.destroy then _G.__BosKosHubCleanup = nil end
	if getgenv and getgenv().__BK_HUB and getgenv().__BK_HUB.destroy == F.destroy then
		getgenv().__BK_HUB = nil
	end
end

------------------- STARTUP & HEARTBEAT LOOP -------------------
_G.__BosKosHubCleanup = F.destroy
if getgenv then getgenv().__BK_HUB = { destroy = F.destroy, C = C, ST = ST } end

F.initPromptRegistry()
local okUi, errUi = pcall(F.buildUI)
if not okUi then
	warn("[BosKosHub] Gagal build UI:", errUi)
	F.notify("BosKos Hub Error", tostring(errUi), 5)
	return
end

F.pushLog("BosKos Hub v1.0 aktif (PlayerGui • Blue-Cyan • 0 Anti-AFK).")
F.notify("AXAHUB — Simulator Bos Kos", "BosKos Hub v1.0 siap! Jalankan BK_Dump.lua untuk data remote.", 4)

do
	local lastStatTs = 0
	F.track(S.RunService.Heartbeat:Connect(function()
		if not ST.alive then return end
		local now = os.clock()
		F.stepAutoPrompt(now)
		if (now - lastStatTs) >= 0.9 then
			lastStatTs = now
			if UI.mainWin and UI.mainWin.Visible then
				if UI.statsLbl and UI.statsLbl.Parent then
					UI.statsLbl.Text = F.readLiveStats()
				end
				if UI.promptSubLbl and UI.promptSubLbl.Parent then
					UI.promptSubLbl.Text = HAS_FIREPROMPT
						and ("Picu ProximityPrompt <= %d stud • terpicu: %d (peta: %d)"):format(C.promptRange, ST.promptFired, ST.promptCount)
						or "Executor tidak mendukung fireproximityprompt"
				end
				if UI.subLbl and UI.subLbl.Parent then
					UI.subLbl.Text = ("Prompt peta: %d • AutoPrompt: %s • Status: Tunggu BK_Dump"):format(
						ST.promptCount, C.autoPrompt and "AKTIF" or "MATI"
					)
				end
			end
		end
	end))
end
