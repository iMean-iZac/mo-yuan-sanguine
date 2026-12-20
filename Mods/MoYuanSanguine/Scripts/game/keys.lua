-- game/keys.lua: probe keys with a modifier the tester chooses (2.1.3 Q6 Probe keys).
-- Each key is registered three times: Ctrl, Alt and Ctrl+Alt (AltGr sends Ctrl+Alt on Windows:
-- assumption A9). Holding Ctrl+Alt may also fire the Ctrl and Alt binds, so a press waits 80 ms
-- and keeps the widest modifier seen, then acts only if it is the one chosen in Mods Menu.
-- The choice is the "ProbeKeys" value of the mod's config.json: Ctrl (default), Alt or AltGr.

local log = require("log")
local menuLog, probeLog = log.tagged("menu"), log.tagged("probe")
local probe = require("game.probe")

local M = {}

local DEBOUNCE_MS = 80
local CHOICES = { Ctrl = true, Alt = true, AltGr = true }
local WIDTH = { Ctrl = 1, Alt = 1, AltGr = 2 }

local chosen = "Ctrl"
local pending = {} -- key name -> widest modifier seen in the current press

--- Reads ProbeKeys from config.json; logs "probe keys changed" when it differs from the last one.
---@param first? boolean log the starting line instead of a change
function M.refresh(first)
    local path = probe.configPath()
    local value
    if path then
        local f = io.open(path, "r")
        if f then
            value = (f:read("a") or ""):match('"ProbeKeys"%s*:%s*"(%w+)"')
            f:close()
        end
    end
    value = CHOICES[value] and value or "Ctrl"
    if first then
        chosen = value
        menuLog.info("probe keys " .. chosen .. " · F7 status, F8 damage, F9 give, F10 remove the prologue item")
    elseif value ~= chosen then
        menuLog.info("probe keys changed " .. chosen .. " -> " .. value)
        chosen = value
    end
end

--- Registers one probe key with the three modifiers.
---@param keyName string "F7", "F8", "F9" or "F10"
---@param action function run on the game thread when the chosen modifier is seen
function M.bind(keyName, action)
    local function pressed(mod)
        local first = pending[keyName] == nil
        if first or WIDTH[mod] > WIDTH[pending[keyName]] then pending[keyName] = mod end
        if not first then return end
        ExecuteWithDelay(DEBOUNCE_MS, function()
            local seen = pending[keyName]
            pending[keyName] = nil
            if seen == chosen then
                probeLog.info("probe key " .. keyName .. " · modifier seen " .. seen)
                ExecuteInGameThread(action)
            else
                probeLog.info("probe key " .. keyName .. " · modifier seen " .. seen .. " · ignored, chosen " .. chosen)
            end
        end)
    end
    local sets = {
        { "Ctrl", { ModifierKey.CONTROL } },
        { "Alt", { ModifierKey.ALT } },
        { "AltGr", { ModifierKey.CONTROL, ModifierKey.ALT } },
    }
    for _, s in ipairs(sets) do
        local ok, err = pcall(RegisterKeyBind, Key[keyName], s[2], function() pressed(s[1]) end)
        if not ok then probeLog.warn("probe key " .. keyName .. " " .. s[1] .. " not registered: " .. tostring(err)) end
    end
end

return M
