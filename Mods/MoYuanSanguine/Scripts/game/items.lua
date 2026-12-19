-- game/items.lua: 2.1.4 Probe: New weapon item. Reads the weapon item table, a few rows,
-- the add functions (existence only) and the saved weapon entries.
-- READ ONLY: no DataTable row is added, changed or removed, and no function found here is called.
-- UDataTable's AddRow, RemoveRow and EmptyTable are never used.

local log = require("log")
local itemsLog = log.tagged("items")
local ue = require("game.ue")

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
                                .. (okQ and str(qv) or "?")
                        end)
                        local okS, super = pcall(function() return sub:GetSuperStruct() end)
                        sub = (okS and valid(super)) and walkable(super) or nil
                    end
                end)
            end
            if #inner > 0 then
                for _, x in ipairs(inner) do parts[#parts + 1] = x end
            else
                parts[#parts + 1] = name .. "(" .. kind .. ")=" .. str(v)
            end
        end)
        local okS, super = pcall(function() return s:GetSuperStruct() end)
        s = (okS and valid(super)) and walkable(super) or nil
    end
    return parts
end

--- Q1: the loaded DataTable that has a row named WoodenSwordHun (the Wooden's item ID), or nil.
--- 2.1.4 run 2: a row named Tang alone is not enough: DT_Accessory has rows Tang, Double and Long.
--- Also logs the weapon-like tables and the tables with a Tang row, as clues for Q1.
---@return any|nil table, table|nil names
local function findTable()
    local all = FindAllOf("DataTable") or {}
    local seen, withTang, found, foundNames = {}, {}, nil, nil
    local route = "none (no DataTable loaded)"
    for _, dt in ipairs(all) do
        if valid(dt) then
            local names, how = rowNames(dt)
            route = how
            local hasWooden, hasTang = false, false
            for _, n in ipairs(names or {}) do
                if n == CHOSEN[1] then hasWooden = true end
                if n == CHOSEN[2] then hasTang = true end
            end
            local label = str(dt:GetFName())
            local s = rowStruct(dt)
            local text = label .. " (" .. (s and str(s:GetFName()) or "?") .. ", "
                .. (names and #names or "?") .. " rows)"
            if hasWooden and not found then found, foundNames = dt, names end
            if hasTang then withTang[#withTang + 1] = text end
            if hasWord(text, TABLE_WORDS) then seen[#seen + 1] = text end
        end
    end
    itemsLog.info("item tables · " .. #all .. " DataTables loaded · rows read by " .. route)
    itemsLog.chunks("item tables weapon-like · " .. #seen, #seen > 0 and table.concat(seen, ", ") or "none")
    itemsLog.chunks("item tables with a Tang row · " .. #withTang,
        #withTang > 0 and table.concat(withTang, ", ") or "none")
    if not found then itemsLog.warn("item table not found · no loaded DataTable has a row named " .. CHOSEN[1]) end
    return found, foundNames
end

--- Q1 to Q4: the table, its row names, the chosen rows and the rows that name the PrlgS config.
function M.table()
    try("item table", function()
        local dt, names = findTable()
        if not dt then return end
        local s, how = walkable(rowStruct(dt))
        itemsLog.info("item table " .. str(dt:GetFullName()):gsub("^%S+ ", "") .. " · rows " .. #names
            .. " · struct " .. (s and str(s:GetFName()) or "?") .. " · fields read " .. how)
        if not s then
            itemsLog.warn("item row fields · the row struct can't be walked on this build")
            return
        end
        itemsLog.chunks("item rows", table.concat(names, ", "))
        local using = {}
        for _, id in ipairs(names) do
            local okR, row = pcall(function() return dt:FindRow(id) end)
            if okR and row ~= nil then
                local parts = rowFields(row, s)
                local text = table.concat(parts, ", ")
                if text:find(PRLGS, 1, true) then using[#using + 1] = id end
                for _, c in ipairs(CHOSEN) do
                    if id == c then itemsLog.chunks("item row " .. id .. " · " .. #parts .. " fields", text) end
                end
            elseif not okR then
                itemsLog.warn("item row " .. id .. " · FindRow failed: " .. tostring(row))
            end
        end
        for _, c in ipairs(CHOSEN) do
            local found = false
            for _, id in ipairs(names) do if id == c then found = true end end
            if not found then itemsLog.info("item row " .. c .. " · not in the table") end
        end
        itemsLog.info("item rows using " .. PRLGS .. " · " .. (#using > 0 and table.concat(using, ", ") or "none"))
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

--- 2.1.4 run 2: the map's value struct can't be reached from the property on this build, so the
--- loaded struct types are searched by name (SAVED_STRUCT_WORDS) for one holding bAlreadySnapSoul.
---@return table fields list of { name, type }, string route
local function savedStructFields()
    local okAll, all = pcall(FindAllOf, "ScriptStruct")
    if not okAll or not all then
        itemsLog.info("saved weapon struct · FindAllOf(ScriptStruct) gave nothing")
        return {}, "none"
    end
    local names = {}
    for _, st in ipairs(all) do
        local name = str(st:GetFName())
        if hasWord(name, SAVED_STRUCT_WORDS) then
            names[#names + 1] = name
            local s = walkable(st)
            if s then
                local list = fieldNames(s)
                if table.concat(list, ","):find("bAlreadySnapSoul", 1, true) then
                    itemsLog.info("saved weapon struct " .. str(st) .. " · " .. #list .. " fields")
                    local fields = {}
                    for _, n in ipairs(list) do fields[#fields + 1] = { name = n, type = "?" } end
                    return fields, "struct " .. name
                end
            end
        end
    end
    itemsLog.chunks("saved weapon struct not found · " .. #all .. " structs · named like it · " .. #names,
        #names > 0 and table.concat(names, ", ") or "none")
    return {}, "none"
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

--- Every items read: on a save load (3 s after) and on Probe key+F7.
function M.read()
    M.table()
    M.functions()
    M.saved()
end

return M
