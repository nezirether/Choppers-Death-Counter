local CDC = ...
local A, S, db = CDC.Announcer, CDC.Sounds, CDC.db
local now, heard = 0, {}
local rejected = {}
GetTime = function() return now end
PlaySoundFile = function(path)
    heard[#heard + 1] = path
    if rejected[path] then return false end
    return true, #heard
end
local function automatic()
    now = now + 6
    return A:Sound(false, "personal")
end

local one, two, three = S.byId.toon_bonk_01, S.byId.toon_bonk_02, S.byId.toon_bonk_03
db.annMode = "favorites"
db.favorites = { [one.id] = true, [two.id] = true, [three.id] = true }
db.annOrder = "sequential"
for _ = 1, 4 do assert(automatic()) end
assert(table.concat(heard, "|") == table.concat({one.file,two.file,three.file,one.file},"|"))
rejected[two.file] = true
assert(automatic() and heard[#heard-1] == two.file and heard[#heard] == three.file)
rejected[two.file] = nil

heard = {}
db.annOrder = "shuffle"
for _ = 1, 2 do
    local cycle = {}
    for _ = 1, 3 do
        assert(automatic())
        local path = heard[#heard]
        assert(not cycle[path], "shuffle repeated an entry before exhausting the pool")
        cycle[path] = true
    end
    assert(cycle[one.file] and cycle[two.file] and cycle[three.file])
end

db.annOrder = "random"
A.rotations.personal = { lastSound = one.id }
rejected[two.file], rejected[three.file] = true, true
assert(automatic() and heard[#heard] == one.file, "random must retry the last successful clip after alternatives fail")
rejected[two.file], rejected[three.file] = nil, nil
A:SetAllIncluded(false)
local before = #heard
assert(not automatic() and #heard == before)
A:ToggleInclusion(two.id)
assert(automatic() and heard[#heard] == two.file)
rejected[two.file] = true
before = #heard
assert(not automatic() and #heard == before + 1 and heard[#heard] == two.file,
    "an excluded default must not be used as a fallback")

local visible = S:Filter("all", one.name, db.favorites)
assert(#visible > 0, "exclusions must not hide searchable sounds")
A:Select(one.id)
assert(A:Selected().id == one.id and A:PlayById(one.id))
db.annMode = "selected"
before = #heard
assert(not automatic() and #heard == before, "excluded selection must stay silent automatically")

-- Migration runs on startup on the saved table, including for late-provider IDs.
local saved = { annSchema = 3, annMode = "all", annSound = one.id, annCategory = "comedy",
    annProvider = "all", annOrder = "shuffle", annParty = false, rotationExcludeAll = true,
    rotationOverrides = { [two.id] = true, lsm_late = true, malformed = "yes" },
    annTriggers = { party = { annMode = "selected", annSound = three.id, annOrder = "sequential" } } }
CDC.MigrateSoundSettings(saved)
assert(saved.annRaidMembers == false and saved.annTriggers.raid.annSound == one.id)
assert(saved.annTriggers.party.annSound == three.id and saved.annTriggers.party.annOrder == "sequential")
CDC.db = saved
assert(A:IsIncluded(two.id) and A:IsIncluded("lsm_late") and not A:IsIncluded(one.id))
assert(not saved.rotationOverrides.malformed)
A:SetAllIncluded(true)
assert(A:IsIncluded(one.id) and A:IsIncluded("lsm_future") and next(saved.rotationOverrides) == nil)
