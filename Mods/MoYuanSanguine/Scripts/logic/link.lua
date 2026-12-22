-- logic/link.lua: pak-3 Release link. Pure Lua: what the automatic link check does next.
-- States: "wait" (weapon table not seen yet), "check" (look at the row again after a save load), "linked",
-- "missing" (our pak config does not load: the row is never touched), "failed" (the row write did not take).
-- "missing" and "failed" stop the checks for the rest of the game run: a pak cannot appear without a Relaunch,
-- and retrying every second would only repeat the same log lines.

local M = {}

--- True when the 1-second check should look at the weapon table in this state.
---@param state string
---@return boolean
function M.due(state)
    return state == "wait" or state == "check"
end

--- The state after a save load: a linked row is checked again; every other state stays as it is.
---@param state string
---@return string
function M.onSaveLoaded(state)
    return state == "linked" and "check" or state
end

--- The state after one look.
---@param state string
---@param t table { table = boolean (DT_WeaponData found), onOurs = boolean (row already on our config),
---   loaded = boolean|nil (our config loaded, when tried), changed = boolean|nil (the link wrote the row) }
---@return string
function M.after(state, t)
    if not t.table then return state end
    if t.onOurs then return "linked" end
    if t.loaded == false then return "missing" end
    return t.changed and "linked" or "failed"
end

return M
