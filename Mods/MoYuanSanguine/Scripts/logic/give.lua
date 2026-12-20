-- logic/give.lua: 2.1.6 Give and remove the prologue item. Pure Lua: no UE4SS call, no game object.
-- Decides whether the give key gives or skips, and whether the remove key removes or refuses,
-- from the item IDs the player owns and the item IDs in the two weapon slots.
-- The game side (game/give.lua) reads those from the backpack and acts on the answer.

local M = {}

---@param owned string[]|nil item IDs the player owns
---@param id string
---@return boolean
local function owns(owned, id)
    for _, v in ipairs(owned) do
        if v == id then return true end
    end
    return false
end

--- Give key: give the item, or skip it when the player already owns it.
---@param owned string[]|nil item IDs the player owns (nil when the backpack could not be read)
---@param id string the item ID to give
---@return string "give" or "skip"
function M.decide(owned, id)
    if type(owned) ~= "table" then error("owned list unreadable", 2) end
    return owns(owned, id) and "skip" or "give"
end

--- Remove key: remove the item, or refuse when it is not owned or is in a weapon slot.
--- The mod never empties a slot, so an equipped item is never removed.
---@param owned string[]|nil item IDs the player owns
---@param slots string[]|nil item IDs in the weapon slots (nil when they could not be read)
---@param id string the item ID to remove
---@return string "remove", "not owned" or "equipped"
function M.decideRemove(owned, slots, id)
    if type(owned) ~= "table" then error("owned list unreadable", 2) end
    if type(slots) ~= "table" then error("slots unreadable", 2) end
    if not owns(owned, id) then return "not owned" end
    if owns(slots, id) then return "equipped" end
    return "remove"
end

return M
