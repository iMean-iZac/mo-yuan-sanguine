-- MoYuanSanguine 1.0.0. 2.1.8: BUILD_TAG is empty in the repo (the release build); scripts/package.sh dev <tag>
-- sets it for a test build. Test builds only: probe reads at each load, Probe key+F7 to F10, debug log lines.
-- 2.1.7b Feature: Give and remove actions (2.1.7 Untempered weapon creation).
-- Mods Menu rows GiveItem and RemoveItem (actions with ack) give and remove the game's item HeiMoShangPrologue;
-- a row shows Done only when it worked. The FindSteamSave toggle lets game/steamid.lua find the save for the
-- backup when "SaveFile" is not set. 2.1.7a: a 1 s game-thread loop reads ONLY the Mods Menu events file.
-- Test builds also keep Probe key+F9 (double press) and F10, which call the same code as the rows.
-- Before 2.1.7a: 2.1.6a Give, look and remove (2.1.6 Give and remove the prologue item, test builds only).
-- Test keys: Probe key+F9 gives the game's own item HeiMoShangPrologue (after a two-press confirmation and a
-- backup of the save file), Probe key+F10 removes it (never the weapon in hand). Everything else only reads.
-- 2.1.5 Probe: Rescue and save folder found RemoveWeaponByID and the save file; its reads leave the load.
-- r2: the 16 ms hit log loop is NOT started. Run 1 crashed 15 s after a save load (2.1.3 r3 build, no dummy yet)
-- at the same game address as the 2.1.3 run 3 crash: the loop is the main suspect (H8). Probe keys and F8 stay.
-- game/moyuan.lua (2.1.2) stays in the repo but is not started in this build.
-- 2.1.5 run 2 (crash isolation) switched the old 1 s watch loop off (crash suspect H9); 2.1.6 kept it off.
-- 2.1.7a brings back a 1 s loop that reads the events file only. The probe key modifier is still read once at start.

local VERSION = "1.0.0"
local BUILD_TAG = "" -- empty in releases; set by scripts/package.sh dev <tag>
local TEST = BUILD_TAG ~= ""

local log = require("log")
local loadLog, probeLog, saveLog = log.tagged("load"), log.tagged("probe"), log.tagged("save")
log.level = TEST and "debug" or "info"

local probe = require("game.probe")
local damage = require("game.damage")
local hits = require("game.hits")
local keys = require("game.keys")
local give = require("game.give")
local events = require("game.events")
local steamid = require("game.steamid")
local ownconfig = require("game.ownconfig")
local configdump = require("game.configdump")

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

probe.paths(TEST)
if TEST then keys.refresh(true) end
-- 2.1.9a A1: the engine version (test builds).
if TEST then ownconfig.version() end

--- Runs the save-load reads on the game thread, a few seconds after the load so the save is in place.
local function probeSoon()
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function()
            if TEST then
                probe.onSaveLoaded(STATE_ID)
                damage.onSaveLoaded()
            end
            give.backpackLine("backpack")
            steamid.check("load")
        end)
    end)
end

local okHook, hookErr = pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", function()
    saveLog.debug("hook ClientRestart · state " .. STATE_ID)
    ownconfig.onSaveLoaded() -- pak-3: the events loop checks the prologue row again
    probe.pauseWatch()
    hits.reset()
    probeSoon()
end)
loadLog.info("hook ClientRestart " .. (okHook and "registered" or ("failed: " .. tostring(hookErr))))

-- Test builds only: Probe keys (modifier chosen in Mods Menu, Ctrl by default).
if TEST then
    -- F7: every save-load read again, the backpack line, the check functions' parameters and G12 Save path.
    keys.bind("F7", function()
        probeLog.info("probe now · state " .. STATE_ID)
        probe.onSaveLoaded(STATE_ID)
        damage.onSaveLoaded()
        give.status()
        steamid.check("F7")
        ownconfig.status()
        ownconfig.pakTest()
    end)
    -- F8: Q1 to Q4 in full, with the multiplier map entries and the player's stats; pak-2a config dump.
    keys.bind("F8", function()
        damage.deep()
        ownconfig.multipliers()
        configdump.run() -- pak-2: PrlgS config, its class defaults and our pak config to <mod folder>/*.dump.json
    end)
    -- F9 give and F10 remove the prologue item (the same code as the rows).
    keys.bind("F9", give.giveKey)
    keys.bind("F10", give.removeKey)
    loadLog.info("test keys F9 give, F10 remove " .. give.ITEM .. " (test build)")
    -- 2.1.9a Probe: Own weapon config, Test rows (in-memory writes, undone by a Relaunch).
    events.on("MakeConfigCopy", ownconfig.makeCopy)
    events.on("LinkConfigCopy", ownconfig.link)
end

-- 2.1.7b: the player rows. A change re-checks the Steam consent (2.1.7a P3).
events.on("GiveItem", give.giveAction)
events.on("RemoveItem", give.removeAction)
events.onChanged(function()
    if TEST then probe.events(true) end
    steamid.check("change")
end)
events.start()

-- 2.1.7a P1: the only loop. It reads the events file and, until the pak-3 config link is settled, looks at the
-- weapon table (no other game objects); the old watch reads and the hit log stay off.
if type(LoopInGameThreadWithDelay) == "function" then
    local ok, err = pcall(LoopInGameThreadWithDelay, 1000, function()
        pcall(events.check)
        pcall(ownconfig.autoLink) -- pak-3 Release link: looks only until linked (or the pak is missing)
        return false
    end)
    loadLog.info("events loop " .. (ok and "on · every 1000 ms · events file, then the config link until done"
        or ("failed: " .. tostring(err))))
else
    loadLog.warn("events loop off · LoopInGameThreadWithDelay missing")
end
loadLog.info("hit log off (crash suspect H8) · old watch reads off")
