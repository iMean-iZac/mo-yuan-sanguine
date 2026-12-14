-- MoYuanSanguine: 2.1.1 Probe: UE4SS in this game.
-- A read-only probe: it reads the game and logs what it finds. It changes nothing in the game or the save.

local VERSION = "1.0.0"
local BUILD_TAG = "stage-2.1.1.r2" -- empty in releases

local log = require("log")
log.level = "debug" -- test build
log.info("require log ok · path " .. package.path)

local probe = require("game.probe")
log.info("require game.probe ok")

-- One id per Lua state: after a hot reload, a doubled hook shows two different ids for one load.
math.randomseed(os.time())
local STATE_ID = string.format("%04x", math.random(0, 0xffff))

local ue4ss = "unknown"
pcall(function()
    local major, minor, hotfix = UE4SS.GetVersion()
    ue4ss = major .. "." .. minor .. "." .. hotfix
end)
log.info("start " .. VERSION .. (BUILD_TAG ~= "" and ("+" .. BUILD_TAG) or "") .. " · UE4SS " .. ue4ss
    .. " · " .. _VERSION .. " · state " .. STATE_ID)

probe.logTests()
probe.paths()

--- Runs the save-load reads on the game thread, a few seconds after the load so the save is in place.
local function probeSoon()
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function() probe.onSaveLoaded(STATE_ID) end)
    end)
end

local okHook, hookErr = pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", function()
    log.debug("hook ClientRestart · state " .. STATE_ID)
    probeSoon()
end)
log.info("hook ClientRestart " .. (okHook and "registered" or ("failed: " .. tostring(hookErr))))

-- Ctrl+F7: run every read again now.
RegisterKeyBind(Key.F7, { ModifierKey.CONTROL }, function()
    log.info("probe now · state " .. STATE_ID)
    ExecuteInGameThread(function() probe.onSaveLoaded(STATE_ID) end)
end)

-- Q6: does UE4SS pass Mods Menu's console commands to a Lua mod?
local okCmd, cmdErr = pcall(RegisterConsoleCommandGlobalHandler, "ModsMenuChanged_MoYuanSanguine",
    function(_, params)
        log.info("console ModsMenuChanged_MoYuanSanguine " .. tostring(params and params[1]) .. " · state " .. STATE_ID)
        return true
    end)
log.info("console handler " .. (okCmd and "registered" or ("failed: " .. tostring(cmdErr))))

-- Q7: watch the Bridge's event file on the game thread; it logs only when the file changes.
if type(LoopInGameThreadWithDelay) == "function" then
    local okLoop, loopErr = pcall(LoopInGameThreadWithDelay, 1000, function()
        pcall(probe.events)
        return false
    end)
    log.info("events watch " .. (okLoop and "on" or ("failed: " .. tostring(loopErr))))
else
    log.warn("events watch off · LoopInGameThreadWithDelay missing: press Ctrl+F7 after a change")
end
