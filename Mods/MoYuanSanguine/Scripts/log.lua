-- log.lua: the mod's one logger. Every line starts with [MoYuanSanguine] and its level.
-- UE4SS's print does not end the line itself, so each line gets "\n" here.

local M = {}

local PREFIX = "[MoYuanSanguine] "
local LEVELS = { debug = 1, info = 2, warn = 3, error = 4 }

--- Lowest level that is printed. "debug" in test builds, "info" in releases.
M.level = "info"

---@param level string one of debug, info, warn, error
---@param text string
local function write(level, text)
    if LEVELS[level] < LEVELS[M.level] then return end
    print(PREFIX .. "[" .. level .. "] " .. text .. "\n")
end

---@param text string
function M.debug(text) write("debug", text) end
---@param text string
function M.info(text) write("info", text) end
---@param text string
function M.warn(text) write("warn", text) end
---@param text string
function M.error(text) write("error", text) end

--- Prints a long text over several lines of at most `size` characters, numbered "(1/3)".
---@param label string start of every line
---@param text string
---@param size? integer characters per line, 700 by default
function M.chunks(label, text, size)
    size = size or 700
    local total = math.max(1, math.ceil(#text / size))
    for i = 1, total do
        M.info(label .. " (" .. i .. "/" .. total .. ") " .. text:sub((i - 1) * size + 1, i * size))
    end
end

return M
