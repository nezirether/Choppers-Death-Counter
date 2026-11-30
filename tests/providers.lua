local CDC = ...
local S = CDC.Sounds
local scheduled
-- The startup refresh timer from the base stub never fires.
GetTime = function() return 6 end
C_Timer.After = function(_, fn)
    assert(not scheduled, "refresh should be coalesced")
    scheduled = fn
end
local function refresh()
    local run = assert(scheduled, "no refresh scheduled")
    scheduled = nil
    run()
end
assert(not S.byId.ext_bugsack_error)
C_AddOns.IsAddOnLoaded = function(name) return name == "BugSack" end
local callback, event, registrations
local names = { "BigWigs First" }
local lsm = {
    List = function(_, media) assert(media == "sound"); return names end,
    Fetch = function(_, media, name) assert(media == "sound" and name == "DBM Late"); return 8959 end,
    RegisterCallback = function(owner, name, fn)
        assert(owner == S)
        registrations = (registrations or 0) + 1
        event, callback = name, fn
    end,
}
LibStub = function(name) if name == "LibSharedMedia-3.0" then return lsm end end
STUB_FIRE("ADDON_LOADED", "BugSack")
STUB_FIRE("ADDON_LOADED", "BigWigs")
refresh()
assert(S.byId.ext_bugsack_error.provider == "external")
assert(S.byId.lsm_bigwigs_first.provider == "bigwigs")
assert(registrations == 1 and event == "LibSharedMedia_Registered")

callback(event, "font", "Late Font")
assert(not scheduled)
names[#names + 1] = "DBM Late"
callback(event, "sound", "DBM Late")
refresh()
assert(registrations == 1, "refresh registered the same callback again")
assert(S.byId.lsm_dbm_late.provider == "dbm")
assert(CDC.Announcer:PlayById("lsm_dbm_late"))
assert(STUB_CALLS.PlaySound[1][1] == 8959)
