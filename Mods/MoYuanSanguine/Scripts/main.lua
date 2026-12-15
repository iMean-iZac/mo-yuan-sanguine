-- MoYuanSanguine: 2.1.2 Probe: Mo Yuan in the base game (built on 2.1.1 Probe: UE4SS in this game).
-- A read-only probe: it reads the game and logs what it finds. It changes nothing in the game or the save.

local VERSION = "1.0.0"
local BUILD_TAG = "stage-2.1.2.r3" -- empty in releases

local log = require("log")
log.level = "debug" -- test build
log.info("require log ok · path " .. package.path)

local probe = require("game.probe")
log.info("require game.probe ok")
local moyuan = require("game.moyuan")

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

probe.paths()
moyuan.hooks()

--- Runs the save-load reads on the game thread, a few seconds after the load so the save is in place.
local function probeSoon()
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function() probe.onSaveLoaded(STATE_ID) end)
    end)
end

local okHook, hookErr = pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", function()
    log.debug("hook ClientRestart · state " .. STATE_ID)
    probe.pauseWatch()
    probeSoon()
end)
log.info("hook ClientRestart " .. (okHook and "registered" or ("failed: " .. tostring(hookErr))))

-- Ctrl+F7: run every read again now.
RegisterKeyBind(Key.F7, { ModifierKey.CONTROL }, function()
    log.info("probe now · state " .. STATE_ID)
    ExecuteInGameThread(function()
        probe.onSaveLoaded(STATE_ID)
        moyuan.status()
    end)
end)

-- 2.1.2 Q3 Red, black attacks and grip: the tester marks each one right after seeing it.
RegisterKeyBind(Key.F4, { ModifierKey.CONTROL }, function() moyuan.marker("black") end)
RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function() moyuan.marker("red") end)
RegisterKeyBind(Key.F6, { ModifierKey.CONTROL }, function() moyuan.marker("grip") end)

-- Game-thread checks: Bridge events and tempering every 1 s, Mo Yuan's search every 2 s,
-- montages and abilities every 200 ms. Each logs only when something changed.
if type(LoopInGameThreadWithDelay) == "function" then
    local function loop(ms, what, fn)
        local ok, err = pcall(LoopInGameThreadWithDelay, ms, function()
            pcall(fn)
            return false
        end)
        log.info(what .. " " .. (ok and "on" or ("failed: " .. tostring(err))))
    end
    loop(1000, "events and tempering watch", function()
        probe.events()
        probe.temperingWatch()
    end)
    loop(2000, "moyuan scan", moyuan.scan)
    loop(200, "montage and ability watch", moyuan.watch)
else
    log.warn("watches off · LoopInGameThreadWithDelay missing")
end
