-- game/events.lua: 2.1.7a P2 Action seen. 2.1.7b: the done mark moves only past actions that worked.
-- Reads the Mods Menu Bridge events file once a second (the loop in
-- main.lua, game thread) and the console route, runs each action once, then writes the done mark so an
-- "ack" row turns from Sent to Done. The way of reading follows the Mods Menu guide 1.5.0 example.
-- Files touched: reads Mods/PBZModsMenuBridge/events-MoYuanSanguine.txt and done-MoYuanSanguine.txt,
-- writes only done-MoYuanSanguine.txt. Nothing in the game or the save.

local log = require("log")
local menuLog = log.tagged("menu")
local logic = require("logic.events")
local probe = require("game.probe")

local MOD = "MoYuanSanguine"

local M = {}

local handlers = {} -- action key -> function(n, from) returning true when the action really ran
local onChange -- function(n) called once per new Changed number
local doneMark, lastChange, ran = 0, 0, {}
local lastText, started = nil, false

local function file(name)
    local mods = probe.modsFolder()
    return mods and (mods .. "PBZModsMenuBridge/" .. name .. "-" .. MOD .. ".txt") or nil
end

-- The whole file, or nil and true when there is none.
local function read(path)
    if not path then return nil end
    local f, _, code = io.open(path, "r")
    if not f then return nil, code == 2 end
    local t = f:read("a")
    f:close()
    return t
end

local function markDone()
    local path = file("done")
    local f = path and io.open(path, "w")
    if not f then
        menuLog.warn("done mark not written · " .. tostring(path))
        return
    end
    f:write("; " .. MOD .. " has run the Mods Menu actions up to this number.\nAction=" .. doneMark .. "\n")
    f:close()
end

--- Runs one action once per number. `from` is "file" or "console".
---@return boolean ok true only when the action ran and its handler said it worked
local function run(key, n, from)
    if n and (n <= doneMark or ran[n]) then return false end
    if n then ran[n] = true end
    local fn = handlers[key]
    local ok, result = true, nil
    if fn then ok, result = pcall(fn, n, from) end
    menuLog.info("action " .. key .. " #" .. tostring(n) .. " · from " .. from .. " · "
        .. (not fn and "no handler" or (ok and (result and "ran" or "refused") or ("error: " .. tostring(result)))))
    return fn ~= nil and ok and result == true
end

---@param key string action row key
---@param fn function(n, from): boolean
function M.on(key, fn) handlers[key] = fn end

---@param fn function(n) called on each new Changed number from the events file
function M.onChanged(fn) onChange = fn end

--- Startup: events already in the file are from before this start and do not run again.
function M.start()
    local mark, none = read(file("done"))
    doneMark = (mark or none) and logic.mark(mark) or 0
    local t = read(file("events"))
    local list, changed = logic.pending(t, doneMark)
    if list then
        for _, a in ipairs(list) do doneMark = math.max(doneMark, a.n) end
        lastChange, lastText, started = changed or 0, t, true
        markDone()
    end
    started = started or (mark ~= nil or none == true)
    menuLog.info("events start · done mark " .. doneMark .. " · file " .. (t and "found" or "missing"))
    local okC, errC = pcall(RegisterConsoleCommandGlobalHandler, "ModsMenuAction_" .. MOD, function(_, params)
        ExecuteInGameThread(function()
            local n = tonumber(params[2])
            if run(params[1], n, "console") and n then
                doneMark = logic.nextMark(doneMark, { { n = n, ok = true } })
                markDone()
            end
        end)
        return true
    end)
    menuLog.info("console route ModsMenuAction_" .. MOD .. " "
        .. (okC and "registered" or ("failed: " .. tostring(errC))))
end

--- One check (game thread). Does work only when the file changed.
function M.check()
    if not started then return end
    local t = read(file("events"))
    if not t or t == lastText then return end
    local list, changed = logic.pending(t, doneMark)
    if not list then return end -- still being written: read again next time
    lastText = t
    if changed and changed > lastChange then
        lastChange = changed
        menuLog.info("change #" .. changed)
        if onChange then pcall(onChange, changed) end
    end
    if #list == 0 then return end
    local results = {}
    for _, a in ipairs(list) do
        results[#results + 1] = { n = a.n, ok = run(a.key, a.n, "file") }
    end
    local mark = logic.nextMark(doneMark, results)
    if mark == doneMark then return end -- nothing worked: the rows stay at Sent
    doneMark = mark
    markDone()
    menuLog.info("done mark " .. doneMark)
end

return M
