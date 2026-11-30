local CDC = ...
local db = CDC.db
local dead, ghost = false, false
UnitIsDead = function() return dead end
UnitIsGhost = function() return ghost end
local deferred = {}
C_Timer.After = function(delay, fn)
    if delay == 0 then deferred[#deferred + 1] = fn end
end
local function flush()
    for _, fn in ipairs(deferred) do fn() end
    deferred = {}
end

local notices, notice = 0, CDC.Announcer.Notice
CDC.Announcer.Notice = function(self, ...)
    notices = notices + 1
    notice(self, ...)
end
db.announce, db.annSelf, db.annAudio, db.shown = true, true, false, false
local total = db.total
STUB_FIRE("PLAYER_DEAD")
STUB_FIRE("PLAYER_DEAD")
dead = true
flush()
CDC.Announcer:Scan(false)
STUB_FIRE("PLAYER_DEAD")
assert(db.total == total + 1 and db.pendingDeaths == 1 and notices == 1)

dead, ghost = false, true
STUB_FIRE("PLAYER_ALIVE")
flush()
STUB_FIRE("PLAYER_ENTERING_WORLD", false, true)
STUB_FIRE("PLAYER_DEAD")
assert(db.total == total + 1 and db.pendingDeaths == 1 and notices == 1)

ghost = false
STUB_FIRE("PLAYER_UNGHOST")
flush()
dead = true
STUB_FIRE("PLAYER_DEAD")
STUB_FIRE("PLAYER_DEAD")
assert(db.total == total + 2 and db.pendingDeaths == 2 and notices == 2)
