-- game/probe.lua: read-only reads from 2.1.1 Probe: UE4SS in this game, kept for 2.1.2 and 2.1.3.
-- Nothing here changes the game or the save. The only file it writes is the mod's own
-- MoYuanSanguine.config.json, created from defaults when missing, so Mods Menu lists the mod.
-- Every read is wrapped in pcall: a failure is logged as a finding and the probe carries on.

local log = require("log")
local loadLog = log.tagged("load")
local menuLog = log.tagged("menu")
local probeLog = log.tagged("probe")
local saveLog = log.tagged("save")
local temperingLog = log.tagged("tempering")
local weaponsLog = log.tagged("weapons")
local ue = require("game.ue")
local config = require("logic.config")
local str, try, valid, properties = ue.str, ue.try, ue.valid, ue.properties
local PLAIN_TYPES = ue.PLAIN

local M = {}

local MOD = "MoYuanSanguine"
-- Folder names relative to the game's working folder, as the Mods Menu guide gives them,
-- and relative to the ue4ss folder, in case the working folder is that one.
local MOD_FOLDERS = {
    "../../../platform/steam/ue4ss/Mods/",
    "Mods/",
}
-- Release builds write only the rows players see: Mods Menu shows every key of the file (2.1.8 F-1).
local CONFIG_DEFAULTS = '{ "FindSteamSave": false }\n'
local CONFIG_DEFAULTS_TEST = '{ "ProbePing": false, "ProbeKeys": "Ctrl", "FindSteamSave": false }\n'
local TEST_KEYS = { "ProbePing", "ProbeKeys" }

-- Run 1 found the Wooden config at this path. The PrlgS paths are guesses: the first one that
-- exists is the answer. A config not in memory is loaded from its path (LoadAsset), which reads
-- the asset and changes nothing in the game or the save.
local CONFIG_CLASS = "PBZ_MainWeaponConfig_C"
local WEAPON_DIR = "/PBZCombatAsset/ActorData/Players/Hun/Weapon/"
local WEAPONS = {
    { label = "Wooden", paths = { WEAPON_DIR .. "WoodenSword/Weapon_Hun_WoodenSword.Weapon_Hun_WoodenSword" } },
    { label = "PrlgS", paths = {
        WEAPON_DIR .. "HeiMoShang/Weapon_Hun_HeiMoShang_Prologue.Weapon_Hun_HeiMoShang_Prologue",
        WEAPON_DIR .. "HeiMoShang_Prologue/Weapon_Hun_HeiMoShang_Prologue.Weapon_Hun_HeiMoShang_Prologue",
        WEAPON_DIR .. "Tang/Weapon_Hun_HeiMoShang_Prologue.Weapon_Hun_HeiMoShang_Prologue",
    } },
    -- 2.1.3 A2: DSang's config. The TS version read Weapon_Hun_Tang; the Tang folder is a guess.
    { label = "DSang", paths = {
        WEAPON_DIR .. "Tang/Weapon_Hun_Tang.Weapon_Hun_Tang",
        WEAPON_DIR .. "HeiMoShang/Weapon_Hun_Tang.Weapon_Hun_Tang",
    } },
    -- 2.1.3 A1: Infernal Rouge's config, from the TS version's NG+ log (the tempered Tang item).
    { label = "IR", paths = {
        WEAPON_DIR .. "HeiMoShang/Weapon_Hun_HeiMoShang.Weapon_Hun_HeiMoShang",
    } },
    -- 2.1.2 round 1: Mo Yuan's own config. Run 2 found it holds 1 equip ability only, and listing
    -- its arrays' items crashed the game, so only the array sizes are logged.
    { label = "MoYuan", paths = {
        "/PBZCombatAsset/ActorData/Mobs/067_MoTian/Weapon/Weapon_MoTian_Tang.Weapon_MoTian_Tang",
    } },
}

-- Plain value types worth printing: the NG+ marker, if any, is one of these.
local PLAIN = PLAIN_TYPES

-- Subsystems that might hold the save's NG level; a class that isn't found is a finding too.
local SAVE_CLASSES = { "PBZSaveSubsystem", "PBZSaveGameSubsystem", "PBZGameSaveSubsystem", "PBZSaveGame" }

local saveCount = 0
local modsFolder -- the entry of MOD_FOLDERS that worked, once known
local lastEvents -- raw text of the events file last logged

--- Logs the value of every plain property of obj (no delegates, objects, arrays or maps).
---@param label string
---@param obj any
local function plainValues(label, obj)
    local values = {}
    for _, p in ipairs(properties(obj)) do
        if PLAIN[p.type] then
            local ok, v = pcall(function() return obj[p.name] end)
            values[#values + 1] = p.name .. "=" .. (ok and str(v) or "?")
        end
    end
    saveLog.chunks("values " .. label .. " · " .. #values, #values > 0 and table.concat(values, ", ") or "none")
end

--- Q2: how UE4SS.log takes a long line and a line break.
function M.logTests()
    local parts = {}
    for i = 1, 12 do parts[#parts + 1] = string.format("%04d", i * 100) .. string.rep(".", 96) end
    loadLog.info("long-line " .. table.concat(parts) .. " end")
    loadLog.info("line-break first\nsecond")
end

--- Q7: working folder, and whether the mod's own files and the Bridge folder open.
--- 2.1.8: the release build drops the test-only keys from an existing config (Mods Menu shows every key
--- as a row, run 1 finding F-1) and keeps every other key as it is. Writes only when it removed one.
local function tidyConfig(path, text, test)
    if test then return end
    local out, removed = config.dropKeys(text, TEST_KEYS)
    if #removed == 0 then return end
    local w, err = io.open(path, "w")
    if not w then
        loadLog.warn("config.json not tidied · " .. tostring(err))
        return
    end
    w:write(out)
    w:close()
    loadLog.info("config.json tidied · removed " .. table.concat(removed, ", "))
end

---@param test boolean test build (keeps the test-only keys and their defaults)
function M.paths(test)
    try("paths", function()
        -- No io.popen("cd"): on Windows it opens a console window over the game.
        -- Which relative folder opens our own file tells where the working folder is.
        local found = {}
        for _, folder in ipairs(MOD_FOLDERS) do
            local f = io.open(folder .. MOD .. "/" .. MOD .. ".modsmenu.json", "r")
            if f then
                f:close()
                modsFolder = modsFolder or folder
                found[#found + 1] = folder .. " ok"
            else
                found[#found + 1] = folder .. " missing"
            end
        end
        loadLog.info("paths mods folder " .. table.concat(found, ", "))
        if not modsFolder then
            loadLog.warn("mods folder not found · looked in " .. table.concat(MOD_FOLDERS, ", "))
            return
        end
        local configPath = modsFolder .. MOD .. "/" .. MOD .. ".config.json"
        local f = io.open(configPath, "r")
        if f then
            local text = f:read("a") or ""
            f:close()
            loadLog.info("config.json found · " .. text:gsub("%s+", " "))
            tidyConfig(configPath, text, test)
        else
            local out, err = io.open(configPath, "w")
            if out then
                out:write(test and CONFIG_DEFAULTS_TEST or CONFIG_DEFAULTS)
                out:close()
                loadLog.info("config.json created with defaults · " .. configPath)
            else
                loadLog.warn("config.json could not be written · " .. tostring(err))
            end
        end
        local bridge = io.open(modsFolder .. "PBZModsMenuBridge/main.lua", "r")
            or io.open(modsFolder .. "PBZModsMenuBridge/Scripts/main.lua", "r")
        if bridge then bridge:close() end
        loadLog.info("bridge folder " .. (bridge and "found" or "missing"))
    end, "load")
end

--- Q7: the Bridge's event file. Logs its raw text only when it changed since the last call.
---@param force? boolean log even when unchanged
function M.events(force)
    if not modsFolder then return end
    local f = io.open(modsFolder .. "PBZModsMenuBridge/events-" .. MOD .. ".txt", "r")
    if not f then
        if force then menuLog.info("events file missing") end
        return
    end
    local text = f:read("a") or ""
    f:close()
    if text ~= lastEvents or force then
        lastEvents = text
        menuLog.info("events " .. text:gsub("%s+", " "):sub(1, 200))
        local cf = io.open(modsFolder .. MOD .. "/" .. MOD .. ".config.json", "r")
        if cf then
            menuLog.info("config.json now · " .. (cf:read("a") or ""):gsub("%s+", " "))
            cf:close()
        end
    end
end

--- 2.1.2 Q1 Mo Yuan's data: every weapon config in memory, by path, then the ones that name
--- Mo Yuan on a line of their own.
local function loadedConfigs()
    try("loaded configs", function()
        local all = FindAllOf(CONFIG_CLASS) or {}
        local paths, flagged = {}, {}
        for _, obj in ipairs(all) do
            local path = str(obj):gsub("^%S+ ", "")
            paths[#paths + 1] = path
            if M.namesMoYuan(path) then flagged[#flagged + 1] = path end
        end
        weaponsLog.chunks("loaded configs · " .. #paths, #paths > 0 and table.concat(paths, ", ") or "none")
        weaponsLog.info("loaded configs moyuan · " .. #flagged .. " · "
            .. (#flagged > 0 and table.concat(flagged, ", ") or "none"))
    end, "weapons")
end
M.loadedConfigs = loadedConfigs

-- Round 1 found that the game's data calls Mo Yuan "MoTian" (class BP_Monster_MoTian_LongZhu_01_C,
-- config Weapon_MoTian_Tang); a few of his animations still say MoYuan.
local MOYUAN_NAMES = { "moyuan", "motian" }

--- True when a name or path names Mo Yuan (MoYuan, MoTian, Mo_Yuan...).
---@param text string
---@return boolean
function M.namesMoYuan(text)
    local flat = text:lower():gsub("[_%s%-]", "")
    for _, n in ipairs(MOYUAN_NAMES) do
        if flat:find(n, 1, true) then return true end
    end
    return false
end

--- A weapon config by its label's paths: found in memory first, else loaded from its path
--- (LoadAsset reads the asset and changes nothing in the game or the save).
---@param w table one entry of WEAPONS
---@return any obj, string how, string path (obj nil when not found)
function M.findConfig(w)
    for _, p in ipairs(w.paths) do
        local okF, found = pcall(StaticFindObject, p)
        if okF and valid(found) then return found, "in memory", p end
    end
    for _, p in ipairs(w.paths) do
        local okL, loaded = pcall(LoadAsset, p)
        if okL and valid(loaded) then return loaded, "loaded", p end
        weaponsLog.debug("config " .. w.label .. " not at " .. p .. (okL and "" or (" · " .. tostring(loaded))))
    end
    return nil, "not found", ""
end

--- The WEAPONS entry for a label, or nil.
---@param label string
---@return table|nil
function M.weapon(label)
    for _, w in ipairs(WEAPONS) do
        if w.label == label then return w end
    end
    return nil
end

--- The mods folder that worked (ends with "/"), or nil while it isn't known.
function M.modsFolder() return modsFolder end

--- Path of the mod's config.json, or nil while the mods folder isn't known.
---@return string|nil
function M.configPath()
    return modsFolder and (modsFolder .. MOD .. "/" .. MOD .. ".config.json") or nil
end

--- Q4: each weapon config, looked up by path, loaded from it when not in memory.
local function configs()
    for _, w in ipairs(WEAPONS) do
        try("config " .. w.label, function()
            local obj, how, path = M.findConfig(w)
            if not obj then
                weaponsLog.warn("config " .. w.label .. " not found · tried " .. #w.paths .. " paths")
                return
            end
            local arrays = {}
            for _, p in ipairs(properties(obj)) do
                if p.type == "Array" then
                    local ok, n = pcall(function() return obj[p.name]:GetArrayNum() end)
                    arrays[#arrays + 1] = p.name .. "=" .. (ok and tostring(n) or "?")
                end
            end
            weaponsLog.info("config " .. w.label .. " · " .. how .. " · " .. path)
            weaponsLog.chunks("config " .. w.label .. " arrays", table.concat(arrays, ", "))
        end, "weapons")
    end
end

--- The DSang tempering flag alone, read without logging; nil when it can't be read.
---@return boolean|nil
function M.tangTempered()
    local flag
    pcall(function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        if not valid(bp) then return end
        bp.MainWeaponInfos:ForEach(function(k, v)
            if str(k) == "Tang" then flag = v:get().bAlreadySnapSoul end
        end)
    end)
    return flag
end

local watchedFlag -- last value the tempering watch saw; nil until known
local watchPaused = false -- true from a save load until its reads ran

--- Pauses the tempering watch while a save loads, so a reload isn't taken for tempering.
function M.pauseWatch() watchPaused = true end

--- 2.1.2 Q5 Live switch: logs when the DSang flag changes in the running save, then the
--- configs in memory right after. Called every second on the game thread.
function M.temperingWatch()
    if watchPaused then return end
    local flag = M.tangTempered()
    if flag == nil then return end
    if watchedFlag ~= nil and flag ~= watchedFlag then
        temperingLog.info("tempering changed Tang bAlreadySnapSoul "
            .. tostring(watchedFlag) .. " -> " .. tostring(flag))
        loadedConfigs()
    end
    watchedFlag = flag
end

--- Q5 and the save context: equipped weapon, weapon list and the DSang tempering flag.
---@return string equipped, string tempered ("yes", "no" or "unknown")
local function backpack()
    local equipped, tempered = "unknown", "unknown"
    try("backpack", function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        if not valid(bp) then
            saveLog.warn("backpack not found · FindFirstOf(PBZBackPackSubsystem)")
            return
        end
        plainValues("backpack", bp)
        equipped = str(bp.CurrentMainWeaponID)
        local list = {}
        pcall(function()
            bp.MainWeapons:ForEach(function(_, e) list[#list + 1] = str(e) end)
        end)
        saveLog.info("main weapons · " .. #list .. " · " .. table.concat(list, ", "))
        local found = false
        bp.MainWeaponInfos:ForEach(function(k, v)
            local key = str(k)
            local info = v:get()
            local okId, id = pcall(function() return str(info.ItemId) end)
            local okFlag, flag = pcall(function() return info.bAlreadySnapSoul end)
            local flagText = okFlag and tostring(flag) or "?"
            temperingLog.debug("main weapon key=" .. key .. " ItemId=" .. (okId and id or "?")
                .. " bAlreadySnapSoul=" .. flagText)
            if key == "Tang" or (okId and id == "Tang") then
                found = true
                temperingLog.info("tempering Tang bAlreadySnapSoul=" .. flagText)
                if okFlag then tempered = flag and "yes" or "no" end
            end
        end)
        if not found then temperingLog.warn("tempering Tang not found in MainWeaponInfos") end
    end, "save")
    return equipped, tempered
end

--- Q5: plain values of the game instance and of any save subsystem found, to spot the NG+ level.
local function ngCandidates()
    try("game instance", function()
        local okH, helpers = pcall(require, "UEHelpers")
        local gi = okH and helpers and helpers.GetGameInstance()
        if valid(gi) then plainValues("game instance", gi) else saveLog.warn("game instance not found") end
    end, "save")
    for _, class in ipairs(SAVE_CLASSES) do
        try("save class " .. class, function()
            local obj = FindFirstOf(class)
            if valid(obj) then
                probeLog.info("save class " .. class .. " found · " .. str(obj))
                plainValues(class, obj)
            else
                probeLog.debug("save class " .. class .. " not found")
            end
        end, "probe")
    end
end

--- Everything the probe reads on a save load, ending with the save-context line.
---@param stateId string id of this Lua state, to spot doubled hooks after a hot reload
function M.onSaveLoaded(stateId)
    saveCount = saveCount + 1
    local map = "unknown"
    try("map", function()
        local okH, helpers = pcall(require, "UEHelpers")
        if okH and helpers then map = str(helpers.GetWorld():GetFName()) end
    end, "save")
    ngCandidates()
    loadedConfigs()
    configs()
    local equipped, tempered = backpack()
    saveLog.info("save-context #" .. saveCount .. " · state " .. stateId .. " · map " .. map
        .. " · equipped " .. equipped .. " · DSang tempered " .. tempered .. " · NG+ unknown (see values)")
    M.events(true)
    watchedFlag = M.tangTempered()
    watchPaused = false
end

return M
