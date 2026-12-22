-- game/ownconfig.lua: 2.1.9a Probe: Own weapon config (test builds only).
-- Route B: B1 copies the PrlgS config in memory, B2 points the DT_WeaponData row of HeiMoShangPrologue at
-- the copy, B3 logs which config the player holds, B4 reads the copy's multiplier maps.
-- Route A: A1 logs the engine version. pak-1 (K1 to K3): looks for the test asset of our own pak.
-- Writes (validated exception to read-only probes, iMean-iZac 2026-12-21): ONE new object (B1) and ONE
-- data table field (B2), in memory only. Nothing is saved by the mod; a Relaunch undoes both.
-- The tempered config (WeaponSnapSoulData) and the HeiMoShang (Infernal Rouge) row are never written.
-- pak-2c: the same row field can point at the config of our own pak instead, also in memory only.
-- pak-3 Release link: autoLink does that by itself in EVERY build (the release build included), once the
-- weapon table is there and our pak config loads. With the pak missing it changes nothing.

local log = require("log")
local weaponsLog = log.tagged("weapons")
local ue = require("game.ue")
local probe = require("game.probe")
local link = require("logic.link")
local str, try, valid, properties = ue.str, ue.try, ue.valid, ue.properties

local M = {}

local ITEM, SHARED = "HeiMoShangPrologue", "HeiMoShang"
local COPY_NAME = "Weapon_Hun_MoYuanSanguine"
-- Run 1: with Public|Standalone the copy was gone 30 s later (garbage collected). r2 adds MarkAsRootSet,
-- which puts the new object in the root set at construction, so the garbage collector never frees it.
local RF_PUBLIC, RF_STANDALONE, RF_MARK_AS_ROOT_SET = 0x1, 0x2, 0x80
local CHECK_MS = 30000 -- run 1 lost the copy within 30 s: r2 checks it again after that time

local copy -- the B1 copy, kept for the whole Lua state

--- "Name=count" for every array property of a config.
local function arrays(obj)
    local out = {}
    for _, p in ipairs(properties(obj)) do
        if p.type == "Array" then
            local ok, n = pcall(function() return obj[p.name]:GetArrayNum() end)
            out[#out + 1] = p.name .. "=" .. (ok and tostring(n) or "?")
        end
    end
    return table.concat(out, ", ")
end

--- The PrlgS config object (in memory, or loaded from its path).
local function original()
    return (probe.findConfig(probe.weapon("PrlgS")))
end

--- A1: the engine version, once at start.
function M.version()
    try("engine version", function()
        local lib = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        local v = valid(lib) and lib:GetEngineVersion() or nil
        weaponsLog.info("engine version · " .. (v and str(v) or "not read (KismetSystemLibrary missing)"))
    end, "weapons")
end

--- B1: copies the PrlgS config. Returns true when a valid copy exists.
---@return boolean
function M.makeCopy()
    if valid(copy) then
        weaponsLog.info("config copy · already made · " .. str(copy:GetFullName()))
        return true
    end
    local ok = false
    try("config copy", function()
        local src = original()
        if not valid(src) then
            weaponsLog.warn("config copy · PrlgS config not found · skipped")
            return
        end
        if type(StaticConstructObject) ~= "function" then
            weaponsLog.warn("config copy · StaticConstructObject missing on this UE4SS build · B2 to B4 skipped")
            return
        end
        local okC, made = pcall(StaticConstructObject, src:GetClass(), src:GetOuter(), FName(COPY_NAME),
            RF_PUBLIC | RF_STANDALONE | RF_MARK_AS_ROOT_SET, 0, false, false, src)
        if not okC or not valid(made) then
            weaponsLog.warn("config copy · not made: " .. tostring(made))
            return
        end
        copy = made
        weaponsLog.info("config copy made · " .. str(copy:GetFullName()) .. " · class "
            .. str(copy:GetClass():GetFName()))
        weaponsLog.chunks("config copy arrays", arrays(copy))
        weaponsLog.chunks("config original arrays", arrays(src))
        ok = true
        local kept = made
        ExecuteWithDelay(CHECK_MS, function()
            ExecuteInGameThread(function()
                weaponsLog.info("config copy · " .. (CHECK_MS // 1000) .. " s after · "
                    .. (valid(kept) and "alive" or "gone (garbage collected?)"))
            end)
        end)
    end, "weapons")
    return ok
end

--- DT_WeaponData and the row name whose ItemId is `item`.
local function weaponRow(item)
    for _, dt in ipairs(FindAllOf("DataTable") or {}) do
        if valid(dt) and str(dt:GetFName()) == "DT_WeaponData" then
            local okN, names = pcall(function() return dt:GetRowNames() end)
            for _, n in ipairs(okN and names or {}) do
                local id = str(n)
                local okR, row = pcall(function() return dt:FindRow(id) end)
                if okR and row ~= nil and str(row.ItemId) == item then return dt, id, row end
            end
            return dt, nil, nil
        end
    end
    return nil, nil, nil
end

--- Text of a soft object pointer (the asset path), as items.lua reads it.
local function softText(v)
    for _, f in ipairs({
        function() return v:ToString() end,
        function() local o = v:get() return o and o:GetFullName() end,
        function()
            local lib = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
            return lib:Conv_SoftObjectReferenceToString(v)
        end,
    }) do
        local ok, out = pcall(f)
        if ok and out ~= nil and not str(out):find("^TSoftObjectPtr") then return str(out) end
    end
    return str(v)
end

--- The row's WeaponConfig as text, or "?".
local function rowConfig(item)
    local _, id, row = weaponRow(item)
    if not row then return "row not found" end
    local ok, v = pcall(function() return row.WeaponConfig end)
    return id .. " -> " .. (ok and softText(v) or "?")
end

--- B2: points the HeiMoShangPrologue row's WeaponConfig at target. Tries, in order: writing the field
--- on what FindRow gave (works only if it is the table's own row), then AddRow (replaces the row).
--- Logs which way changed the table. Returns true when a fresh FindRow shows a path holding mark.
---@return boolean
local function linkRow(target, what, mark)
    local ok = false
    try("config link", function()
        local dt, id, row = weaponRow(ITEM)
        if not row then
            weaponsLog.warn("config link · row " .. ITEM .. " not found in DT_WeaponData")
            return
        end
        local lib = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        local okS, soft = pcall(function() return lib:Conv_ObjectToSoftObjectReference(target) end)
        weaponsLog.info("config link · soft ref of the " .. what .. " · "
            .. (okS and softText(soft) or ("failed: " .. tostring(soft))))
        local value = okS and soft or target
        local function linked() return rowConfig(ITEM):find(mark, 1, true) ~= nil end
        local tries = {
            { "field on FindRow", function() row.WeaponConfig = value end },
            { "AddRow", function() row.WeaponConfig = value; dt:AddRow(id, row) end },
        }
        for _, t in ipairs(tries) do
            local okT, err = pcall(t[2])
            ok = okT and linked()
            weaponsLog.info("config link · " .. t[1] .. " · " .. (okT and (ok and "row changed" or "no change")
                or ("failed: " .. tostring(err))))
            if ok then break end
        end
        weaponsLog.info("config link · row " .. rowConfig(ITEM))
        weaponsLog.info("config link · row " .. rowConfig(SHARED) .. " (must be unchanged)")
    end, "weapons")
    return ok
end

--- B2 (2.1.9a): links the row to the runtime copy.
---@return boolean
function M.link()
    if not valid(copy) then
        weaponsLog.warn("config link · no copy " .. (copy and "(made, then gone)" or "(run Make config copy first)")
            .. " · skipped")
        return false
    end
    return linkRow(copy, "copy", COPY_NAME)
end

--- B3: configs held by the player: object properties of the pawn and of its objects one level down whose
--- class name ends in WeaponConfig_C. Also both rows and whether the copy is still alive.
function M.status()
    try("config status", function()
        weaponsLog.info("config rows · " .. rowConfig(ITEM) .. " · " .. rowConfig(SHARED))
        weaponsLog.info("config copy · " .. (valid(copy) and ("alive · " .. str(copy:GetFullName())) or "none"))
        local pawn = ue.player()
        if not pawn then
            weaponsLog.info("equipped config · no player")
            return
        end
        local found, seen = {}, {}
        local function scan(obj, where, depth)
            for _, p in ipairs(properties(obj)) do
                if p.type == "Object" then
                    local okV, v = pcall(function() return obj[p.name] end)
                    if okV and valid(v) then
                        local cls = str(v:GetClass():GetFName())
                        local full = str(v:GetFullName())
                        if cls:find("WeaponConfig_C$") then
                            found[#found + 1] = where .. p.name .. "=" .. full:gsub("^%S+ ", "")
                        elseif depth > 0 and not seen[full] then
                            seen[full] = true
                            scan(v, where .. p.name .. ".", depth - 1)
                        end
                    end
                end
            end
        end
        scan(pawn, "", 1)
        weaponsLog.chunks("equipped config · " .. #found, #found > 0 and table.concat(found, ", ") or "none found")
    end, "weapons")
end

-- pak-1: one CurveFloat cooked by iMean-iZac into Content\Paks\~mods (MoYuanSanguine_P.pak/.ucas/.utoc).
-- Assets in our own pak (pak-1 test curve, pak-2 config), looked up by Probe key+F7 (test builds).
M.PAK_CONFIG = "/Game/Mods/MoYuanSanguine/Weapon_Hun_MoYuanSanguine.Weapon_Hun_MoYuanSanguine"
local PAK_ASSETS = {
    { label = "pak test asset", path = "/Game/Mods/MoYuanSanguine/MYS_PakTest.MYS_PakTest" },
    { label = "pak config", path = M.PAK_CONFIG, lists = true },
}

--- Loads an asset of our pak. UE4SS's own lookups miss our pak's packages (pak-1 run 2), the engine's
--- LoadAsset_Blocking finds them. Returns obj or nil, how it was found, and the ways tried (for the log).
function M.loadPak(path)
    local obj, how = probe.findConfig({ label = path, paths = { path } })
    local ways = { "find/LoadAsset " .. (obj and how or "nil") }
    if not obj then
        local lib = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        local okS, res = pcall(function()
            return lib:LoadAsset_Blocking(lib:Conv_SoftObjPathToSoftObjRef(lib:MakeSoftObjectPath(path)))
        end)
        ways[#ways + 1] = "LoadAsset_Blocking " .. ((okS and valid(res)) and "ok" or tostring(okS and "nil" or res))
        if okS and valid(res) then obj, how = res, "LoadAsset_Blocking" end
    end
    return obj, how, ways
end

function M.pakTest()
    for _, a in ipairs(PAK_ASSETS) do
        try(a.label, function()
            local obj, how, ways = M.loadPak(a.path)
            weaponsLog.info(a.label .. " ways · " .. table.concat(ways, " · "))
            weaponsLog.info(obj and (a.label .. " found · " .. str(obj:GetClass():GetFName()) .. " · " .. how)
                or (a.label .. " not found · " .. a.path))
            if obj and a.lists then weaponsLog.chunks("pak config arrays", arrays(obj)) end
        end, "weapons")
    end
end

--- pak-3 Release link. The row keeps only our config's path: the game loads it from the pak when the item
--- needs it, so the mod does not keep it in memory (pak-2c G5). The path is written only after our config
--- has loaded, so the row never points at a missing file.
local PAK_MARK = "/Game/Mods/MoYuanSanguine/"
local linkState, saveLoads = "wait", 0
local KEEPS = " · the prologue item keeps the game's config"

--- Called from the save-load hook: the next look checks the row again.
function M.onSaveLoaded()
    saveLoads = saveLoads + 1
    linkState = link.onSaveLoaded(linkState)
end

--- One look, from the 1-second events loop, while logic/link says one is due.
function M.autoLink()
    if not link.due(linkState) then return end
    local dt, _, row = weaponRow(ITEM)
    if not dt then return end -- weapon table not loaded yet: look again next second
    local okC, cfg = pcall(function() return softText(row.WeaponConfig) end)
    local t = { table = true, onOurs = row ~= nil and okC and cfg:find(PAK_MARK, 1, true) ~= nil }
    local when = saveLoads == 0 and "before any save load" or ("after save load " .. saveLoads)
    if t.onOurs then
        weaponsLog.info("config link · checked " .. when .. " · still linked")
    else
        local obj = M.loadPak(M.PAK_CONFIG)
        t.loaded = obj ~= nil
        if obj then t.changed = linkRow(obj, "pak config", PAK_MARK) end
    end
    linkState = link.after(linkState, t)
    if t.loaded == false then
        weaponsLog.warn("config link · pak config not found (MoYuanSanguine_P not in ~mods?)" .. KEEPS)
    elseif t.loaded then
        if linkState == "linked" then weaponsLog.info("config link · done " .. when)
        else weaponsLog.warn("config link · failed" .. KEEPS) end
    end
end

function M.multipliers()
    if not valid(copy) then
        weaponsLog.info("config copy multipliers · no copy · skipped")
        return
    end
    try("config copy multipliers", function()
        for _, p in ipairs(properties(copy)) do
            if p.type == "Map" and p.name:lower():find("multiplier", 1, true) then
                local parts = {}
                local okE, err = pcall(function()
                    copy[p.name]:ForEach(function(k, v)
                        local key = k:get()
                        local okT, tag = pcall(function() return str(key.TagName) end)
                        parts[#parts + 1] = ((okT and tag ~= "nil") and tag or str(key)) .. "=" .. str(v)
                    end)
                end)
                weaponsLog.chunks("config copy multipliers · " .. p.name .. " · ForEach "
                    .. (okE and "ok" or ("failed: " .. tostring(err))),
                    #parts > 0 and table.concat(parts, ", ") or "empty")
            end
        end
    end, "weapons")
end

return M
