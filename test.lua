local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local DIR = "FLOP_DUMP_CHECK"
if makefolder and (not isfolder or not isfolder(DIR)) then pcall(makefolder, DIR) end

local out = {}
local function log(s) out[#out + 1] = tostring(s) end

local keys = { "pasarmesin", "pasarrah", "pasar", "flop", "kabar", "agenda", "suasana", "luncur" }
local function hit(name)
    local n = tostring(name or ""):lower()
    for _, k in ipairs(keys) do
        if n:find(k, 1, true) then return true end
    end
    return false
end

local found = {}
local seen = {}
local function add(srcTag, inst)
    if typeof(inst) ~= "Instance" or seen[inst] then return end
    local okN, nm = pcall(function() return inst.Name end)
    local okC, cl = pcall(function() return inst.ClassName end)
    if not okN or not hit(nm) then return end
    seen[inst] = true
    local okP, path = pcall(function() return inst:GetFullName() end)
    found[#found + 1] = { tag = srcTag, inst = inst, name = nm, cls = okC and cl or "?", path = okP and path or nm }
end

-- 1. Cek langsung ServerScriptService (normalnya 0 di client Roblox)
local okS, sssKids = pcall(function() return SSS:GetDescendants() end)
log("=== 1. ServerScriptService di Client ===")
log("Total child di SSS: " .. tostring(okS and #sssKids or ("ERR: " .. tostring(sssKids))))
if okS then for _, v in ipairs(sssKids) do add("SSS", v) end end

-- 2. Cek getnilinstances()
if type(getnilinstances) == "function" then
    local okN, nils = pcall(getnilinstances)
    log("Total getnilinstances: " .. tostring(okN and #nils or 0))
    if okN then for _, v in ipairs(nils) do add("NIL", v) end end
else
    log("getnilinstances: tidak tersedia")
end

-- 3. Cek getloadedmodules()
if type(getloadedmodules) == "function" then
    local okM, mods = pcall(getloadedmodules)
    log("Total getloadedmodules: " .. tostring(okM and #mods or 0))
    if okM then for _, v in ipairs(mods) do add("LOADED", v) end end
else
    log("getloadedmodules: tidak tersedia")
end

-- 4. Cek ReplicatedStorage
for _, v in ipairs(RS:GetDescendants()) do add("RS", v) end

log("\n=== 2. HASIL TEMUAN MODUL/SCRIPT FLOP/PASAR ===")
local canDec = (typeof(decompile) == "function")
for _, item in ipairs(found) do
    local isScript = item.cls == "ModuleScript" or item.cls == "LocalScript" or item.cls == "Script"
    local extra = ""
    if isScript and canDec and writefile then
        local nmLow = item.name:lower()
        -- Decompile semua modul baru (terutama PasarMesin2 / PasarRahasia / yang belum kita punya)
        if nmLow:find("mesin") or nmLow:find("rahasia") or nmLow:find("kabar") or nmLow:find("agenda") or nmLow:find("suasana") or item.tag == "SSS" or item.tag == "NIL" then
            local okD, src = pcall(decompile, item.inst)
            if okD and type(src) == "string" and #src > 0 then
                local fn = DIR .. "/dump_" .. item.tag .. "_" .. item.name .. ".lua"
                pcall(writefile, fn, src)
                extra = " -> SAVED " .. fn .. " (" .. #src .. "b)"
            else
                extra = " -> DECOMPILE FAIL: " .. tostring(src)
            end
        end
    end
    log(("[%s] %s | %s%s"):format(item.tag, item.cls, item.path, extra))
end

local txt = table.concat(out, "\n")
if writefile then pcall(writefile, DIR .. "/CHECK_RESULT.txt", txt) end
print(txt)
if setclipboard then pcall(setclipboard, txt) end
