-- game/give.lua: 2.1.6 Give and remove the prologue item (test builds only).
-- Probe key+F9 gives the game's own item HeiMoShangPrologue with PBZBackPackSubsystem:AddWeaponItem,
-- after a two-press confirmation and a backup of the save file (game/backup.lua).
-- Probe key+F10 tries the remove calls of run 6 in order (r5), unless the item is in a weapon slot.
-- 2.1.6a run 2: MainWeapons holds the two weapon SLOTS, not the owned weapons; the owned weapons are
-- the keys of MainWeaponInfos. CurrentMainWeaponID is only logged (it showed a weapon in no slot).
-- The decisions come from logic/give.lua. Every other read here is read-only (status, G12 save path).

local log = require("log")
local itemsLog = log.tagged("items")
local ue = require("game.ue")
local backup = require("game.backup")
local decide = require("logic.give")

local str, try, valid = ue.str, ue.try, ue.valid

local M = {}

M.ITEM = "HeiMoShangPrologue"
--- Seconds the first press of the give key waits for the second press.
local CONFIRM_S = 5
local armedAt = nil

--- Words of functions worth listing for G12 Save path (read-only: only names and parameters).
local SAVE_WORDS = { "save", "slot", "user", "steam", "path" }
--- Backpack functions whose parameters 2.1.5 did not log (A11: the slot 2 check).
local CHECK_FUNCTIONS = { "HasWeapon", "IsEquipWeaponsByID", "GetEquipmentNormalWeapons", "GetAllNormalWeapons" }
--- 2.1.6a r4 (read-only): words of backpack functions that might take an item away, listed with their
--- parameters on F7 (run 4: RemoveWeaponByID does nothing for HeiMoShangPrologue). Nothing is called.
local REMOVE_WORDS = { "remove", "dispose", "clear", "delete", "discard", "drop", "sell", "lose", "forced",
    "loadout", "replace", "consume", "reduce" }

local function backpack()
    local bp = FindFirstOf("PBZBackPackSubsystem")
    return valid(bp) and bp or nil
end

--- Owned item IDs (keys of MainWeaponInfos), slot item IDs (MainWeapons) and CurrentMainWeaponID.
---@return string[]|nil owned, string[]|nil slots, string current
local function owned(bp)
    local list, slots = {}, {}
    local ok = pcall(function() bp.MainWeaponInfos:ForEach(function(k) list[#list + 1] = str(k) end) end)
    local okS = pcall(function() bp.MainWeapons:ForEach(function(_, e) slots[#slots + 1] = str(e) end) end)
    local okE, eq = pcall(function() return str(bp.CurrentMainWeaponID) end)
    return ok and list or nil, okS and slots or nil, okE and eq or "?"
end

--- Plain fields of the item's MainWeaponInfos entry, as "field=value" text, or "none".
local function entry(bp)
    local text = "none"
    pcall(function()
        bp.MainWeaponInfos:ForEach(function(k, v)
            if str(k) ~= M.ITEM then return end
            local info, parts = v:get(), {}
            for _, f in ipairs({ "WeaponLevel", "ReincarnationCount", "AcquiredCycle", "FirstAcquiredCycle",
                "bAlreadySnapSoul", "DirtyTime" }) do
                local okF, val = pcall(function() return info[f] end)
                parts[#parts + 1] = f .. "=" .. (okF and str(val) or "?")
            end
            text = table.concat(parts, ", ")
        end)
    end)
    return text
end

--- "<name>(<type>)" for every parameter of a UFunction.
local function params(fn)
    local list = {}
    pcall(function()
        fn:ForEachProperty(function(p)
            local okK, k = pcall(function() return str(p:GetClass():GetFName()):gsub("Property$", "") end)
            list[#list + 1] = str(p:GetFName()) .. "(" .. (okK and k or "?") .. ")"
        end)
    end)
    return #list > 0 and table.concat(list, ", ") or "none"
end

--- Calls fn(owner, name, ufunction) for every function of a class and its parents.
local function eachFunction(class, fn)
    local c = class
    while valid(c) do
        local owner = str(c:GetFName())
        pcall(function() c:ForEachFunction(function(f) fn(owner, str(f:GetFName()), f) end) end)
        local okS, super = pcall(function() return c:GetSuperStruct() end)
        c = okS and super or nil
    end
end

local function hasWord(text, words)
    local low = text:lower()
    for _, w in ipairs(words) do
        if low:find(w, 1, true) then return true end
    end
    return false
end

--- "backpack · owned <n> · slots <a>, <b> · HeiMoShangPrologue owned <yes/no> · in a slot <yes/no> · current <id>"
--- (each load and after each action).
---@param label string "backpack" or "backpack after"
function M.backpackLine(label)
    try(label, function()
        local bp = backpack()
        if not bp then
            itemsLog.warn(label .. " · backpack not found")
            return
        end
        local list, slots, eq = owned(bp)
        local has = list and decide.decide(list, M.ITEM) == "skip"
        local inSlot = slots and decide.decide(slots, M.ITEM) == "skip"
        itemsLog.info(label .. " · owned " .. (list and #list or "?") .. " · slots "
            .. (slots and table.concat(slots, ", ") or "?") .. " · " .. M.ITEM .. " owned "
            .. (list and (has and "yes" or "no") or "?")
            .. " · in a slot " .. (slots and (inSlot and "yes" or "no") or "?")
            .. " · current " .. eq .. " · entry " .. entry(bp))
    end, "items")
end

--- The give itself, after the backup.
local function give(bp)
    local okC, err = pcall(function() bp:AddWeaponItem(FName(M.ITEM), true, true, false, false) end)
    if okC then
        itemsLog.info("give " .. M.ITEM
            .. " · AddWeaponItem(normal=true, widget=true, loadData=false, autoEquip=false)")
    else
        itemsLog.error("give " .. M.ITEM .. " · AddWeaponItem failed: " .. tostring(err))
    end
    M.backpackLine("backpack after")
end

--- Probe key+F9. First press: shows the save file path and waits. Second press within CONFIRM_S:
--- backs the save up, then gives the item if the backup is good.
function M.giveKey()
    try("give", function()
        local bp = backpack()
        if not bp then
            itemsLog.warn("give " .. M.ITEM .. " · backpack not found, nothing given")
            return
        end
        local list = owned(bp)
        local okD, answer = pcall(decide.decide, list, M.ITEM)
        if not okD then
            itemsLog.warn("give " .. M.ITEM .. " · owned list unreadable, nothing given")
            return
        end
        if answer == "skip" then
            armedAt = nil
            itemsLog.info("give " .. M.ITEM .. " · skip, already owned")
            return
        end
        local now = os.time()
        if not armedAt or now - armedAt > CONFIRM_S then
            armedAt = now
            local file = backup.saveFile()
            itemsLog.info("give " .. M.ITEM .. " · save file " .. (file or "not set (SaveFile in config.json)")
                .. " · press again within " .. CONFIRM_S .. " s to back up and give")
            return
        end
        armedAt = nil
        if backup.run() then
            give(bp)
        else
            itemsLog.warn("give " .. M.ITEM .. " · nothing given: no good backup (back the save up by hand first,"
                .. " for example with UEMM's save backup)")
        end
    end, "items")
end

--- 2.1.6a r5 (run 6 try, validated by iMean-iZac 2026-12-21): RemoveWeaponByID does nothing for this
--- item (runs 3 and 4), so each press of the remove key tries the next call below, in order. The key
--- stops trying once a call has removed the item (checked 5 s later). ClearWeapon, ReplaceWeapon,
--- ReplaceWeaponByIndex and the forced loadout functions are never called.
local TRIES = {
    { label = "DisposeWeapon(" .. M.ITEM .. ", true)",
        call = function(bp) return bp:DisposeWeapon(FName(M.ITEM), true) end },
    { label = "DisposeWeapon(" .. M.ITEM .. ", false)",
        call = function(bp) return bp:DisposeWeapon(FName(M.ITEM), false) end },
    { label = "RemovePropsFromBackPack(1, " .. M.ITEM .. ", true)",
        call = function(bp) return bp:RemovePropsFromBackPack(1, FName(M.ITEM), true) end },
}
local tryIndex = 1
local worked = nil

--- "HasWeapon(true)=<b>, HasWeapon(false)=<b>" (read-only game calls; "?" when a call fails).
local function hasWeapon(bp)
    local parts = {}
    for _, normal in ipairs({ true, false }) do
        local ok, r = pcall(function() return bp:HasWeapon(FName(M.ITEM), normal) end)
        parts[#parts + 1] = "HasWeapon(" .. tostring(normal) .. ")=" .. (ok and str(r) or "?")
    end
    return table.concat(parts, ", ")
end

--- The backpack line plus HasWeapon, now and again 1 s and 5 s later; the 5 s check gives the verdict.
local function checkAfterRemove(index)
    local label = TRIES[index].label
    local function check(what)
        M.backpackLine(what)
        try(what .. " has", function()
            local bp = backpack()
            if bp then itemsLog.info(what .. " · " .. hasWeapon(bp)) end
        end, "items")
    end
    check("backpack after")
    for _, ms in ipairs({ 1000, 5000 }) do
        ExecuteWithDelay(ms, function()
            ExecuteInGameThread(function()
                check("backpack after " .. (ms // 1000) .. " s")
                if ms ~= 5000 then return end
                try("remove verdict", function()
                    local bp = backpack()
                    local list = bp and owned(bp)
                    if not list then
                        itemsLog.warn("remove " .. M.ITEM .. " · owned list unreadable 5 s after " .. label)
                        return
                    end
                    if decide.decide(list, M.ITEM) ~= "skip" then
                        worked = label
                        itemsLog.info("remove " .. M.ITEM .. " · gone 5 s after " .. label .. " · this call works")
                    elseif index < #TRIES then
                        tryIndex = index + 1
                        itemsLog.warn("remove " .. M.ITEM .. " · still owned 5 s after " .. label
                            .. " · press the remove key again to try " .. TRIES[tryIndex].label)
                    else
                        tryIndex = #TRIES + 1
                        itemsLog.warn("remove " .. M.ITEM .. " · still owned 5 s after " .. label
                            .. " · no call removed the item: stop rule, Reload without saving")
                    end
                end, "items")
            end)
        end)
    end
end

--- Probe key+F10: tries the next remove call, unless the item is not owned or is in a weapon slot.
function M.removeKey()
    try("remove", function()
        local bp = backpack()
        if not bp then
            itemsLog.warn("remove " .. M.ITEM .. " · backpack not found")
            return
        end
        local list, slots = owned(bp)
        local okD, answer = pcall(decide.decideRemove, list, slots, M.ITEM)
        if not okD then
            itemsLog.warn("remove " .. M.ITEM .. " · owned list or slots unreadable, nothing removed")
            return
        end
        if answer ~= "remove" then
            itemsLog.info("remove " .. M.ITEM .. " · refused, " .. answer
                .. (worked and (" · the call that worked: " .. worked) or ""))
            return
        end
        if tryIndex > #TRIES then
            itemsLog.warn("remove " .. M.ITEM .. " · all " .. #TRIES .. " calls tried, nothing called")
            return
        end
        local index = tryIndex
        itemsLog.info("remove " .. M.ITEM .. " · try " .. index .. "/" .. #TRIES .. " · before · " .. hasWeapon(bp))
        local okC, r = pcall(TRIES[index].call, bp)
        if okC then
            itemsLog.info("remove " .. M.ITEM .. " · " .. TRIES[index].label .. " · returned " .. str(r))
        else
            itemsLog.error("remove " .. M.ITEM .. " · " .. TRIES[index].label .. " failed: " .. tostring(r))
        end
        checkAfterRemove(index)
    end, "items")
end

--- Probe key+F7 (read-only): the backpack line, the check functions' parameters (A11) and G12.
function M.status()
    M.backpackLine("backpack")
    try("check functions", function()
        local bp = backpack()
        if not bp then return end
        local want = {}
        for _, n in ipairs(CHECK_FUNCTIONS) do want[n] = true end
        eachFunction(bp:GetClass(), function(owner, name, f)
            if want[name] then itemsLog.info("check function " .. owner .. ":" .. name .. " · params " .. params(f)) end
            if owner == "PBZBackPackSubsystem" and hasWord(name, REMOVE_WORDS) then
                itemsLog.info("remove candidate " .. owner .. ":" .. name .. " · params " .. params(f))
            end
        end)
        local okF, r = pcall(function() return bp:HasForcedWeaponLoadout() end)
        itemsLog.info("forced loadout · HasForcedWeaponLoadout()=" .. (okF and str(r) or "?"))
    end, "items")
    M.savePath()
end

--- G12 Save path (read-only): functions with save, slot, user, steam or path in their names, with their
--- parameters, on the backpack's save functions, the game instance and every game instance subsystem
--- whose class name holds "save". Nothing found here is called.
function M.savePath()
    try("save path", function()
        local targets = {}
        local bp = backpack()
        if bp then targets[#targets + 1] = { "backpack", bp:GetClass() } end
        local okH, helpers = pcall(require, "UEHelpers")
        local gi = okH and helpers and helpers.GetGameInstance()
        if valid(gi) then targets[#targets + 1] = { "game instance", gi:GetClass() } end
        local okS, subs = pcall(FindAllOf, "GameInstanceSubsystem")
        local names = {}
        if okS and subs then
            for _, s in ipairs(subs) do
                local okN, cn = pcall(function() return str(s:GetClass():GetFName()) end)
                if okN then
                    names[#names + 1] = cn
                    if cn:lower():find("save", 1, true) then targets[#targets + 1] = { cn, s:GetClass() } end
                end
            end
        end
        itemsLog.chunks("save path subsystems · " .. #names, #names > 0 and table.concat(names, ", ") or "none")
        local count = 0
        for _, t in ipairs(targets) do
            eachFunction(t[2], function(owner, name, f)
                if hasWord(name, SAVE_WORDS) then
                    count = count + 1
                    itemsLog.info("save path function " .. t[1] .. " " .. owner .. ":" .. name
                        .. " · params " .. params(f))
                end
            end)
        end
        if count == 0 then itemsLog.info("save path function none found") end
    end, "items")
end

return M
