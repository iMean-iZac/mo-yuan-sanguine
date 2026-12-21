-- busted tests for logic/vdf.lua (2.1.7a P3 Steam account file).
package.path = "Mods/MoYuanSanguine/Scripts/?.lua;" .. package.path
local vdf = require("logic.vdf")

local TWO = [["users"
{
	"76561190000000001"
	{
		"AccountName"		"a"
		"MostRecent"		"0"
	}
	"76561190000000002"
	{
		"AccountName"		"b"
		"MostRecent"		"1"
	}
}
]]

describe("logic.vdf.mostRecent", function()
    it("returns the account marked MostRecent 1", function()
        assert.are.equal("76561190000000002", vdf.mostRecent(TWO))
    end)
    it("reads the old lower-case key", function()
        assert.are.equal("76561190000000002", vdf.mostRecent((TWO:gsub("MostRecent", "mostrecent"))))
    end)
    it("returns the only account when none is marked", function()
        assert.are.equal("7", vdf.mostRecent('"users" { "7" { "AccountName" "a" } }'))
    end)
    it("returns nil for two accounts with none marked", function()
        assert.is_nil(vdf.mostRecent((TWO:gsub('"MostRecent"%s*"1"', '"MostRecent" "0"'))))
    end)
    it("returns nil for empty, broken or missing text", function()
        assert.is_nil(vdf.mostRecent(""))
        assert.is_nil(vdf.mostRecent('"users" { "7" { "AccountName"'))
        assert.is_nil(vdf.mostRecent(nil))
    end)
end)
