-- busted tests for logic/give.lua (2.1.6 Give and remove the prologue item, unit tests).
package.path = "Mods/MoYuanSanguine/Scripts/?.lua;" .. package.path
local give = require("logic.give")

local ID = "HeiMoShangPrologue"

describe("logic.give.decide", function()
    it("gives when nothing is owned", function()
        assert.are.equal("give", give.decide({}, ID))
    end)
    it("gives when other weapons are owned", function()
        assert.are.equal("give", give.decide({ "Tang", "WoodenSwordHun" }, ID))
    end)
    it("skips when the item is already owned", function()
        assert.are.equal("skip", give.decide({ "Tang", ID }, ID))
    end)
    it("errors when the owned list is unreadable", function()
        assert.has_error(function() give.decide(nil, ID) end, "owned list unreadable")
    end)
end)

describe("logic.give.decideRemove", function()
    it("removes when owned and not in hand", function()
        assert.are.equal("remove", give.decideRemove({ ID }, "Tang", ID))
    end)
    it("refuses when the item is in hand", function()
        assert.are.equal("equipped", give.decideRemove({ ID }, ID, ID))
    end)
    it("refuses when the item is not owned", function()
        assert.are.equal("not owned", give.decideRemove({ "Tang" }, "Tang", ID))
    end)
end)
