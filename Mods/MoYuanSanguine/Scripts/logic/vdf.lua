-- logic/vdf.lua: 2.1.7a P3 Steam account file. Pure Lua (no game, no files): reads the text of Steam's
-- config/loginusers.vdf and picks the account whose save folder the game uses.
-- File shape: "users" { "<64-bit ID>" { "AccountName" "..." "MostRecent" "1" ... } ... }

local M = {}

--- The ID of the account marked MostRecent "1"; the only account when none is marked; nil otherwise.
---@param text string|nil the file's text
---@return string|nil id 17-digit Steam ID
function M.mostRecent(text)
    if type(text) ~= "string" then return nil end
    local ids, recent = {}, nil
    for id, block in text:gmatch('"(%d+)"%s*(%b{})') do
        ids[#ids + 1] = id
        -- Steam writes "MostRecent"; older files wrote "mostrecent".
        if not recent and block:lower():find('"mostrecent"%s*"1"') then recent = id end
    end
    return recent or (#ids == 1 and ids[1] or nil)
end

return M
