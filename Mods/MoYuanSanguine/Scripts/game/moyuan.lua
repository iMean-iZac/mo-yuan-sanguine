-- game/moyuan.lua: read-only reads for 2.1.2 Probe: Mo Yuan in the base game.
-- Finds Mo Yuan during his fights, lists his abilities, and logs every ability he starts
-- and every montage he or the player plays. Nothing here changes the game or the save.
-- Two channels per kind of event, so one that doesn't fire on this build is a finding, not a gap:
--   hooks: UFunctions the game's Blueprints call (they don't see native C++ calls),
--   watch: a 200 ms game-thread read of the current montage and of the active abilities.

local log = require("log")
local loadLog, moyuanLog = log.tagged("load"), log.tagged("moyuan")
local ue = require("game.ue")
local probe = require("game.probe")
local str, try, valid, properties = ue.str, ue.try, ue.valid, ue.properties

local M = {}

local SEEN_CAP = 60 -- most character classes logged as "character seen" per Lua state
local REPEAT_WINDOW = 0.25 -- seconds: the same line again within it is counted, not printed
local ABILITY_LIST_CHUNK = 700

local moYuan -- his character, once found
local moYuanAsc -- his ability system component
local seenClasses, seenCount = {}, 0
local lastLine, lastAt, repeats = nil, 0, 0
local activeCounts = {} -- ability class -> ActiveCount at the last watch tick
local lastMontage = {} -- "moyuan" / "player" -> montage name at the last watch tick
local markers = { red = 0, grip = 0, black = 0 }
local others = 0 -- montages of other characters, ignored but counted

--- Prints a debug line unless it is the same as the last one within REPEAT_WINDOW.
---@param text string
local function event(text)
    local now = os.clock()
    if text == lastLine and now - lastAt < REPEAT_WINDOW then
        repeats = repeats + 1
        lastAt = now
        return
    end
    if repeats > 0 then moyuanLog.debug("(last line again x" .. repeats .. ")") end
    lastLine, lastAt, repeats = text, now, 0
    moyuanLog.debug(text)
end

--- Short name of an object: its FName, or its full name when that fails.
---@param obj any
---@return string
local function name(obj)
    if not valid(obj) then return "none" end
    local ok, n = pcall(function() return str(obj:GetFName()) end)
    return ok and n or str(obj)
end

---@param obj any
---@return string
local function className(obj)
    if not valid(obj) then return "none" end
    local ok, n = pcall(function() return name(obj:GetClass()) end)
    return ok and n or "?"
end

--- The player's pawn, or nil.
local function player()
    local okH, helpers = pcall(require, "UEHelpers")
    if not okH or not helpers then return nil end
    local ok, pawn = pcall(helpers.GetPlayer)
    return ok and valid(pawn) and pawn or nil
end

--- "moyuan", "player" or nil (another character) for an actor.
---@param actor any
---@return string|nil
local function who(actor)
    if not valid(actor) then return nil end
    if moYuan and valid(moYuan) and actor:GetAddress() == moYuan:GetAddress() then return "moyuan" end
    local pawn = player()
    if pawn and actor:GetAddress() == pawn:GetAddress() then return "player" end
    if probe.namesMoYuan(className(actor)) then return "moyuan" end
    return nil
end

--- Skeleton path of a montage (Q4 Player fit), or "unknown".
---@param montage any
---@return string
local function skeleton(montage)
    local ok, sk = pcall(function() return montage.Skeleton end)
    if ok and valid(sk) then return str(sk):gsub("^%S+ ", "") end
    ok, sk = pcall(function() return montage:GetSkeleton() end)
    if ok and valid(sk) then return str(sk):gsub("^%S+ ", "") end
    return "unknown"
end

--- Logs one montage line for Mo Yuan or the player; other characters are only counted.
---@param actor any who plays it
---@param montage any
---@param via string which channel saw it
---@param ability? any the ability that plays it, when known
local function montageLine(actor, montage, via, ability)
    if not valid(montage) then return end
    local role = who(actor)
    if not role then
        others = others + 1
        return
    end
    event(role .. " montage " .. name(montage) .. " · skeleton " .. skeleton(montage)
        .. (ability and (" · ability " .. className(ability)) or "") .. " · via " .. via)
end

--- Gameplay tags of an ability. Not read: walking struct arrays crashed the game in run 2
--- (config arrays), so this probe keeps to object reads; the ability class names are enough.
---@return string
local function tags() -- luacheck: ignore
    return "not read"
end

--- Mo Yuan's ability system component, or nil.
---@param actor any
local function asc(actor)
    local ok, comp = pcall(function()
        local class = StaticFindObject("/Script/GameplayAbilities.AbilitySystemComponent")
        return actor:GetComponentByClass(class)
    end)
    return ok and valid(comp) and comp or nil
end

--- Calls fn(spec) for every ability spec of an ability system component.
---@param comp any
---@param fn function
local function eachSpec(comp, fn)
    comp.ActivatableAbilities.Items:ForEach(function(_, s) fn(s:get()) end)
end

--- Q1 Mo Yuan's data: the object properties of his character that look like weapon or moveset
--- data. Only object properties are read (a UObject's full name is a safe read; structs are not).
---@param actor any
local function weaponData(actor)
    local found = {}
    for _, p in ipairs(properties(actor)) do
        if p.type == "Object" then
            local ok, v = pcall(function() return actor[p.name] end)
            if ok and valid(v) then
                local cls = className(v)
                local lower = (p.name .. " " .. cls):lower()
                if lower:find("weapon", 1, true) or lower:find("combo", 1, true) or lower:find("config", 1, true)
                    or lower:find("ability", 1, true) then
                    found[#found + 1] = p.name .. "=" .. str(v):gsub("^%S+ ", "")
                end
            end
        end
    end
    return found
end

--- Logs Mo Yuan once found: class, path, weapon data and his abilities.
---@param actor any
local function foundMoYuan(actor)
    moyuanLog.debug("moyuan reading class and weapon data")
    moYuan = actor
    moYuanAsc = asc(actor)
    activeCounts = {}
    local data = weaponData(actor)
    moyuanLog.info("moyuan · " .. className(actor) .. " · " .. str(actor):gsub("^%S+ ", "")
        .. " · weapon config " .. (#data > 0 and "see weapon data" or "unknown"))
    moyuanLog.chunks("moyuan weapon data · " .. #data, #data > 0 and table.concat(data, ", ") or "none")
    if not moYuanAsc then
        moyuanLog.warn("moyuan ability system not found")
        return
    end
    moyuanLog.debug("moyuan reading abilities")
    local list = {}
    try("moyuan abilities", function()
        eachSpec(moYuanAsc, function(spec)
            local ab = spec.Ability
            list[#list + 1] = className(ab)
            activeCounts[className(ab)] = spec.ActiveCount
        end)
    end, "moyuan")
    moyuanLog.chunks("moyuan abilities · " .. #list, #list > 0 and table.concat(list, ", ") or "none",
        ABILITY_LIST_CHUNK)
end

--- Every 2 s: looks for Mo Yuan among the characters, and logs each new character class once,
--- so a run that misses him by name still shows which class he is.
function M.scan()
    if moYuan and valid(moYuan) then return end
    if moYuan then
        moyuanLog.info("moyuan gone")
        moYuan, moYuanAsc = nil, nil
    end
    local okAll, all = pcall(FindAllOf, "Character")
    if not okAll or not all then return end
    for _, ch in ipairs(all) do
        local cls = className(ch)
        if not seenClasses[cls] then
            seenClasses[cls] = true
            if seenCount < SEEN_CAP then
                seenCount = seenCount + 1
                moyuanLog.info("character seen " .. cls)
            end
        end
        if not moYuan and (probe.namesMoYuan(cls) or probe.namesMoYuan(name(ch))) then
            try("moyuan found", function() foundMoYuan(ch) end, "moyuan")
        end
    end
end

--- Every 200 ms: the montage each of them plays now, and the abilities Mo Yuan has active.
function M.watch()
    local pairsToRead = { player = player() }
    if moYuan and valid(moYuan) then pairsToRead.moyuan = moYuan end
    for role, actor in pairs(pairsToRead) do
        pcall(function()
            local montage = actor.Mesh:GetAnimInstance():GetCurrentActiveMontage()
            local now = valid(montage) and name(montage) or nil
            if now and now ~= lastMontage[role] then montageLine(actor, montage, "watch") end
            lastMontage[role] = now
        end)
    end
    if moYuanAsc and valid(moYuanAsc) then
        pcall(function()
            eachSpec(moYuanAsc, function(spec)
                local cls = className(spec.Ability)
                local count = spec.ActiveCount
                if count > (activeCounts[cls] or 0) then
                    event("moyuan ability " .. cls .. " · via watch")
                end
                activeCounts[cls] = count
            end)
        end)
    end
end

--- Ctrl+F4 / Ctrl+F5 / Ctrl+F6: the tester marks a black attack, a red attack or a grip just seen
--- (Q3 Red, black attacks and grip).
---@param kind string "black", "red" or "grip"
function M.marker(kind)
    markers[kind] = markers[kind] + 1
    moyuanLog.info("marker " .. kind .. " #" .. markers[kind])
end

--- One line on Ctrl+F7: what this module knows now.
function M.status()
    moyuanLog.info("moyuan status · " .. (moYuan and valid(moYuan) and className(moYuan) or "not found")
        .. " · markers red " .. markers.red .. " grip " .. markers.grip .. " black " .. markers.black
        .. " · other montages " .. others .. " · classes seen " .. seenCount)
end

--- Hooks on UFunctions the Blueprints call. Each one logs registered or failed.
function M.hooks()
    local list = {
        {
            -- Ability task most abilities use to play their montage: gives ability and montage together.
            path = "/Script/GameplayAbilities.AbilityTask_PlayMontageAndWait:CreatePlayMontageAndWaitProxy",
            fn = function(_, owningAbility, _, montage)
                local ab = owningAbility and owningAbility:get()
                local m = montage and montage:get()
                local okA, actor = pcall(function() return ab:GetAvatarActorFromActorInfo() end)
                if okA then montageLine(actor, m, "task", ab) end
            end,
        },
        {
            path = "/Script/Engine.AnimInstance:Montage_Play",
            fn = function(ctx, montage)
                local anim = ctx:get()
                local okA, actor = pcall(function() return anim:GetOwningActor() end)
                if okA then montageLine(actor, montage and montage:get(), "play") end
            end,
        },
        {
            path = "/Script/Engine.Character:PlayAnimMontage",
            fn = function(ctx, montage) montageLine(ctx:get(), montage and montage:get(), "character") end,
        },
        {
            -- Called by an ability's Blueprint when it commits (cost and cooldown): an ability start.
            path = "/Script/GameplayAbilities.GameplayAbility:K2_CommitAbility",
            fn = function(ctx)
                local ab = ctx:get()
                local okA, actor = pcall(function() return ab:GetAvatarActorFromActorInfo() end)
                if okA and who(actor) == "moyuan" then
                    event("moyuan ability " .. className(ab) .. " · via commit")
                end
            end,
        },
    }
    for _, h in ipairs(list) do
        local short = h.path:gsub("^.*%.", "")
        local ok, err = pcall(RegisterHook, h.path, function(...)
            local args = { ... }
            pcall(function() h.fn(table.unpack(args)) end)
        end)
        loadLog.info("hook " .. short .. " " .. (ok and "registered" or ("failed: " .. tostring(err))))
    end
end

return M
