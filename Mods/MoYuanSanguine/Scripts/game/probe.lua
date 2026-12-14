-- game/probe.lua: read-only reads for 2.1.1 Probe: UE4SS in this game.
-- Nothing here changes the game or the save. The only file it writes is the mod's own
-- MoYuanSanguine.config.json, created from defaults when missing, so Mods Menu lists the mod.
-- Every read is wrapped in pcall: a failure is logged as a finding and the probe carries on.

local log = require("log")

local M = {}

local MOD = "MoYuanSanguine"
-- Folder names relative to the game's working folder, as the Mods Menu guide gives them,
-- and relative to the ue4ss folder, in case the working folder is that one.
local MOD_FOLDERS = {
    "../../../platform/steam/ue4ss/Mods/",
    "Mods/",
}
local CONFIG_DEFAULTS = '{ "ProbePing": false }\n'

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
}

-- Plain value types worth printing: the NG+ marker, if any, is one of these.
local PLAIN = { Bool = true, Int = true, Int64 = true, Byte = true, Float = true, Double = true,
    Enum = true, Name = true, Str = true, UInt32 = true, Int8 = true, Int16 = true }

-- Subsystems that might hold the save's NG level; a class that isn't found is a finding too.
local SAVE_CLASSES = { "PBZSaveSubsystem", "PBZSaveGameSubsystem", "PBZGameSaveSubsystem", "PBZSaveGame" }

local saveCount = 0
local modsFolder -- the entry of MOD_FOLDERS that worked, once known
local lastEvents -- raw text of the events file last logged

--- Text for any value UE4SS hands back: strings, numbers, booleans, FName, FString, UObject,
--- and the wrappers a TMap or TArray gives (unwrapped with get first).
---@param v any
---@return string
local function str(v)
    local t = type(v)
    if t == "nil" then return "nil" end
    if t ~= "userdata" and t ~= "table" then return tostring(v) end
    local okGet, inner = pcall(function() return v:get() end)
    if okGet and inner ~= nil and inner ~= v then return str(inner) end
    for _, method in ipairs({ "ToString", "GetFullName" }) do
        local ok, out = pcall(function() return v[method](v) end)
        if ok and out ~= nil then return tostring(out) end
    end
    return tostring(v)
end

--- Calls fn in pcall and logs "[error] <what>: <message>" when it fails.
---@param what string
---@param fn function
---@return boolean ok
local function try(what, fn)
    local ok, err = pcall(fn)
    if not ok then log.error(what .. ": " .. tostring(err)) end
    return ok
end

---@param obj any
---@return boolean
local function valid(obj)
    if obj == nil then return false end
    local ok, res = pcall(function() return obj:IsValid() end)
    return ok and res == true
end

--- Name and short type of every property of obj's class (own class and parents).
---@param obj any
---@return table list of { name = string, type = string }
local function properties(obj)
    local list = {}
    local class = obj:GetClass()
    while valid(class) do
        class:ForEachProperty(function(prop)
            local kind = str(prop:GetClass():GetFName()):gsub("Property$", "")
            list[#list + 1] = { name = str(prop:GetFName()), type = kind }
        end)
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return list
end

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
    log.chunks("values " .. label .. " · " .. #values, #values > 0 and table.concat(values, ", ") or "none")
end

--- Q2: how UE4SS.log takes a long line and a line break.
function M.logTests()
    local parts = {}
    for i = 1, 12 do parts[#parts + 1] = string.format("%04d", i * 100) .. string.rep(".", 96) end
    log.info("long-line " .. table.concat(parts) .. " end")
    log.info("line-break first\nsecond")
end

--- Q7: working folder, and whether the mod's own files and the Bridge folder open.
function M.paths()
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
        log.info("paths mods folder " .. table.concat(found, ", "))
        if not modsFolder then
            log.warn("mods folder not found · looked in " .. table.concat(MOD_FOLDERS, ", "))
            return
        end
        local configPath = modsFolder .. MOD .. "/" .. MOD .. ".config.json"
        local f = io.open(configPath, "r")
        if f then
            log.info("config.json found · " .. (f:read("a") or ""):gsub("%s+", " "))
            f:close()
        else
            local out, err = io.open(configPath, "w")
            if out then
                out:write(CONFIG_DEFAULTS)
                out:close()
                log.info("config.json created with defaults · " .. configPath)
            else
                log.warn("config.json could not be written · " .. tostring(err))
            end
        end
        local bridge = io.open(modsFolder .. "PBZModsMenuBridge/main.lua", "r")
            or io.open(modsFolder .. "PBZModsMenuBridge/Scripts/main.lua", "r")
        if bridge then bridge:close() end
        log.info("bridge folder " .. (bridge and "found" or "missing"))
    end)
end

--- Q7: the Bridge's event file. Logs its raw text only when it changed since the last call.
---@param force? boolean log even when unchanged
function M.events(force)
    if not modsFolder then return end
    local f = io.open(modsFolder .. "PBZModsMenuBridge/events-" .. MOD .. ".txt", "r")
    if not f then
        if force then log.info("events file missing") end
        return
    end
    local text = f:read("a") or ""
    f:close()
    if text ~= lastEvents or force then
        lastEvents = text
        log.info("events " .. text:gsub("%s+", " "):sub(1, 200))
        local cf = io.open(modsFolder .. MOD .. "/" .. MOD .. ".config.json", "r")
        if cf then
            log.info("config.json now · " .. (cf:read("a") or ""):gsub("%s+", " "))
            cf:close()
        end
    end
end

--- Q4: every weapon config already in memory, by path.
local function loadedConfigs()
    try("loaded configs", function()
        local all = FindAllOf(CONFIG_CLASS) or {}
        local paths = {}
        for _, obj in ipairs(all) do paths[#paths + 1] = str(obj):gsub("^%S+ ", "") end
        log.chunks("loaded configs · " .. #paths, #paths > 0 and table.concat(paths, ", ") or "none")
    end)
end

--- Q4: the Wooden and PrlgS configs, looked up by path, loaded from it when not in memory.
local function configs()
    for _, w in ipairs(WEAPONS) do
        try("config " .. w.label, function()
            local obj, how, path
            for _, p in ipairs(w.paths) do
                local okF, found = pcall(StaticFindObject, p)
                if okF and valid(found) then obj, how, path = found, "in memory", p break end
            end
            if not obj then
                for _, p in ipairs(w.paths) do
                    local okL, loaded = pcall(LoadAsset, p)
                    if okL and valid(loaded) then obj, how, path = loaded, "loaded", p break end
                    log.debug("config " .. w.label .. " not at " .. p
                        .. (okL and "" or (" · " .. tostring(loaded))))
                end
            end
            if not obj then
                log.warn("config " .. w.label .. " not found · tried " .. #w.paths .. " paths")
                return
            end
            local arrays = {}
            for _, p in ipairs(properties(obj)) do
                if p.type == "Array" then
                    local ok, n = pcall(function() return obj[p.name]:GetArrayNum() end)
                    arrays[#arrays + 1] = p.name .. "=" .. (ok and tostring(n) or "?")
                end
            end
            log.info("config " .. w.label .. " · " .. how .. " · " .. path)
            log.chunks("config " .. w.label .. " arrays", table.concat(arrays, ", "))
        end)
    end
end

--- Q5 and the save context: equipped weapon, weapon list and the DSang tempering flag.
---@return string equipped, string tempered ("yes", "no" or "unknown")
local function backpack()
    local equipped, tempered = "unknown", "unknown"
    try("backpack", function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        if not valid(bp) then
            log.warn("backpack not found · FindFirstOf(PBZBackPackSubsystem)")
            return
        end
        plainValues("backpack", bp)
        equipped = str(bp.CurrentMainWeaponID)
        local list = {}
        pcall(function()
            bp.MainWeapons:ForEach(function(_, e) list[#list + 1] = str(e) end)
        end)
        log.info("main weapons · " .. #list .. " · " .. table.concat(list, ", "))
        local found = false
        bp.MainWeaponInfos:ForEach(function(k, v)
            local key = str(k)
            local info = v:get()
            local okId, id = pcall(function() return str(info.ItemId) end)
            local okFlag, flag = pcall(function() return info.bAlreadySnapSoul end)
            local flagText = okFlag and tostring(flag) or "?"
            log.debug("main weapon key=" .. key .. " ItemId=" .. (okId and id or "?")
                .. " bAlreadySnapSoul=" .. flagText)
            if key == "Tang" or (okId and id == "Tang") then
                found = true
                log.info("tempering Tang bAlreadySnapSoul=" .. flagText)
                if okFlag then tempered = flag and "yes" or "no" end
            end
        end)
        if not found then log.warn("tempering Tang not found in MainWeaponInfos") end
    end)
    return equipped, tempered
end

--- Q5: plain values of the game instance and of any save subsystem found, to spot the NG+ level.
local function ngCandidates()
    try("game instance", function()
        local okH, helpers = pcall(require, "UEHelpers")
        local gi = okH and helpers and helpers.GetGameInstance()
        if valid(gi) then plainValues("game instance", gi) else log.warn("game instance not found") end
    end)
    for _, class in ipairs(SAVE_CLASSES) do
        try("save class " .. class, function()
            local obj = FindFirstOf(class)
            if valid(obj) then
                log.info("save class " .. class .. " found · " .. str(obj))
                plainValues(class, obj)
            else
                log.debug("save class " .. class .. " not found")
            end
        end)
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
    end)
    ngCandidates()
    loadedConfigs()
    configs()
    local equipped, tempered = backpack()
    log.info("save-context #" .. saveCount .. " · state " .. stateId .. " · map " .. map
        .. " · equipped " .. equipped .. " · DSang tempered " .. tempered .. " · NG+ unknown (see values)")
    M.events(true)
end

return M
