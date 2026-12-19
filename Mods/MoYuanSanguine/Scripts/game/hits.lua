-- game/hits.lua: read-only hit log for 2.1.3 Probe: Damage rules (Q7 Hit log).
-- Finds the training dummy, reads its health on the game thread as often as UE4SS allows,
-- and logs each drop with the montage the player plays at that moment.
-- Probe key+F9 starts a numbered series (the damage bench). Nothing here changes the game.
-- Assumptions it checks: A7 (dummy found by class name, health readable) and A8 (health back
-- within 5 s): see docs/stages/2.1.3-damage-rules-probe.md.

local log = require("log")
local damageLog, moyuanLog, probeLog = log.tagged("damage"), log.tagged("moyuan"), log.tagged("probe")
local ue = require("game.ue")
local valid = ue.valid

local M = {}

-- Words a dummy's class name may hold (case ignored). "muzhuang" is the pinyin for a wooden stake.
local DUMMY_WORDS = { "dummy", "muzhuang", "training", "target" }
-- Attribute names that may hold health (case ignored), the first one found is used.
local HEALTH_WORDS = { "health", "hp" }
local SCAN_EVERY = 2.0 -- seconds between two dummy searches while none is found
local EPSILON = 0.0001
local RESET_ABOVE = 1e9 -- a health above this is the dummy's spawn value, not a fight value

local dummy, healthSet, healthAttr -- the dummy, and where its health is read
local lastHealth
local lastScan = -SCAN_EVERY
local series, seriesItem = 0, "none"
local seriesStart = 0
local hitsInSeries = 0
local reported = false -- "dummy not found" said once per save
local seen, seenCount = {}, 0 -- character classes already listed
local SEEN_CAP = 60

---@param text string
---@param words table
---@return boolean
local function holds(text, words)
    local lower = text:lower()
    for _, w in ipairs(words) do
        if lower:find(w, 1, true) then return true end
    end
    return false
end

--- Finds where the dummy's health is: the first attribute whose name holds a HEALTH_WORDS word.
---@param actor any
---@return any set, string|nil attr, number|nil value
local function findHealth(actor)
    for _, set in ipairs(ue.attributeSets(actor)) do
        for _, a in ipairs(ue.attributes(set)) do
            local lower = a.name:lower()
            if a.value and holds(lower, HEALTH_WORDS) and not lower:find("max", 1, true) then
                return set, a.name, a.value
            end
        end
    end
    return nil, nil, nil
end

--- Looks for the dummy among the characters (every SCAN_EVERY s while none is found).
local function scan()
    local now = os.clock()
    if now - lastScan < SCAN_EVERY then return end
    lastScan = now
    local okAll, all = pcall(FindAllOf, "Character")
    if not okAll or not all then return end
    for _, ch in ipairs(all) do
        local cls = ue.className(ch)
        if holds(cls, DUMMY_WORDS) then
            local set, attr, value = findHealth(ch)
            dummy, healthSet, healthAttr, lastHealth = ch, set, attr, value
            if set then
                damageLog.info("dummy " .. cls .. " · health " .. string.format("%.4g", value)
                    .. " · read from " .. ue.className(set) .. "." .. attr)
            else
                damageLog.info("dummy " .. cls .. " · health not readable · no attribute named health or hp")
            end
            return
        end
    end
    if not reported then
        reported = true
        damageLog.info("dummy not found · no character class holds " .. table.concat(DUMMY_WORDS, ", ")
            .. " · each new character class seen is listed until it is found")
    end
    -- 2.1.3 run 1: the dummy was searched for away from it, so the list must keep growing as the
    -- tester walks to it: each class is listed once per Lua state, up to SEEN_CAP classes.
    for _, ch in ipairs(all) do
        local cls = ue.className(ch)
        if not seen[cls] and seenCount < SEEN_CAP then
            seen[cls] = true
            seenCount = seenCount + 1
            moyuanLog.info("character seen " .. cls)
        end
    end
end

--- Equipped weapon item ID, read for the series line.
---@return string
local function equipped()
    local id = "unknown"
    pcall(function() id = ue.str(FindFirstOf("PBZBackPackSubsystem").CurrentMainWeaponID) end)
    return id
end

--- Probe key+F9: starts the next series of the damage bench.
function M.seriesStart()
    series = series + 1
    seriesItem = equipped()
    seriesStart = os.clock()
    hitsInSeries = 0
    damageLog.info("series start #" .. series .. " · " .. seriesItem
        .. " · dummy health " .. (lastHealth and string.format("%.4g", lastHealth) or "unknown"))
end

--- Called on every save load: forget the dummy (a new world has a new one).
function M.reset()
    dummy, healthSet, healthAttr, lastHealth = nil, nil, nil, nil
    lastScan = -SCAN_EVERY
    reported = false
end

--- Game-thread tick: finds the dummy, then logs each health drop as a hit.
function M.tick()
    if not dummy or not valid(dummy) then
        if dummy then
            damageLog.info("dummy gone")
            M.reset()
        end
        scan()
        return
    end
    if not healthSet or not valid(healthSet) then return end
    local ok, value = pcall(function() return tonumber(healthSet[healthAttr].CurrentValue) end)
    if not ok or not value then return end
    if lastHealth and lastHealth > RESET_ABOVE and value < lastHealth then
        -- 2.1.3 run 2: on reaching the dummy its health reads 1e14, then 1e4: a reset, not a hit.
        damageLog.info(string.format("dummy reset %.4g -> %.4g", lastHealth, value))
    elseif lastHealth and value < lastHealth - EPSILON then
        hitsInSeries = hitsInSeries + 1
        local where = series > 0
            and string.format("series #%d hit %d +%.2fs", series, hitsInSeries, os.clock() - seriesStart)
            or "no series"
        damageLog.info(string.format("hit %.4g · health %.4g · player montage %s · %s",
            lastHealth - value, value, ue.montage(ue.player()) or "none", where))
    elseif lastHealth and value > lastHealth + EPSILON then
        damageLog.debug(string.format("dummy health back %.4g -> %.4g", lastHealth, value))
    end
    lastHealth = value
end

--- One line on the status key: what this module knows now.
function M.status()
    probeLog.info("hits status · dummy " .. (dummy and valid(dummy) and ue.className(dummy) or "not found")
        .. " · series " .. series .. " · health " .. (lastHealth and string.format("%.4g", lastHealth) or "unknown"))
end

return M
