-- game/steamid.lua: 2.1.7a P3 Steam account file (read-only, only with the player's consent).
-- With the Mods Menu toggle "FindSteamSave" on, reads Steam's config/loginusers.vdf to find the most
-- recent account, then opens that account's PBZSaveGame.sav read-only to check it is there.
-- With the toggle off, loginusers.vdf is never opened. Nothing is written, sent or kept; the ID is
-- written only in UE4SS.log, as part of the save path.
-- shortcut: Steam's root is found only when the game sits in Steam's main library folder (plan A2);
-- other libraries and platforms use "SaveFile" in config.json (2.1.7b).

local log = require("log")
local saveLog = log.tagged("save")
local probe = require("game.probe")
local vdf = require("logic.vdf")

local M = {}

-- The mods folder is <PBZ>/platform/steam/ue4ss/Mods/, so the PBZ folder is four levels up from it, and
-- PBZ sits in <STEAM>/steamapps/common/, so Steam's root is three more levels up.
local function folders()
    local mods = probe.modsFolder()
    if not mods then return nil end
    local pbz = mods .. "../../../../"
    return pbz, pbz .. "../../../"
end

--- True when config.json has "FindSteamSave": true.
function M.consent()
    local cfg = probe.configPath()
    local f = cfg and io.open(cfg, "r")
    if not f then return false end
    local text = f:read("a") or ""
    f:close()
    return text:match('"FindSteamSave"%s*:%s*true') ~= nil
end

--- The save path found through Steam's account file, or nil. Logs one "[save] steam account" line.
---@param why string what started the check (load, change, F7)
---@return string|nil
function M.check(why)
    if not M.consent() then
        saveLog.info("steam account · " .. why .. " · consent off · loginusers.vdf not opened")
        return nil
    end
    local pbz, steam = folders()
    if not pbz then
        saveLog.warn("steam account · " .. why .. " · mods folder unknown")
        return nil
    end
    local vdfPath = steam .. "config/loginusers.vdf"
    local f = io.open(vdfPath, "r")
    if not f then
        saveLog.info("steam account · " .. why .. " · consent on · file missing · " .. vdfPath
            .. " · set SaveFile in config.json")
        return nil
    end
    local id = vdf.mostRecent(f:read("a"))
    f:close()
    if not id then
        saveLog.info("steam account · " .. why .. " · consent on · file found · no most recent account")
        return nil
    end
    local save = pbz .. "ProjectPBZ/Saved/SaveGames/Steam/" .. id .. "/PBZSaveGame.sav"
    local s = io.open(save, "rb")
    local size = s and s:seek("end")
    if s then s:close() end
    saveLog.info("steam account · " .. why .. " · consent on · file found · save opens "
        .. (s and ("yes · " .. tostring(size) .. " bytes") or "no") .. " · " .. save)
    return s and save or nil
end

return M
