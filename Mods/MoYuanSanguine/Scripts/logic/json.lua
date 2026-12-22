-- logic/json.lua: pak-2a: a small JSON writer for the config value dump (no reader, no library).
-- A table with a field n (set by M.array) or an empty table marked by M.array is an array; any other
-- table is an object with its keys sorted, so the same config always gives the same text.

local M = {}

local ARRAY = {}

--- Marks t as a JSON array (also when empty).
---@param t table|nil
---@return table
function M.array(t)
    return setmetatable(t or {}, ARRAY)
end

local ESC = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function quote(s)
    return '"' .. s:gsub('[%c"\\]', function(c)
        return ESC[c] or string.format("\\u%04x", c:byte())
    end) .. '"'
end

--- JSON text for nil, booleans, numbers, strings and nested tables, indented by two spaces.
---@param v any
---@param indent? string
---@return string
function M.encode(v, indent)
    indent = indent or ""
    local t = type(v)
    if v == nil then return "null" end
    if t == "boolean" then return tostring(v) end
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "null" end
        return (math.type and math.type(v) == "integer" or v % 1 == 0) and string.format("%d", v)
            or string.format("%.9g", v)
    end
    if t ~= "table" then return quote(tostring(v)) end
    local inner = indent .. "  "
    local parts = {}
    if getmetatable(v) == ARRAY then
        if #v == 0 then return "[]" end
        for i = 1, #v do parts[i] = inner .. M.encode(v[i], inner) end
        return "[\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "]"
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = tostring(k) end
    if #keys == 0 then return "{}" end
    table.sort(keys)
    for i, k in ipairs(keys) do parts[i] = inner .. quote(k) .. ": " .. M.encode(v[k], inner) end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

return M
