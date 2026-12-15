-- game/ue.lua: small read helpers over the UE4SS API, shared by the probe modules.
-- Every helper only reads; nothing here changes the game.

local log = require("log")

local M = {}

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

--- Calls fn in pcall and logs "[error] <what>: <message>" when it fails.
---@param what string
---@param fn function
---@return boolean ok
function M.try(what, fn)
    local ok, err = pcall(fn)
    if not ok then log.error(what .. ": " .. tostring(err)) end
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

return M
