-- log.lua: the mod's one logger. Every line starts with [MoYuanSanguine], its level and its domain tag:
--   [MoYuanSanguine] [info] [damage] hit 110 · ...
-- The domain tag lets watch-log 0.4.0 colour the domains a test run watches (-Watch).
-- Domains (2.2.1d table): load, menu, save, probe (common), weapons, tempering, moyuan, damage, items (features).
-- UE4SS's print does not end the line itself, so each line gets "\n" here.

local M = {}

local PREFIX = "[MoYuanSanguine] "
local LEVELS = { debug = 1, info = 2, warn = 3, error = 4 }

--- Every domain tag a line may carry. A tag outside this list is a coding mistake and raises an error.
M.DOMAINS = {
    load = true, menu = true, save = true, probe = true,
    weapons = true, tempering = true, moyuan = true, damage = true, items = true,
}

--- Lowest level that is printed. "debug" in test builds, "info" in releases.
M.level = "info"

---@param level string one of debug, info, warn, error
---@param domain string one of M.DOMAINS
---@param text string
local function write(level, domain, text)
    if LEVELS[level] < LEVELS[M.level] then return end
    print(PREFIX .. "[" .. level .. "] [" .. domain .. "] " .. text .. "\n")
end

local cache = {}

--- Returns the logger of one domain: debug, info, warn, error and chunks write "[<domain>] " before the text.
---@param domain string one of M.DOMAINS
---@return table logger
function M.tagged(domain)
    if not M.DOMAINS[domain] then error("log.tagged: unknown domain " .. tostring(domain), 2) end
    if cache[domain] then return cache[domain] end
    local L = {}
    function L.debug(text) write("debug", domain, text) end
    function L.info(text) write("info", domain, text) end
    function L.warn(text) write("warn", domain, text) end
    function L.error(text) write("error", domain, text) end
    --- Prints a long text over several info lines of at most `size` characters, numbered "(1/3)".
    ---@param label string start of every line
    ---@param text string
    ---@param size? integer characters per line, 700 by default
    function L.chunks(label, text, size)
        size = size or 700
        local total = math.max(1, math.ceil(#text / size))
        for i = 1, total do
            L.info(label .. " (" .. i .. "/" .. total .. ") " .. text:sub((i - 1) * size + 1, i * size))
        end
    end
    cache[domain] = L
    return L
end

return M
