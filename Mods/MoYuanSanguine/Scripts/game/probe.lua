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

local WEAPONS = {
    { label = "Wooden", name = "Weapon_Hun_WoodenSword" },
    { label = "PrlgS", name = "Weapon_Hun_HeiMoShang_Prologue" },
}

-- Property names that might hold the NG+ cycle or the equipped weapon (case-insensitive).
local CONTEXT_PATTERNS = { "ng", "cycle", "round", "plus", "loop", "equip", "cur", "main" }

local saveCount = 0
local modsFolder -- the entry of MOD_FOLDERS that worked, once known
local lastEvents -- raw text of the events file last logged

--- Text for any value UE4SS hands back: strings, numbers, booleans, FName, FString, UObject.
---@param v any
---@return string
local function str(v)
    local t = type(v)
    if t == "nil" then return "nil" end
    if t ~= "userdata" and t ~= "table" then return tostring(v) end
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

--- Name and type of every property of obj's class (own class and parents).
---@param obj any
---@return table list of { name = string, type = string }
local function properties(obj)
    local list = {}
    local class = obj:GetClass()
    while valid(class) do
        class:ForEachProperty(function(prop)
            list[#list + 1] = { name = str(prop:GetFName()), type = str(prop:GetClass():GetFName()) }
        end)
        local ok, super = pcall(function() return class:GetSuperStruct() end)
        class = ok and super or nil
    end
    return list
end

--- Logs every property name of obj, then the values of the ones matching CONTEXT_PATTERNS.
---@param label string
---@param obj any
local function scan(label, obj)
    local props = properties(obj)
    local names, hits = {}, {}
    for _, p in ipairs(props) do
        names[#names + 1] = p.name .. ":" .. p.type:gsub("Property$", "")
        local lower = p.name:lower()
        for _, pat in ipairs(CONTEXT_PATTERNS) do
            if lower:find(pat, 1, true) and not p.type:find("Array") and not p.type:find("Map") then
                local ok, v = pcall(function() return obj[p.name] end)
                hits[#hits + 1] = p.name .. "=" .. (ok and str(v) or "?")
                break
            end
        end
    end
    log.chunks("props " .. label .. " · " .. #props, table.concat(names, ", "))
    log.info("candidates " .. label .. " · " .. (#hits > 0 and table.concat(hits, ", ") or "none"))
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

--- Q4: the two weapon configs, looked up by name.
local function configs()
    for _, w in ipairs(WEAPONS) do
        try("config " .. w.label, function()
            -- Two spellings of the flags, since which one this UE4SS build takes is part of the finding.
            local obj
            for _, flags in ipairs({ { nil, nil }, { 0, 0 } }) do
                local ok, res = pcall(FindObject, nil, w.name, flags[1], flags[2])
                if not ok then
                    log.warn("config " .. w.label .. " FindObject flags " .. tostring(flags[1])
                        .. ": " .. tostring(res))
                end
                if ok and valid(res) then obj = res break end
            end
            if not obj then
                log.warn("config " .. w.label .. " not found · FindObject(nil, " .. w.name .. ")")
                return
            end
            local arrays = {}
            for _, p in ipairs(properties(obj)) do
                if p.type == "ArrayProperty" then
                    local ok, n = pcall(function() return obj[p.name]:GetArrayNum() end)
                    arrays[#arrays + 1] = p.name .. "=" .. (ok and tostring(n) or "?")
                end
            end
            log.info("config " .. w.label .. " · " .. str(obj:GetClass():GetFName()) .. " · " .. str(obj))
            log.chunks("config " .. w.label .. " arrays", table.concat(arrays, ", "))
        end)
    end
end

--- Q5: the DSang tempering flag in the backpack's main weapons. Returns "yes", "no" or "unknown".
---@return string
local function tempering()
    local result = "unknown"
    try("tempering", function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        if not valid(bp) then
            log.warn("backpack not found · FindFirstOf(PBZBackPackSubsystem)")
            return
        end
        scan("backpack", bp)
        local infos = bp.MainWeaponInfos
        local found = false
        infos:ForEach(function(a, b)
            -- TArray gives (index, element); TMap gives (key, value).
            local key, value = a:get(), b and b:get()
            local info = value or key
            local okId, id = pcall(function() return str(info.ItemId) end)
            if not okId then id = str(key) end
            local okFlag, flag = pcall(function() return info.bAlreadySnapSoul end)
            if id == "Tang" or str(key) == "Tang" then
                found = true
                log.info("tempering Tang bAlreadySnapSoul=" .. (okFlag and tostring(flag) or "?"))
                if okFlag then result = flag and "yes" or "no" end
            else
                log.debug("main weapon " .. id .. " bAlreadySnapSoul=" .. (okFlag and tostring(flag) or "?"))
            end
        end)
        if not found then log.warn("tempering Tang not found in MainWeaponInfos") end
    end)
    return result
end

--- Q5 and the save-context line: everything the probe reads on a save load.
---@param stateId string id of this Lua state, to spot doubled hooks after a hot reload
function M.onSaveLoaded(stateId)
    saveCount = saveCount + 1
    local map = "unknown"
    try("map", function()
        local okH, helpers = pcall(require, "UEHelpers")
        if okH and helpers then map = str(helpers.GetWorld():GetFName()) end
    end)
    try("game instance", function()
        local okH, helpers = pcall(require, "UEHelpers")
        if okH and helpers then
            local gi = helpers.GetGameInstance()
            if valid(gi) then scan("game instance", gi) else log.warn("game instance not found") end
        end
    end)
    configs()
    local tempered = tempering()
    log.info("save-context #" .. saveCount .. " · state " .. stateId .. " · map " .. map
        .. " · equipped unknown (see candidates) · DSang tempered " .. tempered
        .. " · NG+ unknown (see candidates)")
    M.events(true)
end

return M
