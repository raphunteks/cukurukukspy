-- AxaHub V3 / SIMULATOR BOS KOS / V9 mobile diagnostics
-- Single file. Run only in an authorized project environment.
-- Inventory and PlayerGui event monitoring start automatically; network tracing is opt-in.
-- GUI snapshots and bounded change log are exported after changes (2-second debounce).
-- api.exportGui(), api.stopGui(), api.startGui() for authorized diagnostics.
-- Limits: 5000 GUI nodes, 2000 retained events, 128 attributes/node, 4096 bytes/text.
-- TextBox input and sensitive-key attributes are excluded/redacted.
-- No global hooks, decompilation, or automatic remote calls.
-- Usage: local api = <result of running this file>
-- api.trace:call(label, method, yourCallback, ...)
-- api.exportTrace(); api.trace:stop(); api.scan()
-- api.trace:notify(label, ...) from your own OnClientEvent handler; records only argument types.
-- api.registerSource(label, script) for normally readable source preview and export.
-- Trace list is limited to 100 visible rows, ring buffer to 500 records.
local DIR = "AxaHub V3/SIMULATOR BOS KOS/DUMP"
local Trace = (function()
-- Explicit, opt-in instrumentation for code you control. No global hooks.
local Trace = {}
local Methods = {}
Methods.__index = Methods

local allowed = {FireServer = true, InvokeServer = true}
local kind = typeof or type
local function quote(value) return string.format("%q", tostring(value)) end
local function typesOf(args)
    local out = {}
    for i = 1, math.min(args.n, 64) do out[i] = kind(args[i]) end
    return out
end
function Trace.new(capacity)
    capacity = capacity or 500
    assert(type(capacity) == "number" and capacity >= 1 and capacity <= 5000 and capacity % 1 == 0, "invalid capacity")
    return setmetatable({capacity = capacity, buffer = {}, total = 0, active = true}, Methods)
end
function Methods:stop() self.active = false end
function Methods:start() self.active = true end
function Methods:changed()
    if self.onChange then pcall(self.onChange) end
end
function Methods:clear() self.buffer = {}; self.total = 0; self:changed() end
-- Call from an owned OnClientEvent handler. No global event interception.
function Methods:notify(label, ...)
    assert(type(label)=="string" and #label>0 and #label<=256, "invalid label")
    if not self.active then return end
    local args=table.pack(...)
    self.total=self.total+1
    self.buffer[(self.total-1)%self.capacity+1]={sequence=self.total,label=label,
        method="OnClientEvent",argc=args.n,argumentTypes=typesOf(args),ok=true,
        elapsedSeconds=0,returnCount=0}
    self:changed()
end
function Methods:snapshot()
    local result = {}
    for n = math.max(1, self.total - self.capacity + 1), self.total do
        local row = self.buffer[(n - 1) % self.capacity + 1]
        local copy = {}
        for k, v in pairs(row) do
            if type(v) == "table" then
                local arr = {}; for i, item in ipairs(v) do arr[i] = item end; copy[k] = arr
            else copy[k] = v end
        end
        result[#result + 1] = copy
    end
    return result
end
-- Pass a closure containing your original network call. No call replay or argument capture.
function Methods:call(label, method, callback, ...)
    assert(type(label) == "string" and #label > 0 and #label <= 256, "invalid label")
    assert(allowed[method], "invalid method")
    assert(type(callback) == "function", "callback required")
    if not self.active then return callback(...) end
    local args = table.pack(...)
    local started = os.clock()
    local results = table.pack(pcall(callback, table.unpack(args, 1, args.n)))
    if self.active then
        self.total = self.total + 1
        self.buffer[(self.total - 1) % self.capacity + 1] = {
            sequence = self.total, label = label, method = method,
            argc = args.n, argumentTypes = typesOf(args),
            ok = results[1], elapsedSeconds = math.max(0, os.clock() - started),
            returnCount = results[1] and results.n - 1 or 0,
        }
        self:changed()
    end
    if not results[1] then error(results[2], 0) end
    return table.unpack(results, 2, results.n)
end
function Methods:toLua()
    local lines = {"return {"}
    for _, row in ipairs(self:snapshot()) do
        local types = {}
        for _, item in ipairs(row.argumentTypes) do types[#types + 1] = quote(item) end
        lines[#lines + 1] = ("    {sequence=%d,label=%s,method=%s,argc=%d,argumentTypes={%s},ok=%s,elapsedSeconds=%.9f,returnCount=%d},"):format(
            row.sequence, quote(row.label), quote(row.method), row.argc,
            table.concat(types, ","), tostring(row.ok), row.elapsedSeconds, row.returnCount)
    end
    lines[#lines + 1] = "}"
    return table.concat(lines, "\n") .. "\n"
end
function Methods:export(writer, path)
    assert(type(writer) == "function", "writer required")
    local ok, result = pcall(writer, path or DIR .. "/TRACE.lua", self:toLua())
    if not ok then return false, tostring(result) end
    if result == false then return false, "writer returned false" end
    return true
end
return Trace

end)()
local function scan()
-- Authorized project inventory. Exports source only when normally readable.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer


assert(type(makefolder) == "function", "makefolder unavailable")
assert(type(writefile) == "function", "writefile unavailable")
for _, folder in ipairs({"AxaHub V3", "AxaHub V3/SIMULATOR BOS KOS", DIR, DIR .. "/SCRIPTS"}) do
    pcall(makefolder, folder)
end

local remoteClasses = {
    RemoteEvent = true, RemoteFunction = true,
    UnreliableRemoteEvent = true,
    BindableEvent = true, BindableFunction = true,
}
local scriptClasses = {LocalScript = true, ModuleScript = true, Script = true}
local summary, remotes, scripts, seen = {}, {}, {}, {}
local dumped, unavailable, failed = 0, 0, 0
local function add(s) summary[#summary + 1] = s end
local function quote(s) return string.format("%q", tostring(s)) end
local function save(name, content)
    local ok, err = pcall(writefile, DIR .. "/" .. name, content)
    if ok and err == false then ok = false; err = "writer returned false" end
    if not ok then
        failed = failed + 1
        warn("[AXAHUB] Write failed: " .. name .. ": " .. tostring(err))
    end
    return ok
end
local function scanRoot(root, tag)
    if not root then return end
    local ok, desc = pcall(function() return root:GetDescendants() end)
    if not ok or type(desc) ~= "table" then add("[SCAN FAILED] " .. tag); return end
    for _, obj in ipairs(desc) do
        if not seen[obj] then
            seen[obj] = true
            local okC, cls, nm, path = pcall(function()
                return obj.ClassName, obj.Name, obj:GetFullName()
            end)
            if okC and remoteClasses[cls] then
                remotes[#remotes + 1] = ("    {name=%s, class=%s, path=%s},"):format(quote(nm), quote(cls), quote(path))
            elseif okC and scriptClasses[cls] then
                local safe = nm:gsub("[^%w_]", "_"):sub(1, 80)
                local fname = ("SCRIPTS/dump_%05d_%s.lua"):format(#scripts + 1, safe)
                local okS, src = pcall(function() return obj.Source end)
                local status, output = "source_unavailable", ""
                if okS and type(src) == "string" and #src > 0 then
                    if save(fname, src) then
                        dumped = dumped + 1
                        status, output = "exported", fname
                        add("[OK] " .. fname .. " (" .. path .. ")")
                    else
                        status = "write_failed"
                    end
                else
                    unavailable = unavailable + 1
                    add("[SOURCE UNAVAILABLE] " .. path)
                end
                scripts[#scripts + 1] = ("    {name=%s, class=%s, path=%s, status=%s, file=%s},"):format(quote(nm), quote(cls), quote(path), quote(status), quote(output))
            end
        end
    end
end

add("=== SIMULATOR BOS KOS ===")
add("PlaceId: " .. tostring(game.PlaceId))
add("PlaceVersion: " .. tostring(game.PlaceVersion))
scanRoot(game, "GAME")
if LP then
    scanRoot(LP:FindFirstChild("PlayerScripts"), "PS")
    scanRoot(LP:FindFirstChild("PlayerGui"), "PG")
    scanRoot(LP.Character, "CHAR")
end
save("REMOTES.lua", "return {\n" .. table.concat(remotes, "\n") .. "\n}\n")
save("SCRIPTS.lua", "return {\n" .. table.concat(scripts, "\n") .. "\n}\n")
add(("Remotes: %d | Scripts: %d | Exported: %d | Source unavailable: %d | Write failures: %d"):format(#remotes, #scripts, dumped, unavailable, failed))
local lines = {}
for _, line in ipairs(summary) do lines[#lines + 1] = "    " .. quote(line) .. "," end
save("SUMMARY.lua", "return {\n" .. table.concat(lines, "\n") .. "\n}\n")
if type(setclipboard) == "function" then pcall(setclipboard, table.concat(summary, "\n")) end
print(("[AXAHUB] %d source exports, %d remotes, %d write failures. Path: %s"):format(dumped, #remotes, failed, DIR))

    return {remotes = #remotes, scripts = #scripts, exported = dumped,
        unavailable = unavailable, failed = failed}
end
-- Read-only GUI diagnostics for authorized test projects.
local Gui = {}
Gui.__index = Gui
local MAX_NODES, MAX_EVENTS, MAX_TEXT, MAX_ATTR = 5000, 2000, 4096, 128
local valueKind = typeof or type
local commonProps = {"Name", "Visible", "Enabled", "Active", "Interactable",
    "Position", "Size", "AbsolutePosition", "AbsoluteSize", "AnchorPoint", "Rotation",
    "ZIndex", "DisplayOrder", "LayoutOrder", "ClipsDescendants", "BackgroundTransparency",
    "BackgroundColor3", "Text", "ContentText", "PlaceholderText", "TextSize", "TextColor3",
    "TextTransparency", "TextScaled", "TextWrapped", "TextBounds", "RichText",
    "Image", "ImageRectOffset", "ImageRectSize", "ImageTransparency", "ImageColor3",
    "CanvasPosition", "CanvasSize", "AbsoluteCanvasSize", "AutomaticSize", "AutomaticCanvasSize",
    "Value", "FillDirection", "Padding", "Thickness", "Transparency", "CornerRadius",
    "CellSize", "CellPadding", "AbsoluteContentSize", "Scale", "Offset", "Color",
    "MaxSize", "MinSize", "AspectRatio", "GroupTransparency", "GroupColor3"}
local propSet = {}; for _, key in ipairs(commonProps) do propSet[key] = true end
local function read(obj, key)
    local ok, value = pcall(function() return obj[key] end)
    return ok, value
end
local function pathOf(obj)
    local ok, path = pcall(function() return obj:GetFullName() end)
    return ok and path or "<unavailable>"
end
local function sensitive(key)
    local k = tostring(key):lower():gsub("[^%w]", "")
    for _, token in ipairs({"password", "passwd", "secret", "token", "apikey", "authorization", "credential", "sessionid", "cookie"}) do
        if k:find(token, 1, true) then return true end
    end
    return false
end
local function boundedText(v)
    if #v > MAX_TEXT then return v:sub(1, MAX_TEXT), true end
    return v, false
end
local function encodeValue(value, key)
    if sensitive(key) then return {type = "redacted"} end
    local k = valueKind(value)
    if type(value) == "string" then
        local s, truncated = boundedText(value)
        return {type = k, value = s, truncated = truncated}
    elseif type(value) == "number" then
        if value ~= value or math.abs(value) == math.huge then return {type = k, value = tostring(value)} end
        return {type = k, value = value}
    elseif type(value) == "boolean" then return {type = k, value = value}
    elseif value == nil then return {type = "nil"}
    elseif k == "Instance" then return {type = k, value = pathOf(value)}
    elseif k == "UDim2" then return {type = k, xScale = value.X.Scale, xOffset = value.X.Offset, yScale = value.Y.Scale, yOffset = value.Y.Offset}
    elseif k == "UDim" then return {type = k, scale = value.Scale, offset = value.Offset}
    elseif k == "Vector2" then return {type = k, x = value.X, y = value.Y}
    elseif k == "Vector3" then return {type = k, x = value.X, y = value.Y, z = value.Z}
    elseif k == "Color3" then return {type = k, r = value.R, g = value.G, b = value.B} end
    local ok, text = pcall(tostring, value)
    local s, truncated = boundedText(ok and text or "<unavailable>")
    return {type = k, value = s, truncated = truncated}
end
local function encodeSafe(v, key)
    local ok, result = pcall(encodeValue, v, key)
    return ok and result or {type = "unavailable"}
end
local function luaValue(v)
    local t = type(v)
    if t == "string" then return string.format("%q", v) end
    if t == "number" then
        if v ~= v or math.abs(v) == math.huge then return string.format("%q", tostring(v)) end
        return string.format("%.17g", v)
    end
    if t == "boolean" then return tostring(v) end
    if t ~= "table" then return "nil" end
    local keys = {}; for k in pairs(v) do keys[#keys+1] = k end
    table.sort(keys, function(a,b) if type(a)==type(b) then return a<b end return type(a)<type(b) end)
    local out = {"{"}
    for _, k in ipairs(keys) do out[#out+1] = "[" .. luaValue(k) .. "]=" .. luaValue(v[k]) .. "," end
    out[#out+1] = "}"
    return table.concat(out)
end
local function writeData(name, data)
    local ok, result = pcall(writefile, DIR .. "/" .. name, "return " .. luaValue(data) .. "\n")
    if not ok or result == false then
        warn("[AXAHUB GUI] Write failed: " .. name .. " " .. tostring(result))
        return false
    end
    return true
end
-- Export only a normally readable, explicitly registered source. No execution.
local function viewAndSaveSource(source, row, writer)
    if not row or not source then return false, "No registered source selected" end
    local ok, src = read(source, "Source")
    if not ok or type(src) ~= "string" or #src == 0 then
        return false, "Source unavailable (not decompiled)"
    end
    local nameOk, name = read(source, "Name")
    local safe = (nameOk and tostring(name) or "script"):gsub("[^%w_]", "_"):sub(1, 80)
    local file = ("SCRIPTS/selected_%d_%s.lua"):format(row.sequence, safe)
    if type(writer) ~= "function" then return false, "writefile unavailable", src end
    local saved, result = pcall(writer, DIR .. "/" .. file, src)
    if not saved or result == false then return false, "Source write failed: " .. tostring(result), src end
    return true, file, src
end
local function connect(signal, fn)
    local ok, connection = pcall(function() return signal:Connect(fn) end)
    if ok then return connection end
    return nil
end
local function disconnect(c) if c then pcall(function() c:Disconnect() end) end end
function Gui.new()
    return setmetatable({active=false, generation=0, watches={}, roots={}, count=0,
        events={}, total=0, dropped=0, nextId=0, ids=setmetatable({}, {__mode="k"}), pending=false}, Gui)
end
function Gui:id(obj)
    local id = self.ids[obj]
    if not id then self.nextId=self.nextId+1; id=self.nextId; self.ids[obj]=id end
    return id
end
local function allowedProp(obj, prop)
    local _, cls = read(obj, "ClassName")
    -- Never collect typed text, or arbitrary ValueBase contents.
    return propSet[prop] and not (cls=="TextBox" and (prop=="Text" or prop=="ContentText"))
        and prop~="Value"
end
function Gui:describe(obj)
    local _, cls=read(obj,"ClassName"); local _, name=read(obj,"Name"); local _, parent=read(obj,"Parent")
    local row={id=self:id(obj), parentId=parent and self:id(parent) or 0, path=pathOf(obj),
        class=cls or "?", name=name or "?", properties={}, attributes={}, attributeLimit=false}
    for _, prop in ipairs(commonProps) do
        if allowedProp(obj, prop) then
            local ok,v=read(obj, prop); if ok and v~=nil then row.properties[prop]=encodeSafe(v,prop) end
        end
    end
    local ok, attrs=pcall(function() return obj:GetAttributes() end)
    if ok and type(attrs)=="table" then
        local keys={}; for key in pairs(attrs) do keys[#keys+1]=key end; table.sort(keys)
        row.attributeLimit=#keys>MAX_ATTR
        for i=1,math.min(#keys,MAX_ATTR) do local k=keys[i]; row.attributes[k]=encodeSafe(attrs[k],k) end
    else row.attributesUnavailable=true end
    return row
end
function Gui:isExcluded(obj)
    return self.excluded ~= nil and (obj == self.excluded or obj:IsDescendantOf(self.excluded))
end
function Gui:snapshot()
    local root=self.root
    local out={placeId=game.PlaceId, placeVersion=game.PlaceVersion, capturedAt=os.time(),
        root=root and pathOf(root) or "", nodes={}, truncated=false, omitted=0}
    if not root then out.error="PlayerGui unavailable"; return out end
    local ok, list=pcall(function() return root:GetDescendants() end)
    if not ok or type(list)~="table" then out.error="GetDescendants failed"; return out end
    local filtered={}
    for _,obj in ipairs(list) do if not self:isExcluded(obj) then filtered[#filtered+1]=obj end end
    list=filtered
    out.omitted=math.max(0,#list+1-MAX_NODES); out.truncated=out.omitted>0
    out.nodes[1]=self:describe(root)
    for i=1,math.min(#list,MAX_NODES-1) do out.nodes[#out.nodes+1]=self:describe(list[i]) end
    return out
end
function Gui:export()
    local changes={total=self.total,dropped=self.dropped,watchCount=self.count,events={}}
    for n=math.max(1,self.total-MAX_EVENTS+1),self.total do
        changes.events[#changes.events+1]=self.events[(n-1)%MAX_EVENTS+1]
    end
    local a=writeData("GUI.lua",self:snapshot())
    local b=writeData("GUI_CHANGES.lua",changes)
    return a and b
end
function Gui:schedule()
    if self.pending or not self.active or not task or not task.delay then return end
    self.pending=true
    local generation=self.generation
    task.delay(2,function()
        if not self.active or generation~=self.generation then return end
        self.pending=false
        local ok, err=pcall(function() return self:export() end)
        if not ok then warn("[AXAHUB GUI] "..tostring(err)) end
    end)
end
function Gui:record(obj, event, key, value)
    if not self.active or self:isExcluded(obj) then return end
    self.total=self.total+1
    self.events[(self.total-1)%MAX_EVENTS+1]={sequence=self.total,time=os.clock(),id=self:id(obj),
        path=pathOf(obj),event=event,key=key or "",value=value}
    self.dropped=math.max(0,self.total-MAX_EVENTS)
    self:schedule()
end
function Gui:watch(obj)
    if self:isExcluded(obj) or self.watches[obj] or self.count>=MAX_NODES then return end
    local list={}; self.watches[obj]=list; self.count=self.count+1
    local function bind(signal, cb) local c=connect(signal,cb); if c then list[#list+1]=c end end
    bind(obj.Changed,function(prop)
        if type(prop)~="string" or not allowedProp(obj,prop) then return end
        local ok,v=read(obj,prop)
        if ok then self:record(obj,"property",prop,encodeSafe(v,prop)) end
    end)
    bind(obj.AttributeChanged,function(key)
        local ok,v=pcall(function() return obj:GetAttribute(key) end)
        if ok then self:record(obj,"attribute",key,encodeSafe(v,key)) end
    end)
end
function Gui:unwatch(obj)
    local list=self.watches[obj]; if not list then return end
    for _, c in ipairs(list) do disconnect(c) end
    self.watches[obj]=nil; self.count=self.count-1
end
function Gui:stop()
    self.active=false; self.generation=self.generation+1; self.pending=false
    for _, c in ipairs(self.roots) do disconnect(c) end; self.roots={}
    for _, list in pairs(self.watches) do for _, c in ipairs(list) do disconnect(c) end end
    self.watches={}; self.count=0
end
function Gui:start(root)
    self:stop(); self.root=root
    if not root then return false,"PlayerGui unavailable" end
    self.active=true
    local function bind(signal, cb) local c=connect(signal,cb); if c then self.roots[#self.roots+1]=c end end
    bind(root.DescendantAdded,function(obj) self:watch(obj); self:record(obj,"added") end)
    bind(root.DescendantRemoving,function(obj) self:record(obj,"removing"); self:unwatch(obj) end)
    self:watch(root)
    local ok,list=pcall(function() return root:GetDescendants() end)
    if not ok or type(list)~="table" then self:stop(); return false,"GetDescendants failed" end
    for _,obj in ipairs(list) do
        if self.count>=MAX_NODES then break end
        self:watch(obj)
    end
    return self:export()
end

-- Mobile-first diagnostics panel. Only affects its own ScreenGui.
local function mountPanel(api, playerGui)
    local UIS = game:GetService("UserInputService")
    local NAME = "AxaHubBosKosDiagnostics"
    local previous = playerGui:FindFirstChild(NAME)
    if previous then
        local stop = previous:FindFirstChild("Shutdown")
        if previous:GetAttribute("BosKosDiagnostics") ~= true or not stop or not stop:IsA("BindableEvent") then
            error("Diagnostics UI name already in use")
        end
        stop:Fire()
        previous:Destroy()
    end
    local function make(class, parent, props)
        local obj = Instance.new(class)
        for key, value in pairs(props) do obj[key] = value end
        obj.Parent = parent
        return obj
    end
    local function round(obj, n)
        make("UICorner", obj, {CornerRadius = UDim.new(0,n or 10)})
    end
    local c = {bg=Color3.fromRGB(18,23,34), card=Color3.fromRGB(32,41,57),
        text=Color3.fromRGB(239,245,252), muted=Color3.fromRGB(159,176,196),
        accent=Color3.fromRGB(34,113,177), green=Color3.fromRGB(102,223,164)}
    local screen = make("ScreenGui", playerGui, {Name=NAME, ResetOnSpawn=false,
        DisplayOrder=100, IgnoreGuiInset=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    screen:SetAttribute("BosKosDiagnostics",true)
    api.gui.excluded = screen
    local shutdown = make("BindableEvent", screen, {Name="Shutdown"})
    local canvas = make("Frame", screen, {Name="Canvas", BackgroundTransparency=1,
        Size=UDim2.fromScale(1,1), Active=false})
    local panel = make("Frame", canvas, {Name="Panel", BackgroundColor3=c.bg,
        BorderSizePixel=0, ClipsDescendants=true, Active=true})
    round(panel,14)
    make("UIStroke", panel, {Color=Color3.fromRGB(65,83,106), Thickness=1})
    local header = make("Frame",panel,{Name="Header",BackgroundColor3=c.card,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,52),Active=true})
    local handle = make("TextLabel", header, {Name="DragHandle", BackgroundTransparency=1,
        Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-116,1,0),Text="BOSKOS DUMP",TextColor3=c.text,
        TextSize=15,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,Active=true,
        TextTruncate=Enum.TextTruncate.AtEnd})
    local function button(parent, title, pos, size, color)
        local b=make("TextButton",parent,{BackgroundColor3=color or c.card,BorderSizePixel=0,
            Position=pos,Size=size,Text=title,TextColor3=c.text,Font=Enum.Font.GothamSemibold,
            TextSize=14,AutoButtonColor=true,TextWrapped=true})
        round(b,8); return b
    end
    local minimize=button(header,"-",UDim2.new(1,-100,0,4),UDim2.fromOffset(44,44),c.bg)
    local close=button(header,"X",UDim2.new(1,-50,0,4),UDim2.fromOffset(44,44),c.bg)
    local body=make("ScrollingFrame",panel,{Name="Controls",Position=UDim2.fromOffset(0,52),
        Size=UDim2.new(1,0,1,-52),BackgroundTransparency=1,BorderSizePixel=0,
        ScrollBarThickness=4,CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y})
    make("UIPadding",body,{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),
        PaddingTop=UDim.new(0,12),PaddingBottom=UDim.new(0,12)})
    make("UIListLayout",body,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
    local function label(text,height,order,color)
        return make("TextLabel",body,{BackgroundTransparency=1,Size=UDim2.new(1,0,0,height),
            LayoutOrder=order,Text=text,TextColor3=color or c.muted,Font=Enum.Font.Gotham,
            TextSize=13,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
    end
    local metrics=label("GUI: -- | Events: --",44,1,c.green)
    local status=label("Ready",44,2,c.text)
    local note=label("Server: no instrumented events",44,6,c.green)
    local traceFilter="ALL"
    local selected=nil
    local selectedSource=nil
    local lastServerSequence=0
    local buttons={}
    local function action(title,order,color)
        local b=button(body,title,UDim2.fromOffset(0,0),UDim2.new(1,0,0,46),color)
        b.LayoutOrder=order; buttons[#buttons+1]=b; return b
    end
    local toggle=action("Pause GUI monitor",3,c.accent)
    local export=action("Export GUI + trace (.lua)",4)
    local rescan=action("Rescan inventory",5)
    local filter=action("Filter: ALL",7)
    local traceToggle=action("Pause trace",8)
    local clear=action("Clear trace",9)
    local search=make("TextBox",body,{LayoutOrder=10,Size=UDim2.new(1,0,0,44),
        BackgroundColor3=c.card,TextColor3=c.text,PlaceholderText="Search log label",Text="",
        PlaceholderColor3=c.muted,ClearTextOnFocus=false,TextSize=14,Font=Enum.Font.Gotham})
    round(search,8)
    local list=make("ScrollingFrame",body,{LayoutOrder=11,Size=UDim2.new(1,0,0,192),
        BackgroundColor3=c.card,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.fromOffset(0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
    make("UIListLayout",list,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
    local detail=label("Select a trace record",96,12,c.text)
    detail.TextYAlignment=Enum.TextYAlignment.Top
    local sourceButton=action("View + save registered source",13)
    local sourceBox=make("TextBox",body,{LayoutOrder=14,Size=UDim2.new(1,0,0,180),
        BackgroundColor3=c.card,TextColor3=c.text,Text="",PlaceholderText="Source viewer (authorized code only)",
        TextEditable=false,MultiLine=true,ClearTextOnFocus=false,TextSize=12,Font=Enum.Font.Code,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true})
    local saveSelected=action("Export selected log",15)
    label("Opt-in trace only | Drag header to move",32,16)
    local rowConnections={}
    local rows={}
    local function clearRows()
        for _,conn in ipairs(rowConnections) do disconnect(conn) end
        for _,row in ipairs(rows) do row:Destroy() end
        rowConnections={}; rows={}
    end
    local function show(row)
        selected=row
        selectedSource=api.sources[row.label]
        detail.Text=("%s | %s\n#%d | argc=%d (%s)\n%s | %.4fs | returns=%d"):format(
            row.method,row.label,row.sequence,row.argc,table.concat(row.argumentTypes,", "),
            row.ok and "OK" or "ERROR",row.elapsedSeconds,row.returnCount)
        sourceBox.Text=""
    end
    local function renderTrace()
        clearRows()
        local snapshot=api.trace:snapshot()
        local query=search.Text:lower()
        local count=0
        for i=#snapshot,1,-1 do
            local row=snapshot[i]
            if row.method=="OnClientEvent" and row.sequence>lastServerSequence then
                lastServerSequence=row.sequence
                note.Text="Server event: "..row.label
                handle.Text="BOSKOS | Server event #"..row.sequence
            end
            if count<100 and (traceFilter=="ALL" or row.method==traceFilter)
                and (query=="" or row.label:lower():find(query,1,true)) then
                count=count+1
                local b=button(list,row.method.." | "..row.label,UDim2.fromOffset(0,0),UDim2.new(1,-4,0,44))
                b.LayoutOrder=count; rows[#rows+1]=b
                rowConnections[#rowConnections+1]=b.Activated:Connect(function() show(row) end)
            end
        end
    end
    local connections={}
    local alive, busy, collapsed=true,false,false
    local traceDirty=true
    local px,py=12,12
    local function layout()
        local w,h=canvas.AbsoluteSize.X,canvas.AbsoluteSize.Y
        if w<=0 or h<=0 then return end
        local pw=math.min(collapsed and 240 or 340,math.max(1,w-16))
        local ph=math.min(collapsed and 52 or 360,math.max(1,h-16))
        px=math.clamp(px,0,math.max(0,w-pw)); py=math.clamp(py,0,math.max(0,h-ph))
        panel.Size=UDim2.fromOffset(pw,ph); panel.Position=UDim2.fromOffset(px,py)
        body.Visible=not collapsed; minimize.Text=collapsed and "+" or "-"
    end
    local function bind(signal,fn)
        connections[#connections+1]=signal:Connect(fn)
    end
    local drag, dragStart, baseX, baseY
    bind(handle.InputBegan,function(input)
        if drag then return end
        local t=input.UserInputType
        if t==Enum.UserInputType.Touch or t==Enum.UserInputType.MouseButton1 then
            drag=input; dragStart=input.Position; baseX,baseY=px,py
        end
    end)
    bind(UIS.InputChanged,function(input)
        if not drag then return end
        local t=drag.UserInputType
        if (t==Enum.UserInputType.Touch and input==drag) or
           (t==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
            local delta=input.Position-dragStart
            px,py=baseX+delta.X,baseY+delta.Y; layout()
        end
    end)
    bind(UIS.InputEnded,function(input) if input==drag then drag=nil end end)
    bind(UIS.WindowFocusReleased,function() drag=nil end)
    bind(canvas:GetPropertyChangedSignal("AbsoluteSize"),layout)
    bind(minimize.Activated,function() collapsed=not collapsed; layout() end)
    local function refresh()
        metrics.Text=("GUI: %s | Watched: %d\nEvents: %d | Dropped: %d"):format(
            api.gui.active and "ON" or "OFF",api.gui.count,api.gui.total,api.gui.dropped)
        toggle.Text=api.gui.active and "Pause GUI monitor" or "Resume GUI monitor"
    end
    local function run(labelText,fn)
        if busy or not alive then return end
        busy=true; status.Text=labelText.."..."
        for _,b in ipairs(buttons) do b.Active=false; b.AutoButtonColor=false end
        task.defer(function()
            if not alive then return end
            local ok,result=pcall(fn)
            if not alive then return end
            status.Text=ok and result~=false and (labelText..": OK") or (labelText..": failed")
            for _,b in ipairs(buttons) do b.Active=true; b.AutoButtonColor=true end
            busy=false; refresh()
        end)
    end
    api.trace.onChange=function() traceDirty=true; api.scheduleTrace() end
    bind(filter.Activated,function()
        local choices={"ALL","FireServer","InvokeServer","OnClientEvent"}
        for i,value in ipairs(choices) do if value==traceFilter then traceFilter=choices[i%#choices+1]; break end end
        filter.Text="Filter: "..traceFilter; traceDirty=true
    end)
    bind(search:GetPropertyChangedSignal("Text"),function() traceDirty=true end)
    bind(traceToggle.Activated,function()
        if api.trace.active then api.trace:stop() else api.trace:start() end
        traceToggle.Text=api.trace.active and "Pause trace" or "Resume trace"
    end)
    bind(clear.Activated,function()
        api.trace:clear(); lastServerSequence=0; selected=nil; selectedSource=nil
        detail.Text="Select a trace record"; sourceBox.Text=""; note.Text="Server: no instrumented events"; handle.Text="BOSKOS DUMP"
    end)
    bind(sourceButton.Activated,function()
        local ok, message, src = viewAndSaveSource(selectedSource, selected, writefile)
        sourceBox.Text=src and src:sub(1,20000) or message
        status.Text=ok and ("Saved: " .. message .. (#src>20000 and " | Preview truncated" or "")) or message
    end)
    bind(saveSelected.Activated,function()
        run("Export selected",function() return selected~=nil and writeData("SELECTED_TRACE.lua",selected) end)
    end)
    bind(toggle.Activated,function()
        run(api.gui.active and "Pause" or "Resume",function()
            if api.gui.active then return api.stopGui() end
            return api.startGui()
        end)
    end)
    bind(export.Activated,function() run("Export",function()
        local a=api.exportGui(); local b=api.exportTrace(); return a and b
    end) end)
    bind(rescan.Activated,function() run("Rescan",function()
        api.inventory=api.scan(); return api.inventory.failed==0
    end) end)
    local function cleanup(destroy)
        if not alive then return end
        alive=false; drag=nil; api.gui:stop(); api.trace:stop(); api.trace.onChange=nil; api.finishTrace(); clearRows()
        for _,conn in ipairs(connections) do disconnect(conn) end
        if destroy then screen:Destroy() end
    end
    bind(close.Activated,function() cleanup(true) end)
    bind(shutdown.Event,function() cleanup(false) end)
    bind(screen.Destroying,function() cleanup(false) end)
    api.closePanel=function() cleanup(true) end
    layout(); refresh()
    task.spawn(function()
        while alive do task.wait(0.5); if alive then refresh(); if traceDirty then traceDirty=false; renderTrace() end end end
    end)
    return status, refresh
end

local api = {trace = Trace.new(), newTrace = Trace.new, scan = scan, gui = Gui.new(), sources={}}
-- Register only scripts from your own authorized project; no decompilation.
function api.registerSource(label, source)
    assert(type(label)=="string" and #label>0 and #label<=256,"invalid label")
    assert(source and (source:IsA("LocalScript") or source:IsA("ModuleScript") or source:IsA("Script")),"script required")
    api.sources[label]=source
end
local tracePending=false
local traceClosed=false
local traceGeneration=0
function api.scheduleTrace()
    if tracePending or traceClosed then return end
    tracePending=true
    local generation=traceGeneration
    task.delay(2,function()
        if traceClosed or generation~=traceGeneration then return end
        tracePending=false
        if not api.exportTrace() then warn("[AXAHUB] Trace autosave failed") end
    end)
end
function api.finishTrace()
    traceClosed=true; traceGeneration=traceGeneration+1; tracePending=false
    return api.exportTrace()
end
function api.exportTrace()
    return api.trace:export(writefile, DIR .. "/TRACE.lua")
end
function api.startGui()
    local player = game:GetService("Players").LocalPlayer
    return api.gui:start(player and player:FindFirstChild("PlayerGui"))
end
function api.stopGui() api.gui:stop(); return api.gui:export() end
function api.exportGui() return api.gui:export() end
local player = game:GetService("Players").LocalPlayer
local playerGui = player and player:FindFirstChild("PlayerGui")
local uiOk, statusLabel, refreshPanel = pcall(mountPanel, api, playerGui)
if not uiOk then warn("[AXAHUB UI] "..tostring(statusLabel)) end
local inventoryOk, inventoryResult = pcall(scan)
if inventoryOk then api.inventory=inventoryResult else warn("[AXAHUB] "..tostring(inventoryResult)) end
local ok, result, reason = pcall(api.startGui)
if not ok or not result then warn("[AXAHUB GUI] Start/export incomplete: " .. tostring(ok and reason or result)) end
if uiOk then
    statusLabel.Text=(inventoryOk and inventoryResult.failed==0 and ok and result) and "Initial dump: OK" or "Initial dump incomplete; check output"
    refreshPanel()
end
return api
