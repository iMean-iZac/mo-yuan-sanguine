-- MoYuanSanguine: 2.1.5 Probe: Rescue and save folder (built on 2.1.1 Probe: UE4SS in this game).
-- A read-only probe: it reads the game and logs what it finds. It changes nothing in the game or the save.
-- r2: the 16 ms hit log loop is NOT started. Run 1 crashed 15 s after a save load (2.1.3 r3 build, no dummy yet)
-- at the same game address as the 2.1.3 run 3 crash: the loop is the main suspect (H8). Probe keys and F8 stay.
-- game/moyuan.lua (2.1.2) stays in the repo but is not started in this build.
-- 2.1.5 run 2 (crash isolation): WATCH_LOOP switches the 1 s watch loop (events file, tempering flag, probe keys,
-- weapon info) on or off (crash suspect H9). r2 ships it off; the r2w zip is the same code with it on.
-- With the loop off: Mods Menu changes are not applied live and the probe key modifier is read once at start.

local VERSION = "1.0.0"
local BUILD_TAG = "stage-2.1.5.r2" -- empty in releases
local WATCH_LOOP = false -- 2.1.5 run 2: true only in the r2w zip

local log = require("log")
local loadLog, probeLog, saveLog = log.tagged("load"), log.tagged("probe"), log.tagged("save")
log.level = "debug" -- test build

local probe = require("game.probe")
local damage = require("game.damage")
local hits = require("game.hits")
local keys = require("game.keys")
local items = require("game.items")

-- One id per Lua state: after a hot reload, a doubled hook shows two different ids for one load.
math.randomseed(os.time())
local STATE_ID = string.format("%04x", math.random(0, 0xffff))

local ue4ss = "unknown"
pcall(function()
    local major, minor, hotfix = UE4SS.GetVersion()
    ue4ss = major .. "." .. minor .. "." .. hotfix
end)
loadLog.info("start " .. VERSION .. (BUILD_TAG ~= "" and ("+" .. BUILD_TAG) or "") .. " · UE4SS " .. ue4ss
    .. " · " .. _VERSION .. " · state " .. STATE_ID)

probe.paths()
keys.refresh(true)

--- Runs the save-load reads on the game thread, a few seconds after the load so the save is in place.
local function probeSoon()
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function()
            probe.onSaveLoaded(STATE_ID)
            damage.onSaveLoaded()
            items.rescue()
        end)
    end)
end

local okHook, hookErr = pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", function()
    saveLog.debug("hook ClientRestart · state " .. STATE_ID)
    probe.pauseWatch()
    hits.reset()
    probeSoon()
end)
loadLog.info("hook ClientRestart " .. (okHook and "registered" or ("failed: " .. tostring(hookErr))))

-- Probe keys (modifier chosen in Mods Menu, Ctrl by default).
-- F7: every save-load read again (rescue reads included), and the hit log's status.
keys.bind("F7", function()
    probeLog.info("probe now · state " .. STATE_ID)
    probe.onSaveLoaded(STATE_ID)
    damage.onSaveLoaded()
    items.rescue()
    hits.status()
end)
-- F8: Q1 to Q4 in full, with the multiplier map entries and the player's stats.
keys.bind("F8", damage.deep)

-- Game-thread checks. Each logs only when something changed.
if not WATCH_LOOP then
    loadLog.info("watch loop off in this build (crash suspect H9) · hit log off (crash suspect H8)")
elseif type(LoopInGameThreadWithDelay) == "function" then
    local function loop(ms, what, fn)
        local ok, err = pcall(LoopInGameThreadWithDelay, ms, function()
            pcall(fn)
            return false
        end)
        loadLog.info(what .. " " .. (ok and ("on · every " .. ms .. " ms") or ("failed: " .. tostring(err))))
    end
    loop(1000, "events, tempering, probe keys and weapon info watch", function()
        probe.events()
        probe.temperingWatch()
        keys.refresh()
        damage.infoWatch()
    end)
    loadLog.info("hit log off in this build (crash suspect H8)")
else
    loadLog.warn("watches off · LoopInGameThreadWithDelay missing")
end
