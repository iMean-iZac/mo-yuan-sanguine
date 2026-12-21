-- logic/config.lua: 2.1.8 Mods Menu settings: pure text edits on the flat config.json (no JSON library).
-- Mods Menu shows a row for every key of the file (2.1.8 run 1 finding F-1), so the release build drops
-- the test-only keys. SaveFile is never changed: its row shows it as the player typed it.

local M = {}

--- Removes each listed key (string, number or boolean value) from a flat JSON object's text.
---@param text string
---@param drop string[]
---@return string text, string[] removed
function M.dropKeys(text, drop)
    local removed = {}
    for _, key in ipairs(drop) do
        local n1, n2
        text, n1 = text:gsub('"' .. key .. '"%s*:%s*"[^"]*"', "")
        text, n2 = text:gsub('"' .. key .. '"%s*:%s*[^,}%s]+', "")
        if n1 + n2 > 0 then removed[#removed + 1] = key end
    end
    text = text:gsub(",%s*,", ","):gsub("{%s*,%s*", "{ "):gsub(",%s*}", " }")
    return text, removed
end

return M
