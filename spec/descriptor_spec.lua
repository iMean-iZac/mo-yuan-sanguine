-- busted tests for the Mods Menu descriptors (2.1.8 Mods Menu settings): read as text, no JSON library.
local function read(path)
    local f = assert(io.open(path, "r"))
    local t = f:read("*a")
    f:close()
    return t
end

local function keys(text)
    local list = {}
    for k in text:gmatch('"key"%s*:%s*"([^"]+)"') do list[#list + 1] = k end
    return list
end

local RELEASE = read("Mods/MoYuanSanguine/MoYuanSanguine.modsmenu.json")
local TEST = read("dev/MoYuanSanguine.modsmenu.test.json")

describe("descriptors", function()
    it("release has no Probe or test row", function()
        for _, k in ipairs(keys(RELEASE)) do
            assert.is_nil(k:find("^Probe"), k)
            assert.are_not.equal("HeadTest", k)
        end
    end)
    it("test holds every release row in the same order, then the test rows", function()
        local rel, test = keys(RELEASE), keys(TEST)
        for i, k in ipairs(rel) do assert.are.equal(k, test[i]) end
        local rest = {}
        for i = #rel + 1, #test do rest[#rest + 1] = test[i] end
        assert.are.same({ "HeadTest", "ProbePing", "ProbeKeys", "MakeConfigCopy", "LinkConfigCopy",
            "LinkPakConfig" }, rest)
    end)
    it("keeps every help text at 400 characters or fewer", function()
        for _, text in ipairs({ RELEASE, TEST }) do
            for h in text:gmatch('"help"%s*:%s*"(.-[^\\])"') do
                assert.is_true(#h:gsub("\\.", "x") <= 400, h:sub(1, 40))
            end
        end
    end)
end)
