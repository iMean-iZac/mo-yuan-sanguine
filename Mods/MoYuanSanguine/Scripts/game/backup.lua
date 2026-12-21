-- game/backup.lua: 2.1.6 Give and remove the prologue item: the save backup before the give.
-- Copies the save file named "SaveFile" in the mod's config.json into Mods/MoYuanSanguine/backups/,
-- read-only on the save ("rb"), written only in the mod's own folder, then checks the copy's size.
-- 2.1.5 R4 showed Lua can open the save file read-only. Nothing is ever written in the save folder.

local log = require("log")
local itemsLog = log.tagged("items")
local probe = require("game.probe")
local steamid = require("game.steamid")

local M = {}

--- The save file's path from config.json "SaveFile" (backslashes turned to forward slashes), or nil.
---@return string|nil
local function configured()
    local cfg = probe.configPath()
    if not cfg then return nil end
    local f = io.open(cfg, "r")
    if not f then return nil end
    local name = (f:read("a") or ""):match('"SaveFile"%s*:%s*"([^"]*)"')
    f:close()
    if not name or name == "" then return nil end
    return (name:gsub("\\\\", "/"):gsub("\\", "/"))
end

--- 2.1.7b save path order: "SaveFile" in config.json, else the Steam file while Find my Steam save folder
--- is on (game/steamid.lua logs its own line), else nil.
---@return string|nil path, string from "SaveFile", "steam" or "none"
function M.saveFile()
    local file = configured()
    if file then return file, "SaveFile" end
    local steam = steamid.check("give")
    if steam then return steam, "steam" end
    return nil, "none"
end

--- Folder for backups: <mods folder>/MoYuanSanguine/backups/ (from the config path).
local function backupFolder()
    local cfg = probe.configPath()
    return cfg and (cfg:gsub("[^/]*$", "") .. "backups/") or nil
end

--- Copies the save file into the backups folder and checks the size.
---@return boolean ok true only when the copy exists and has the save file's size
function M.run()
    local src = M.saveFile()
    if not src then
        itemsLog.warn("backup · no save path (SaveFile in config.json, or Find my Steam save folder on)")
        return false, "no save path"
    end
    local folder = backupFolder()
    if not folder then
        itemsLog.warn("backup · mod folder unknown")
        return false
    end
    local inF, errIn = io.open(src, "rb")
    if not inF then
        itemsLog.warn("backup " .. src .. " · not opened: " .. tostring(errIn))
        return false
    end
    local data = inF:read("a")
    inF:close()
    local name = src:match("([^/]+)$") or "save"
    local dest = folder .. name .. "." .. os.date("%Y%m%d-%H%M%S") .. ".bak"
    local outF, errOut = io.open(dest, "wb")
    if not outF then
        -- The backups folder may not exist yet: Lua has no mkdir, so the dev zip ships it (with a keep file).
        itemsLog.warn("backup " .. dest .. " · not written: " .. tostring(errOut))
        return false
    end
    outF:write(data)
    outF:close()
    local check = io.open(dest, "rb")
    local size = check and check:seek("end") or -1
    if check then check:close() end
    local ok = size == #data and size > 0
    itemsLog.info("backup " .. src .. " -> " .. dest .. " · " .. tostring(size) .. " bytes · "
        .. (ok and "ok" or "failed"))
    return ok
end

return M
