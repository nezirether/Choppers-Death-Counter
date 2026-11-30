local CDC = ...
local A, S, db = CDC.Announcer, CDC.Sounds, CDC.db
local ids = { personal="toon_bonk_01", party="toon_bonk_02", raid="toon_bonk_03" }
for trigger, id in pairs(ids) do
    local config = A:Config(trigger)
    config.annMode, config.annSound = "selected", id
end

local now, inRaid, heard, notices = 0, false, {}, {}
local guids = { player="self", party1="friend", raid1="self", raid2="friend", raid3="friend", raid4="other" }
local dead = {}
GetTime = function() return now end
IsInRaid = function() return inRaid end
GetNumSubgroupMembers = function() return 1 end
GetNumGroupMembers = function() return 4 end
UnitGUID = function(unit) return guids[unit] end
UnitIsDead = function(unit) return dead[guids[unit]] == true end
UnitIsUnit = function(a,b) return guids[a] == guids[b] end
IsInInstance = function() return true, inRaid and "raid" or "party" end
PlaySoundFile = function(path) heard[#heard+1]=path; return true,#heard end
local notify = CDC.Compat.DeathAnnounced
CDC.Compat.DeathAnnounced = function(self,guid,...)
    notices[guid]=(notices[guid] or 0)+1
    return notify(self,guid,...)
end
db.annRaid, db.shown = true, false
A:Scan(true)
dead.self, dead.friend = true, true
A:Scan(false)
assert(#heard == 2 and heard[1] == S.byId[ids.personal].file and heard[2] == S.byId[ids.party].file)

inRaid, now = true, 6
STUB_FIRE("GROUP_ROSTER_UPDATE")
assert(#heard == 2 and notices.friend == 1 and notices.self == 1, "raid aliases duplicated an existing death")
dead.friend, dead.self = false, false
A:Scan(false)
dead.friend, dead.self = true, true
A:Scan(false)
A:Scan(false)
assert(#heard == 4 and heard[3] == S.byId[ids.personal].file and heard[4] == S.byId[ids.raid].file)
assert(notices.friend == 2 and notices.self == 2)

A:SetTriggerEnabled("raid",false)
dead.other, now = true, 12
A:Scan(false)
assert(#heard == 4 and not notices.other, "disabled raid trigger must not fall through to party")

-- Exercise the trigger tab and sound row scripts that edit the saved configuration.
CDC.Settings:ShowPage("announcer")
A:ShowSubPage("library")
A.triggerButtons.raid:GetScript("OnClick")()
local row = A.rows[1]
local selected = assert(row.soundId)
row:GetScript("OnClick")(row)
assert(A:Config("raid").annSound == selected and db.annSound == ids.personal)
row.included:GetScript("OnClick")()
assert(not A:IsIncluded(selected))
