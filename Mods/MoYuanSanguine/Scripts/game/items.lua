-- game/items.lua: 2.1.4 Probe: New weapon item. Reads the weapon item table, a few rows,
-- the add functions (existence only) and the saved weapon entries.
-- 2.1.5 Probe: Rescue and save folder adds M.rescue: the backpack's functions (remove candidates
-- marked), the save folder, and one save file opened read-only for its size.
-- READ ONLY: no DataTable row is added, changed or removed, no function found here is called, and no
-- save file is written or copied.
-- UDataTable's AddRow, RemoveRow and EmptyTable are never used.

local log = require("log")
local itemsLog = log.tagged("items")
local ue = require("game.ue")
local probe = require("game.probe")

local str, try, valid = ue.str, ue.try, ue.valid

local M = {}

--- Item IDs whose rows are read in full (Q2, Q4): the Wooden and DSang.
local CHOSEN = { "WoodenSwordHun", "Tang" }
--- The PrlgS config name looked for in every row (Q3).
local PRLGS = "Weapon_Hun_HeiMoShang_Prologue"
--- Words that mark a DataTable as a weapon table candidate when no row is a known item ID.
local TABLE_WORDS = { "weapon", "item" }
--- Class names that may hold a DataTable add-row function (Q5), looked for in the game's module.
--- Guessed: the TS SDK types name a "DataTableFL" with AddDataTableRow. 2.1.4 run 2: the game's
--- module is ProjectPBZ (from the backpack class path), not PBZ. A class not found is a finding too.
local ROW_FUNCTION_CLASSES = { "DataTableFL", "PBZDataTableFL", "PBZDataTableFunctionLibrary" }
--- Words of the struct a saved weapon entry uses (Q6), looked for among the loaded struct types.
local SAVED_STRUCT_WORDS = { "weaponinfo" }
--- Struct names tried in the game's module when no function gives the saved weapon struct (guesses).
local SAVED_STRUCT_GUESSES = { "MainWeaponInfo", "PBZMainWeaponInfo", "WeaponInfo", "PBZWeaponInfo",
    "MainWeaponData", "PBZMainWeaponData", "WeaponSaveData", "PBZWeaponSaveData", "MainWeaponSaveInfo" }
--- Function names worth listing (Q5): an add-weapon or add-item function, an add-row function.
local FUNCTION_WORDS = { "addweapon", "additem", "addrow", "adddatatablerow" }

---@param text string
---@param words table
---@return boolean
local function hasWord(text, words)
    local low = text:lower()
    for _, w in ipairs(words) do
        if low:find(w, 1, true) then return true end
    end
    return false
end

--- Short type of an FProperty, e.g. "Struct", "SoftObject", "Text".
local function kindOf(prop)
    local ok, k = pcall(function() return str(prop:GetClass():GetFName()):gsub("Property$", "") end)
    return ok and k or "?"
end

--- A struct whose fields can be walked (ForEachProperty), from any handle of it, and how it was got.
--- 2.1.4 run 2: GetRowStruct gave an object with a name but no ForEachProperty ("TrivialObject"),
--- so its path is looked up again with StaticFindObject, which gives the typed struct.
---@return any|nil struct, string route
local function walkable(s)
    if s == nil then return nil, "none" end
    if pcall(function() s:ForEachProperty(function() end) end) then return s, "as given" end
    local okN, full = pcall(function() return str(s:GetFullName()) end)
    if okN and full then
        local path = full:gsub("^%S+ ", "")
        local okF, found = pcall(StaticFindObject, path)
        if okF and found and pcall(function() found:ForEachProperty(function() end) end) then
            return found, "StaticFindObject " .. path
        end
    end
    return nil, "not walkable"
end

--- Names of every field of a walkable struct and its parents.
local function fieldNames(struct)
    local names = {}
    local s = struct
    while s do
        pcall(function() s:ForEachProperty(function(p) names[#names + 1] = str(p:GetFName()) end) end)
        local okS, super = pcall(function() return s:GetSuperStruct() end)
        s = (okS and valid(super)) and walkable(super) or nil
    end
    return names
end

--- Row names of a DataTable, or nil and the reason.
---@return table|nil names, string route
local function rowNames(dt)
    local ok, names = pcall(function() return dt:GetRowNames() end)
    if ok and type(names) == "table" then
        local out = {}
        for _, n in ipairs(names) do out[#out + 1] = str(n) end
        return out, "GetRowNames"
    end
    return nil, "none (GetRowNames missing on this UE4SS build)"
end

--- The row struct of a DataTable (GetRowStruct, or the RowStruct property), or nil.
local function rowStruct(dt)
    local ok, s = pcall(function() return dt:GetRowStruct() end)
    if ok and valid(s) then return s end
    local okP, p = pcall(function() return dt.RowStruct end)
    if okP and valid(p) then return p end
    return nil
end

local softRoute -- how soft pointers were read, logged once per read
--- Text of a value; a soft pointer (TSoftObjectPtr) is turned into its asset path when it can be.
--- 2.1.4 run 4: soft pointers printed as "TSoftObjectPtrUserdata: <address>". Tried in order:
--- ToString, get (the object when loaded), and the engine's pure conversion
--- KismetSystemLibrary.Conv_SoftObjectReferenceToString (it only turns the pointer into text).
local function valueText(v)
    local text = str(v)
    if not text:find("^TSoftObjectPtr") then return text end
    local tries = {
        { "ToString", function() return v:ToString() end },
        { "get", function() local o = v:get() return o and o:GetFullName() end },
        { "Conv_SoftObjectReferenceToString", function()
            local lib = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
            return lib:Conv_SoftObjectReferenceToString(v)
        end },
    }
    for _, t in ipairs(tries) do
        local ok, out = pcall(t[2])
        if ok and out ~= nil then
            local o = str(out)
            if o ~= "" and not o:find("^TSoftObjectPtr") then
                softRoute = softRoute or t[1]
                return o
            end
        end
    end
    softRoute = softRoute or "none"
    return text
end

--- "<field>=<value>" for every field of a row, nested structs one level deep as "<field>.<inner>=<value>".
---@param row any the row (a UScriptStruct from FindRow)
---@param struct any the row struct
---@return table parts
local function rowFields(row, struct)
    local parts = {}
    local s = struct
    while s do
        s:ForEachProperty(function(p)
            local name, kind = str(p:GetFName()), kindOf(p)
            local okV, v = pcall(function() return row[name] end)
            if not okV then
                parts[#parts + 1] = name .. "(" .. kind .. ")=?"
                return
            end
            local inner = {}
            if kind == "Struct" then
                pcall(function()
                    local sub = walkable(p:GetStruct())
                    while sub do
                        sub:ForEachProperty(function(q)
                            local qn = str(q:GetFName())
                            local okQ, qv = pcall(function() return v[qn] end)
                            inner[#inner + 1] = name .. "." .. qn .. "(" .. kindOf(q) .. ")="
                                .. (okQ and valueText(qv) or "?")
                        end)
                        local okS, super = pcall(function() return sub:GetSuperStruct() end)
                        sub = (okS and valid(super)) and walkable(super) or nil
                    end
                end)
            end
            if #inner > 0 then
                for _, x in ipairs(inner) do parts[#parts + 1] = x end
            else
                parts[#parts + 1] = name .. "(" .. kind .. ")=" .. valueText(v)
            end
        end)
        local okS, super = pcall(function() return s:GetSuperStruct() end)
        s = (okS and valid(super)) and walkable(super) or nil
    end
    return parts
end

--- Tables read in full (Q1 to Q4). 2.1.4 run 3: no loaded table has a row named WoodenSwordHun;
--- the weapon-like tables were DT_WeaponData (WeaponData, 33 rows) and DT_InventoryData
--- (PBZItemDataStruct, 640 rows), so the weapon rows use other IDs.
--- 2.1.4 run 4: DT_WeaponData is the weapon table (row names in Chinese, item ID in the field
--- ItemId); DT_InventoryData had no Sanguine-like row, so it is no longer read.
local READ_TABLES = { "DT_WeaponData" }
--- Rows printed in full, by their ItemId field (run 4 found these rows).
local FULL_ITEMS = { WoodenSwordHun = true, WoodenSword = true, Tang = true, TangPrologue = true,
    HeiMoShang = true, HeiMoShangPrologue = true }
--- Fields of every row printed in the short list (row name = these values).
local KEY_FIELDS = { "ItemId", "WeaponConfig", "WeaponSnapSoulData", "WeaponType" }

--- Q1: every loaded DataTable, with clues: the weapon-like ones and those with a Tang row.
---@return table byName DataTable objects by short name
local function scanTables()
    local all = FindAllOf("DataTable") or {}
    local seen, withTang, byName = {}, {}, {}
    local route = "none (no DataTable loaded)"
    for _, dt in ipairs(all) do
        if valid(dt) then
            local names, how = rowNames(dt)
            route = how
            local hasTang = false
            for _, n in ipairs(names or {}) do
                if n == CHOSEN[2] then hasTang = true end
            end
            local label = str(dt:GetFName())
            byName[label] = dt
            local s = rowStruct(dt)
            local text = label .. " (" .. (s and str(s:GetFName()) or "?") .. ", "
                .. (names and #names or "?") .. " rows)"
            if hasTang then withTang[#withTang + 1] = text end
            if hasWord(text, TABLE_WORDS) then seen[#seen + 1] = text end
        end
    end
    itemsLog.info("item tables · " .. #all .. " DataTables loaded · rows read by " .. route)
    itemsLog.chunks("item tables weapon-like · " .. #seen, #seen > 0 and table.concat(seen, ", ") or "none")
    itemsLog.chunks("item tables with a Tang row · " .. #withTang,
        #withTang > 0 and table.concat(withTang, ", ") or "none")
    return byName
end

--- Q1 to Q4 for one table: every row in short (row name, ItemId, configs), the FULL_ITEMS rows in
--- full, and the rows that name the PrlgS config.
---@param label string the table's short name
---@param dt any the DataTable
local function readTable(label, dt)
    local names = rowNames(dt) or {}
    local s, how = walkable(rowStruct(dt))
    itemsLog.info("item table " .. str(dt:GetFullName()):gsub("^%S+ ", "") .. " · rows " .. #names
        .. " · struct " .. (s and str(s:GetFName()) or "?") .. " · fields read " .. how)
    if not s then
        itemsLog.warn("item row fields " .. label .. " · the row struct can't be walked on this build")
        return
    end
    softRoute = nil
    local using = {}
    for _, id in ipairs(names) do
        local okR, row = pcall(function() return dt:FindRow(id) end)
        if okR and row ~= nil then
            local parts = rowFields(row, s)
            local text = table.concat(parts, ", ")
            if text:find(PRLGS, 1, true) then using[#using + 1] = id end
            local short, item = {}, nil
            for _, p in ipairs(parts) do
                local fname, value = p:match("^([%w_%.]+)%(%w+%)=(.*)$")
                if fname then
                    local top = fname:match("^[^%.]+")
                    for _, k in ipairs(KEY_FIELDS) do
                        if top == k and not fname:find("Name%.") and not fname:find("Tags") then
                            short[#short + 1] = fname .. "=" .. value
                        end
                    end
                    if fname == "ItemId" then item = value end
                end
            end
            itemsLog.chunks("item row short " .. label .. " " .. id, table.concat(short, ", "))
            if item and FULL_ITEMS[item] then
                itemsLog.chunks("item row " .. label .. " " .. id .. " · " .. #parts .. " fields", text)
            end
        elseif not okR then
            itemsLog.warn("item row " .. label .. " " .. id .. " · FindRow failed: " .. tostring(row))
        end
    end
    itemsLog.info("item soft pointers read by " .. tostring(softRoute or "none seen"))
    itemsLog.info("item rows " .. label .. " using " .. PRLGS .. " · "
        .. (#using > 0 and table.concat(using, ", ") or "none"))
end

--- Q1 to Q4: the tables, then READ_TABLES read in full.
function M.table()
    try("item table", function()
        local byName = scanTables()
        for _, label in ipairs(READ_TABLES) do
            if byName[label] then
                readTable(label, byName[label])
            else
                itemsLog.warn("item table " .. label .. " · not loaded")
            end
        end
    end, "items")
end

--- "<name>(<type>)" for every parameter of a UFunction.
local function params(fn)
    local list = {}
    pcall(function()
        fn:ForEachProperty(function(p) list[#list + 1] = str(p:GetFName()) .. "(" .. kindOf(p) .. ")" end)
    end)
    return #list > 0 and table.concat(list, ", ") or "none"
end

--- Logs the functions of a class (and its parents) whose names hold FUNCTION_WORDS. Nothing is called.
---@param class any UClass
---@param label string what the class is, for the line
local function listFunctions(class, label)
    local count = 0
    local c = class
    while valid(c) do
        local owner = str(c:GetFName())
        pcall(function()
            c:ForEachFunction(function(fn)
                local name = str(fn:GetFName())
                if hasWord(name, FUNCTION_WORDS) then
                    count = count + 1
                    itemsLog.info("function " .. owner .. ":" .. name .. " · found · params " .. params(fn))
                end
            end)
        end)
        local okS, super = pcall(function() return c:GetSuperStruct() end)
        c = okS and super or nil
    end
    if count == 0 then itemsLog.info("function " .. label .. " · no add function found") end
end

--- Q5: add-weapon and add-row functions, existence and parameters only. Nothing is called.
function M.functions()
    try("item functions", function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        local module = "/Script/ProjectPBZ."
        if valid(bp) then
            local class = bp:GetClass()
            local full = str(class:GetFullName())
            module = full:match("(/Script/[^%.]+%.)") or module
            itemsLog.info("function class " .. full)
            listFunctions(class, "PBZBackPackSubsystem")
        else
            itemsLog.warn("function PBZBackPackSubsystem · backpack not found")
        end
        local paths = { "/Script/Engine.DataTableFunctionLibrary" }
        for _, name in ipairs(ROW_FUNCTION_CLASSES) do paths[#paths + 1] = module .. name end
        for _, path in ipairs(paths) do
            local okC, class = pcall(StaticFindObject, path)
            if okC and valid(class) then
                listFunctions(class, path)
            else
                itemsLog.info("function " .. path .. " · not found")
            end
        end
    end, "items")
end

--- 2.1.4 runs 2 and 3: the map's value struct can't be reached from the property, and
--- FindAllOf("ScriptStruct") gives nothing. The backpack's own functions are walked instead: a
--- function parameter is a typed property, so a struct parameter gives its struct. The first struct
--- holding bAlreadySnapSoul is used. Nothing is called.
---@return table fields list of { name, type }, string route
local function savedStructFields()
    local bp = FindFirstOf("PBZBackPackSubsystem")
    if not valid(bp) then return {}, "none" end
    local tried, found = {}, nil
    pcall(function()
        bp:GetClass():ForEachFunction(function(fn)
            if found then return end
            local fname = str(fn:GetFName())
            pcall(function()
                fn:ForEachProperty(function(p)
                    if found or kindOf(p) ~= "Struct" then return end
                    local okS, st = pcall(function() return p:GetStruct() end)
                    local w = okS and walkable(st) or nil
                    if not w then return end
                    local sname = str(w:GetFName())
                    if hasWord(sname, SAVED_STRUCT_WORDS) or hasWord(fname, SAVED_STRUCT_WORDS) then
                        tried[#tried + 1] = fname .. ":" .. sname
                    end
                    local list = fieldNames(w)
                    if table.concat(list, ","):find("bAlreadySnapSoul", 1, true) then
                        found = { struct = sname, from = fname, list = list }
                    end
                end)
            end)
        end)
    end)
    if not found then
        -- 2.1.4 run 4: no backpack function has it either; guessed names in the game's module.
        for _, guess in ipairs(SAVED_STRUCT_GUESSES) do
            local okF, st = pcall(StaticFindObject, "/Script/ProjectPBZ." .. guess)
            local w = okF and walkable(st) or nil
            if w then
                local list = fieldNames(w)
                tried[#tried + 1] = guess .. " (" .. #list .. " fields)"
                if table.concat(list, ","):find("bAlreadySnapSoul", 1, true) then
                    found = { struct = guess, from = "guessed name", list = list }
                    break
                end
            end
        end
    end
    if not found then
        local prop = ue.property(bp, "MainWeaponInfos")
        local okV, vp = pcall(function() return prop:GetValueProp() end)
        itemsLog.info("saved weapon value property · " .. (okV and str(vp) or "?")
            .. " · class " .. (okV and kindOf(vp) or "?"))
        itemsLog.chunks("saved weapon struct not found · structs tried · " .. #tried,
            #tried > 0 and table.concat(tried, ", ") or "none")
        return {}, "none"
    end
    itemsLog.info("saved weapon struct " .. found.struct .. " · from function " .. found.from
        .. " · " .. #found.list .. " fields")
    local fields = {}
    for _, n in ipairs(found.list) do fields[#fields + 1] = { name = n, type = "?" } end
    return fields, "struct " .. found.struct
end

--- Q6: what the save holds per weapon: every MainWeaponInfos entry with all its fields.
function M.saved()
    try("saved weapons", function()
        local bp = FindFirstOf("PBZBackPackSubsystem")
        if not valid(bp) then
            itemsLog.warn("saved weapon · backpack not found")
            return
        end
        local prop = ue.property(bp, "MainWeaponInfos")
        local fields, route
        bp.MainWeaponInfos:ForEach(function(k, v)
            local info = v:get()
            if not fields then
                fields, route = ue.structFields(prop, info)
                if #fields == 0 then fields, route = savedStructFields() end
            end
            local parts = {}
            for _, f in ipairs(fields) do
                local ok, val = pcall(function() return info[f.name] end)
                parts[#parts + 1] = f.name .. "(" .. f.type .. ")=" .. (ok and str(val) or "?")
            end
            itemsLog.chunks("saved weapon " .. str(k) .. " · fields from " .. route,
                #parts > 0 and table.concat(parts, ", ") or "no fields")
        end)
    end, "items")
end

--- 2.1.5 R1: words that mark a function as a remove candidate.
local RESCUE_WORDS = { "remove", "delete", "discard", "drop", "sell", "lose", "consume" }
--- 2.1.5 R2: other classes that may hold weapons, looked for in the game's module (guessed names).
local OTHER_CLASSES = { "PBZInventorySubsystem", "PBZItemSubsystem", "PBZBackPackComponent", "PBZInventoryComponent" }

--- R1, R2: every function of a class and its parents, in chunks, and the remove candidates with
--- their parameters. Nothing is called.
---@param class any UClass
---@param label string
---@return integer candidates
local function rescueFunctions(class, label)
    local names, candidates = {}, 0
    local c = class
    while valid(c) do
        local owner = str(c:GetFName())
        pcall(function()
            c:ForEachFunction(function(fn)
                local name = str(fn:GetFName())
                names[#names + 1] = owner .. ":" .. name
                if hasWord(name, RESCUE_WORDS) then
                    candidates = candidates + 1
                    itemsLog.info("rescue function " .. owner .. ":" .. name .. " · params " .. params(fn))
                end
            end)
        end)
        local okS, super = pcall(function() return c:GetSuperStruct() end)
        c = okS and super or nil
    end
    itemsLog.chunks(label .. " functions · " .. #names, #names > 0 and table.concat(names, ", ") or "none")
    return candidates
end

--- R3: the save folder as the engine and Windows report it. Pure functions only.
---@return string|nil saved the engine's Saved folder, if known
local function saveFolder()
    local saved, user = "?", "?"
    pcall(function()
        local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        if valid(ksl) then
            local okP, p = pcall(function() return str(ksl:GetProjectSavedDirectory()) end)
            if okP and p then saved = p end
            local okU, u = pcall(function() return str(ksl:GetPlatformUserDir()) end)
            if okU and u then user = u end
        end
    end)
    itemsLog.info("save folder saved=" .. saved .. " · user=" .. user
        .. " · LOCALAPPDATA=" .. tostring(os.getenv("LOCALAPPDATA"))
        .. " · USERPROFILE=" .. tostring(os.getenv("USERPROFILE")))
    return saved ~= "?" and saved or nil
end

--- R4: opens the save file named by "RescueProbeFile" in the mod's config.json read-only ("rb"),
--- reads its size and closes it. Nothing is read inside, copied or written.
---@param saved string|nil the engine's Saved folder
local function saveFile(saved)
    local cfg = probe.configPath()
    local name
    if cfg then
        local f = io.open(cfg, "r")
        if f then
            name = (f:read("a") or ""):match('"RescueProbeFile"%s*:%s*"([^"]*)"')
            f:close()
        end
    end
    if not name or name == "" then
        itemsLog.info("save file · no RescueProbeFile set")
        return
    end
    name = name:gsub("\\\\", "\\")
    local path = name
    if not (name:find(":", 1, true) or name:find("/", 1, true) or name:find("\\", 1, true)) then
        path = (saved or "") .. "SaveGames/" .. name
    end
    local f, err = io.open(path, "rb")
    if not f then
        itemsLog.info("save file " .. path .. " · not opened: " .. tostring(err))
        return
    end
    local size = f:seek("end")
    f:close()
    itemsLog.info("save file " .. path .. " · opened read-only · " .. tostring(size) .. " bytes")
end

--- 2.1.5 Probe: Rescue and save folder: R1 to R4. On a save load (3 s after) and on Probe key+F7.
function M.rescue()
    try("rescue", function()
        local candidates = 0
        local bp = FindFirstOf("PBZBackPackSubsystem")
        local module = "/Script/ProjectPBZ."
        if valid(bp) then
            local class = bp:GetClass()
            module = str(class:GetFullName()):match("(/Script/[^%.]+%.)") or module
            candidates = candidates + rescueFunctions(class, "backpack")
        else
            itemsLog.warn("rescue · backpack not found")
        end
        for _, name in ipairs(OTHER_CLASSES) do
            local okC, class = pcall(StaticFindObject, module .. name)
            if okC and valid(class) then
                candidates = candidates + rescueFunctions(class, name)
            else
                itemsLog.info("rescue class " .. module .. name .. " · not found")
            end
        end
        if candidates == 0 then
            itemsLog.info("rescue function none found (words " .. table.concat(RESCUE_WORDS, ", ") .. ")")
        end
        saveFile(saveFolder())
    end, "items")
end

--- Every 2.1.4 items read (no longer run in 2.1.5: its questions are answered).
function M.read()
    M.table()
    M.functions()
    M.saved()
end

return M
