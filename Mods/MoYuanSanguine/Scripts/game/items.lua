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
--- Classes that may hold a DataTable add-row function (Q5). Guessed: the TS SDK types name a
--- "DataTableFL" with AddDataTableRow, module unknown. A class not found is a finding too.
local ROW_FUNCTION_CLASSES = {
    "/Script/PBZ.DataTableFL", "/Script/PBZ.PBZDataTableFL", "/Script/PBZ.PBZDataTableFunctionLibrary",
    "/Script/Engine.DataTableFunctionLibrary",
}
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
    while valid(s) do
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
                    local sub = p:GetStruct()
                    while valid(sub) do
                        sub:ForEachProperty(function(q)
                            local qn = str(q:GetFName())
                            local okQ, qv = pcall(function() return v[qn] end)
                            inner[#inner + 1] = name .. "." .. qn .. "(" .. kindOf(q) .. ")="
                                .. (okQ and str(qv) or "?")
                        end)
                        local okS, super = pcall(function() return sub:GetSuperStruct() end)
                        sub = okS and super or nil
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
        s = okS and super or nil
    end
    return parts
end

--- Q1: the loaded DataTable whose row names hold CHOSEN, or nil. Logs the weapon-like tables it saw.
---@return any|nil table, table|nil names
local function findTable()
    local all = FindAllOf("DataTable") or {}
    local seen = {}
    for _, dt in ipairs(all) do
        if valid(dt) then
            local names = rowNames(dt)
            local hit = false
            if names then
                for _, n in ipairs(names) do
                    if n == CHOSEN[1] or n == CHOSEN[2] then hit = true break end
                end
            end
            if hit then return dt, names end
            local label = str(dt:GetFName())
            local s = rowStruct(dt)
            local sName = s and str(s:GetFName()) or "?"
            if hasWord(label .. " " .. sName, TABLE_WORDS) then
                seen[#seen + 1] = label .. " (" .. sName .. ", " .. (names and #names or "?") .. " rows)"
            end
        end
    end
    local _, route = rowNames(all[1] or {})
    itemsLog.warn("item table not found · " .. #all .. " DataTables loaded · rows read by " .. route)
    itemsLog.chunks("item tables weapon-like · " .. #seen, #seen > 0 and table.concat(seen, ", ") or "none")
    return nil, nil
end

--- Q1 to Q4: the table, its row names, the chosen rows and the rows that name the PrlgS config.
function M.table()
    try("item table", function()
        local dt, names = findTable()
        if not dt then return end
        local s = rowStruct(dt)
        itemsLog.info("item table " .. str(dt:GetFullName()):gsub("^%S+ ", "") .. " · rows " .. #names
            .. " · struct " .. (s and str(s:GetFName()) or "?"))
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
        if valid(bp) then
            local class = bp:GetClass()
            itemsLog.info("function class " .. str(class:GetFullName()))
            listFunctions(class, "PBZBackPackSubsystem")
        else
            itemsLog.warn("function PBZBackPackSubsystem · backpack not found")
        end
        for _, path in ipairs(ROW_FUNCTION_CLASSES) do
            local okC, class = pcall(StaticFindObject, path)
            if okC and valid(class) then
                listFunctions(class, path)
            else
                itemsLog.info("function " .. path .. " · not found")
            end
        end
    end, "items")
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
            if not fields then fields, route = ue.structFields(prop, info) end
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
