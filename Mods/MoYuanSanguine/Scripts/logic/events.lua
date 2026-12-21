-- logic/events.lua: 2.1.7a P2 Action seen. Pure Lua: reads the text of the Mods Menu Bridge events file
-- (Mods/PBZModsMenuBridge/events-<Mod>.txt). Format from the Mods Menu guide 1.5.0 ("Change and action events"):
--   ; comment
--   Changed=<n>
--   Action=<n> <key>      (oldest first)
--   End=1                 (missing while the file is still being written)

local M = {}

--- The action lines above the done mark, oldest first, or nil while the file has no End=1 line.
---@param text string|nil the file's text
---@param done integer highest action number already handled
---@return table|nil actions list of { n = integer, key = string }
---@return integer|nil changed the Changed=<n> number, if any
function M.pending(text, done)
    if type(text) ~= "string" or not text:find("\nEnd=1") then return nil end
    local list = {}
    for n, key in ("\n" .. text):gmatch("\nAction=(%d+) ([%w_]+)") do
        n = tonumber(n)
        if n and n > done then list[#list + 1] = { n = n, key = key } end
    end
    return list, tonumber(("\n" .. text):match("\nChanged=(%d+)") or "")
end

--- 2.1.7b: the new done mark after a batch of actions: the highest number whose action worked, never lower
--- than the old mark. A refused action keeps its row at Sent (the menu shows Done only at or above the mark).
---@param done integer the old mark
---@param results table list of { n = integer, ok = boolean }
---@return integer
function M.nextMark(done, results)
    for _, r in ipairs(results) do
        if r.ok and r.n > done then done = r.n end
    end
    return done
end

--- The mark in the done file, 0 when it holds none.
---@param text string|nil
---@return integer
function M.mark(text)
    return tonumber(type(text) == "string" and ("\n" .. text):match("\nAction=(%d+)") or "") or 0
end

return M
