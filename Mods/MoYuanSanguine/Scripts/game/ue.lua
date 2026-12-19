-- game/ue.lua: small read helpers over the UE4SS API, shared by the probe modules.
-- Every helper only reads; nothing here changes the game.

local log = require("log")

local M = {}

--- Property types whose values are plain (no objects, structs, arrays, maps or delegates).
M.PLAIN = { Bool = true, Int = true, Int64 = true, Byte = true, Float = true, Double = true,
    Enum = true, Name = true, Str = true, UInt32 = true, Int8 = true, Int16 = true }

--- Text for any value UE4SS hands back: strings, numbers, booleans, FName, FString, UObject,
--- and the wrappers a TMap or TArray gives (unwrapped with get first).
---@param v any
---@return string
function M.str(v)
    local t = type(v)
    if t == "nil" then return "nil" end
    if t ~= "userdata" and t ~= "table" then return tostring(v) end
    local okGet, inner = pcall(function() return v:get() end)
    if okGet and inner ~= nil and inner ~= v then return M.str(inner) end
    for _, method in ipairs({ "ToString", "GetFullName" }) do
        local ok, out = pcall(function() return v[method](v) end)
        if ok and out ~= nil then return tostring(out) end
    end
    return tostring(v)
end

--- Calls fn in pcall and logs "[error] [<domain>] <what>: <message>" when it fails.
---@param what string
---@param fn function
---@param domain string domain tag of the error line (see log.DOMAINS)
---@return boolean ok
function M.try(what, fn, domain)
    local ok, err = pcall(fn)
    if not ok then log.tagged(domain).error(what .. ": " .. tostring(err)) end
    return ok
end

---@param obj any
---@return boolean
function M.valid(obj)
    if obj == nil then return false end
    local ok, res = pcall(function() return obj:IsValid() end)
    return ok and res == true
end

--- Name and short type of every property of obj's class (own class and parents).
---@param obj any
---@return table list of { name = string, type = string }
function M.properties(obj)
    local list = {}
    local class = obj:GetClass()
    while M.valid(class) do
        class:ForEachProperty(function(prop)
            local kind = M.str(prop:GetClass():GetFName()):gsub("Property$", "")
            list[#list + 1] = { name = M.str(prop:GetFName()), type = kind }
        end)
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return list
end

--- Name and short type of every field of a struct, given the property that holds it.
--- Works for a struct property, and for the value of a map property (its value property).
--- 2.1.3 run 1: on this UE4SS build a map's value property has no GetStruct, so a struct value
--- (`sample`, a value read from the map) is tried too. Returns an empty list when neither works.
---@param prop any the FProperty (StructProperty or MapProperty)
---@param sample? any a struct value of that property
---@return table list of { name = string, type = string }, string route that worked or "none"
function M.structFields(prop, sample)
    local list = {}
    local candidates = {}
    local okV, valueProp = pcall(function() return prop:GetValueProp() end)
    if okV and valueProp then
        candidates[#candidates + 1] = { "value property", function() return valueProp:GetStruct() end }
    end
    candidates[#candidates + 1] = { "property", function() return prop:GetStruct() end }
    if sample ~= nil then
        candidates[#candidates + 1] = { "value", function() return sample:GetStruct() end }
    end
    for _, c in ipairs(candidates) do
        local ok, struct = pcall(c[2])
        if ok and M.valid(struct) then
            while M.valid(struct) do
                struct:ForEachProperty(function(p)
                    local kind = M.str(p:GetClass():GetFName()):gsub("Property$", "")
                    list[#list + 1] = { name = M.str(p:GetFName()), type = kind }
                end)
                local okS, super = pcall(function() return struct:GetSuperStruct() end)
                struct = okS and super or nil
            end
            if #list > 0 then return list, c[1] end
        end
    end
    return list, "none"
end

--- The FProperty named `name` on obj's class or its parents, or nil.
---@param obj any
---@param name string
function M.property(obj, name)
    local class = obj:GetClass()
    while M.valid(class) do
        local found
        class:ForEachProperty(function(p)
            if not found and M.str(p:GetFName()) == name then found = p end
        end)
        if found then return found end
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return nil
end

--- Short name of an object (its FName), or "none".
---@param obj any
---@return string
function M.name(obj)
    if not M.valid(obj) then return "none" end
    local ok, n = pcall(function() return M.str(obj:GetFName()) end)
    return ok and n or M.str(obj)
end

--- Class name of an object, or "none".
---@param obj any
---@return string
function M.className(obj)
    if not M.valid(obj) then return "none" end
    local ok, n = pcall(function() return M.name(obj:GetClass()) end)
    return ok and n or "?"
end

--- The player's pawn, or nil.
function M.player()
    local okH, helpers = pcall(require, "UEHelpers")
    if not okH or not helpers then return nil end
    local ok, pawn = pcall(helpers.GetPlayer)
    return ok and M.valid(pawn) and pawn or nil
end

--- The montage an actor plays now (its name), or nil.
---@param actor any
---@return string|nil
function M.montage(actor)
    local ok, m = pcall(function() return actor.Mesh:GetAnimInstance():GetCurrentActiveMontage() end)
    if ok and M.valid(m) then return M.name(m) end
    return nil
end

--- Every attribute set object whose outer is `actor` (its gameplay attribute sets).
---@param actor any
---@return table list of attribute set objects
function M.attributeSets(actor)
    local out = {}
    local okAll, all = pcall(FindAllOf, "AttributeSet")
    if not okAll or not all then return out end
    local addr = actor:GetAddress()
    for _, set in ipairs(all) do
        local ok, outer = pcall(function() return set:GetOuter() end)
        if ok and M.valid(outer) and outer:GetAddress() == addr then out[#out + 1] = set end
    end
    return out
end

--- Struct-typed properties of an attribute set: each FGameplayAttributeData.
--- Its CurrentValue is a plain float on a struct property (not an array item).
---@param set any
---@return table list of { name = string, value = number|nil }
function M.attributes(set)
    local list = {}
    for _, p in ipairs(M.properties(set)) do
        if p.type == "Struct" then
            local ok, v = pcall(function() return set[p.name].CurrentValue end)
            list[#list + 1] = { name = p.name, value = ok and tonumber(v) or nil }
        end
    end
    return list
end

--- Name and short type of every field of a struct, given the property that holds it.
--- Works for a struct property, and for the value of a map property (its value property).
--- 2.1.3 run 1: on this UE4SS build a map's value property has no GetStruct, so a struct value
--- (`sample`, a value read from the map) is tried too. Returns an empty list when neither works.
---@param prop any the FProperty (StructProperty or MapProperty)
---@param sample? any a struct value of that property
---@return table list of { name = string, type = string }, string route that worked or "none"
function M.structFields(prop, sample)
    local list = {}
    local candidates = {}
    local okV, valueProp = pcall(function() return prop:GetValueProp() end)
    if okV and valueProp then
        candidates[#candidates + 1] = { "value property", function() return valueProp:GetStruct() end }
    end
    candidates[#candidates + 1] = { "property", function() return prop:GetStruct() end }
    if sample ~= nil then
        candidates[#candidates + 1] = { "value", function() return sample:GetStruct() end }
    end
    for _, c in ipairs(candidates) do
        local ok, struct = pcall(c[2])
        if ok and M.valid(struct) then
            while M.valid(struct) do
                struct:ForEachProperty(function(p)
                    local kind = M.str(p:GetClass():GetFName()):gsub("Property$", "")
                    list[#list + 1] = { name = M.str(p:GetFName()), type = kind }
                end)
                local okS, super = pcall(function() return struct:GetSuperStruct() end)
                struct = okS and super or nil
            end
            if #list > 0 then return list, c[1] end
        end
    end
    return list, "none"
end

--- The FProperty named `name` on obj's class or its parents, or nil.
---@param obj any
---@param name string
function M.property(obj, name)
    local class = obj:GetClass()
    while M.valid(class) do
        local found
        class:ForEachProperty(function(p)
            if not found and M.str(p:GetFName()) == name then found = p end
        end)
        if found then return found end
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return nil
end

--- Short name of an object (its FName), or "none".
---@param obj any
---@return string
function M.name(obj)
    if not M.valid(obj) then return "none" end
    local ok, n = pcall(function() return M.str(obj:GetFName()) end)
    return ok and n or M.str(obj)
end

--- Class name of an object, or "none".
---@param obj any
---@return string
function M.className(obj)
    if not M.valid(obj) then return "none" end
    local ok, n = pcall(function() return M.name(obj:GetClass()) end)
    return ok and n or "?"
end

--- The player's pawn, or nil.
function M.player()
    local okH, helpers = pcall(require, "UEHelpers")
    if not okH or not helpers then return nil end
    local ok, pawn = pcall(helpers.GetPlayer)
    return ok and M.valid(pawn) and pawn or nil
end

--- The montage an actor plays now (its name), or nil.
---@param actor any
---@return string|nil
function M.montage(actor)
    local ok, m = pcall(function() return actor.Mesh:GetAnimInstance():GetCurrentActiveMontage() end)
    if ok and M.valid(m) then return M.name(m) end
    return nil
end

--- Every attribute set object whose outer is `actor` (its gameplay attribute sets).
---@param actor any
---@return table list of attribute set objects
function M.attributeSets(actor)
    local out = {}
    local okAll, all = pcall(FindAllOf, "AttributeSet")
    if not okAll or not all then return out end
    local addr = actor:GetAddress()
    for _, set in ipairs(all) do
        local ok, outer = pcall(function() return set:GetOuter() end)
        if ok and M.valid(outer) and outer:GetAddress() == addr then out[#out + 1] = set end
    end
    return out
end

--- Struct-typed properties of an attribute set: each FGameplayAttributeData.
--- Its CurrentValue is a plain float on a struct property (not an array item).
---@param set any
---@return table list of { name = string, value = number|nil }
function M.attributes(set)
    local list = {}
    for _, p in ipairs(M.properties(set)) do
        if p.type == "Struct" then
            local ok, v = pcall(function() return set[p.name].CurrentValue end)
            list[#list + 1] = { name = p.name, value = ok and tonumber(v) or nil }
        end
    end
    return list
end

return M
