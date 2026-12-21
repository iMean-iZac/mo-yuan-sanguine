-- busted tests for logic/config.lua (2.1.8 Mods Menu settings: config keys shown as rows).
package.path = "Mods/MoYuanSanguine/Scripts/?.lua;" .. package.path
local config = require("logic.config")

describe("logic.config", function()
    it("drops test keys and keeps the rest", function()
        local text = '{ "ProbePing": false, "ProbeKeys": "Ctrl", "FindSteamSave": false, "SaveFile": "C:/a, b.sav" }\n'
        local out, removed = config.dropKeys(text, { "ProbePing", "ProbeKeys" })
        assert.are.same({ "ProbePing", "ProbeKeys" }, removed)
        assert.are.equal('{ "FindSteamSave": false, "SaveFile": "C:/a, b.sav" }\n', out)
    end)
    it("drops a last key", function()
        local out = config.dropKeys('{ "FindSteamSave": true, "ProbeKeys": "Alt" }', { "ProbeKeys" })
        assert.are.equal('{ "FindSteamSave": true }', out)
    end)
    it("drops keys from a file the menu saved on several lines", function()
        local text =
            '{\n  "ProbePing": false,\n  "FindSteamSave": true,\n  "ProbeKeys": "Ctrl",\n  "SaveFile": "C:/s.sav"\n}\n'
        local out = config.dropKeys(text, { "ProbePing", "ProbeKeys" })
        assert.are.equal('{ "FindSteamSave": true,\n  "SaveFile": "C:/s.sav"\n}\n', out)
    end)
    it("changes nothing without the keys", function()
        local text = '{ "FindSteamSave": false }'
        local out, removed = config.dropKeys(text, { "ProbePing" })
        assert.are.equal(text, out)
        assert.are.same({}, removed)
    end)
end)
