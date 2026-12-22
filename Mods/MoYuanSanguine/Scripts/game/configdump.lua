-- game/configdump.lua: pak-2 (test builds only): writes every field of a weapon config to a .dump.json file
-- in the mod's own folder: the PrlgS config, its class defaults, and our pak config (pak-2b on), so the pak-2
-- stand-ins and editor scripts copy them and the dumps can be compared. Read only on the game: nothing in the
-- game is changed. The only writes are those files.
-- Each value is written as plain JSON (number, bool, text); an object as its class and path; a struct, an
-- array or a map as its fields or elements. A value that cannot be read is written as {"unread": "<why>"}.

local log = require("log")
local weaponsLog = log.tagged("weapons")
local ue = require("game.ue")
local probe = require("game.probe")
local ownconfig = require("game.ownconfig")
local json = require("logic.json")
local str, valid, try = ue.str, ue.valid, ue.try

local M = {}

local MAX_DEPTH = 12 -- structs in arrays in structs...: deeper is text only (6 cut the Trails tags, pak-2b G5)

local function kind(prop)
    return (str(prop:GetClass():GetFName()):gsub("Property$", ""))
end

--- "ClassName /Path/To.Object" -> class, path.
local function objectInfo(o)
    if not valid(o) then return nil end
    local okF, full = pcall(function() return str(o:GetFullName()) end)
    if not okF then full = str(o) end
    local cls, path = full:match("^(%S+) (.+)$")
    return { class = cls or "?", path = path or full }
end

local function each(container, fn)
    local out = json.array()
    local ok, err = pcall(function()
        container:ForEach(function(a, b) out[#out + 1] = fn(a, b) end)
    end)
    if not ok then return { unread = "ForEach: " .. tostring(err) } end
    return out
end

local value, loose -- forward

--- Fields of a struct value, from the struct type (UScriptStruct).
local function structValue(struct, v, depth)
    local out = {}
    local ok, err = pcall(function()
        struct:ForEachProperty(function(f)
            local name = str(f:GetFName())
            local okV, fv = pcall(function() return v[name] end)
            if okV then out[name] = value(f, fv, depth + 1) else out[name] = { unread = tostring(fv) } end
        end)
    end)
    if not ok then return { unread = "struct fields: " .. tostring(err), text = str(v) } end
    return out
end

--- A map key or value read without its property. Its text names its type ("ScriptStruct /Script/...",
--- "UserDefinedStruct /...", "InputAction /...") or is the value itself ("-1", "1.62"): a struct is read
--- through the struct type found at that path, an object as class and path.
function loose(raw, depth)
    local text = str(raw)
    local okG, v = pcall(function() return raw:get() end)
    if not okG or v == nil then v = raw end
    if type(v) == "number" or type(v) == "boolean" then return v end
    local typeName, path = text:match("^(%S+) (/%S+)$")
    if not typeName then return tonumber(text) or text end
    if typeName:find("Struct$") then
        local okS, struct = pcall(StaticFindObject, path)
        if not okS or not valid(struct) then return { unread = "struct type not found", text = text } end
        local fields = structValue(struct, v, depth)
        fields["$struct"] = str(struct:GetFName())
        return fields
    end
    return objectInfo(v) or { class = typeName, path = path }
end

--- JSON value for v, read through its property prop.
function value(prop, v, depth)
    local k = kind(prop)
    if depth > MAX_DEPTH then return { text = str(v), type = k } end
    local okG, inner = pcall(function() return v:get() end)
    if okG and inner ~= nil and k ~= "Array" and k ~= "Map" and k ~= "Set" then v = inner end
    if ue.PLAIN[k] then
        if type(v) == "number" or type(v) == "boolean" then return v end
        return str(v)
    end
    if k == "Object" or k == "Class" or k == "WeakObject" or k == "Interface" then
        return objectInfo(v) or json.array()
    end
    if k == "SoftObject" or k == "SoftClass" then return { soft = str(v) } end
    if k == "Text" then return str(v) end
    if k == "Struct" then
        local okS, struct = pcall(function() return prop:GetStruct() end)
        if not okS or not valid(struct) then return { unread = "no struct type", text = str(v) } end
        local fields = structValue(struct, v, depth)
        fields["$struct"] = str(struct:GetFName())
        return fields
    end
    if k == "Array" then
        local okI, innerProp = pcall(function() return prop:GetInner() end)
        if not okI or not innerProp then -- fallback: each element as text
            return { unread = "no inner property", text = each(v, function(_, e) return str(e) end) }
        end
        return each(v, function(_, e) return value(innerProp, e, depth + 1) end)
    end
    if k == "Map" then
        local okK, keyProp = pcall(function() return prop:GetKeyProp() end)
        local okV, valProp = pcall(function() return prop:GetValueProp() end)
        if not (okK and okV and keyProp and valProp) then -- UE4SS 4.0.0: no key or value property
            return each(v, function(key, val)
                return { key = loose(key, depth + 1), value = loose(val, depth + 1) }
            end)
        end
        return each(v, function(key, val)
            return { key = value(keyProp, key, depth + 1), value = value(valProp, val, depth + 1) }
        end)
    end
    return { unread = "type " .. k .. " not read", text = str(v) }
end

--- Class chain of obj, own class first, up to UObject.
local function classChain(obj)
    local list, class = json.array(), obj:GetClass()
    while valid(class) do
        local okF, full = pcall(function() return str(class:GetFullName()) end)
        list[#list + 1] = okF and full or str(class)
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return list
end

--- Writes obj's fields to <mod folder>/<file>. Returns true when the file was written.
local function dump(obj, how, file)
    local fields, types, count = {}, {}, 0
    local class = obj:GetClass()
    while valid(class) do
        local owner = str(class:GetFName())
        class:ForEachProperty(function(prop)
            local name = str(prop:GetFName())
            local okV, v = pcall(function() return obj[name] end)
            if okV then fields[name] = value(prop, v, 0) else fields[name] = { unread = tostring(v) } end
            types[name] = { type = kind(prop), owner = owner }
            count = count + 1
        end)
        local okS, super = pcall(function() return class:GetSuperStruct() end)
        class = okS and super or nil
    end
    local doc = { object = objectInfo(obj), found = how, classes = classChain(obj),
        types = types, fields = fields, dumpedBy = "MoYuanSanguine pak-2c" }
    local path = probe.configPath():gsub("[^/]*$", "") .. file
    local f, err = io.open(path, "w")
    if not f then
        weaponsLog.info("config dump · not written · " .. file .. " · " .. tostring(err))
        return false
    end
    f:write(json.encode(doc), "\n")
    f:close()
    weaponsLog.info("config dump written · " .. count .. " fields · " .. path)
    return true
end

--- Probe key+F8: dumps the PrlgS config, its class defaults and our pak config. Returns how many files
--- were written (0 to 3).
---@return integer
function M.run()
    local written = 0
    try("config dump", function()
        local cfg, how = probe.findConfig(probe.weapon("PrlgS"))
        if not cfg then
            weaponsLog.info("config dump · PrlgS config not found · skipped")
        else
            if dump(cfg, how, "Weapon_Hun_HeiMoShang_Prologue.dump.json") then written = written + 1 end
            local okC, cdo = pcall(function() return cfg:GetClass():GetCDO() end)
            if okC and valid(cdo) then
                if dump(cdo, "class default", "PBZ_MainWeaponConfig_CDO.dump.json") then written = written + 1 end
            else
                weaponsLog.info("config dump · class default not found · skipped")
            end
        end
        local own, ownHow = ownconfig.loadPak(ownconfig.PAK_CONFIG)
        if own then
            if dump(own, ownHow, "Weapon_Hun_MoYuanSanguine.dump.json") then written = written + 1 end
        else
            weaponsLog.info("config dump · pak config not found · skipped")
        end
    end, "weapons")
    return written
end

return M
