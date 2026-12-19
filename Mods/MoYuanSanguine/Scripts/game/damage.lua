-- game/damage.lua: read-only reads for 2.1.3 Probe: Damage rules.
-- Q1 Weapon numbers, Q2 Weapon power, Q3 Upgrades, Q4 Player stats.
-- Nothing here changes the game or the save. Every read is wrapped in pcall: a failure is
-- logged as a finding and the probe carries on.
-- Infernal Rouge is read as numbers only (config and power): it is not played on the dummy here.

local log = require("log")
local damageLog, probeLog = log.tagged("damage"), log.tagged("probe")
local ue = require("game.ue")
local probe = require("game.probe")
local str, try, valid, properties = ue.str, ue.try, ue.valid, ue.properties

local M = {}

-- The four configs of this probe, by the labels of probe.lua's weapon list.
local LABELS = { "Wooden", "PrlgS", "DSang", "IR" }
-- Backpack entries watched for Q3 Upgrades (item IDs, the keys of MainWeaponInfos).
local ITEMS = { "WoodenSwordHun", "Tang" }

local lastInfo = {} -- item ID -> { field = text } at the last check

--- Plain values of a config whose names hold `word` (case ignored), as "name=value" texts.
---@param obj any
---@param word string
---@return table
local function plainNamed(obj, word)
    local out = {}
    for _, p in ipairs(properties(obj)) do
        if ue.PLAIN[p.type] and p.name:lower():find(word, 1, true) then
            local ok, v = pcall(function() return obj[p.name] end)
            out[#out + 1] = p.name .. "=" .. (ok and str(v) or "?")
        end
    end
    return out
end

--- Map properties of a config, with their sizes when UE4SS gives them (no entry is read).
---@param obj any
---@return table list of { name = string, size = string }
local function maps(obj)
    local out = {}
    for _, p in ipairs(properties(obj)) do
        if p.type == "Map" then
            local ok, n = pcall(function() return obj[p.name]:GetMapNum() end)
            out[#out + 1] = { name = p.name, size = ok and tostring(n) or "?" }
        end
    end
    return out
end

--- Q2 Weapon power: the game's GetWeaponPower for one config and the player.
--- It has out parameters; UE4SS fills a table passed in their place. A failure is a finding.
---@param label string
---@param obj any
local function power(label, obj)
    local pawn = ue.player()
    if not pawn then
        damageLog.info("damage power " .. label .. " · failed: no player pawn")
        return
    end
    local outPower, outShachi = {}, {}
    local ok, res = pcall(function() return obj:GetWeaponPower(obj, pawn, outPower, outShachi) end)
    if not ok then
        damageLog.info("damage power " .. label .. " · failed: " .. tostring(res))
        return
    end
    local function text(t)
        local parts = {}
        for k, v in pairs(t) do parts[#parts + 1] = tostring(k) .. "=" .. str(v) end
        return #parts > 0 and table.concat(parts, " ") or "empty"
    end
    damageLog.info("damage power " .. label .. " · " .. text(outPower) .. " (shachi " .. text(outShachi) .. ")"
        .. " · returned " .. str(res))
end

--- Q1 and Q2 for the four configs: plain numbers, map sizes and weapon power.
function M.configs()
    for _, label in ipairs(LABELS) do
        try("damage config " .. label, function()
            local w = probe.weapon(label)
            local obj, how, path = probe.findConfig(w)
            if not obj then
                damageLog.info("damage config " .. label .. " · not found · tried " .. #w.paths .. " paths")
                return
            end
            local quality = plainNamed(obj, "quality")
            local sizes = {}
            for _, m in ipairs(maps(obj)) do sizes[#sizes + 1] = m.name .. "=" .. m.size end
            damageLog.info("damage config " .. label .. " · " .. how .. " · " .. path:gsub("%..*$", ""))
            damageLog.info("damage config " .. label .. " · "
                .. (#quality > 0 and table.concat(quality, ", ") or "no quality values")
                .. " · maps " .. (#sizes > 0 and table.concat(sizes, ", ") or "none"))
            power(label, obj)
        end, "damage")
    end
end

--- Probe key+F8 only: the entries of each config's multiplier maps (tag = value).
--- Map keys are gameplay tag structs, the kind of data that crashed 2.1.2 run 2: D-4 checks it.
function M.multipliers()
    for _, label in ipairs(LABELS) do
        try("damage multipliers " .. label, function()
            local obj = probe.findConfig(probe.weapon(label))
            if not obj then return end
            for _, m in ipairs(maps(obj)) do
                if m.name:lower():find("multiplier", 1, true) then
                    local pairsText = {}
                    obj[m.name]:ForEach(function(k, v)
                        local key = k:get()
                        local okT, tag = pcall(function() return str(key.TagName) end)
                        if not okT or tag == "nil" then tag = str(key) end
                        pairsText[#pairsText + 1] = tag .. "=" .. str(v)
                    end)
                    damageLog.info("damage multipliers " .. label .. " · " .. m.name .. " · "
                        .. (#pairsText > 0 and table.concat(pairsText, ", ") or "empty"))
                end
            end
        end, "damage")
    end
end

-- Field names tried when the entry's struct can't be listed (2.1.3 run 1: GetStruct missing).
-- Guesses: a name that reads nil is left out, so only fields that exist are logged.
local GUESSED_FIELDS = { "ItemId", "Level", "WeaponLevel", "UpgradeLevel", "Lv", "StrengthenLevel",
    "EnhanceLevel", "RefineLevel", "Star", "Quality", "Exp", "Count", "bAlreadySnapSoul" }
local fieldsRoute -- how the fields were found, logged once per Lua state
local lastUnreadable -- guessed fields that gave no plain value, logged when the list changes

--- Plain fields of the backpack entries of ITEMS, as { item = { field = text } }.
---@return table
local function readInfos()
    local out = {}
    local bp = FindFirstOf("PBZBackPackSubsystem")
    if not valid(bp) then return out end
    local wanted = {}
    for _, id in ipairs(ITEMS) do wanted[id] = true end
    local entries = {}
    bp.MainWeaponInfos:ForEach(function(k, v)
        local key = str(k)
        if wanted[key] then entries[key] = v:get() end
    end)
    local fields, route = {}, "none"
    local sample = next(entries) and entries[next(entries)]
    local prop = ue.property(bp, "MainWeaponInfos")
    if prop then
        local okF, list, how = pcall(ue.structFields, prop, sample)
        if okF then fields, route = list, how end
    end
    local guessed = #fields == 0
    if guessed then
        for _, n in ipairs(GUESSED_FIELDS) do fields[#fields + 1] = { name = n, type = "Guess" } end
        route = "guessed names"
    end
    if fieldsRoute ~= route then
        fieldsRoute = route
        damageLog.info("weapon info fields · from " .. route .. " · " .. #fields)
    end
    local unreadable = {}
    for key, info in pairs(entries) do
        local values = {}
        for _, f in ipairs(fields) do
            if ue.PLAIN[f.type] or guessed then
                local ok, val = pcall(function() return info[f.name] end)
                local t = type(val)
                -- 2.1.3 run 2: a guessed name read on this build gives a new "TrivialObject" each read
                -- (not a value), which looked like an endless change. Only plain Lua values are kept.
                if ok and val ~= nil and (t == "number" or t == "boolean" or t == "string") then
                    values[f.name] = str(val)
                elseif not guessed then
                    values[f.name] = "?"
                elseif ok and val ~= nil then
                    unreadable[f.name] = t
                end
            end
        end
        out[key] = values
    end
    local names = {}
    for n, t in pairs(unreadable) do names[#names + 1] = n .. " (" .. t .. ")" end
    table.sort(names)
    local text = table.concat(names, ", ")
    if #names > 0 and text ~= lastUnreadable then
        lastUnreadable = text
        damageLog.info("weapon info not plain values · " .. text)
    end
    return out
end

--- Sorted "field=value" text of one entry.
---@param values table
---@return string
local function infoText(values)
    local names = {}
    for n in pairs(values) do names[#names + 1] = n end
    table.sort(names)
    local parts = {}
    for _, n in ipairs(names) do parts[#parts + 1] = n .. "=" .. values[n] end
    return #parts > 0 and table.concat(parts, ", ") or "no plain fields"
end

--- Q3 Upgrades: logs the backpack entries of the Wooden and DSang.
function M.infos()
    try("weapon info", function()
        local now = readInfos()
        for _, id in ipairs(ITEMS) do
            if now[id] then
                damageLog.info("weapon info " .. id .. " · " .. infoText(now[id]))
            else
                damageLog.info("weapon info " .. id .. " · not in MainWeaponInfos")
            end
        end
        lastInfo = now
    end, "damage")
end

--- Q3 Upgrades, every second: logs each backpack value that changed, with old and new values.
function M.infoWatch()
    local ok, now = pcall(readInfos)
    if not ok then return end
    for _, id in ipairs(ITEMS) do
        local old, new = lastInfo[id], now[id]
        if old and new then
            for field, value in pairs(new) do
                if old[field] ~= nil and old[field] ~= value then
                    damageLog.info("weapon info changed " .. id .. " " .. field .. " " .. old[field] .. " -> " .. value)
                end
            end
        end
    end
    lastInfo = now
end

--- Q4 Player stats: every attribute of the player's attribute sets (attack power is among them,
--- if A5 holds). Read on Probe key+F8 only.
function M.playerStats()
    try("player stats", function()
        local pawn = ue.player()
        if not pawn then
            damageLog.info("player stats · failed: no player pawn")
            return
        end
        local sets = ue.attributeSets(pawn)
        if #sets == 0 then
            damageLog.info("player stats · failed: no attribute set found")
            return
        end
        for _, set in ipairs(sets) do
            local parts = {}
            for _, a in ipairs(ue.attributes(set)) do
                parts[#parts + 1] = a.name .. "=" .. (a.value and string.format("%.4g", a.value) or "?")
            end
            damageLog.chunks("player stats " .. ue.className(set) .. " · " .. #parts,
                #parts > 0 and table.concat(parts, ", ") or "none")
        end
    end, "damage")
end

--- On each save load: Q1, Q2 and Q3.
function M.onSaveLoaded()
    M.configs()
    M.infos()
end

--- Probe key+F8: everything again, with the map entries and the player's stats.
function M.deep()
    probeLog.info("damage read · Probe key+F8")
    M.configs()
    M.multipliers()
    M.infos()
    M.playerStats()
end

return M
