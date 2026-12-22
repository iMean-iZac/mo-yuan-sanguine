-- game/configdump.lua: pak-2a (test builds only): writes every field of the PrlgS weapon config to
-- <mods folder>/MoYuanSanguine/Weapon_Hun_HeiMoShang_Prologue.dump.json, for the pak-2b stand-ins and the
-- pak-2c editor script. Read only on the game: nothing in the game is changed. The only write is that file
-- in the mod's own folder.
-- Each value is written as plain JSON (number, bool, text); an object as its class and path; a struct, an
-- array or a map as its fields or elements. A value that cannot be read is written as {"unread": "<why>"}.

local log = require("log")
local weaponsLog = log.tagged("weapons")
local ue = require("game.ue")
local probe = require("game.probe")
local json = require("logic.json")
local str, valid, try = ue.str, ue.valid, ue.try

local M = {}

local MAX_DEPTH = 6 -- structs in arrays in structs...: deeper than this is written as text only
local FILE = "Weapon_Hun_HeiMoShang_Prologue.dump.json"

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

local value -- forward

--- Fields of a struct value, from the struct type (UScriptStruct).
local function structValue(struct, v, depth)
    local out = {}
    local ok, err = pcall(function()
        struct:ForEachProperty(function(f)
            local name = str(f:GetFName())
            local okV, fv = pcall(function() return v[name] end)
            out[name] = okV and value(f, fv, depth + 1) or { unread = tostring(fv) }
        end)
    end)
    if not ok then return { unread = "struct fields: " .. tostring(err), text = str(v) } end
    return out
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
        if not (okK and okV and keyProp and valProp) then -- fallback: keys and values as text
            return { unread = "no key or value property",
                text = each(v, function(key, val) return { key = str(key), value = str(val) } end) }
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

--- Writes the dump file. Returns true when the file was written.
---@return boolean
function M.run()
    local ok = false
    try("config dump", function()
        local cfg, how = probe.findConfig(probe.weapon("PrlgS"))
        if not cfg then
            weaponsLog.info("config dump · PrlgS config not found · skipped")
            return
        end
        local fields, types, count = {}, {}, 0
        local class = cfg:GetClass()
        while valid(class) do
            local owner = str(class:GetFName())
            class:ForEachProperty(function(prop)
                local name = str(prop:GetFName())
                local okV, v = pcall(function() return cfg[name] end)
                fields[name] = okV and value(prop, v, 0) or { unread = tostring(v) }
                types[name] = { type = kind(prop), owner = owner }
                count = count + 1
            end)
            local okS, super = pcall(function() return class:GetSuperStruct() end)
            class = okS and super or nil
        end
        local doc = { object = objectInfo(cfg), found = how, classes = classChain(cfg),
            types = types, fields = fields, dumpedBy = "MoYuanSanguine pak-2a" }
        local path = probe.configPath():gsub("[^/]*$", "") .. FILE
        local f, err = io.open(path, "w")
        if not f then
            weaponsLog.info("config dump · not written · " .. tostring(err))
            return
        end
        f:write(json.encode(doc), "\n")
        f:close()
        weaponsLog.info("config dump written · " .. count .. " fields · " .. path)
        ok = true
    end, "weapons")
    return ok
end

return M
