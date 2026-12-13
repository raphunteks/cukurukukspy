if getgenv().SimpleSpyExecuted and type(getgenv().SimpleSpyShutdown) == "function" then
    getgenv().SimpleSpyShutdown()
end

local Ext = {}

local realconfigs = {
    logcheckcaller = false,
    autoblock = false,
    funcEnabled = true,
    advancedinfo = false,
    logreturnvalues = true,
    logincoming = true,
    logbindables = false,
    unreliableenabled = true,
    spoofenabled = true,
    dynamicclientinvoke = true,
    statewatcher = false,
    groupremotes = true,
    websync = true,
    showdecompileui = false,
    weburl = "",
    supersecretdevtoggle = false
}

local configs = newproxy(true)
local configsmetatable = getmetatable(configs)

configsmetatable.__index = function(self,index)
    return realconfigs[index]
end

local oth = syn and syn.oth
local unhook = oth and oth.unhook
local hook = oth and oth.hook

local lower = string.lower
local byte = string.byte
local round = math.round
local running = coroutine.running
local resume = coroutine.resume
local status = coroutine.status
local yield = coroutine.yield
local create = coroutine.create
local close = coroutine.close
local OldDebugId = game.GetDebugId
local info = debug.info

local IsA = game.IsA
local tostring = tostring
local tonumber = tonumber
local delay = task.delay
local spawn = task.spawn
local clear = table.clear
local clone = table.clone

local function blankfunction(...)
    return ...
end

local get_thread_identity = (syn and syn.get_thread_identity) or getidentity or getthreadidentity
local set_thread_identity = (syn and syn.set_thread_identity) or setidentity
local islclosure = islclosure or is_l_closure
local threadfuncs = (get_thread_identity and set_thread_identity and true) or false

local getinfo = getinfo or blankfunction
local getupvalues = getupvalues or debug.getupvalues or blankfunction
local getconstants = getconstants or debug.getconstants or blankfunction

local getcustomasset = getsynasset or getcustomasset
local getcallingscript = getcallingscript or blankfunction
local newcclosure = newcclosure or blankfunction
local clonefunction = clonefunction or blankfunction
local cloneref = cloneref or blankfunction
local request = request or syn and syn.request
local makewritable = makewriteable or function(tbl)
    setreadonly(tbl,false)
end
local makereadonly = makereadonly or function(tbl)
    setreadonly(tbl,true)
end
local isreadonly = isreadonly or table.isfrozen

local setclipboard = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set) or function(...)
    return ErrorPrompt("Attempted to set clipboard: "..(...),true)
end

local hookmetamethod = hookmetamethod or (makewriteable and makereadonly and getrawmetatable) and function(obj: object, metamethod: string, func: Function)
    local old = getrawmetatable(obj)

    if hookfunction then
        return hookfunction(old[metamethod],func)
    else
        local oldmetamethod = old[metamethod]
        makewriteable(old)
        old[metamethod] = func
        makereadonly(old)
        return oldmetamethod
    end
end

local function Create(instance, properties, children)
    local obj = Instance.new(instance)

    for i, v in next, properties or {} do
        obj[i] = v
        for _, child in next, children or {} do
            child.Parent = obj;
        end
    end
    return obj;
end

local function SafeGetService(service)
    return cloneref(game:GetService(service))
end

local function Search(logtable,tbl)
    table.insert(logtable,tbl)
    
    for i,v in tbl do
        if type(v) == "table" then
            return table.find(logtable,v) ~= nil or Search(v)
        end
    end
end

local function IsCyclicTable(tbl)
	local checkedtables = {}

    local function SearchTable(tbl)
        table.insert(checkedtables,tbl)
        
        for i,v in next, tbl do -- Stupid mistake on my part thanks 59it for pointing it out
            if type(v) == "table" then
                return table.find(checkedtables,v) and true or SearchTable(v)
            end
        end
    end

	return SearchTable(tbl)
end

local function deepclone(args: table, copies: table): table
    local copy = nil
    copies = copies or {}

    if type(args) == 'table' then
        if copies[args] then
            copy = copies[args]
        else
            copy = {}
            copies[args] = copy
            for i, v in next, args do
                copy[deepclone(i, copies)] = deepclone(v, copies)
            end
        end
    elseif typeof(args) == "Instance" then
        copy = cloneref(args)
    else
        copy = args
    end
    return copy
end

local function rawtostring(userdata)
	if type(userdata) == "table" or typeof(userdata) == "userdata" then
		local rawmetatable = getrawmetatable(userdata)
		local cachedstring = rawmetatable and rawget(rawmetatable, "__tostring")

		if cachedstring then
            local wasreadonly = isreadonly(rawmetatable)
            if wasreadonly then
                makewritable(rawmetatable)
            end
			rawset(rawmetatable, "__tostring", nil)
			local safestring = tostring(userdata)
			rawset(rawmetatable, "__tostring", cachedstring)
            if wasreadonly then
                makereadonly(rawmetatable)
            end
			return safestring
		end
	end
	return tostring(userdata)
end

local CoreGui = SafeGetService("CoreGui")
local Players = SafeGetService("Players")
local RunService = SafeGetService("RunService")
local UserInputService = SafeGetService("UserInputService")
local TweenService = SafeGetService("TweenService")
local ContentProvider = SafeGetService("ContentProvider")
local TextService = SafeGetService("TextService")
local http = SafeGetService("HttpService")
local GuiInset = game:GetService("GuiService"):GetGuiInset() :: Vector2 -- pulled from rewrite

local function jsone(str) return http:JSONEncode(str) end
local function jsond(str)
    local suc,err = pcall(http.JSONDecode,http,str)
    return suc and err or suc
end

function ErrorPrompt(Message,state)
    if getrenv then
        local ErrorPrompt = getrenv().require(CoreGui:WaitForChild("RobloxGui"):WaitForChild("Modules"):WaitForChild("ErrorPrompt")) -- File can be located in your roblox folder (C:\Users\%Username%\AppData\Local\Roblox\Versions\whateverversionitis\ExtraContent\scripts\CoreScripts\Modules)
        local prompt = ErrorPrompt.new("Default",{HideErrorCode = true})
        local ErrorStoarge = Create("ScreenGui",{Parent = CoreGui,ResetOnSpawn = false})
        local thread = state and running()
        prompt:setParent(ErrorStoarge)
        prompt:setErrorTitle("Simple Spy V3 Error")
        prompt:updateButtons({{
            Text = "Proceed",
            Callback = function()
                prompt:_close()
                ErrorStoarge:Destroy()
                if thread then
                    resume(thread)
                end
            end,
            Primary = true
        }}, 'Default')
        prompt:_open(Message)
        if thread then
            yield(thread)
        end
    else
        warn(Message)
    end
end

local Highlight = (type(_SIMPLESPY_EMBEDDED_HIGHLIGHT) == "function" and _SIMPLESPY_EMBEDDED_HIGHLIGHT()) or (isfile and loadfile and isfile("Highlight.lua") and loadfile("Highlight.lua")()) or loadstring(game:HttpGet("https://raw.githubusercontent.com/78n/SimpleSpy/main/Highlight.lua"))()

local SimpleSpy3 = Create("ScreenGui",{ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local Storage = Create("Folder",{})
local Background = Create("Frame",{Parent = SimpleSpy3,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,ClipsDescendants = true,Position = UDim2.new(0.5, -225, 0.5, -140),Size = UDim2.new(0, 450, 0, 280)})
local LeftPanel = Create("Frame",{Parent = Background,BackgroundColor3 = Color3.fromRGB(53, 52, 55),BorderSizePixel = 0,ClipsDescendants = true,Position = UDim2.new(0, 0, 0, 19),Size = UDim2.new(0, 131, 0, 261)})
Ext.SearchBox = Create("TextBox",{Parent = LeftPanel,BackgroundColor3 = Color3.fromRGB(32, 31, 34),BorderColor3 = Color3.fromRGB(70, 69, 74),BorderSizePixel = 1,Position = UDim2.new(0, 4, 0, 4),Size = UDim2.new(1, -26, 0, 18),ClearTextOnFocus = false,Font = Enum.Font.SourceSans,PlaceholderText = "Search...",PlaceholderColor3 = Color3.fromRGB(150, 150, 155),Text = "",TextColor3 = Color3.new(1, 1, 1),TextSize = 13,TextXAlignment = Enum.TextXAlignment.Left})
Ext.SearchResetBtn = Create("TextButton",{Parent = LeftPanel,BackgroundColor3 = Color3.fromRGB(45, 44, 48),BorderColor3 = Color3.fromRGB(70, 69, 74),BorderSizePixel = 1,Position = UDim2.new(1, -20, 0, 4),Size = UDim2.new(0, 16, 0, 18),Font = Enum.Font.SourceSansBold,Text = "X",TextColor3 = Color3.fromRGB(230, 100, 100),TextSize = 12})
Ext.TypeFilterBtn = Create("TextButton",{Parent = LeftPanel,BackgroundColor3 = Color3.fromRGB(40, 39, 43),BorderColor3 = Color3.fromRGB(70, 69, 74),BorderSizePixel = 1,Position = UDim2.new(0, 4, 0, 24),Size = UDim2.new(0.54, -5, 0, 16),Font = Enum.Font.SourceSansBold,Text = "F: ALL",TextColor3 = Color3.fromRGB(200, 220, 255),TextSize = 11})
Ext.GroupToggleBtn = Create("TextButton",{Parent = LeftPanel,BackgroundColor3 = Color3.fromRGB(40, 39, 43),BorderColor3 = Color3.fromRGB(70, 69, 74),BorderSizePixel = 1,Position = UDim2.new(0.54, 1, 0, 24),Size = UDim2.new(0.46, -5, 0, 16),Font = Enum.Font.SourceSansBold,Text = "GRP:ON",TextColor3 = Color3.fromRGB(120, 235, 160),TextSize = 11})
local LogList = Create("ScrollingFrame",{Parent = LeftPanel,Active = true,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,BorderSizePixel = 0,ClipsDescendants = true,Position = UDim2.new(0, 0, 0, 44),Size = UDim2.new(1, 0, 1, -48),CanvasSize = UDim2.new(0, 0, 0, 0),ScrollBarThickness = 5,ScrollingDirection = Enum.ScrollingDirection.Y})
local UIListLayout = Create("UIListLayout",{Parent = LogList,HorizontalAlignment = Enum.HorizontalAlignment.Center,SortOrder = Enum.SortOrder.LayoutOrder})
local RightPanel = Create("Frame",{Parent = Background,BackgroundColor3 = Color3.fromRGB(37, 36, 38),BorderSizePixel = 0,ClipsDescendants = true,Position = UDim2.new(0, 131, 0, 19),Size = UDim2.new(0, 319, 0, 261)})
local CodeBox = Create("Frame",{Parent = RightPanel,BackgroundColor3 = Color3.new(0.0823529, 0.0745098, 0.0784314),BorderSizePixel = 0,ClipsDescendants = true,Size = UDim2.new(0, 319, 0, 125)})
Ext.StatusToast = Create("TextLabel",{Parent = RightPanel,Name = "StatusToast",BackgroundColor3 = Color3.fromRGB(16, 46, 38),BackgroundTransparency = 0.08,BorderSizePixel = 0,Position = UDim2.new(0, 4, 0, 4),Size = UDim2.new(1, -8, 0, 22),ZIndex = 25,Visible = false,Font = Enum.Font.SourceSansBold,Text = "",TextColor3 = Color3.fromRGB(110, 245, 200),TextSize = 13,TextTruncate = Enum.TextTruncate.AtEnd})
Create("UICorner",{Parent = Ext.StatusToast,CornerRadius = UDim.new(0, 4)})
local ScrollingFrame = Create("ScrollingFrame",{Parent = RightPanel,Active = true,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,ClipsDescendants = true,Position = UDim2.new(0, 0, 0.5, 0),Size = UDim2.new(1, 0, 0.5, -9),CanvasSize = UDim2.new(0, 0, 0, 0),ScrollBarThickness = 5,ScrollingDirection = Enum.ScrollingDirection.Y})

-- Draggable circular floating minimize/restore button on the right side (Mouse + Touch)
Ext.FloatToggleBtn = Create("TextButton",{Parent = SimpleSpy3,Name = "FloatToggleBtn",BackgroundColor3 = Color3.fromRGB(20, 23, 30),BorderSizePixel = 0,Position = UDim2.new(1, -60, 0.45, 0),Size = UDim2.fromOffset(48, 48),ZIndex = 20,AutoButtonColor = false,Font = Enum.Font.GothamBold,Text = "SS",TextColor3 = Color3.fromRGB(94, 234, 212),TextSize = 15})
Create("UICorner",{Parent = Ext.FloatToggleBtn,CornerRadius = UDim.new(1, 0)})
Create("UIStroke",{Parent = Ext.FloatToggleBtn,Color = Color3.fromRGB(45, 212, 191),Thickness = 2,Transparency = 0.15})
Ext.FloatDot = Create("Frame",{Parent = Ext.FloatToggleBtn,BackgroundColor3 = Color3.fromRGB(52, 211, 153),BorderSizePixel = 0,Position = UDim2.new(1, -13, 0, 5),Size = UDim2.fromOffset(8, 8),ZIndex = 21})
Create("UICorner",{Parent = Ext.FloatDot,CornerRadius = UDim.new(1, 0)})
local UIGridLayout = Create("UIGridLayout",{Parent = ScrollingFrame,HorizontalAlignment = Enum.HorizontalAlignment.Center,SortOrder = Enum.SortOrder.LayoutOrder,CellPadding = UDim2.new(0, 0, 0, 0),CellSize = UDim2.new(0, 94, 0, 27)})
local TopBar = Create("Frame",{Parent = Background,BackgroundColor3 = Color3.fromRGB(37, 35, 38),BorderSizePixel = 0,Size = UDim2.new(0, 450, 0, 19)})
local Simple = Create("TextButton",{Parent = TopBar,BackgroundColor3 = Color3.new(1, 1, 1),AutoButtonColor = false,BackgroundTransparency = 1,Position = UDim2.new(0, 5, 0, 0),Size = UDim2.new(0, 57, 0, 18),Font = Enum.Font.SourceSansBold,Text =  "SimpleSpy",TextColor3 = Color3.new(1, 1, 1),TextSize = 14,TextXAlignment = Enum.TextXAlignment.Left})
local CloseButton = Create("TextButton",{Parent = TopBar,BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902),BorderSizePixel = 0,Position = UDim2.new(1, -19, 0, 0),Size = UDim2.new(0, 19, 0, 19),Font = Enum.Font.SourceSans,Text = "",TextColor3 = Color3.new(0, 0, 0),TextSize = 14})
local ImageLabel = Create("ImageLabel",{Parent = CloseButton,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 5, 0, 5),Size = UDim2.new(0, 9, 0, 9),Image = "http://www.roblox.com/asset/?id=5597086202"})
local MaximizeButton = Create("TextButton",{Parent = TopBar,BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902),BorderSizePixel = 0,Position = UDim2.new(1, -38, 0, 0),Size = UDim2.new(0, 19, 0, 19),Font = Enum.Font.SourceSans,Text = "",TextColor3 = Color3.new(0, 0, 0),TextSize = 14})
local ImageLabel_2 = Create("ImageLabel",{Parent = MaximizeButton,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 5, 0, 5),Size = UDim2.new(0, 9, 0, 9),Image = "http://www.roblox.com/asset/?id=5597108117"})
local MinimizeButton = Create("TextButton",{Parent = TopBar,BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902),BorderSizePixel = 0,Position = UDim2.new(1, -57, 0, 0),Size = UDim2.new(0, 19, 0, 19),Font = Enum.Font.SourceSans,Text = "",TextColor3 = Color3.new(0, 0, 0),TextSize = 14})
local ImageLabel_3 = Create("ImageLabel",{Parent = MinimizeButton,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 5, 0, 5),Size = UDim2.new(0, 9, 0, 9),Image = "http://www.roblox.com/asset/?id=5597105827"})

local ToolTip = Create("Frame",{Parent = SimpleSpy3,BackgroundColor3 = Color3.fromRGB(26, 26, 26),BackgroundTransparency = 0.1,BorderColor3 = Color3.new(1, 1, 1),Size = UDim2.new(0, 200, 0, 50),ZIndex = 3,Visible = false})
local TextLabel = Create("TextLabel",{Parent = ToolTip,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 2, 0, 2),Size = UDim2.new(0, 196, 0, 46),ZIndex = 3,Font = Enum.Font.SourceSans,Text = "This is some slightly longer text.",TextColor3 = Color3.new(1, 1, 1),TextSize = 14,TextWrapped = true,TextXAlignment = Enum.TextXAlignment.Left,TextYAlignment = Enum.TextYAlignment.Top})

-------------------------------------------------------------------------------

local selectedColor = Color3.new(0.321569, 0.333333, 1)
local deselectedColor = Color3.new(0.8, 0.8, 0.8)
--- So things are descending
local layoutOrderNum = 999999999
--- Whether or not the gui is closing
local mainClosing = false
--- Whether or not the gui is closed (defaults to false)
local closed = false
--- Whether or not the sidebar is closing
local sideClosing = false
--- Whether or not the sidebar is closed (defaults to true but opens automatically on remote selection)
local sideClosed = false
--- Whether or not the code box is maximized (defaults to false)
local maximized = false
--- The event logs to be read from
local logs = {}
--- The event currently selected.Log (defaults to nil)
local selected = nil
--- The blacklist (can be a string name or the Remote Instance)
local blacklist = {}
--- The block list (can be a string name or the Remote Instance)
local blocklist = {}
--- Whether or not to add getNil function
local getNil = false
--- Array of remotes (and original functions) connected to
local connectedRemotes = {}
--- True = hookfunction, false = namecall
local toggle = false
--- used to prevent recursives
local prevTables = {}
--- holds logs (for deletion)
local remoteLogs = {}
--- used for hookfunction
getgenv().SIMPLESPYCONFIG_MaxRemotes = 300
local indent = 4
local scheduled = {}
local schedulerconnect
local SimpleSpy = {}
local topstr = ""
local bottomstr = ""
local remotesFadeIn
local rightFadeIn
local codebox
local p
local getnilrequired = false

-- autoblock variables
local history = {}
local excluding = {}

-- if mouse inside gui
local mouseInGui = false

local connections = {}
local DecompiledScripts = {}
local generation = {}
local running_threads = {}
local originalnamecall

local remoteEvent = Instance.new("RemoteEvent",Storage)
local remoteFunction = Instance.new("RemoteFunction",Storage)
Ext.okURE, Ext.unreliableRemoteEvent = pcall(Instance.new, "UnreliableRemoteEvent", Storage)
if not Ext.okURE then Ext.unreliableRemoteEvent = nil end
Ext.bindableEvent = Instance.new("BindableEvent",Storage)
Ext.bindableFunction = Instance.new("BindableFunction",Storage)
local NamecallHandler = Instance.new("BindableEvent",Storage)
local IndexHandler = Instance.new("BindableEvent",Storage)
local GetDebugIdHandler = Instance.new("BindableFunction",Storage) --Thanks engo for the idea of using BindableFunctions

local originalEvent = remoteEvent.FireServer
local originalFunction = remoteFunction.InvokeServer
Ext.originalUnreliableEvent = Ext.unreliableRemoteEvent and Ext.unreliableRemoteEvent.FireServer or nil
Ext.originalBindableEvent = Ext.bindableEvent.Fire
Ext.originalBindableFunction = Ext.bindableFunction.Invoke
local GetDebugIDInvoke = GetDebugIdHandler.Invoke

Ext.spooflist = {}
Ext.incomingConnections = {}
Ext.incomingDescendantConn = nil
Ext.wrappedClientInvokes = setmetatable({}, { __mode = "k" })
Ext.getcallbackvalue = (getgenv and getgenv().getcallbackvalue) or getcallbackmember
Ext.originalnewindex = nil
Ext.stateWatchConnections = {}
Ext.groupedLogs = {}
Ext.currentSearchText = ""
Ext.FILTER_MODES = { "ALL", "OUT", "IN", "URE", "BIND", "STATE" }
Ext.currentFilterIndex = 1
Ext.currentTypeFilter = "ALL"

function Ext.isInternalInstance(obj)
    if obj == NamecallHandler or obj == IndexHandler or obj == GetDebugIdHandler
        or obj == remoteEvent or obj == remoteFunction or obj == Ext.unreliableRemoteEvent
        or obj == Ext.bindableEvent or obj == Ext.bindableFunction or obj == Storage then
        return true
    end
    local ok, desc = pcall(obj.IsDescendantOf, obj, Storage)
    return ok and desc
end

function GetDebugIdHandler.OnInvoke(obj: Instance) -- To avoid having to set thread identity and ect
    return OldDebugId(obj)
end

local function ThreadGetDebugId(obj: Instance): string 
    return GetDebugIDInvoke(GetDebugIdHandler,obj) -- indexing to avoid having to setnamecall later
end

local synv3 = false

if syn and identifyexecutor then
    local _, version = identifyexecutor()
    if (version and version:sub(1, 2) == 'v3') then
        synv3 = true
    end
end

xpcall(function()
    if isfile and readfile and isfolder and makefolder then
        local cachedconfigs = isfile("SimpleSpy//Settings.json") and jsond(readfile("SimpleSpy//Settings.json"))

        if cachedconfigs then
            for i,v in next, realconfigs do
                if cachedconfigs[i] == nil then
                    cachedconfigs[i] = v
                end
            end
            realconfigs = cachedconfigs
        end

        if not isfolder("SimpleSpy") then
            makefolder("SimpleSpy")
        end
        if not isfolder("SimpleSpy//Assets") then
            makefolder("SimpleSpy//Assets")
        end
        if not isfile("SimpleSpy//Settings.json") then
            writefile("SimpleSpy//Settings.json",jsone(realconfigs))
        end

        configsmetatable.__newindex = function(self,index,newindex)
            realconfigs[index] = newindex
            writefile("SimpleSpy//Settings.json",jsone(realconfigs))
        end
    else
        configsmetatable.__newindex = function(self,index,newindex)
            realconfigs[index] = newindex
        end
    end
end,function(err)
    ErrorPrompt(("An error has occured: (%s)"):format(err))
end)

local function logthread(thread: thread)
    table.insert(running_threads,thread)
end

--- Prevents remote spam from causing lag (clears logs after `getgenv().SIMPLESPYCONFIG_MaxRemotes` or 500 remotes)
function clean()
    local max = getgenv().SIMPLESPYCONFIG_MaxRemotes
    if not typeof(max) == "number" and math.floor(max) ~= max then
        max = 500
    end
    if #remoteLogs > max then
        for i = 100, #remoteLogs do
            local v = remoteLogs[i]
            if typeof(v[1]) == "RBXScriptConnection" then
                v[1]:Disconnect()
            end
            if typeof(v[2]) == "Instance" then
                v[2]:Destroy()
            end
        end
        local newLogs = {}
        for i = 1, 100 do
            table.insert(newLogs, remoteLogs[i])
        end
        remoteLogs = newLogs
    end
end

local function ThreadIsNotDead(thread: thread): boolean
    return not status(thread) == "dead"
end

--- Scales the ToolTip to fit containing text
function scaleToolTip()
    local size = TextService:GetTextSize(TextLabel.Text, TextLabel.TextSize, TextLabel.Font, Vector2.new(196, math.huge))
    TextLabel.Size = UDim2.new(0, size.X, 0, size.Y)
    ToolTip.Size = UDim2.new(0, size.X + 4, 0, size.Y + 4)
end

--- Executed when the toggle button (the SimpleSpy logo) is hovered over
function onToggleButtonHover()
    if not toggle then
        TweenService:Create(Simple, TweenInfo.new(0.5), {TextColor3 = Color3.fromRGB(252, 51, 51)}):Play()
    else
        TweenService:Create(Simple, TweenInfo.new(0.5), {TextColor3 = Color3.fromRGB(68, 206, 91)}):Play()
    end
end

--- Executed when the toggle button is unhovered over
function onToggleButtonUnhover()
    TweenService:Create(Simple, TweenInfo.new(0.5), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
end

--- Executed when the X button is hovered over
function onXButtonHover()
    TweenService:Create(CloseButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(255, 60, 60)}):Play()
end

--- Executed when the X button is unhovered over
function onXButtonUnhover()
    TweenService:Create(CloseButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(37, 36, 38)}):Play()
end

--- Toggles the remote spy method (when button clicked)
function onToggleButtonClick()
    if toggle then
        TweenService:Create(Simple, TweenInfo.new(0.5), {TextColor3 = Color3.fromRGB(252, 51, 51)}):Play()
    else
        TweenService:Create(Simple, TweenInfo.new(0.5), {TextColor3 = Color3.fromRGB(68, 206, 91)}):Play()
    end
    toggleSpyMethod()
end

--- Reconnects bringBackOnResize if the current viewport changes and also connects it initially
function connectResize()
    if not workspace.CurrentCamera then
        workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
    end
    local lastCam = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(bringBackOnResize)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        lastCam:Disconnect()
        if typeof(lastCam) == 'Connection' then
            lastCam:Disconnect()
        end
        lastCam = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(bringBackOnResize)
    end)
end

--- Brings gui back if it gets lost offscreen (connected to the camera viewport changing)
function bringBackOnResize()
    validateSize()
    if sideClosed then
        minimizeSize()
    else
        maximizeSize()
    end
    local currentX = Background.AbsolutePosition.X
    local currentY = Background.AbsolutePosition.Y
    local viewportSize = workspace.CurrentCamera.ViewportSize
    if (currentX < 0) or (currentX > (viewportSize.X - (sideClosed and 131 or Background.AbsoluteSize.X))) then
        if currentX < 0 then
            currentX = 0
        else
            currentX = viewportSize.X - (sideClosed and 131 or Background.AbsoluteSize.X)
        end
    end
    if (currentY < 0) or (currentY > (viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y)) then
        if currentY < 0 then
            currentY = 0
        else
            currentY = viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y
        end
    end
    TweenService.Create(TweenService, Background, TweenInfo.new(0.1), {Position = UDim2.new(0, currentX, 0, currentY)}):Play()
end

--- Drags gui (so long as mouse is held down)
--- @param input InputObject
function onBarInput(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local lastPos = UserInputService:GetMouseLocation()
        local mainPos = Background.AbsolutePosition
        local offset = mainPos - lastPos
        local currentPos = offset + lastPos
        if not connections["drag"] then
            connections["drag"] = RunService.RenderStepped:Connect(function()
                local newPos = UserInputService:GetMouseLocation()
                if newPos ~= lastPos then
                    local currentX = (offset + newPos).X
                    local currentY = (offset + newPos).Y
                    local viewportSize = workspace.CurrentCamera.ViewportSize
                    if (currentX < 0 and currentX < currentPos.X) or (currentX > (viewportSize.X - (sideClosed and 131 or TopBar.AbsoluteSize.X)) and currentX > currentPos.X) then
                        if currentX < 0 then
                            currentX = 0
                        else
                            currentX = viewportSize.X - (sideClosed and 131 or TopBar.AbsoluteSize.X)
                        end
                    end
                    if (currentY < 0 and currentY < currentPos.Y) or (currentY > (viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y) and currentY > currentPos.Y) then
                        if currentY < 0 then
                            currentY = 0
                        else
                            currentY = viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y
                        end
                    end
                    currentPos = Vector2.new(currentX, currentY)
                    lastPos = newPos
                    TweenService.Create(TweenService, Background, TweenInfo.new(0.1), {Position = UDim2.new(0, currentPos.X, 0, currentPos.Y)}):Play()
                end
                    -- if input.UserInputState ~= Enum.UserInputState.Begin then
                    --     RunService.UnbindFromRenderStep(RunService, "drag")
                    -- end
            end)
        end
        table.insert(connections, UserInputService.InputEnded:Connect(function(inputE)
            if input == inputE then
                if connections["drag"] then
                    connections["drag"]:Disconnect()
                    connections["drag"] = nil
                end
            end
        end))
    end
end

--- Fades out the table of elements (and makes them invisible), returns a function to make them visible again
function fadeOut(elements)
    local data = {}
    for _, v in next, elements do
        if typeof(v) == "Instance" and v:IsA("GuiObject") and v.Visible then
            spawn(function()
                data[v] = {
                    BackgroundTransparency = v.BackgroundTransparency
                }
                TweenService:Create(v, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
                if v:IsA("TextBox") or v:IsA("TextButton") or v:IsA("TextLabel") then
                    data[v].TextTransparency = v.TextTransparency
                    TweenService:Create(v, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
                elseif v:IsA("ImageButton") or v:IsA("ImageLabel") then
                    data[v].ImageTransparency = v.ImageTransparency
                    TweenService:Create(v, TweenInfo.new(0.5), {ImageTransparency = 1}):Play()
                end
                delay(0.5,function()
                    v.Visible = false
                    for i, x in next, data[v] do
                        v[i] = x
                    end
                    data[v] = true
                end)
            end)
        end
    end
    return function()
        for i, _ in next, data do
            spawn(function()
                local properties = {
                    BackgroundTransparency = i.BackgroundTransparency
                }
                i.BackgroundTransparency = 1
                TweenService:Create(i, TweenInfo.new(0.5), {BackgroundTransparency = properties.BackgroundTransparency}):Play()
                if i:IsA("TextBox") or i:IsA("TextButton") or i:IsA("TextLabel") then
                    properties.TextTransparency = i.TextTransparency
                    i.TextTransparency = 1
                    TweenService:Create(i, TweenInfo.new(0.5), {TextTransparency = properties.TextTransparency}):Play()
                elseif i:IsA("ImageButton") or i:IsA("ImageLabel") then
                    properties.ImageTransparency = i.ImageTransparency
                    i.ImageTransparency = 1
                    TweenService:Create(i, TweenInfo.new(0.5), {ImageTransparency = properties.ImageTransparency}):Play()
                end
                i.Visible = true
            end)
        end
    end
end

--- Expands and minimizes the gui (closed is the toggle boolean)
function toggleMinimize(override)
    if mainClosing and not override or maximized then
        return
    end
    mainClosing = true
    closed = not closed
    if closed then
        if not sideClosed then
            toggleSideTray(true)
        end
        LeftPanel.Visible = true
        remotesFadeIn = fadeOut(LeftPanel:GetDescendants())
        TweenService:Create(LeftPanel, TweenInfo.new(0.5), {Size = UDim2.new(0, 131, 0, 0)}):Play()
        wait(0.5)
    else
        TweenService:Create(LeftPanel, TweenInfo.new(0.5), {Size = UDim2.new(0, 131, 0, 249)}):Play()
        wait(0.5)
        if remotesFadeIn then
            remotesFadeIn()
            remotesFadeIn = nil
        end
        bringBackOnResize()
    end
    mainClosing = false
end

--- Expands and minimizes the sidebar (sideClosed is the toggle boolean)
function toggleSideTray(override)
    if sideClosing and not override or maximized then
        return
    end
    sideClosing = true
    sideClosed = not sideClosed
    if sideClosed then
        rightFadeIn = fadeOut(RightPanel:GetDescendants())
        wait(0.5)
        minimizeSize(0.5)
        wait(0.5)
        RightPanel.Visible = false
    else
        if closed then
            toggleMinimize(true)
        end
        RightPanel.Visible = true
        maximizeSize(0.5)
        wait(0.5)
        if rightFadeIn then
            rightFadeIn()
        end
        bringBackOnResize()
    end
    sideClosing = false
end

--- Expands code box to fit screen for more convenient viewing
function toggleMaximize()
    if not sideClosed and not maximized then
        maximized = true
        local disable = Instance.new("TextButton")
        local prevSize = UDim2.new(0, CodeBox.AbsoluteSize.X, 0, CodeBox.AbsoluteSize.Y)
        local prevPos = UDim2.new(0,CodeBox.AbsolutePosition.X, 0, CodeBox.AbsolutePosition.Y)
        disable.Size = UDim2.new(1, 0, 1, 0)
        disable.BackgroundColor3 = Color3.new()
        disable.BorderSizePixel = 0
        disable.Text = 0
        disable.ZIndex = 3
        disable.BackgroundTransparency = 1
        disable.AutoButtonColor = false
        CodeBox.ZIndex = 4
        CodeBox.Position = prevPos
        CodeBox.Size = prevSize
        TweenService:Create(CodeBox, TweenInfo.new(0.5), {Size = UDim2.new(0.5, 0, 0.5, 0), Position = UDim2.new(0.25, 0, 0.25, 0)}):Play()
        TweenService:Create(disable, TweenInfo.new(0.5), {BackgroundTransparency = 0.5}):Play()
        disable.MouseButton1Click:Connect(function()
            if UserInputService:GetMouseLocation().Y + GuiInset.Y >= CodeBox.AbsolutePosition.Y and UserInputService:GetMouseLocation().Y + GuiInset.Y <= CodeBox.AbsolutePosition.Y + CodeBox.AbsoluteSize.Y and UserInputService:GetMouseLocation().X >= CodeBox.AbsolutePosition.X and UserInputService:GetMouseLocation().X <= CodeBox.AbsolutePosition.X + CodeBox.AbsoluteSize.X then
                return
            end
            TweenService:Create(CodeBox, TweenInfo.new(0.5), {Size = prevSize, Position = prevPos}):Play()
            TweenService:Create(disable, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
            wait(0.5)
            disable:Destroy()
            CodeBox.Size = UDim2.new(1, 0, 0.5, 0)
            CodeBox.Position = UDim2.new(0, 0, 0, 0)
            CodeBox.ZIndex = 0
            maximized = false
        end)
    end
end

--- Checks if cursor is within resize range
--- @param p Vector2
function isInResizeRange(p)
    local relativeP = p - Background.AbsolutePosition
    local range = 5
    if relativeP.X >= TopBar.AbsoluteSize.X - range and relativeP.Y >= Background.AbsoluteSize.Y - range
        and relativeP.X <= TopBar.AbsoluteSize.X and relativeP.Y <= Background.AbsoluteSize.Y then
        return true, 'B'
    elseif relativeP.X >= TopBar.AbsoluteSize.X - range and relativeP.X <= Background.AbsoluteSize.X then
        return true, 'X'
    elseif relativeP.Y >= Background.AbsoluteSize.Y - range and relativeP.Y <= Background.AbsoluteSize.Y then
        return true, 'Y'
    end
    return false
end

--- Checks if cursor is within dragging range
--- @param p Vector2
function isInDragRange(p)
    local relativeP = p - Background.AbsolutePosition
    local topbarAS = TopBar.AbsoluteSize
    return relativeP.X <= topbarAS.X - CloseButton.AbsoluteSize.X * 3 and relativeP.X >= 0 and relativeP.Y <= topbarAS.Y and relativeP.Y >= 0 or false
end

--- Called when mouse enters SimpleSpy
local customCursor = Create("ImageLabel",{Parent = SimpleSpy3,Visible = false,Size = UDim2.fromOffset(200, 200),ZIndex = 1e9,BackgroundTransparency = 1,Image = "",Parent = SimpleSpy3})
function mouseEntered()
    local con = connections["SIMPLESPY_CURSOR"]
    if con then
        con:Disconnect()
        connections["SIMPLESPY_CURSOR"] = nil
    end
    connections["SIMPLESPY_CURSOR"] = RunService.RenderStepped:Connect(function()
        UserInputService.MouseIconEnabled = not mouseInGui
        customCursor.Visible = mouseInGui
        if mouseInGui and getgenv().SimpleSpyExecuted then
            local mouseLocation = UserInputService:GetMouseLocation() - GuiInset
            customCursor.Position = UDim2.fromOffset(mouseLocation.X - customCursor.AbsoluteSize.X / 2, mouseLocation.Y - customCursor.AbsoluteSize.Y / 2)
            local inRange, type = isInResizeRange(mouseLocation)
            if inRange and not closed then
                if not sideClosed then
                    customCursor.Image = type == 'B' and "rbxassetid://6065821980" or type == 'X' and "rbxassetid://6065821086" or type == 'Y' and "rbxassetid://6065821596"
                elseif type == 'Y' or type == 'B' then
                    customCursor.Image = "rbxassetid://6065821596"
                end
            elseif customCursor.Image ~= "rbxassetid://6065775281" then
                customCursor.Image = "rbxassetid://6065775281"
            end
        else
            connections["SIMPLESPY_CURSOR"]:Disconnect()
        end
    end)
end

--- Called when mouse moves
function mouseMoved()
    local mousePos = UserInputService:GetMouseLocation() - GuiInset
    if not closed
    and mousePos.X >= TopBar.AbsolutePosition.X and mousePos.X <= TopBar.AbsolutePosition.X + TopBar.AbsoluteSize.X
    and mousePos.Y >= Background.AbsolutePosition.Y and mousePos.Y <= Background.AbsolutePosition.Y + Background.AbsoluteSize.Y then
        if not mouseInGui then
            mouseInGui = true
            mouseEntered()
        end
    else
        mouseInGui = false
    end
end

--- Adjusts the ui elements to the 'Maximized' size
function maximizeSize(speed)
    if not speed then
        speed = 0.05
    end
    local bodyH = math.max(80, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y)
    local rightW = math.max(120, Background.AbsoluteSize.X - LeftPanel.AbsoluteSize.X)
    local listH = math.max(40, bodyH - 48)
    local btnH = math.min(110, math.floor(bodyH * 0.45))
    local codeH = math.max(48, bodyH - btnH - 6)
    TweenService:Create(LeftPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, bodyH) }):Play()
    TweenService:Create(RightPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(rightW, bodyH) }):Play()
    TweenService:Create(TopBar, TweenInfo.new(speed), { Size = UDim2.fromOffset(Background.AbsoluteSize.X, TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(ScrollingFrame, TweenInfo.new(speed), { Size = UDim2.fromOffset(rightW, btnH), Position = UDim2.fromOffset(0, codeH + 4) }):Play()
    TweenService:Create(CodeBox, TweenInfo.new(speed), { Size = UDim2.fromOffset(rightW, codeH) }):Play()
    TweenService:Create(LogList, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, listH) }):Play()
end

--- Adjusts the ui elements to close the side
function minimizeSize(speed)
    if not speed then
        speed = 0.05
    end
    local bodyH = math.max(80, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y)
    local listH = math.max(40, bodyH - 48)
    TweenService:Create(LeftPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, bodyH) }):Play()
    TweenService:Create(RightPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, bodyH) }):Play()
    TweenService:Create(TopBar, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(ScrollingFrame, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, 110), Position = UDim2.fromOffset(0, math.max(48, bodyH - 114)) }):Play()
    TweenService:Create(CodeBox, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, math.max(48, bodyH - 114)) }):Play()
    TweenService:Create(LogList, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, listH) }):Play()
end

--- Ensures size is within screensize limitations (mobile-first safe)
function validateSize()
    local screenSize = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
    local maxW = math.max(300, math.floor(screenSize.X * 0.94))
    local maxH = math.max(200, math.floor(screenSize.Y * 0.80))
    local x = math.clamp(Background.AbsoluteSize.X, 300, maxW)
    local y = math.clamp(Background.AbsoluteSize.Y, 200, maxH)
    if x + Background.AbsolutePosition.X > screenSize.X then
        Background.Position = UDim2.fromOffset(math.max(8, screenSize.X - x - 8), Background.AbsolutePosition.Y)
    end
    if y + Background.AbsolutePosition.Y > screenSize.Y then
        Background.Position = UDim2.fromOffset(Background.AbsolutePosition.X, math.max(8, screenSize.Y - y - 8))
    end
    Background.Size = UDim2.fromOffset(x, y)
end

--- Called on user input while mouse in 'Background' frame
--- @param input InputObject
function backgroundUserInput(input)
    local mousePos = UserInputService:GetMouseLocation() - GuiInset
    local inResizeRange, type = isInResizeRange(mousePos)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and inResizeRange then
        local lastPos = UserInputService:GetMouseLocation()
        local offset = Background.AbsoluteSize - lastPos
        local currentPos = lastPos + offset
        if not connections["SIMPLESPY_RESIZE"] then
            connections["SIMPLESPY_RESIZE"] = RunService.RenderStepped:Connect(function()
                local newPos = UserInputService:GetMouseLocation()
                if newPos ~= lastPos then
                    local currentX = (newPos + offset).X
                    local currentY = (newPos + offset).Y
                    if currentX < 450 then
                        currentX = 450
                    end
                    if currentY < 268 then
                        currentY = 268
                    end
                    currentPos = Vector2.new(currentX, currentY)
                    Background.Size = UDim2.fromOffset((not sideClosed and not closed and (type == "X" or type == "B")) and currentPos.X or Background.AbsoluteSize.X, (--[[(not sideClosed or currentPos.X <= LeftPanel.AbsolutePosition.X + LeftPanel.AbsoluteSize.X) and]] not closed and (type == "Y" or type == "B")) and currentPos.Y or Background.AbsoluteSize.Y)
                    validateSize()
                    if sideClosed then
                        minimizeSize()
                    else
                        maximizeSize()
                    end
                    lastPos = newPos
                end
            end)
        end
        table.insert(connections, UserInputService.InputEnded:Connect(function(inputE)
            if input == inputE then
                if connections["SIMPLESPY_RESIZE"] then
                    connections["SIMPLESPY_RESIZE"]:Disconnect()
                    connections["SIMPLESPY_RESIZE"] = nil
                end
            end
        end))
    elseif isInDragRange(mousePos) then
        onBarInput(input)
    end
end

--- Gets the player an instance is descended from
function getPlayerFromInstance(instance)
    for _, v in next, Players:GetPlayers() do
        if v.Character and (instance:IsDescendantOf(v.Character) or instance == v.Character) then
            return v
        end
    end
end

--- Runs on MouseButton1Click of an event frame
function eventSelect(frame)
    if selected and selected.Log  then
        if selected.Button then
            spawn(function()
                TweenService:Create(selected.Button, TweenInfo.new(0.5), {BackgroundColor3 = Color3.fromRGB(0, 0, 0)}):Play()
            end)
        end
        selected = nil
    end
    for _, v in next, logs do
        if frame == v.Log then
            selected = v
        end
    end
    if selected and selected.Log then
        spawn(function()
            TweenService:Create(frame.Button, TweenInfo.new(0.5), {BackgroundColor3 = Color3.fromRGB(92, 126, 229)}):Play()
        end)
        codebox:setRaw(selected.GenScript)
    end
    if sideClosed then
        toggleSideTray()
    end
end

--- Updates the canvas size to fit the current amount of function buttons
function updateFunctionCanvas()
    ScrollingFrame.CanvasSize = UDim2.fromOffset(UIGridLayout.AbsoluteContentSize.X, UIGridLayout.AbsoluteContentSize.Y)
end

--- Updates the canvas size to fit the amount of current remotes
function updateRemoteCanvas()
    LogList.CanvasSize = UDim2.fromOffset(UIListLayout.AbsoluteContentSize.X, UIListLayout.AbsoluteContentSize.Y)
end

--- Allows for toggling of the tooltip and easy setting of le description
--- @param enable boolean
--- @param text string
function makeToolTip(enable, text)
    if enable and text then
        if ToolTip.Visible then
            ToolTip.Visible = false
            local tooltip = connections["ToolTip"]
            if tooltip then
                tooltip:Disconnect()
            end
        end
        local first = true
        connections["ToolTip"] = RunService.RenderStepped:Connect(function()
            local MousePos = UserInputService:GetMouseLocation()
            local topLeft = MousePos + Vector2.new(20, -15)
            local bottomRight = topLeft + ToolTip.AbsoluteSize
            local ViewportSize = workspace.CurrentCamera.ViewportSize
            local ViewportSizeX = ViewportSize.X
            local ViewportSizeY = ViewportSize.Y

            if topLeft.X < 0 then
                topLeft = Vector2.new(0, topLeft.Y)
            elseif bottomRight.X > ViewportSizeX then
                topLeft = Vector2.new(ViewportSizeX - ToolTip.AbsoluteSize.X, topLeft.Y)
            end
            if topLeft.Y < 0 then
                topLeft = Vector2.new(topLeft.X, 0)
            elseif bottomRight.Y > ViewportSizeY - 35 then
                topLeft = Vector2.new(topLeft.X, ViewportSizeY - ToolTip.AbsoluteSize.Y - 35)
            end
            if topLeft.X <= MousePos.X and topLeft.Y <= MousePos.Y then
                topLeft = Vector2.new(MousePos.X - ToolTip.AbsoluteSize.X - 2, MousePos.Y - ToolTip.AbsoluteSize.Y - 2)
            end
            if first then
                ToolTip.Position = UDim2.fromOffset(topLeft.X, topLeft.Y)
                first = false
            else
                ToolTip:TweenPosition(UDim2.fromOffset(topLeft.X, topLeft.Y), "Out", "Linear", 0.1)
            end
        end)
        TextLabel.Text = text
        TextLabel.TextScaled = true
        ToolTip.Visible = true
        return
    else
        if ToolTip.Visible then
            ToolTip.Visible = false
            local tooltip = connections["ToolTip"]
            if tooltip then
                tooltip:Disconnect()
            end
        end
    end
end

--- Creates new function button (below codebox)
--- @param name string
---@param description function
---@param onClick function
function newButton(name, description, onClick)
    local FunctionTemplate = Create("Frame",{Name = "FunctionTemplate",Parent = ScrollingFrame,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Size = UDim2.new(0, 117, 0, 23)})
    local ColorBar = Create("Frame",{Name = "ColorBar",Parent = FunctionTemplate,BackgroundColor3 = Color3.new(1, 1, 1),BorderSizePixel = 0,Position = UDim2.new(0, 7, 0, 10),Size = UDim2.new(0, 7, 0, 18),ZIndex = 3})
    local Text = Create("TextLabel",{Text = name,Name = "Text",Parent = FunctionTemplate,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 19, 0, 10),Size = UDim2.new(0, 69, 0, 18),ZIndex = 2,Font = Enum.Font.SourceSans,TextColor3 = Color3.new(1, 1, 1),TextSize = 14,TextStrokeColor3 = Color3.new(0.145098, 0.141176, 0.14902),TextXAlignment = Enum.TextXAlignment.Left})
    local Button = Create("TextButton",{Name = "Button",Parent = FunctionTemplate,BackgroundColor3 = Color3.new(0, 0, 0),BackgroundTransparency = 0.69999998807907,BorderColor3 = Color3.new(1, 1, 1),Position = UDim2.new(0, 7, 0, 10),Size = UDim2.new(0, 80, 0, 18),AutoButtonColor = false,Font = Enum.Font.SourceSans,Text = "",TextColor3 = Color3.new(0, 0, 0),TextSize = 14})

    Button.MouseEnter:Connect(function()
        makeToolTip(true, description())
    end)
    Button.MouseLeave:Connect(function()
        makeToolTip(false)
    end)
    FunctionTemplate.AncestryChanged:Connect(function()
        makeToolTip(false)
    end)
    Button.MouseButton1Click:Connect(function(...)
        logthread(running())
        onClick(FunctionTemplate, ...)
    end)
    updateFunctionCanvas()
end

--- Adds new Remote to logs
--- @param name string The name of the remote being logged
--- @param type string The type of the remote being logged (either 'function' or 'event')
--- @param args any
--- @param remote any
--- @param function_info string
--- @param blocked any
Ext.REMOTE_TYPE_COLORS = {
    event = Color3.fromRGB(255, 242, 0),
    ["function"] = Color3.fromRGB(99, 86, 245),
    unreliable = Color3.fromRGB(255, 165, 0),
    bindable_event = Color3.fromRGB(220, 110, 30),
    bindable_function = Color3.fromRGB(175, 70, 210),
    incoming_event = Color3.fromRGB(0, 210, 140),
    incoming_function = Color3.fromRGB(0, 185, 215),
    state = Color3.fromRGB(70, 175, 255),
}

Ext.REMOTE_TYPE_PREFIX = {
    event = "",
    ["function"] = "",
    unreliable = "[URE] ",
    bindable_event = "[BE] ",
    bindable_function = "[BF] ",
    incoming_event = "[IN] ",
    incoming_function = "[IN:F] ",
    state = "[STATE] ",
}

function Ext.matchesLogFilter(log)
    if Ext.currentTypeFilter == "OUT" then
        if log.Direction ~= "OUT" or log.LogType == "state" then return false end
    elseif Ext.currentTypeFilter == "IN" then
        if log.Direction ~= "IN" then return false end
    elseif Ext.currentTypeFilter == "URE" then
        if log.LogType ~= "unreliable" then return false end
    elseif Ext.currentTypeFilter == "BIND" then
        if log.LogType ~= "bindable_event" and log.LogType ~= "bindable_function" then return false end
    elseif Ext.currentTypeFilter == "STATE" then
        if log.LogType ~= "state" then return false end
    end

    if Ext.currentSearchText ~= "" then
        local q = lower(Ext.currentSearchText)
        local n = lower(tostring(log.Name or ""))
        if not string.find(n, q, 1, true) then
            local okFull, full = pcall(function() return log.Remote and log.Remote:GetFullName() or "" end)
            if not (okFull and string.find(lower(full), q, 1, true)) then
                return false
            end
        end
    end
    return true
end

function Ext.applyLogFilters()
    for _, log in next, logs do
        if log.Log and log.Log.Parent then
            log.Log.Visible = Ext.matchesLogFilter(log)
        end
    end
    updateRemoteCanvas()
end

function Ext.formatCallCount(n)
    if n >= 1000 then
        return "999+"
    end
    return tostring(n)
end

function Ext.makeDisplayLabel(logType, remoteName, spoofed, count)
    local prefix = Ext.REMOTE_TYPE_PREFIX[logType] or ""
    if spoofed then
        prefix = "[SPF] " .. prefix
    end
    local countTag = (count and count > 1) and (" (" .. formatCallCount(count) .. ")") or ""
    return prefix .. tostring(remoteName) .. countTag
end

function newRemote(logType, data)
    if layoutOrderNum < 1 then layoutOrderNum = 999999999 end
    local remote = data.remote
    local callingscript = data.callingscript
    local direction = data.direction or "OUT"
    local groupKey = direction .. ":" .. tostring(logType) .. ":" .. tostring(data.id or remote.Name)

    if configs.groupremotes and Ext.groupedLogs[groupKey] and Ext.groupedLogs[groupKey].Log and Ext.groupedLogs[groupKey].Log.Parent then
        local existing = Ext.groupedLogs[groupKey]
        existing.CallCount = (existing.CallCount or 1) + 1
        existing.History = existing.History or {}
        table.insert(existing.History, {
            args = data.args,
            returnvalue = data.returnvalue,
            Source = callingscript,
            Function = data.infofunc or "--Function Info is disabled",
            Blocked = data.blockcheck or false,
            Spoofed = data.spoofed or false,
            SpoofedArgs = data.spoofedargs,
            FromExecutor = data.fromExecutor or false,
            Method = data.method,
            metamethod = data.metamethod,
        })
        if #existing.History > 50 then
            table.remove(existing.History, 1)
        end
        existing.HistoryIndex = #existing.History
        existing.args = data.args
        existing.returnvalue = data.returnvalue
        existing.Source = callingscript
        existing.Function = data.infofunc or existing.Function
        existing.Blocked = data.blockcheck or false
        existing.Spoofed = data.spoofed or false
        existing.SpoofedArgs = data.spoofedargs
        existing.FromExecutor = data.fromExecutor or false
        existing.Method = data.method
        existing.Log.LayoutOrder = layoutOrderNum
        layoutOrderNum -= 1
        if existing.TextLabel then
            existing.TextLabel.Text = Ext.makeDisplayLabel(logType, remote.Name, existing.Spoofed, existing.CallCount)
        end
        existing.Log.Visible = Ext.matchesLogFilter(existing)
        updateRemoteCanvas()
        return
    end

    local displayName = Ext.makeDisplayLabel(logType, remote.Name, data.spoofed, 1)

    local RemoteTemplate = Create("Frame",{LayoutOrder = layoutOrderNum,Name = "RemoteTemplate",Parent = LogList,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Size = UDim2.new(0, 117, 0, 27)})
    local ColorBar = Create("Frame",{Name = "ColorBar",Parent = RemoteTemplate,BackgroundColor3 = Ext.REMOTE_TYPE_COLORS[logType] or Color3.fromRGB(99, 86, 245),BorderSizePixel = 0,Position = UDim2.new(0, 0, 0, 1),Size = UDim2.new(0, 7, 0, 18),ZIndex = 2})
    local Text = Create("TextLabel",{TextTruncate = Enum.TextTruncate.AtEnd,Name = "Text",Parent = RemoteTemplate,BackgroundColor3 = Color3.new(1, 1, 1),BackgroundTransparency = 1,Position = UDim2.new(0, 12, 0, 1),Size = UDim2.new(0, 105, 0, 18),ZIndex = 2,Font = Enum.Font.SourceSans,Text = displayName,TextColor3 = Color3.new(1, 1, 1),TextSize = 14,TextXAlignment = Enum.TextXAlignment.Left})
    local Button = Create("TextButton",{Name = "Button",Parent = RemoteTemplate,BackgroundColor3 = Color3.new(0, 0, 0),BackgroundTransparency = 0.75,BorderColor3 = Color3.new(1, 1, 1),Position = UDim2.new(0, 0, 0, 1),Size = UDim2.new(0, 117, 0, 18),AutoButtonColor = false,Font = Enum.Font.SourceSans,Text = "",TextColor3 = Color3.new(0, 0, 0),TextSize = 14})

    local initialEntry = {
        args = data.args,
        returnvalue = data.returnvalue,
        Source = callingscript,
        Function = data.infofunc or "--Function Info is disabled",
        Blocked = data.blockcheck or false,
        Spoofed = data.spoofed or false,
        SpoofedArgs = data.spoofedargs,
        FromExecutor = data.fromExecutor or false,
        Method = data.method,
        metamethod = data.metamethod,
    }

    local log = {
        Name = remote.Name,
        Function = initialEntry.Function,
        Remote = remote,
        DebugId = data.id,
        GroupKey = groupKey,
        LogType = logType,
        CallCount = 1,
        History = { initialEntry },
        HistoryIndex = 1,
        TextLabel = Text,
        metamethod = data.metamethod,
        Method = data.method,
        Direction = direction,
        FromExecutor = data.fromExecutor or false,
        Spoofed = data.spoofed or false,
        SpoofedArgs = data.spoofedargs,
        args = data.args,
        Log = RemoteTemplate,
        Button = Button,
        Blocked = data.blockcheck or false,
        Source = callingscript,
        returnvalue = data.returnvalue,
        GenScript = "-- Generating, please wait...\n-- (If this message persists, the remote args are likely extremely long)"
    }

    logs[#logs + 1] = log
    Ext.groupedLogs[groupKey] = log
    RemoteTemplate.Visible = Ext.matchesLogFilter(log)

    local connect = Button.MouseButton1Click:Connect(function()
        logthread(running())
        eventSelect(RemoteTemplate)
        if log.LogType == "state" then
            log.GenScript = string.format(
                "-- [STATE WATCHER] %s\n-- Target: %s\n-- Key/Prop: %s\nlocal newValue = %s",
                tostring(log.Method or "StateChanged"),
                Ext.safeInstancePath(log.Remote),
                tostring(log.args and log.args[1] or ""),
                v2s(log.args and log.args[2])
            )
        else
            log.GenScript = genScript(log.Remote, log.args, log)
            if log.Blocked then
                log.GenScript = "-- THIS REMOTE WAS PREVENTED FROM FIRING TO THE SERVER BY SIMPLESPY\n\n" .. log.GenScript
            end
            if log.CallCount and log.CallCount > 1 then
                log.GenScript = string.format("-- [GROUPED] Call %d/%d (total hits: %s) - use Prev/Next Call to inspect history\n", log.HistoryIndex or 1, #(log.History or {}), Ext.formatCallCount(log.CallCount)) .. log.GenScript
            end
        end
        if selected == log and RemoteTemplate then
            eventSelect(RemoteTemplate)
        end
    end)
    layoutOrderNum -= 1
    table.insert(remoteLogs, 1, {connect, RemoteTemplate})
    clean()
    updateRemoteCanvas()
end

--- Typed Pseudocode Generator (Hizon style H7)
function genPseudo(remote, args, logMeta)
    prevTables = {}
    local methodName = "FireServer"
    if remote:IsA("RemoteFunction") then
        methodName = "InvokeServer"
    elseif remote:IsA("BindableEvent") then
        methodName = "Fire"
    elseif remote:IsA("BindableFunction") then
        methodName = "Invoke"
    end
    local remotePath = Ext.safeInstancePath(remote)
    local isNetworkRemote = remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") or remote:IsA("RemoteFunction")
    local count = (args and (args.n or #args)) or 0
    if count == 0 then
        return "local remote = " .. remotePath .. "\n\nremote:" .. methodName .. "()"
    end
    local typeCounts = {}
    local callExprs = {}
    local linesOut = {}
    for idx = 1, count do
        local arg = args[idx]
        local pType = type(arg)
        if pType == "nil" or pType == "thread" or (pType == "function" and isNetworkRemote) then
            callExprs[idx] = "nil"
        else
            local tName = (typeof(arg):gsub("^%u", string.lower))
            typeCounts[tName] = (typeCounts[tName] or 0) + 1
            local varName = tName .. tostring(typeCounts[tName])
            linesOut[#linesOut + 1] = "local " .. varName .. " = " .. v2s(arg)
            callExprs[idx] = varName
        end
    end
    linesOut[#linesOut + 1] = ""
    linesOut[#linesOut + 1] = "local remote = " .. remotePath
    if logMeta and logMeta.Direction == "IN" then
        linesOut[#linesOut + 1] = "-- [INCOMING] Received via ." .. tostring(logMeta.Method or "OnClientEvent") .. "(" .. table.concat(callExprs, ", ") .. ")"
    else
        linesOut[#linesOut + 1] = "remote:" .. methodName .. "(" .. table.concat(callExprs, ", ") .. ")"
    end
    prevTables = {}
    return table.concat(linesOut, "\n")
end

--- Per-Argument Summary Inspector (H9)
function buildArgSummary(log)
    if not log then
        return "-- No remote selected."
    end
    local linesOut = {
        "-- Arg Summary for: " .. tostring(log.Name) .. " (" .. tostring(log.Direction or "OUT") .. " / " .. tostring(log.Method or "?") .. ")",
        "-- Path: " .. safeInstancePath(log.Remote),
        "-- Caller: " .. (log.Source and Ext.safeInstancePath(log.Source) or "nil"),
        ""
    }
    local args = log.args or {}
    local n = args.n or #args
    if n == 0 then
        linesOut[#linesOut + 1] = "-- (0 arguments)"
    else
        for idx = 1, n do
            local val = args[idx]
            local vt = typeof(val)
            local preview = v2s(val)
            if #preview > 180 then
                preview = preview:sub(1, 180) .. " ... [truncated]"
            end
            linesOut[#linesOut + 1] = string.format("#%d [%s] = %s", idx, vt, preview)
        end
    end
    if log.returnvalue and log.returnvalue.captured then
        linesOut[#linesOut + 1] = ""
        linesOut[#linesOut + 1] = "-- Captured Return Values (" .. tostring(log.returnvalue.n or 0) .. "):"
        local r = log.returnvalue.data or {}
        for idx = 1, (log.returnvalue.n or 0) do
            linesOut[#linesOut + 1] = string.format("  ret#%d [%s] = %s", idx, typeof(r[idx]), v2s(r[idx]))
        end
    end
    return table.concat(linesOut, "\n")
end

--- Generates a script from the provided arguments (first has to be remote path)
function genScript(remote, args, logMeta)
    prevTables = {}
    local gen = ""
    local header = ""
    if logMeta then
        if logMeta.Direction == "IN" then
            header ..= "-- [INCOMING] Server -> Client (" .. tostring(logMeta.Method or "OnClientEvent") .. ")\n"
        end
        if logMeta.FromExecutor then
            header ..= "-- [EXECUTOR CALL] Fired via checkcaller() == true\n"
        end
        if logMeta.Spoofed then
            header ..= "-- [SPOOFED] Outgoing arguments were modified by SimpleSpy Argument Spoofer\n"
        end
    end

    local cleanArgs = {}
    local argCount = (args and (args.n or #args)) or 0
    for idx = 1, argCount do
        cleanArgs[idx] = args[idx]
    end
    local hasArgs = argCount > 0
    if hasArgs then
        xpcall(function()
            gen = v2v({args = cleanArgs}) .. "\n"
        end,function(err)
            gen ..= "-- An error has occured:\n--"..err.."\n-- TableToString failure! Reverting to legacy functionality (results may vary)\nlocal args = {"
            xpcall(function()
                for i, v in next, cleanArgs do
                    if type(i) ~= "Instance" and type(i) ~= "userdata" then
                        gen = gen .. "\n    [object] = "
                    elseif type(i) == "string" then
                        gen = gen .. '\n    ["' .. i .. '"] = '
                    elseif type(i) == "userdata" and typeof(i) ~= "Instance" then
                        gen = gen .. "\n    [" .. string.format("nil --[[%s]]", typeof(v)) .. ")] = "
                    elseif type(i) == "userdata" then
                         gen = gen .. "\n    [game." .. i:GetFullName() .. ")] = "
                    end
                    if type(v) ~= "Instance" and type(v) ~= "userdata" then
                        gen = gen .. "object"
                    elseif type(v) == "string" then
                        gen = gen .. '"' .. v .. '"'
                    elseif type(v) == "userdata" and typeof(v) ~= "Instance" then
                        gen = gen .. string.format("nil --[[%s]]", typeof(v))
                    elseif type(v) == "userdata" then
                        gen = gen .. "game." .. v:GetFullName()
                    end
                end
                gen ..= "\n}\n\n"
            end,function()
                gen ..= "}\n-- Legacy tableToString failure! Unable to decompile."
            end)
        end)
        if not remote:IsDescendantOf(game) and not getnilrequired then
            gen = "function getNil(name,class) for _,v in next, getnilinstances()do if v.ClassName==class and v.Name==name then return v;end end end\n\n" .. gen
        end
        if logMeta and logMeta.Direction == "IN" then
            gen ..= "-- Received on: " .. v2s(remote) .. "." .. tostring(logMeta.Method or "OnClientEvent")
        elseif remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
            gen ..= v2s(remote) .. ":FireServer(unpack(args))"
        elseif remote:IsA("RemoteFunction") then
            gen = gen .. v2s(remote) .. ":InvokeServer(unpack(args))"
        elseif remote:IsA("BindableEvent") then
            gen ..= v2s(remote) .. ":Fire(unpack(args))"
        elseif remote:IsA("BindableFunction") then
            gen ..= v2s(remote) .. ":Invoke(unpack(args))"
        end
    else
        if logMeta and logMeta.Direction == "IN" then
            gen ..= "-- Received (no args) on: " .. v2s(remote) .. "." .. tostring(logMeta.Method or "OnClientEvent")
        elseif remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
            gen ..= v2s(remote) .. ":FireServer()"
        elseif remote:IsA("RemoteFunction") then
            gen ..= v2s(remote) .. ":InvokeServer()"
        elseif remote:IsA("BindableEvent") then
            gen ..= v2s(remote) .. ":Fire()"
        elseif remote:IsA("BindableFunction") then
            gen ..= v2s(remote) .. ":Invoke()"
        end
    end

    if logMeta and logMeta.Spoofed and logMeta.SpoofedArgs then
        local okSpf, spfStr = pcall(function() return v2v({spoofedArgs = logMeta.SpoofedArgs}) end)
        if okSpf and spfStr then
            gen ..= "\n\n-- Spoofed arguments sent:\n" .. spfStr
        end
    end

    if logMeta and logMeta.returnvalue and logMeta.returnvalue.captured then
        local okRet, retStr = pcall(function()
            local r = logMeta.returnvalue.data
            if logMeta.returnvalue.n == 0 then
                return "nil -- (no return values)"
            elseif logMeta.returnvalue.n == 1 then
                return v2s(r[1])
            else
                return v2v({returnValues = r})
            end
        end)
        if okRet and retStr then
            gen ..= "\n\n--[[ Return Value:\n" .. retStr .. "\n]]"
        end
    end

    if #header > 0 then
        gen = header .. "\n" .. gen
    end
    prevTables = {}
    return gen
end

--- value-to-string: value, string (out), level (indentation), parent table, var name, is from tovar
local CustomGeneration = {
    Vector3 = (function()
        local temp = {}
        for i,v in Vector3 do
            if type(v) == "vector" then
                temp[v] = `Vector3.{i}`
            end
        end
        return temp
    end)(),
    Vector2 = (function()
        local temp = {}
        for i,v in Vector2 do
            if type(v) == "userdata" then
                temp[v] = `Vector2.{i}`
            end
        end
        return temp
    end)(),
    CFrame = {
        [CFrame.identity] = "CFrame.identity"
    }
}

local number_table = {
    ["inf"] = "math.huge",
    ["-inf"] = "-math.huge",
    ["nan"] = "0/0"
}

local ufunctions
ufunctions = {
    TweenInfo = function(u)
        return `TweenInfo.new({u.Time}, {u.EasingStyle}, {u.EasingDirection}, {u.RepeatCount}, {u.Reverses}, {u.DelayTime})`
    end,
    Ray = function(u)
        local Vector3tostring = ufunctions["Vector3"]

        return `Ray.new({Vector3tostring(u.Origin)}, {Vector3tostring(u.Direction)})`
    end,
    BrickColor = function(u)
        return `BrickColor.new({u.Number})`
    end,
    NumberRange = function(u)
        return `NumberRange.new({u.Min}, {u.Max})`
    end,
    Region3 = function(u)
        local center = u.CFrame.Position
        local centersize = u.Size/2
        local Vector3tostring = ufunctions["Vector3"]

        return `Region3.new({Vector3tostring(center-centersize)}, {Vector3tostring(center+centersize)})`
    end,
    Faces = function(u)
        local faces = {}
        if u.Top then
            table.insert(faces, "Top")
        end
        if u.Bottom then
            table.insert(faces, "Enum.NormalId.Bottom")
        end
        if u.Left then
            table.insert(faces, "Enum.NormalId.Left")
        end
        if u.Right then
            table.insert(faces, "Enum.NormalId.Right")
        end
        if u.Back then
            table.insert(faces, "Enum.NormalId.Back")
        end
        if u.Front then
            table.insert(faces, "Enum.NormalId.Front")
        end
        return `Faces.new({table.concat(faces, ", ")})`
    end,
    EnumItem = function(u)
        return tostring(u)
    end,
    Enums = function(u)
        return "Enum"
    end,
    Enum = function(u)
        return `Enum.{u}`
    end,
    Vector3 = function(u)
        return CustomGeneration.Vector3[u] or `Vector3.new({u})`
    end,
    Vector2 = function(u)
        return CustomGeneration.Vector2[u] or `Vector2.new({u})`
    end,
    CFrame = function(u)
        return CustomGeneration.CFrame[u] or `CFrame.new({table.concat({u:GetComponents()},", ")})`
    end,
    PathWaypoint = function(u)
        return `PathWaypoint.new({ufunctions["Vector3"](u.Position)}, {u.Action}, "{u.Label}")`
    end,
    UDim = function(u)
        return `UDim.new({u})`
    end,
    UDim2 = function(u)
        return `UDim2.new({u})`
    end,
    Rect = function(u)
        local Vector2tostring = ufunctions["Vector2"]
        return `Rect.new({Vector2tostring(u.Min)}, {Vector2tostring(u.Max)})`
    end,
    Color3 = function(u)
        return `Color3.new({u.R}, {u.G}, {u.B})`
    end,
    RBXScriptSignal = function(u) -- The server doesnt recive this
        return "RBXScriptSignal --[[RBXScriptSignal's are not supported]]"
    end,
    RBXScriptConnection = function(u) -- The server doesnt recive this
        return "RBXScriptConnection --[[RBXScriptConnection's are not supported]]"
    end,
}

function Ext.decodeBufferPreview(b)
    if not buffer or not buffer.len or not buffer.tostring then
        return "buffer.create(0) --[[buffer library unavailable]]"
    end
    local okLen, len = pcall(buffer.len, b)
    if not okLen or type(len) ~= "number" then
        return "buffer.create(0) --[[buffer read failed]]"
    end
    local okStr, raw = pcall(buffer.tostring, b)
    if not okStr or type(raw) ~= "string" then
        return ("buffer.create(%d) --[[buffer tostring failed]]"):format(len)
    end
    local hexParts = {}
    local asciiParts = {}
    local escapedParts = {}
    local previewLimit = math.min(len, 64)
    local escapeLimit = math.min(len, 256)
    for idx = 1, escapeLimit do
        local byteVal = string.byte(raw, idx)
        escapedParts[idx] = string.format("\\x%02x", byteVal)
        if idx <= previewLimit then
            hexParts[idx] = string.format("%02X", byteVal)
            asciiParts[idx] = (byteVal >= 32 and byteVal <= 126) and string.char(byteVal) or "."
        end
    end
    local truncNote = len > escapeLimit and (" --[[truncated " .. tostring(len) .. " bytes]]") or ""
    local hexSummary = table.concat(hexParts, " ") .. (len > previewLimit and " ..." or "")
    local asciiSummary = table.concat(asciiParts, "") .. (len > previewLimit and "..." or "")
    return string.format(
        'buffer.fromstring("%s")%s --[[ len=%d | hex=%s | ascii="%s" ]]',
        table.concat(escapedParts, ""),
        truncNote,
        len,
        hexSummary,
        asciiSummary:gsub("%]%]", "] ]")
    )
end

function Ext.toUnicode(str)
    local ok, result = pcall(function()
        local parts = {}
        for _, cp in utf8.codes(str) do
            parts[#parts + 1] = tostring(cp)
        end
        return "utf8.char(" .. table.concat(parts, ", ") .. ")"
    end)
    return ok and result or nil
end

function Ext.hasNonAscii(str)
    for idx = 1, #str do
        local b = string.byte(str, idx)
        if b > 126 or (b < 32 and b ~= 9 and b ~= 10 and b ~= 13) then
            return true
        end
    end
    return false
end

function Ext.safeInstancePath(inst)
    if typeof(inst) ~= "Instance" then
        return "nil"
    end
    if inst == game then
        return "game"
    elseif inst == workspace then
        return "workspace"
    end
    local name = inst.Name
    local head
    if #name == 0 then
        head = '[""]'
    elseif Ext.hasNonAscii(name) then
        local u = Ext.toUnicode(name)
        head = "[" .. (u or ('"' .. name:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"')) .. "]"
    elseif name:match("^[%a_][%w_]*$") then
        head = "." .. name
    else
        head = '["' .. name:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"]'
    end

    if not inst.Parent then
        return head .. " --[[ PARENTED TO NIL OR DESTROYED ]]"
    end
    if inst.Parent == game then
        local okSvc, svc = pcall(game.GetService, game, inst.ClassName)
        if okSvc and svc == inst then
            return 'game:GetService("' .. inst.ClassName .. '")'
        end
    end
    if inst == Players.LocalPlayer then
        return 'game:GetService("Players").LocalPlayer'
    end
    return Ext.safeInstancePath(inst.Parent) .. head
end

local typeofv2sfunctions = {
    buffer = function(v)
        return Ext.decodeBufferPreview(v)
    end,
    number = function(v)
        local number = tostring(v)
        return number_table[number] or number
    end,
    boolean = function(v)
        return tostring(v)
    end,
    string = function(v,l)
        return formatstr(v, l)
    end,
    ["function"] = function(v) -- The server doesnt recive this
        return f2s(v)
    end,
    table = function(v, l, p, n, vtv, i, pt, path, tables, tI)
        return t2s(v, l, p, n, vtv, i, pt, path, tables, tI)
    end,
    Instance = function(v)
        local DebugId = OldDebugId(v)
        return i2p(v,generation[DebugId])
    end,
    userdata = function(v) -- The server doesnt recive this
        if configs.advancedinfo then
            if getrawmetatable(v) then
                return "newproxy(true)"
            end
            return "newproxy(false)"
        end
        return "newproxy(true)"
    end
}

local typev2sfunctions = {
    userdata = function(v,vtypeof)
        if ufunctions[vtypeof] then
            return ufunctions[vtypeof](v)
        end
        return `{vtypeof}({rawtostring(v)}) --[[Generation Failure]]`
    end,
    vector = ufunctions["Vector3"]
}


function v2s(v, l, p, n, vtv, i, pt, path, tables, tI)
    local vtypeof = typeof(v)
    local vtypeoffunc = typeofv2sfunctions[vtypeof]
    local vtypefunc = typev2sfunctions[type(v)]
    local vtype = type(v)
    if not tI then
        tI = {0}
    else
        tI[1] += 1
    end

    if vtypeoffunc then
        return vtypeoffunc(v, l, p, n, vtv, i, pt, path, tables, tI)
    elseif vtypefunc then
        return vtypefunc(v,vtypeof)
    end
    return `{vtypeof}({rawtostring(v)}) --[[Generation Failure]]`
end

--- value-to-variable
--- @param t any
function v2v(t)
    topstr = ""
    bottomstr = ""
    getnilrequired = false
    local ret = ""
    local count = 1
    for i, v in next, t do
        if type(i) == "string" and i:match("^[%a_]+[%w_]*$") then
            ret = ret .. "local " .. i .. " = " .. v2s(v, nil, nil, i, true) .. "\n"
        elseif rawtostring(i):match("^[%a_]+[%w_]*$") then
            ret = ret .. "local " .. lower(rawtostring(i)) .. "_" .. rawtostring(count) .. " = " .. v2s(v, nil, nil, lower(rawtostring(i)) .. "_" .. rawtostring(count), true) .. "\n"
        else
            ret = ret .. "local " .. type(v) .. "_" .. rawtostring(count) .. " = " .. v2s(v, nil, nil, type(v) .. "_" .. rawtostring(count), true) .. "\n"
        end
        count = count + 1
    end
    if getnilrequired then
        topstr = "function getNil(name,class) for _,v in next, getnilinstances() do if v.ClassName==class and v.Name==name then return v;end end end\n" .. topstr
    end
    if #topstr > 0 then
        ret = topstr .. "\n" .. ret
    end
    if #bottomstr > 0 then
        ret = ret .. bottomstr
    end
    return ret
end

function tabletostring(tbl: table,format: boolean)
    
end

--- table-to-string
--- @param t table
--- @param l number
--- @param p table
--- @param n string
--- @param vtv boolean
--- @param i any
--- @param pt table
--- @param path string
--- @param tables table
--- @param tI table
function t2s(t, l, p, n, vtv, i, pt, path, tables, tI)
    local globalIndex = table.find(getgenv(), t) -- checks if table is a global
    if type(globalIndex) == "string" then
        return globalIndex
    end
    if not tI then
        tI = {0}
    end
    if not path then -- sets path to empty string (so it doesn't have to manually provided every time)
        path = ""
    end
    if not l then -- sets the level to 0 (for indentation) and tables for logging tables it already serialized
        l = 0
        tables = {}
    end
    if not p then -- p is the previous table but doesn't really matter if it's the first
        p = t
    end
    for _, v in next, tables do -- checks if the current table has been serialized before
        if n and rawequal(v, t) then
            bottomstr = bottomstr .. "\n" .. rawtostring(n) .. rawtostring(path) .. " = " .. rawtostring(n) .. rawtostring(({v2p(v, p)})[2])
            return "{} --[[DUPLICATE]]"
        end
    end
    table.insert(tables, t) -- logs table to past tables
    local s =  "{" -- start of serialization
    local size = 0
    l += indent -- set indentation level
    for k, v in next, t do -- iterates over table
        size = size + 1 -- changes size for max limit
        if size > (getgenv().SimpleSpyMaxTableSize or 1000) then
            s = s .. "\n" .. string.rep(" ", l) .. "-- MAXIMUM TABLE SIZE REACHED, CHANGE 'getgenv().SimpleSpyMaxTableSize' TO ADJUST MAXIMUM SIZE "
            break
        end
        if rawequal(k, t) then -- checks if the table being iterated over is being used as an index within itself (yay, lua)
            bottomstr ..= `\n{n}{path}[{n}{path}] = {(rawequal(v,k) and `{n}{path}` or v2s(v, l, p, n, vtv, k, t, `{path}[{n}{path}]`, tables))}`
            --bottomstr = bottomstr .. "\n" .. rawtostring(n) .. rawtostring(path) .. "[" .. rawtostring(n) .. rawtostring(path) .. "]" .. " = " .. (rawequal(v, k) and rawtostring(n) .. rawtostring(path) or v2s(v, l, p, n, vtv, k, t, path .. "[" .. rawtostring(n) .. rawtostring(path) .. "]", tables))
            size -= 1
            continue
        end
        local currentPath = "" -- initializes the path of 'v' within 't'
        if type(k) == "string" and k:match("^[%a_]+[%w_]*$") then -- cleanly handles table path generation (for the first half)
            currentPath = "." .. k
        else
            currentPath = "[" .. v2s(k, l, p, n, vtv, k, t, path .. currentPath, tables, tI) .. "]"
        end
        if size % 100 == 0 then
            scheduleWait()
        end
        -- actually serializes the member of the table
        s = s .. "\n" .. string.rep(" ", l) .. "[" .. v2s(k, l, p, n, vtv, k, t, path .. currentPath, tables, tI) .. "] = " .. v2s(v, l, p, n, vtv, k, t, path .. currentPath, tables, tI) .. ","
    end
    if #s > 1 then -- removes the last comma because it looks nicer (no way to tell if it's done 'till it's done so...)
        s = s:sub(1, #s - 1)
    end
    if size > 0 then -- cleanly indents the last curly bracket
        s = s .. "\n" .. string.rep(" ", l - indent)
    end
    return s .. "}"
end

--- function-to-string
function f2s(f)
    for k, x in next, getgenv() do
        local isgucci, gpath
        if rawequal(x, f) then
            isgucci, gpath = true, ""
        elseif type(x) == "table" then
            isgucci, gpath = v2p(f, x)
        end
        if isgucci and type(k) ~= "function" then
            if type(k) == "string" and k:match("^[%a_]+[%w_]*$") then
                return k .. gpath
            else
                return "getgenv()[" .. v2s(k) .. "]" .. gpath
            end
        end
    end
    
    if configs.funcEnabled then
        local funcname = info(f,"n")
        
        if funcname and funcname:match("^[%a_]+[%w_]*$") then
            return `function {funcname}() end -- Function Called: {funcname}`
        end
    end
    return tostring(f)
end

--- instance-to-path
--- @param i userdata
function i2p(i,customgen)
    if customgen then
        return customgen
    end
    local player = getplayer(i)
    local parent = i
    local out = ""
    if parent == nil then
        return "nil"
    elseif player then
        while true do
            if parent and parent == player.Character then
                if player == Players.LocalPlayer then
                    return 'game:GetService("Players").LocalPlayer.Character' .. out
                else
                    return i2p(player) .. ".Character" .. out
                end
            else
                if parent.Name:match("[%a_]+[%w+]*") ~= parent.Name then
                    out = ':FindFirstChild(' .. formatstr(parent.Name) .. ')' .. out
                else
                    out = "." .. parent.Name .. out
                end
            end
            task.wait()
            parent = parent.Parent
        end
    elseif parent ~= game then
        while true do
            if parent and parent.Parent == game then
                if game:FindService(parent.ClassName) then  -- You arent getting clout off of this
                    if lower(parent.ClassName) == "workspace" then
                        return `workspace{out}`
                    else
                        return 'game:GetService("' .. parent.ClassName .. '")' .. out
                    end
                else
                    if parent.Name:match("[%a_]+[%w_]*") then
                        return "game." .. parent.Name .. out
                    else
                        return 'game:FindFirstChild(' .. formatstr(parent.Name) .. ')' .. out
                    end
                end
            elseif not parent.Parent then
                getnilrequired = true
                return 'getNil(' .. formatstr(parent.Name) .. ', "' .. parent.ClassName .. '")' .. out
            else
                if parent.Name:match("[%a_]+[%w_]*") ~= parent.Name then
                    out = ':WaitForChild(' .. formatstr(parent.Name) .. ')' .. out
                else
                    out = ':WaitForChild("' .. parent.Name .. '")'..out
                end
            end
            if i:IsDescendantOf(Players.LocalPlayer) then
                return 'game:GetService("Players").LocalPlayer'..out
            end
            parent = parent.Parent
            task.wait()
        end
    else
        return "game"
    end
end

--- Gets the player an instance is descended from
function getplayer(instance)
    for _, v in next, Players:GetPlayers() do
        if v.Character and (instance:IsDescendantOf(v.Character) or instance == v.Character) then
            return v
        end
    end
end

--- value-to-path (in table)
function v2p(x, t, path, prev)
    if not path then
        path = ""
    end
    if not prev then
        prev = {}
    end
    if rawequal(x, t) then
        return true, ""
    end
    for i, v in next, t do
        if rawequal(v, x) then
            if type(i) == "string" and i:match("^[%a_]+[%w_]*$") then
                return true, (path .. "." .. i)
            else
                return true, (path .. "[" .. v2s(i) .. "]")
            end
        end
        if type(v) == "table" then
            local duplicate = false
            for _, y in next, prev do
                if rawequal(y, v) then
                    duplicate = true
                end
            end
            if not duplicate then
                table.insert(prev, t)
                local found
                found, p = v2p(x, v, path, prev)
                if found then
                    if type(i) == "string" and i:match("^[%a_]+[%w_]*$") then
                        return true, "." .. i .. p
                    else
                        return true, "[" .. v2s(i) .. "]" .. p
                    end
                end
            end
        end
    end
    return false, ""
end

--- format s: string, byte encrypt (for weird symbols + Unicode-safe H6)
function formatstr(s, indentation)
    if not indentation then
        indentation = 0
    end
    if #s > 0 and #s <= 256 and Ext.hasNonAscii(s) then
        local okLen, utfLen = pcall(utf8.len, s)
        if okLen and utfLen then
            local uni = Ext.toUnicode(s)
            if uni then
                return uni
            end
        end
    end
    local handled, reachedMax = handlespecials(s, indentation)
    return '"' .. handled .. '"' .. (reachedMax and " --[[ MAXIMUM STRING SIZE REACHED, CHANGE 'getgenv().SimpleSpyMaxStringSize' TO ADJUST MAXIMUM SIZE ]]" or "")
end

--- Adds \'s to the text as a replacement to whitespace chars and other things because string.format can't yayeet

local function isFinished(coroutines: table)
    for _, v in next, coroutines do
        if status(v) == "running" then
            return false
        end
    end
    return true
end

local specialstrings = {
    ["\n"] = function(thread,index)
        resume(thread,index,"\\n")
    end,
    ["\t"] = function(thread,index)
        resume(thread,index,"\\t")
    end,
    ["\\"] = function(thread,index)
        resume(thread,index,"\\\\")
    end,
    ['"'] = function(thread,index)
        resume(thread,index,"\\\"")
    end
}

function handlespecials(s, indentation)
    local i = 0
    local n = 1
    local coroutines = {}
    local coroutineFunc = function(i, r)
        s = s:sub(0, i - 1) .. r .. s:sub(i + 1, -1)
    end
    local timeout = 0
    repeat
        i += 1
        if timeout >= 10 then
            task.wait()
            timeout = 0
        end
        local char = s:sub(i, i)

        if byte(char) then
            timeout += 1
            local c = create(coroutineFunc)
            table.insert(coroutines, c)
            local specialfunc = specialstrings[char]

            if specialfunc then
                specialfunc(c,i)
                i += 1
            elseif byte(char) > 126 or byte(char) < 32 then
                resume(c, i, "\\" .. byte(char))
                -- s = s:sub(0, i - 1) .. "\\" .. byte(char) .. s:sub(i + 1, -1)
                i += #rawtostring(byte(char))
            end
            if i >= n * 100 then
                local extra = string.format('" ..\n%s"', string.rep(" ", indentation + indent))
                s = s:sub(0, i) .. extra .. s:sub(i + 1, -1)
                i += #extra
                n += 1
            end
        end
    until char == "" or i > (getgenv().SimpleSpyMaxStringSize or 10000)
    while not isFinished(coroutines) do
        RunService.Heartbeat:Wait()
    end
    clear(coroutines)
    if i > (getgenv().SimpleSpyMaxStringSize or 10000) then
        s = string.sub(s, 0, getgenv().SimpleSpyMaxStringSize or 10000)
        return s, true
    end
    return s, false
end

--- finds script from 'src' from getinfo, returns nil if not found
--- @param src string
function getScriptFromSrc(src)
    local realPath
    local runningTest
    --- @type number
    local s, e
    local match = false
    if src:sub(1, 1) == "=" then
        realPath = game
        s = 2
    else
        runningTest = src:sub(2, e and e - 1 or -1)
        for _, v in next, getnilinstances() do
            if v.Name == runningTest then
                realPath = v
                break
            end
        end
        s = #runningTest + 1
    end
    if realPath then
        e = src:sub(s, -1):find("%.")
        local i = 0
        repeat
            i += 1
            if not e then
                runningTest = src:sub(s, -1)
                local test = realPath.FindFirstChild(realPath, runningTest)
                if test then
                    realPath = test
                end
                match = true
            else
                runningTest = src:sub(s, e)
                local test = realPath.FindFirstChild(realPath, runningTest)
                local yeOld = e
                if test then
                    realPath = test
                    s = e + 2
                    e = src:sub(e + 2, -1):find("%.")
                    e = e and e + yeOld or e
                else
                    e = src:sub(e + 2, -1):find("%.")
                    e = e and e + yeOld or e
                end
            end
        until match or i >= 50
    end
    return realPath
end

--- schedules the provided function (and calls it with any args after)

function schedule(f, ...)
    table.insert(scheduled, {f, ...})
end

--- yields the current thread until the scheduler gives the ok
function scheduleWait()
    local thread = running()
    schedule(function()
        resume(thread)
    end)
    yield()
end

--- the big (well tbh small now) boi task scheduler himself, handles p much anything as quicc as possible
local function taskscheduler()
    if not toggle then
        scheduled = {}
        return
    end
    if #scheduled > SIMPLESPYCONFIG_MaxRemotes + 100 then
        table.remove(scheduled, #scheduled)
    end
    if #scheduled > 0 then
        local currentf = scheduled[1]
        table.remove(scheduled, 1)
        if type(currentf) == "table" and type(currentf[1]) == "function" then
            pcall(unpack(currentf))
        end
    end
end

local function tablecheck(tabletocheck,instance,id)
    return tabletocheck[id] or tabletocheck[instance.Name]
end

function Ext.isSupportedOutgoing(remote, methodLower)
    if IsA(remote, "RemoteEvent") and methodLower == "fireserver" then
        return true, "event"
    elseif configs.unreliableenabled and IsA(remote, "UnreliableRemoteEvent") and methodLower == "fireserver" then
        return true, "unreliable"
    elseif IsA(remote, "RemoteFunction") and methodLower == "invokeserver" then
        return true, "function"
    elseif configs.logbindables and IsA(remote, "BindableEvent") and methodLower == "fire" then
        return true, "bindable_event"
    elseif configs.logbindables and IsA(remote, "BindableFunction") and methodLower == "invoke" then
        return true, "bindable_function"
    end
    return false, nil
end

function Ext.resolveSpoofRule(remote, id)
    if not configs.spoofenabled then
        return nil
    end
    return Ext.spooflist[id] or Ext.spooflist[remote.Name]
end

function Ext.applySpoof(rule, remote, args, method)
    if type(rule) == "function" then
        local ok, newArgs, shouldBlock = pcall(rule, remote, deepclone(args), method)
        if ok then
            if shouldBlock == true then
                return nil, true, false
            end
            if type(newArgs) == "table" then
                return newArgs, false, true
            end
        end
        return args, false, false
    elseif type(rule) == "table" then
        return rule, false, true
    end
    return args, false, false
end

function SimpleSpy:SetSpoof(target, handlerOrArgs)
    local key = target
    if typeof(target) == "Instance" then
        key = OldDebugId(target)
    end
    if type(key) ~= "string" then
        return false
    end
    Ext.spooflist[key] = handlerOrArgs
    return true
end

function SimpleSpy:RemoveSpoof(target)
    local key = target
    if typeof(target) == "Instance" then
        key = OldDebugId(target)
    end
    if type(key) == "string" then
        Ext.spooflist[key] = nil
    end
end

function SimpleSpy:ClearSpoofs()
    clear(Ext.spooflist)
end

function SimpleSpy:GetSpoofs()
    return Ext.spooflist
end

function remoteHandler(data)
    if configs.autoblock then
        local id = data.id

        if excluding[id] then
            return
        end
        if not history[id] then
            history[id] = {badOccurances = 0, lastCall = tick()}
        end
        if tick() - history[id].lastCall < 1 then
            history[id].badOccurances += 1
            return
        else
            history[id].badOccurances = 0
        end
        if history[id].badOccurances > 3 then
            excluding[id] = true
            return
        end
        history[id].lastCall = tick()
    end

    if data.direction == "STATE" then
        newRemote("state", data)
        return
    end

    if data.direction == "IN" then
        if data.remote:IsA("RemoteFunction") then
            newRemote("incoming_function", data)
        else
            newRemote("incoming_event", data)
        end
        return
    end

    local m = lower(data.method)
    if data.remote:IsA("RemoteEvent") and m == "fireserver" then
        newRemote("event", data)
    elseif data.remote:IsA("UnreliableRemoteEvent") and m == "fireserver" then
        newRemote("unreliable", data)
    elseif data.remote:IsA("RemoteFunction") and m == "invokeserver" then
        newRemote("function", data)
    elseif data.remote:IsA("BindableEvent") and m == "fire" then
        newRemote("bindable_event", data)
    elseif data.remote:IsA("BindableFunction") and m == "invoke" then
        newRemote("bindable_function", data)
    end
end

function Ext.attachIncomingRemote(obj)
    if not configs.logincoming then
        return
    end
    if typeof(obj) ~= "Instance" or Ext.isInternalInstance(obj) then
        return
    end

    if IsA(obj, "RemoteEvent") or IsA(obj, "UnreliableRemoteEvent") then
        if Ext.incomingConnections[obj] then
            return
        end
        local ok, conn = pcall(function()
            return obj.OnClientEvent:Connect(function(...)
                if not toggle or not configs.logincoming then
                    return
                end
                local remote = cloneref(obj)
                local id = ThreadGetDebugId(remote)
                local args = table.pack(...)
                if not tablecheck(blacklist, remote, id) and not IsCyclicTable(args) then
                    local data = {
                        method = "OnClientEvent",
                        direction = "IN",
                        remote = remote,
                        args = deepclone(args),
                        metamethod = "OnClientEvent",
                        blockcheck = false,
                        fromExecutor = false,
                        id = id,
                        returnvalue = {}
                    }
                    schedule(remoteHandler, data)
                end
            end)
        end)
        if ok and conn then
            Ext.incomingConnections[obj] = conn
        end
    elseif IsA(obj, "RemoteFunction") and Ext.getcallbackvalue then
        pcall(function()
            local cb = Ext.getcallbackvalue(obj, "OnClientInvoke")
            if type(cb) == "function" and not Ext.wrappedClientInvokes[cb] then
                local wrapper
                wrapper = function(...)
                    if not toggle or not configs.logincoming then
                        return cb(...)
                    end
                    local remote = cloneref(obj)
                    local id = ThreadGetDebugId(remote)
                    local args = table.pack(...)
                    local ret = table.pack(cb(...))
                    if not tablecheck(blacklist, remote, id) and not IsCyclicTable(args) then
                        local data = {
                            method = "OnClientInvoke",
                            direction = "IN",
                            remote = remote,
                            args = deepclone(args),
                            metamethod = "OnClientInvoke",
                            blockcheck = false,
                            fromExecutor = false,
                            id = id,
                            returnvalue = configs.logreturnvalues and {
                                captured = true,
                                n = ret.n,
                                data = deepclone(ret)
                            } or {}
                        }
                        schedule(remoteHandler, data)
                    end
                    return unpack(ret, 1, ret.n)
                end
                Ext.wrappedClientInvokes[wrapper] = true
                obj.OnClientInvoke = wrapper
            end
        end)
    end
end

function Ext.enableIncomingSpy()
    if Ext.incomingDescendantConn then
        Ext.incomingDescendantConn:Disconnect()
        Ext.incomingDescendantConn = nil
    end
    for _, inst in next, game:GetDescendants() do
        if IsA(inst, "RemoteEvent") or IsA(inst, "UnreliableRemoteEvent") or IsA(inst, "RemoteFunction") then
            Ext.attachIncomingRemote(inst)
        end
    end
    Ext.incomingDescendantConn = game.DescendantAdded:Connect(function(inst)
        if configs.logincoming and (IsA(inst, "RemoteEvent") or IsA(inst, "UnreliableRemoteEvent") or IsA(inst, "RemoteFunction")) then
            Ext.attachIncomingRemote(inst)
        end
    end)
end

function Ext.disableIncomingSpy()
    if Ext.incomingDescendantConn then
        Ext.incomingDescendantConn:Disconnect()
        Ext.incomingDescendantConn = nil
    end
    for obj, conn in next, Ext.incomingConnections do
        pcall(conn.Disconnect, conn)
        Ext.incomingConnections[obj] = nil
    end
end

local newindex = function(method,originalfunction,...)
    if typeof(...) == 'Instance' then
        local rawObj = (...)
        if Ext.isInternalInstance(rawObj) then
            return originalfunction(...)
        end
        local remote = cloneref(rawObj)
        local supported = Ext.isSupportedOutgoing(remote, lower(method))

        if supported then
            local fromExec = checkcaller()
            if not configs.logcheckcaller and fromExec then return originalfunction(...) end
            local id = ThreadGetDebugId(remote)
            local blockcheck = tablecheck(blocklist,remote,id)
            local args = table.pack(select(2,...))

            local sendArgs = args
            local spoofed = false
            local spoofRule = not blockcheck and Ext.resolveSpoofRule(remote, id) or nil
            if spoofRule then
                local modArgs, spoofBlock, didSpoof = Ext.applySpoof(spoofRule, remote, args, method)
                if spoofBlock then
                    blockcheck = true
                elseif didSpoof and modArgs then
                    sendArgs = modArgs
                    spoofed = true
                end
            end

            local data
            if not tablecheck(blacklist,remote,id) and not IsCyclicTable(args) then
                data = {
                    method = method,
                    direction = "OUT",
                    remote = remote,
                    args = deepclone(args),
                    spoofed = spoofed,
                    spoofedargs = spoofed and deepclone(sendArgs) or nil,
                    fromExecutor = fromExec,
                    infofunc = nil,
                    callingscript = nil,
                    metamethod = "__index",
                    blockcheck = blockcheck,
                    id = id,
                    returnvalue = {}
                }

                if configs.funcEnabled then
                    data.infofunc = info(2,"f")
                    local calling = getcallingscript()
                    data.callingscript = calling and cloneref(calling) or nil
                end

                schedule(remoteHandler,data)
            end
            args = nil
            if blockcheck then return end

            local isFuncCall = IsA(remote, "RemoteFunction") or IsA(remote, "BindableFunction")
            if configs.logreturnvalues and isFuncCall and data then
                local ret
                if spoofed then
                    ret = table.pack(originalfunction(rawObj, unpack(sendArgs, 1, sendArgs.n or #sendArgs)))
                else
                    ret = table.pack(originalfunction(...))
                end
                data.returnvalue.captured = true
                data.returnvalue.n = ret.n
                if not IsCyclicTable(ret) then
                    data.returnvalue.data = deepclone(ret)
                else
                    data.returnvalue.data = { "-- Cyclic table returned" }
                    data.returnvalue.n = 1
                end
                return unpack(ret, 1, ret.n)
            end

            if spoofed then
                return originalfunction(rawObj, unpack(sendArgs, 1, sendArgs.n or #sendArgs))
            end
        end
    end
    return originalfunction(...)
end

local newnamecall = newcclosure(function(...)
    local method = getnamecallmethod()

    if method then
        local methodLower = lower(method)
        if methodLower == "fireserver" or methodLower == "invokeserver" or methodLower == "fire" or methodLower == "invoke" then
            if typeof(...) == 'Instance' then
                local rawObj = (...)
                if Ext.isInternalInstance(rawObj) then
                    return originalnamecall(...)
                end
                local remote = cloneref(rawObj)
                local supported = Ext.isSupportedOutgoing(remote, methodLower)

                if supported then
                    local fromExec = checkcaller()
                    if not configs.logcheckcaller and fromExec then return originalnamecall(...) end
                    local id = ThreadGetDebugId(remote)
                    local blockcheck = tablecheck(blocklist,remote,id)
                    local args = table.pack(select(2,...))

                    local sendArgs = args
                    local spoofed = false
                    local spoofRule = not blockcheck and Ext.resolveSpoofRule(remote, id) or nil
                    if spoofRule then
                        local modArgs, spoofBlock, didSpoof = Ext.applySpoof(spoofRule, remote, args, method)
                        if spoofBlock then
                            blockcheck = true
                        elseif didSpoof and modArgs then
                            sendArgs = modArgs
                            spoofed = true
                        end
                    end

                    local data
                    if not tablecheck(blacklist,remote,id) and not IsCyclicTable(args) then
                        data = {
                            method = method,
                            direction = "OUT",
                            remote = remote,
                            args = deepclone(args),
                            spoofed = spoofed,
                            spoofedargs = spoofed and deepclone(sendArgs) or nil,
                            fromExecutor = fromExec,
                            infofunc = nil,
                            callingscript = nil,
                            metamethod = "__namecall",
                            blockcheck = blockcheck,
                            id = id,
                            returnvalue = {}
                        }

                        if configs.funcEnabled then
                            data.infofunc = info(2,"f")
                            local calling = getcallingscript()
                            data.callingscript = calling and cloneref(calling) or nil
                        end

                        schedule(remoteHandler,data)
                    end
                    args = nil
                    if blockcheck then return end

                    local isFuncCall = IsA(remote, "RemoteFunction") or IsA(remote, "BindableFunction")
                    if configs.logreturnvalues and isFuncCall and data then
                        if setnamecallmethod then setnamecallmethod(method) end
                        local ret
                        if spoofed then
                            ret = table.pack(originalnamecall(rawObj, unpack(sendArgs, 1, sendArgs.n or #sendArgs)))
                        else
                            ret = table.pack(originalnamecall(...))
                        end
                        data.returnvalue.captured = true
                        data.returnvalue.n = ret.n
                        if not IsCyclicTable(ret) then
                            data.returnvalue.data = deepclone(ret)
                        else
                            data.returnvalue.data = { "-- Cyclic table returned" }
                            data.returnvalue.n = 1
                        end
                        return unpack(ret, 1, ret.n)
                    end

                    if spoofed then
                        if setnamecallmethod then setnamecallmethod(method) end
                        return originalnamecall(rawObj, unpack(sendArgs, 1, sendArgs.n or #sendArgs))
                    end
                end
            end
        end
    end
    return originalnamecall(...)
end)

local newFireServer = newcclosure(function(...)
    return newindex("FireServer",originalEvent,...)
end)

local newInvokeServer = newcclosure(function(...)
    return newindex("InvokeServer",originalFunction,...)
end)

Ext.newUnreliableFireServer = newcclosure(function(...)
    return newindex("FireServer",Ext.originalUnreliableEvent,...)
end)

Ext.newBindableFire = newcclosure(function(...)
    return newindex("Fire",Ext.originalBindableEvent,...)
end)

Ext.newBindableInvoke = newcclosure(function(...)
    return newindex("Invoke",Ext.originalBindableFunction,...)
end)

function Ext.disableStateWatcher()
    for _, conn in next, Ext.stateWatchConnections do
        pcall(conn.Disconnect, conn)
    end
    clear(Ext.stateWatchConnections)
end

function Ext.watchInstanceState(inst)
    if typeof(inst) ~= "Instance" or Ext.isInternalInstance(inst) then
        return
    end
    local okA, connA = pcall(function()
        return inst.AttributeChanged:Connect(function(attrName)
            if not toggle or not configs.statewatcher then return end
            local val = inst:GetAttribute(attrName)
            schedule(remoteHandler, {
                method = "AttributeChanged",
                direction = "STATE",
                remote = cloneref(inst),
                args = { attrName, val },
                id = ThreadGetDebugId(inst) .. ":" .. tostring(attrName),
                returnvalue = {}
            })
        end)
    end)
    if okA and connA then
        table.insert(Ext.stateWatchConnections, connA)
    end
    if IsA(inst, "ValueBase") then
        local okV, connV = pcall(function()
            return inst.Changed:Connect(function(newVal)
                if not toggle or not configs.statewatcher then return end
                schedule(remoteHandler, {
                    method = "ValueChanged",
                    direction = "STATE",
                    remote = cloneref(inst),
                    args = { "Value", newVal },
                    id = ThreadGetDebugId(inst),
                    returnvalue = {}
                })
            end)
        end)
        if okV and connV then
            table.insert(Ext.stateWatchConnections, connV)
        end
    end
end

function SimpleSpy:WatchState(inst)
    Ext.watchInstanceState(inst)
end

function SimpleSpy:DisableStateWatch()
    Ext.disableStateWatcher()
end

function Ext.enableDefaultStateWatcher()
    Ext.disableStateWatcher()
    local rs = SafeGetService("ReplicatedStorage")
    Ext.watchInstanceState(rs)
    if Players.LocalPlayer then
        Ext.watchInstanceState(Players.LocalPlayer)
    end
    for _, desc in next, rs:GetDescendants() do
        if IsA(desc, "ValueBase") then
            Ext.watchInstanceState(desc)
        end
    end
end

local function disablehooks()
    Ext.disableIncomingSpy()
    Ext.disableStateWatcher()
    if synv3 then
        pcall(unhook, getrawmetatable(game).__namecall, originalnamecall)
        pcall(unhook, Instance.new("RemoteEvent").FireServer, originalEvent)
        pcall(unhook, Instance.new("RemoteFunction").InvokeServer, originalFunction)
        if Ext.originalUnreliableEvent then
            pcall(unhook, Instance.new("UnreliableRemoteEvent").FireServer, Ext.originalUnreliableEvent)
        end
        pcall(unhook, Instance.new("BindableEvent").Fire, Ext.originalBindableEvent)
        pcall(unhook, Instance.new("BindableFunction").Invoke, Ext.originalBindableFunction)
        pcall(restorefunction, originalnamecall)
        pcall(restorefunction, originalEvent)
        pcall(restorefunction, originalFunction)
        if Ext.originalUnreliableEvent then pcall(restorefunction, Ext.originalUnreliableEvent) end
        pcall(restorefunction, Ext.originalBindableEvent)
        pcall(restorefunction, Ext.originalBindableFunction)
    else
        if hookmetamethod then
            pcall(hookmetamethod, game, "__namecall", originalnamecall)
        else
            pcall(hookfunction, getrawmetatable(game).__namecall, originalnamecall)
        end
        pcall(hookfunction, Instance.new("RemoteEvent").FireServer, originalEvent)
        pcall(hookfunction, Instance.new("RemoteFunction").InvokeServer, originalFunction)
        if Ext.originalUnreliableEvent then
            pcall(hookfunction, Instance.new("UnreliableRemoteEvent").FireServer, Ext.originalUnreliableEvent)
        end
        pcall(hookfunction, Instance.new("BindableEvent").Fire, Ext.originalBindableEvent)
        pcall(hookfunction, Instance.new("BindableFunction").Invoke, Ext.originalBindableFunction)
    end
end

--- Toggles on and off the remote spy
function toggleSpy()
    if not toggle then
        local oldnamecall
        if synv3 then
            oldnamecall = hook(getrawmetatable(game).__namecall,clonefunction(newnamecall))
            originalEvent = hook(Instance.new("RemoteEvent").FireServer, clonefunction(newFireServer))
            originalFunction = hook(Instance.new("RemoteFunction").InvokeServer, clonefunction(newInvokeServer))
            if Ext.unreliableRemoteEvent then
                local okU, origU = pcall(hook, Ext.unreliableRemoteEvent.FireServer, clonefunction(Ext.newUnreliableFireServer))
                if okU and origU then Ext.originalUnreliableEvent = origU end
            end
            local okBE, origBE = pcall(hook, Ext.bindableEvent.Fire, clonefunction(Ext.newBindableFire))
            if okBE and origBE then Ext.originalBindableEvent = origBE end
            local okBF, origBF = pcall(hook, Ext.bindableFunction.Invoke, clonefunction(Ext.newBindableInvoke))
            if okBF and origBF then Ext.originalBindableFunction = origBF end
        else
            if hookmetamethod then
                oldnamecall = hookmetamethod(game, "__namecall", clonefunction(newnamecall))
            else
                oldnamecall = hookfunction(getrawmetatable(game).__namecall,clonefunction(newnamecall))
            end
            originalEvent = hookfunction(Instance.new("RemoteEvent").FireServer, clonefunction(newFireServer))
            originalFunction = hookfunction(Instance.new("RemoteFunction").InvokeServer, clonefunction(newInvokeServer))
            if Ext.unreliableRemoteEvent then
                local okU, origU = pcall(hookfunction, Ext.unreliableRemoteEvent.FireServer, clonefunction(Ext.newUnreliableFireServer))
                if okU and origU then Ext.originalUnreliableEvent = origU end
            end
            local okBE, origBE = pcall(hookfunction, Ext.bindableEvent.Fire, clonefunction(Ext.newBindableFire))
            if okBE and origBE then Ext.originalBindableEvent = origBE end
            local okBF, origBF = pcall(hookfunction, Ext.bindableFunction.Invoke, clonefunction(Ext.newBindableInvoke))
            if okBF and origBF then Ext.originalBindableFunction = origBF end
        end
        originalnamecall = originalnamecall or function(...)
            return oldnamecall(...)
        end
        if configs.logincoming then
            Ext.enableIncomingSpy()
        end
    else
        disablehooks()
    end
end

--- Toggles between the two remotespy methods (hookfunction currently = disabled)
function toggleSpyMethod()
    toggleSpy()
    toggle = not toggle
end

--- Shuts down the remote spy
local function shutdown()
    if schedulerconnect then
        schedulerconnect:Disconnect()
    end
    for _, connection in next, connections do
        connection:Disconnect()
    end
    for i,v in next, running_threads do
        if ThreadIsNotDead(v) then
            close(v)
        end
    end
    clear(running_threads)
    clear(connections)
    clear(logs)
    clear(Ext.groupedLogs)
    clear(remoteLogs)
    clear(Ext.spooflist)
    disablehooks()
    SimpleSpy3:Destroy()
    Storage:Destroy()
    UserInputService.MouseIconEnabled = true
    getgenv().SimpleSpyExecuted = false
end

-- main
if not getgenv().SimpleSpyExecuted then
    local succeeded,err = pcall(function()
        if not RunService:IsClient() then
            error("SimpleSpy cannot run on the server!")
        end
        getgenv().SimpleSpyShutdown = shutdown
        onToggleButtonClick()
        if not hookmetamethod then
            ErrorPrompt("Simple Spy V3 will not function to it's fullest capablity due to your executor not supporting hookmetamethod.",true)
        end
        codebox = Highlight.new(CodeBox)
        Ext.lastRawCode = ""
        Ext.toastSeq = 0
        function Ext.showToast(msg, isError)
            Ext.toastSeq = (Ext.toastSeq or 0) + 1
            local seq = Ext.toastSeq
            TextLabel.Text = tostring(msg)
            if Ext.StatusToast then
                Ext.StatusToast.Text = " " .. tostring(msg)
                Ext.StatusToast.BackgroundColor3 = isError and Color3.fromRGB(68, 22, 26) or Color3.fromRGB(16, 46, 38)
                Ext.StatusToast.TextColor3 = isError and Color3.fromRGB(255, 145, 145) or Color3.fromRGB(110, 245, 200)
                Ext.StatusToast.Visible = true
                delay(2.5, function()
                    if Ext.toastSeq == seq and Ext.StatusToast then
                        Ext.StatusToast.Visible = false
                    end
                end)
            end
        end
        local origSetRaw = codebox.setRaw
        codebox.setRaw = function(self, raw)
            Ext.lastRawCode = type(raw) == "string" and raw or ""
            return origSetRaw(self, raw)
        end
        logthread(spawn(function()
            local suc,err = pcall(game.HttpGet,game,"https://raw.githubusercontent.com/78n/SimpleSpy/main/UpdateLog.lua")
            codebox:setRaw((suc and err) or "")
        end))
        getgenv().SimpleSpy = SimpleSpy
        getgenv().getNil = function(name,class)
			for _,v in next, getnilinstances() do
				if v.ClassName == class and v.Name == name then
					return v;
				end
			end
		end
        Background.MouseEnter:Connect(function(...)
            mouseInGui = true
            mouseEntered()
        end)
        Background.MouseLeave:Connect(function(...)
            mouseInGui = false
            mouseEntered()
        end)
        TextLabel:GetPropertyChangedSignal("Text"):Connect(scaleToolTip)
        -- TopBar.InputBegan:Connect(onBarInput)
        MinimizeButton.MouseButton1Click:Connect(toggleMinimize)
        MaximizeButton.MouseButton1Click:Connect(toggleSideTray)
        Simple.MouseButton1Click:Connect(onToggleButtonClick)
        CloseButton.MouseEnter:Connect(onXButtonHover)
        CloseButton.MouseLeave:Connect(onXButtonUnhover)
        Simple.MouseEnter:Connect(onToggleButtonHover)
        Simple.MouseLeave:Connect(onToggleButtonUnhover)
        CloseButton.MouseButton1Click:Connect(shutdown)
        table.insert(connections, UserInputService.InputBegan:Connect(backgroundUserInput))
        connectResize()
        SimpleSpy3.Enabled = true
        logthread(spawn(function()
            delay(1,onToggleButtonUnhover)
        end))
        schedulerconnect = RunService.Heartbeat:Connect(taskscheduler)
        bringBackOnResize()
        SimpleSpy3.Parent = (gethui and gethui()) or (syn and syn.protect_gui and syn.protect_gui(SimpleSpy3)) or CoreGui
        logthread(spawn(function()
            local lp = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer
            generation = {
                [OldDebugId(lp)] = 'game:GetService("Players").LocalPlayer',
                [OldDebugId(lp:GetMouse())] = 'game:GetService("Players").LocalPlayer:GetMouse',
                [OldDebugId(game)] = "game",
                [OldDebugId(workspace)] = "workspace"
            }
        end))
    end)
    if succeeded then
        getgenv().SimpleSpyExecuted = true
    else
        shutdown()
        ErrorPrompt("An error has occured:\n"..rawtostring(err))
        return
    end
else
    SimpleSpy3:Destroy()
    return
end

function SimpleSpy:newButton(name, description, onClick)
    return newButton(name, description, onClick)
end

----- ADD ONS ----- (easily add or remove additonal functionality to the RemoteSpy!)
--[[
    Some helpful things:
        - add your function in here, and create buttons for them through the 'newButton' function
        - the first argument provided is the TextButton the player clicks to run the function
        - generated scripts are generated when the namecall is initially fired and saved in remoteFrame objects
        - blacklisted remotes will be ignored directly in namecall (less lag)
        - the properties of a 'remoteFrame' object:
            {
                Name: (string) The name of the Remote
                GenScript: (string) The generated script that appears in the codebox (generated when namecall fired)
                Source: (Instance (LocalScript)) The script that fired/invoked the remote
                Remote: (Instance (RemoteEvent) | Instance (RemoteFunction)) The remote that was fired/invoked
                Log: (Instance (TextButton)) The button being used for the remote (same as 'selected.Log')
            }
        - globals list: (contact @exx#9394 for more information or if you have suggestions for more to be added)
            - closed: (boolean) whether or not the GUI is currently minimized
            - logs: (table[remoteFrame]) full of remoteFrame objects (properties listed above)
            - selected: (remoteFrame) the currently selected remoteFrame (properties listed above)
            - blacklist: (string[] | Instance[] (RemoteEvent) | Instance[] (RemoteFunction)) an array of blacklisted names and remotes
            - codebox: (Instance (TextBox)) the textbox that holds all the code- cleared often
]]
-- Copies the contents of the codebox
newButton(
    "Copy Code",
    function() return "Click to copy code" end,
    function()
        setclipboard(codebox:getString())
        TextLabel.Text = "Copied successfully!"
    end
)

--- Copies the source script (that fired the remote)
newButton(
    "Copy Remote",
    function() return "Click to copy the path of the remote" end,
    function()
        if selected and selected.Remote then
            setclipboard(v2s(selected.Remote))
            TextLabel.Text = "Copied!"
        end
    end
)

-- Executes the contents of the codebox through loadstring (uses exact uncorrupted source + visible toast + console log)
newButton("Run Code",
    function() return "Click to execute the current CodeBox Luau script via loadstring" end,
    function()
        local boxCode = codebox and codebox:getString() or ""
        local rawCode = (type(Ext.lastRawCode) == "string" and #Ext.lastRawCode > 0) and Ext.lastRawCode or ""
        local sourceCode = rawCode
        -- If user manually edited CodeBox and it compiles cleanly, prefer their edited text
        if #boxCode > 0 and #rawCode > 0 and #boxCode ~= #rawCode and #boxCode ~= (#rawCode + 1) then
            local editedFn = loadstring(boxCode)
            if editedFn then
                sourceCode = boxCode
            end
        elseif #sourceCode == 0 then
            sourceCode = boxCode
        end

        -- Strip comments & whitespace to detect comment-only code (e.g. [IN] Incoming logs or Decompile web-only summary)
        local stripped = sourceCode:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", ""):gsub("%s+", "")
        if #stripped == 0 then
            if selected and selected.Direction == "IN" then
                Ext.showToast("Incoming [IN] log is Server->Client (cannot fire)", true)
            else
                Ext.showToast("Nothing executable in CodeBox (comments only)", true)
            end
            return
        end

        Ext.showToast("Executing...", false)
        local fn, compileErr = loadstring(sourceCode)
        if not fn and sourceCode ~= boxCode and #boxCode > 0 then
            fn, compileErr = loadstring(boxCode)
        end
        if not fn then
            Ext.showToast("Compile error: " .. tostring(compileErr), true)
            warn("[SimpleSpy Run Code] Compile error:", compileErr)
            return
        end
        spawn(function()
            local results = table.pack(xpcall(fn, function(err)
                return tostring(err)
            end))
            local ok = results[1]
            if ok then
                local label = selected and selected.Name or "CodeBox"
                if results.n > 1 then
                    local okStr, valStr = pcall(v2s, results[2])
                    local retTxt = okStr and valStr or tostring(results[2])
                    Ext.showToast("Run OK (" .. label .. ") -> " .. retTxt, false)
                    print("[SimpleSpy Run Code] OK (" .. label .. ") ->", results[2])
                else
                    Ext.showToast("Run OK! Fired: " .. label, false)
                    print("[SimpleSpy Run Code] OK! Executed:", label)
                end
            else
                Ext.showToast("Runtime error: " .. tostring(results[2]), true)
                warn("[SimpleSpy Run Code] Runtime error:", results[2])
            end
        end)
    end
)

--- Gets the calling script (not super reliable but w/e)
newButton(
    "Get Script",
    function() return "Click to copy calling script to clipboard\nWARNING: Not super reliable, nil == could not find" end,
    function()
        if selected then
            if not selected.Source then
                selected.Source = rawget(getfenv(selected.Function),"script")
            end
            setclipboard(v2s(selected.Source))
            TextLabel.Text = "Done!"
        end
    end
)

--- Decompiles the script that fired the remote and puts it in the code box
newButton("Function Info",function() return "Click to view calling function information" end,
function()
    local func = selected and selected.Function
    if func then
        local typeoffunc = typeof(func)

        if typeoffunc ~= 'string' then
            codebox:setRaw("--[[Generating Function Info please wait]]")
            RunService.Heartbeat:Wait()
            local lclosure = islclosure(func)
            local SourceScript = rawget(getfenv(func),"script")
            local CallingScript = selected.Source or nil
            local info = {}
            
            info = {
                info = getinfo(func),
                constants = lclosure and deepclone(getconstants(func)) or "N/A --Lua Closure expected got C Closure",
                upvalues = deepclone(getupvalues(func)),
                script = {
                    SourceScript = SourceScript or 'nil',
                    CallingScript = CallingScript or 'nil'
                }
            }
                    
            if configs.advancedinfo then
                local Remote = selected.Remote

                info["advancedinfo"] = {
                    Metamethod = selected.metamethod,
                    DebugId = {
                        SourceScriptDebugId = SourceScript and typeof(SourceScript) == "Instance" and OldDebugId(SourceScript) or "N/A",
                        CallingScriptDebugId = CallingScript and typeof(SourceScript) == "Instance" and OldDebugId(CallingScript) or "N/A",
                        RemoteDebugId = OldDebugId(Remote)
                    },
                    Protos = lclosure and getprotos(func) or "N/A --Lua Closure expected got C Closure"
                }

                if Remote:IsA("RemoteFunction") then
                    info["advancedinfo"]["OnClientInvoke"] = getcallbackmember and (getcallbackmember(Remote,"OnClientInvoke") or "N/A") or "N/A --Missing function getcallbackmember"
                elseif getconnections then
                    info["advancedinfo"]["OnClientEvents"] = {}

                    for i,v in next, getconnections(Remote.OnClientEvent) do
                        info["advancedinfo"]["OnClientEvents"][i] = {
                            Function = v.Function or "N/A",
                            State = v.State or "N/A"
                        }
                    end
                end
            end
            codebox:setRaw("--[[Converting table to string please wait]]")
            selected.Function = v2v({functionInfo = info})
        end
        codebox:setRaw("-- Calling function info\n-- Generated by the SimpleSpy V3 serializer\n\n"..selected.Function)
        TextLabel.Text = "Done! Function info generated by the SimpleSpy V3 Serializer."
    else
        TextLabel.Text = "Error! Selected function was not found."
    end
end)

--- Clears the Remote logs
newButton(
    "Clr Logs",
    function() return "Click to clear all logs" end,
    function()
        TextLabel.Text = "Clearing..."
        clear(logs)
        clear(Ext.groupedLogs)
        for i,v in next, LogList:GetChildren() do
            if not v:IsA("UIListLayout") then
                v:Destroy()
            end
        end
        codebox:setRaw("")
        selected = nil
        TextLabel.Text = "Logs cleared!"
    end
)

--- Clears only the currently selected remote log (H4)
newButton(
    "Clr Sel",
    function() return "Click to clear only the currently selected remote log" end,
    function()
        if selected then
            if selected.GroupKey then
                Ext.groupedLogs[selected.GroupKey] = nil
            end
            for i = #logs, 1, -1 do
                if logs[i] == selected then
                    table.remove(logs, i)
                end
            end
            if selected.Log and selected.Log.Parent then
                selected.Log:Destroy()
            end
            selected = nil
            codebox:setRaw("")
            updateRemoteCanvas()
            TextLabel.Text = "Selected log cleared!"
        end
    end
)

--- Toggles Exclude for selected remote instance (H4 individual ignore/unignore)
newButton(
    "Exclude (i)",
    function() return "Toggle exclude for this Remote instance (click again to unexclude)." end,
    function()
        if selected then
            local id = OldDebugId(selected.Remote)
            if blacklist[id] then
                blacklist[id] = nil
                TextLabel.Text = "Unexcluded (instance)!"
            else
                blacklist[id] = true
                TextLabel.Text = "Excluded (instance)!"
            end
        end
    end
)

--- Toggles Exclude for remotes sharing this name (H4 individual ignore/unignore)
newButton(
    "Exclude (n)",
    function() return "Toggle exclude for all remotes with this name (click again to unexclude)." end,
    function()
        if selected then
            if blacklist[selected.Name] then
                blacklist[selected.Name] = nil
                TextLabel.Text = "Unexcluded (name)!"
            else
                blacklist[selected.Name] = true
                TextLabel.Text = "Excluded (name)!"
            end
        end
    end
)

--- clears blacklist
newButton("Clr Blacklist",
function() return "Click to clear the blacklist.\nExcluding a remote makes SimpleSpy ignore it, but it will continue to be usable." end,
function()
    blacklist = {}
    TextLabel.Text = "Blacklist cleared!"
end)

--- Toggles Block for selected remote instance (H4 individual block/unblock)
newButton(
    "Block (i)",
    function() return "Toggle block for this Remote instance (click again to unblock)." end,
    function()
        if selected then
            local id = OldDebugId(selected.Remote)
            if blocklist[id] then
                blocklist[id] = nil
                TextLabel.Text = "Unblocked (instance)!"
            else
                blocklist[id] = true
                TextLabel.Text = "Blocked (instance)!"
            end
        end
    end
)

--- Toggles Block for remotes sharing this name (H4 individual block/unblock)
newButton("Block (n)",function()
    return "Toggle block for all remotes with this name (click again to unblock)." end,
    function()
        if selected then
            if blocklist[selected.Name] then
                blocklist[selected.Name] = nil
                TextLabel.Text = "Unblocked (name)!"
            else
                blocklist[selected.Name] = true
                TextLabel.Text = "Blocked (name)!"
            end
        end
    end
)

--- clears blacklist
newButton(
    "Clr Blocklist",
    function() return "Click to stop blocking remotes.\nBlocking a remote won't remove it from SimpleSpy logs, but it will not continue to fire the server." end,
    function()
        blocklist = {}
        TextLabel.Text = "Blocklist cleared!"
    end
)

--- Web Dashboard realtime sync helper (non-blocking background POST)
Ext.cachedMapName = nil
function Ext.getMapName()
    if Ext.cachedMapName then return Ext.cachedMapName end
    local ok, info = pcall(function()
        return SafeGetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    if ok and type(info) == "table" and type(info.Name) == "string" and #info.Name > 0 then
        Ext.cachedMapName = info.Name
    else
        Ext.cachedMapName = "Place_" .. tostring(game.PlaceId)
    end
    return Ext.cachedMapName
end

function Ext.getWebBaseUrl()
    local gUrl = getgenv and getgenv().SimpleSpyWebUrl
    local url = (type(gUrl) == "string" and #gUrl > 0) and gUrl or (type(configs.weburl) == "string" and configs.weburl or "")
    return (url:gsub("/+$", ""))
end

function Ext.sendToWebDashboard(payload)
    local baseUrl = Ext.getWebBaseUrl()
    if #baseUrl == 0 then
        return false, "Set getgenv().SimpleSpyWebUrl first"
    end
    local reqFn = request or http_request or (syn and syn.request) or (http and http.request)
    if not reqFn then
        return false, "Executor missing HTTP request()"
    end
    payload.placeId = payload.placeId or game.PlaceId
    payload.timestamp = payload.timestamp or os.time()
    spawn(function()
        payload.mapName = payload.mapName or Ext.getMapName()
        local headers = { ["Content-Type"] = "application/json" }
        local secret = getgenv and getgenv().SimpleSpyWebSecret
        if type(secret) == "string" and #secret > 0 then
            headers["x-api-key"] = secret
        end
        local okBody, body = pcall(jsone, payload)
        if not okBody then
            warn("[SimpleSpy WebSync] JSON encode failed:", body)
            return
        end
        local okReq, res = pcall(reqFn, {
            Url = baseUrl .. "/api/ingest",
            Method = "POST",
            Headers = headers,
            Body = body,
        })
        if okReq and res and (res.StatusCode == 200 or res.StatusCode == 201) then
            TextLabel.Text = "Synced to Web Dashboard!"
        else
            local code = (type(res) == "table" and res.StatusCode) or "ERR"
            local rBody = (type(res) == "table" and tostring(res.Body or "")) or tostring(res)
            warn("[SimpleSpy WebSync] Failed (" .. tostring(code) .. "):", rBody)
            TextLabel.Text = "Web Sync failed (" .. tostring(code) .. ")"
        end
    end)
    return true, "Queued"
end

function SimpleSpy:SetWebUrl(url)
    if type(url) == "string" then
        configs.weburl = url:gsub("/+$", "")
        if getgenv then getgenv().SimpleSpyWebUrl = configs.weburl end
    end
end

function SimpleSpy:SendToWeb(payload)
    return Ext.sendToWebDashboard(payload)
end

--- Attempts to decompile the source script in background (auto-syncs to Web FIRST to avoid Roblox UI freeze; Show Dec UI is OFF by default)
newButton("Decompile",
    function()
        return "Decompile source script -> auto-syncs realtime to Web Dashboard (Show Dec UI is OFF by default to prevent Roblox freeze)"
    end,function()
        if not decompile then
            TextLabel.Text = "Missing function (decompile)"
            return
        end
        if not (selected and selected.Source) then
            TextLabel.Text = "Source not found!"
            return
        end
        local Source = selected.Source
        local selRemote = selected.Remote
        local selMethod = selected.Method or "Decompile"
        local selDir = selected.Direction or "OUT"
        TextLabel.Text = "Decompiling in background..."
        spawn(function()
            if not DecompiledScripts[Source] then
                if configs.showdecompileui then
                    codebox:setRaw("--[[Decompiling...]]")
                end
                local okDec, decErr = xpcall(function()
                    local decompiledsource = decompile(Source):gsub("-- Decompiled with the Synapse X Luau decompiler.","")
                    local Sourcev2s = Ext.safeInstancePath(Source)
                    if decompiledsource:find("script") and Sourcev2s then
                        DecompiledScripts[Source] = ("local script = %s\n%s"):format(Sourcev2s, decompiledsource)
                    else
                        DecompiledScripts[Source] = decompiledsource
                    end
                end, function(err)
                    return tostring(err)
                end)
                if not okDec then
                    codebox:setRaw(("--[[\nDecompile error:\n%s\n]]"):format(tostring(decErr)))
                    TextLabel.Text = "Decompile failed!"
                    return
                end
            end

            local resultSrc = DecompiledScripts[Source]
            if not resultSrc then
                codebox:setRaw("-- No Source Found")
                TextLabel.Text = "No source found!"
                return
            end

            -- 1. IMMEDIATELY push to Web Dashboard FIRST (realtime, non-blocking, zero UI freeze)
            local webUrl = Ext.getWebBaseUrl()
            local synced = false
            if configs.websync and #webUrl > 0 then
                synced = Ext.sendToWebDashboard({
                    entryType = "decompile",
                    title = Source.Name,
                    path = Ext.safeInstancePath(Source),
                    caller = selRemote and Ext.safeInstancePath(selRemote) or "",
                    method = selMethod,
                    direction = selDir,
                    code = resultSrc,
                })
            end

            -- 2. Only render full script in Roblox CodeBox if Show Dec UI is explicitly ENABLED
            if configs.showdecompileui then
                codebox:setRaw(resultSrc)
                TextLabel.Text = synced and "Decompiled + Syncing to Web!" or "Decompiled!"
            else
                local _, lineCount = resultSrc:gsub("\n", "\n")
                lineCount = lineCount + 1
                codebox:setRaw(table.concat({
                    "-- [DECOMPILED -> WEB DASHBOARD MODE (Anti-Freeze)]",
                    "-- Script : " .. tostring(Source.Name) .. " (" .. tostring(lineCount) .. " lines, " .. tostring(#resultSrc) .. " bytes)",
                    "-- Path   : " .. Ext.safeInstancePath(Source),
                    "-- Web    : " .. (synced and (webUrl .. " (sent!)") or "Set getgenv().SimpleSpyWebUrl to sync"),
                    "-- Tip    : Enable 'Show Dec UI' button if you also want to render inside Roblox."
                }, "\n"))
                TextLabel.Text = synced and "Sent Decompile to Web (UI OFF)!" or "Decompiled (Enable Show Dec UI or set Web URL)"
            end
        end)
    end
)

newButton("Show Dec UI",
    function() return string.format("[%s] Render decompiled script inside Roblox CodeBox (DEFAULT OFF to avoid freeze; Web Sync still runs)", configs.showdecompileui and "ENABLED" or "DISABLED") end,
    function()
        configs.showdecompileui = not configs.showdecompileui
        TextLabel.Text = string.format("[%s] Show Decompile in Roblox UI", configs.showdecompileui and "ENABLED" or "DISABLED")
    end
)

newButton("Send Web",
    function() return "Send current CodeBox & selected remote/script to Web Dashboard" end,
    function()
        local codeStr = codebox and codebox:getString() or ""
        if #codeStr == 0 then
            TextLabel.Text = "CodeBox is empty!"
            return
        end
        local ok, msg = Ext.sendToWebDashboard({
            entryType = (selected and selected.LogType == "state") and "state" or "remote",
            title = selected and selected.Name or "CodeBox Snippet",
            path = (selected and selected.Remote) and Ext.safeInstancePath(selected.Remote) or "",
            caller = (selected and selected.Source) and Ext.safeInstancePath(selected.Source) or "",
            method = selected and selected.Method or "Snippet",
            direction = selected and selected.Direction or "OUT",
            code = codeStr,
        })
        TextLabel.Text = ok and "Sending to Web Dashboard..." or msg
    end
)

newButton("Web Sync",
    function() return string.format("[%s] Auto-send Decompile output to Web Dashboard (%s)", configs.websync and "ENABLED" or "DISABLED", #Ext.getWebBaseUrl() > 0 and Ext.getWebBaseUrl() or "URL unset") end,
    function()
        configs.websync = not configs.websync
        TextLabel.Text = string.format("[%s] Web Sync", configs.websync and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Return Value",
    function() return "View captured return value(s) of selected RemoteFunction / BindableFunction" end,
    function()
        if selected then
            local Remote = selected.Remote
            if Remote and (Remote:IsA("RemoteFunction") or Remote:IsA("BindableFunction")) then
                if selected.returnvalue and selected.returnvalue.captured then
                    local r = selected.returnvalue.data
                    if selected.returnvalue.n == 0 then
                        codebox:setRaw("-- Return Value: nil (no values returned)")
                    elseif selected.returnvalue.n == 1 then
                        codebox:setRaw("-- Return Value (1):\n" .. v2s(r[1]))
                    else
                        codebox:setRaw("-- Return Values (" .. tostring(selected.returnvalue.n) .. "):\n" .. v2v({returnValues = r}))
                    end
                    TextLabel.Text = "Displayed return value!"
                    return
                end
                codebox:setRaw("-- No return value captured (make sure Log Returns is ENABLED and remote wasn't blocked)")
                TextLabel.Text = "No return data."
            else
                codebox:setRaw("-- RemoteFunction or BindableFunction expected, got " .. tostring(Remote and Remote.ClassName))
            end
        end
    end
)

newButton(
    "Incoming Spy",
    function() return string.format("[%s] Log Server -> Client traffic (OnClientEvent & OnClientInvoke)", configs.logincoming and "ENABLED" or "DISABLED") end,
    function()
        configs.logincoming = not configs.logincoming
        if configs.logincoming and toggle then
            Ext.enableIncomingSpy()
        else
            Ext.disableIncomingSpy()
        end
        TextLabel.Text = string.format("[%s] Incoming Spy (OnClientEvent / OnClientInvoke)", configs.logincoming and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Unreliable",
    function() return string.format("[%s] Hook UnreliableRemoteEvent:FireServer", configs.unreliableenabled and "ENABLED" or "DISABLED") end,
    function()
        configs.unreliableenabled = not configs.unreliableenabled
        TextLabel.Text = string.format("[%s] UnreliableRemoteEvent hook", configs.unreliableenabled and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Bindables",
    function() return string.format("[%s] Hook BindableEvent:Fire & BindableFunction:Invoke (excludes internal)", configs.logbindables and "ENABLED" or "DISABLED") end,
    function()
        configs.logbindables = not configs.logbindables
        TextLabel.Text = string.format("[%s] BindableEvent / BindableFunction hook", configs.logbindables and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Spoof Sel",
    function() return "Load live Argument Spoofer template for selected remote into CodeBox (edit & Run Code to activate)" end,
    function()
        if selected and selected.Remote then
            local remotePath = v2s(selected.Remote)
            local sampleArgs = (selected.args and #selected.args > 0) and v2v({args = selected.args}) or "local args = {}"
            local template = table.concat({
                "-- Live Argument Spoofer Template for: " .. tostring(selected.Name),
                "-- Edit the returned table below, then click 'Run Code' to activate.",
                "-- Return (newArgsTable, false) to spoof, or (nil, true) to block.",
                sampleArgs,
                "",
                "local target = " .. remotePath,
                "getgenv().SimpleSpy:SetSpoof(target, function(remote, incomingArgs, method)",
                "    -- Example: incomingArgs[1] = 'modified_value'",
                "    return incomingArgs, false",
                "end)",
                "print('[SimpleSpy] Spoof registered for', target.Name)"
            }, "\n")
            codebox:setRaw(template)
            TextLabel.Text = "Spoof template loaded! Edit & click Run Code."
        else
            TextLabel.Text = "Select a remote first!"
        end
    end
)

newButton(
    "Spoof Toggle",
    function() return string.format("[%s] Master toggle for active Argument Spoofer rules", configs.spoofenabled and "ENABLED" or "DISABLED") end,
    function()
        configs.spoofenabled = not configs.spoofenabled
        TextLabel.Text = string.format("[%s] Argument Spoofer", configs.spoofenabled and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Clr Spoofs",
    function() return "Clear all active Argument Spoofer rules" end,
    function()
        SimpleSpy:ClearSpoofs()
        TextLabel.Text = "All spoof rules cleared!"
    end
)

newButton(
    "Disable Info",
    function() return string.format("[%s] Toggle function info (because it can cause lag in some games)", configs.funcEnabled and "ENABLED" or "DISABLED") end,
    function()
        configs.funcEnabled = not configs.funcEnabled
        TextLabel.Text = string.format("[%s] Toggle function info (because it can cause lag in some games)", configs.funcEnabled and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Autoblock",
    function() return string.format("[%s] [BETA] Intelligently detects and excludes spammy remote calls from logs", configs.autoblock and "ENABLED" or "DISABLED") end,
    function()
        configs.autoblock = not configs.autoblock
        TextLabel.Text = string.format("[%s] [BETA] Intelligently detects and excludes spammy remote calls from logs", configs.autoblock and "ENABLED" or "DISABLED")
        history = {}
        excluding = {}
    end
)

newButton("Logcheckcaller",function()
    return ("[%s] Log remotes fired by the client"):format(configs.logcheckcaller and "ENABLED" or "DISABLED")
end,
function()
    configs.logcheckcaller = not configs.logcheckcaller
    TextLabel.Text = ("[%s] Log remotes fired by the client"):format(configs.logcheckcaller and "ENABLED" or "DISABLED")
end)

newButton("Log Returns",function()
    return ("[%s] Capture RemoteFunction & BindableFunction return values"):format(configs.logreturnvalues and "ENABLED" or "DISABLED")
end,
function()
    configs.logreturnvalues = not configs.logreturnvalues
    TextLabel.Text = ("[%s] Capture return values"):format(configs.logreturnvalues and "ENABLED" or "DISABLED")
end)

newButton("Advanced Info",function()
    return ("[%s] Display more remoteinfo"):format(configs.advancedinfo and "ENABLED" or "DISABLED")
end,
function()
    configs.advancedinfo = not configs.advancedinfo
    TextLabel.Text = ("[%s] Display more remoteinfo"):format(configs.advancedinfo and "ENABLED" or "DISABLED")
end)

newButton("Join Discord",function()
    return "Joins The Simple Spy Discord"
end,
function()
    setclipboard("https://discord.com/invite/AWS6ez9")
    TextLabel.Text = "Copied invite to your clipboard"
    if request then
        request({Url = 'http://127.0.0.1:6463/rpc?v=1',Method = 'POST',Headers = {['Content-Type'] = 'application/json', Origin = 'https://discord.com'},Body = http:JSONEncode({cmd = 'INVITE_BROWSER',nonce = http:GenerateGUID(false),args = {code = 'AWS6ez9'}})})
    end
end)

--- H1/H2/H3 LeftPanel Search, Type Filter & Group Toggle wiring
Ext.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    Ext.currentSearchText = Ext.SearchBox.Text or ""
    Ext.applyLogFilters()
end)

Ext.SearchResetBtn.MouseButton1Click:Connect(function()
    Ext.SearchBox.Text = ""
    Ext.currentSearchText = ""
    Ext.currentFilterIndex = 1
    Ext.currentTypeFilter = "ALL"
    Ext.TypeFilterBtn.Text = "F: ALL"
    Ext.applyLogFilters()
end)

Ext.TypeFilterBtn.MouseButton1Click:Connect(function()
    Ext.currentFilterIndex = (Ext.currentFilterIndex % #Ext.FILTER_MODES) + 1
    Ext.currentTypeFilter = Ext.FILTER_MODES[Ext.currentFilterIndex]
    Ext.TypeFilterBtn.Text = "F: " .. currentTypeFilter
    Ext.applyLogFilters()
end)

Ext.GroupToggleBtn.Text = configs.groupremotes and "GRP:ON" or "GRP:OFF"
Ext.GroupToggleBtn.TextColor3 = configs.groupremotes and Color3.fromRGB(120, 235, 160) or Color3.fromRGB(220, 140, 140)
Ext.GroupToggleBtn.MouseButton1Click:Connect(function()
    configs.groupremotes = not configs.groupremotes
    Ext.GroupToggleBtn.Text = configs.groupremotes and "GRP:ON" or "GRP:OFF"
    Ext.GroupToggleBtn.TextColor3 = configs.groupremotes and Color3.fromRGB(120, 235, 160) or Color3.fromRGB(220, 140, 140)
    TextLabel.Text = ("[%s] Remote Grouping"):format(configs.groupremotes and "ENABLED" or "DISABLED")
end)

function Ext.selectHistoryStep(delta)
    if not selected or not selected.History or #selected.History <= 1 then
        TextLabel.Text = "No additional history entries for this remote."
        return
    end
    local count = #selected.History
    local nextIdx = ((selected.HistoryIndex or count) - 1 + delta) % count + 1
    selected.HistoryIndex = nextIdx
    local entry = selected.History[nextIdx]
    selected.args = entry.args
    selected.returnvalue = entry.returnvalue
    selected.Source = entry.Source
    selected.Function = entry.Function
    selected.Blocked = entry.Blocked
    selected.Spoofed = entry.Spoofed
    selected.SpoofedArgs = entry.SpoofedArgs
    selected.FromExecutor = entry.FromExecutor
    selected.Method = entry.Method
    selected.GenScript = string.format("-- [GROUPED] Call %d/%d (total hits: %s)\n", nextIdx, count, Ext.formatCallCount(selected.CallCount or count)) .. genScript(selected.Remote, selected.args, selected)
    codebox:setRaw(selected.GenScript)
    TextLabel.Text = string.format("Viewing call %d / %d", nextIdx, count)
end

newButton("Prev Call", function()
    return "View previous call in grouped remote history (H1)"
end, function()
    Ext.selectHistoryStep(-1)
end)

newButton("Next Call", function()
    return "View next call in grouped remote history (H1)"
end, function()
    Ext.selectHistoryStep(1)
end)

newButton("Repeat Call", function()
    return "Directly replay selected remote using original in-memory args (H5)"
end, function()
    if not selected or not selected.Remote then
        TextLabel.Text = "Select a remote first!"
        return
    end
    local r = selected.Remote
    local a = selected.args or {}
    local n = a.n or #a
    local ok, err = pcall(function()
        if r:IsA("RemoteEvent") then
            originalEvent(r, unpack(a, 1, n))
        elseif r:IsA("UnreliableRemoteEvent") and Ext.originalUnreliableEvent then
            Ext.originalUnreliableEvent(r, unpack(a, 1, n))
        elseif r:IsA("RemoteFunction") then
            originalFunction(r, unpack(a, 1, n))
        elseif r:IsA("BindableEvent") then
            Ext.originalBindableEvent(r, unpack(a, 1, n))
        elseif r:IsA("BindableFunction") then
            Ext.originalBindableFunction(r, unpack(a, 1, n))
        else
            error("Unsupported instance class: " .. tostring(r.ClassName))
        end
    end)
    TextLabel.Text = ok and "Repeated call directly from memory!" or ("Repeat failed: " .. tostring(err))
end)

newButton("Copy Pseudo", function()
    return "Copy Hizon-style typed pseudocode to clipboard (H7)"
end, function()
    if selected and selected.Remote then
        local pseudo = genPseudo(selected.Remote, selected.args, selected)
        codebox:setRaw(pseudo)
        setclipboard(pseudo)
        TextLabel.Text = "Copied typed pseudocode!"
    else
        TextLabel.Text = "Select a remote first!"
    end
end)

newButton("Caller Path", function()
    return "Copy calling LocalScript / ModuleScript path to clipboard (H8)"
end, function()
    if selected and selected.Source and typeof(selected.Source) == "Instance" then
        local pathStr = Ext.safeInstancePath(selected.Source)
        setclipboard(pathStr)
        TextLabel.Text = "Copied caller path: " .. selected.Source.Name
    else
        TextLabel.Text = "No calling script recorded for this log."
    end
end)

newButton("Arg Summary", function()
    return "Display indexed per-argument type & value summary in CodeBox (H9)"
end, function()
    if selected then
        codebox:setRaw(buildArgSummary(selected))
        TextLabel.Text = "Displayed argument summary!"
    else
        TextLabel.Text = "Select a remote first!"
    end
end)

newButton("State Watch", function()
    return string.format("[%s] Watch ReplicatedStorage & LocalPlayer Attributes/ValueBase changes (S5)", configs.statewatcher and "ENABLED" or "DISABLED")
end, function()
    configs.statewatcher = not configs.statewatcher
    if configs.statewatcher and toggle then
        Ext.enableDefaultStateWatcher()
    else
        Ext.disableStateWatcher()
    end
    TextLabel.Text = string.format("[%s] Server-State Watcher (Attributes & ValueBase)", configs.statewatcher and "ENABLED" or "DISABLED")
end)

newButton("Copy Path", function()
    return "Copy only the Unicode-safe instance path of selected remote to clipboard"
end, function()
    if selected and selected.Remote then
        local pathStr = Ext.safeInstancePath(selected.Remote)
        setclipboard(pathStr)
        TextLabel.Text = "Copied path: " .. selected.Name
    else
        TextLabel.Text = "Select a remote first!"
    end
end)

newButton("AxaTab Code", function()
    return "Copy clean WaitForChild snippet ready for AxaHub tab modules"
end, function()
    if selected and selected.Remote then
        local r = selected.Remote
        local chain = {}
        local cur = r
        while cur and cur ~= game do
            table.insert(chain, 1, cur)
            cur = cur.Parent
        end
        local expr = "game"
        if #chain >= 1 then
            local okSvc, svc = pcall(game.GetService, game, chain[1].ClassName)
            if okSvc and svc == chain[1] then
                expr = string.format('game:GetService("%s")', chain[1].ClassName)
            else
                expr = string.format('game:WaitForChild("%s")', chain[1].Name:gsub('"', '\\"'))
            end
            for idx = 2, #chain do
                expr ..= string.format(':WaitForChild("%s")', chain[idx].Name:gsub('"', '\\"'))
            end
        end
        local methodName = r:IsA("RemoteFunction") and "InvokeServer"
            or r:IsA("BindableEvent") and "Fire"
            or r:IsA("BindableFunction") and "Invoke"
            or "FireServer"
        local argsBlock = (selected.args and ((selected.args.n or #selected.args) > 0)) and (v2v({args = selected.args}) .. "\n") or ""
        local callLine = #argsBlock > 0
            and ("Remote:" .. methodName .. "(unpack(args))")
            or ("Remote:" .. methodName .. "()")
        local snippet = "-- AxaTab Snippet: " .. r.Name .. "\nlocal Remote = " .. expr .. "\n" .. argsBlock .. callLine
        codebox:setRaw(snippet)
        setclipboard(snippet)
        TextLabel.Text = "Copied AxaTab snippet!"
    else
        TextLabel.Text = "Select a remote first!"
    end
end)

newButton("Export Logs", function()
    return "Export all captured session logs to SimpleSpy/Exports/ (.json + .lua)"
end, function()
    if not writefile then
        TextLabel.Text = "Missing executor function (writefile)"
        return
    end
    if isfolder and makefolder then
        if not isfolder("SimpleSpy") then makefolder("SimpleSpy") end
        if not isfolder("SimpleSpy/Exports") then makefolder("SimpleSpy/Exports") end
    end
    local stamp = tostring(os.time())
    local placeId = tostring(game.PlaceId)
    local base = "SimpleSpy/Exports/session_" .. placeId .. "_" .. stamp
    local exportEntries = {}
    local luaLines = {
        "-- SimpleSpy Session Export | PlaceId: " .. placeId .. " | Total Logs: " .. tostring(#logs),
        ""
    }
    for idx, log in next, logs do
        local pathStr = log.Remote and Ext.safeInstancePath(log.Remote) or "nil"
        local callerStr = log.Source and Ext.safeInstancePath(log.Source) or "nil"
        local argPreview = ""
        pcall(function()
            if log.args and ((log.args.n or #log.args) > 0) then
                argPreview = v2s(log.args)
            end
        end)
        local retPreview = ""
        if log.returnvalue and log.returnvalue.captured then
            pcall(function() retPreview = v2s(log.returnvalue.data) end)
        end
        exportEntries[idx] = {
            name = log.Name,
            path = pathStr,
            logType = log.LogType,
            direction = log.Direction,
            method = log.Method,
            hits = log.CallCount or 1,
            blocked = log.Blocked or false,
            spoofed = log.Spoofed or false,
            fromExecutor = log.FromExecutor or false,
            caller = callerStr,
            args = argPreview,
            returnValue = retPreview
        }
        luaLines[#luaLines + 1] = string.format("-- [%d] [%s/%s] %s (hits=%d)", idx, tostring(log.Direction), tostring(log.Method), tostring(log.Name), log.CallCount or 1)
        luaLines[#luaLines + 1] = "-- Path: " .. pathStr
        luaLines[#luaLines + 1] = "-- Caller: " .. callerStr
        if #argPreview > 0 then
            luaLines[#luaLines + 1] = "-- Args: " .. argPreview:gsub("\n", " ")
        end
        if #retPreview > 0 then
            luaLines[#luaLines + 1] = "-- Return: " .. retPreview:gsub("\n", " ")
        end
        luaLines[#luaLines + 1] = ""
    end
    local okJson, jsonStr = pcall(jsone, { placeId = game.PlaceId, exportedAt = os.time(), count = #exportEntries, logs = exportEntries })
    if okJson and jsonStr then
        writefile(base .. ".json", jsonStr)
    end
    writefile(base .. ".lua", table.concat(luaLines, "\n"))
    TextLabel.Text = "Exported " .. tostring(#exportEntries) .. " logs to " .. base .. ".json/.lua"
end)

-- Draggable circular floating minimize/restore button (Mouse + Touch friendly)
do
    local draggingFloat = false
    local dragMoved = false
    local dragStartPos = nil
    local floatStartPos = nil

    Ext.FloatToggleBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingFloat = true
            dragMoved = false
            dragStartPos = input.Position
            floatStartPos = Ext.FloatToggleBtn.Position
        end
    end)

    connections["FLOAT_DRAG_CHANGE"] = UserInputService.InputChanged:Connect(function(input)
        if not draggingFloat then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStartPos
            if delta.Magnitude > 8 then
                dragMoved = true
            end
            if dragMoved then
                local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
                local nx = math.clamp(floatStartPos.X.Offset + delta.X + (floatStartPos.X.Scale * vp.X), 6, vp.X - 54)
                local ny = math.clamp(floatStartPos.Y.Offset + delta.Y + (floatStartPos.Y.Scale * vp.Y), 36, vp.Y - 54)
                Ext.FloatToggleBtn.Position = UDim2.fromOffset(nx, ny)
            end
        end
    end)

    connections["FLOAT_DRAG_END"] = UserInputService.InputEnded:Connect(function(input)
        if draggingFloat and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            draggingFloat = false
            if not dragMoved then
                Background.Visible = not Background.Visible
                Ext.FloatDot.BackgroundColor3 = Background.Visible and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(251, 191, 36)
            end
        end
    end)

    -- Mobile-first responsive initial placement & size
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if vp and vp.X > 0 and vp.Y > 0 then
        local initW = math.clamp(math.floor(vp.X * 0.88), 320, 480)
        local initH = math.clamp(math.floor(vp.Y * 0.68), 220, 310)
        Background.Size = UDim2.fromOffset(initW, initH)
        Background.Position = UDim2.fromOffset(math.floor((vp.X - initW) * 0.5), math.floor((vp.Y - initH) * 0.5))
        maximizeSize(0.01)
    end
end

-- RightShift hotkey to toggle SimpleSpy UI visibility
connections["SIMPLESPY_HOTKEY"] = UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == Enum.KeyCode.RightShift then
        Background.Visible = not Background.Visible
        Ext.FloatDot.BackgroundColor3 = Background.Visible and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(251, 191, 36)
    end
end)

if configs.supersecretdevtoggle then
    newButton("Load SSV2.2",function()
        return "Load's Simple Spy V2.2"
    end,
    function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua"))()
    end)
    newButton("Load SSV3",function()
        return "Load's Simple Spy V3"
    end,
    function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpySource.lua"))()
    end)
    local SuperSecretFolder = Create("Folder",{Parent = SimpleSpy3})
    newButton("SUPER SECRET BUTTON",function()
        return "You dont need a discription you already know what it does"
    end,
    function()
        SuperSecretFolder:ClearAllChildren()
        local random = listfiles("Music")
        local NotSound = Create("Sound",{Parent = SuperSecretFolder,Looped = false,Volume = math.random(1,5),SoundId = getsynasset(random[math.random(1,#random)])})
        NotSound:Play()
    end)
end
