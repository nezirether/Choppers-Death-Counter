local CDC = ...
local A, S, db = CDC.Announcer, CDC.Sounds, CDC.db
local first = S.byId.toon_bonk_01
local second = S.byId.toon_bonk_02
local fallback = S:Default()
assert(first and second and first ~= fallback and second ~= fallback)
db.annMode = "favorites"
db.annProvider = "all"
db.favorites = { [first.id] = true, [second.id] = true }

local calls = {}
local function record(value) calls[#calls + 1] = value end
StopSound = function(handle) record(handle) end
PlaySoundFile = function(path)
    record(path)
    if path == second.file then return false end
    if path == first.file then return true, 11 end
    error("unexpected fallback")
end
A.lastSound, A.handle = first.id, 10
assert(A:Sound(true), "last successful sound should be reusable after alternatives fail")
assert(#calls == 3 and calls[1] == second.file and calls[2] == first.file and calls[3] == 10,
    "stop the old handle only after the replacement starts")
assert(A.handle == 11 and A.lastSound == first.id)

calls = {}
assert(not A:PlayById(second.id))
assert(#calls == 1 and A.handle == 11 and A.lastSound == first.id and db.lastPlay.status == "refused")

calls = {}
PlaySoundFile = function(path)
    record(path)
    error("playback failed")
end
assert(not A:Sound(true))
assert(#calls == 3 and calls[1] == second.file and calls[2] == first.file and calls[3] == fallback.file,
    "exhausted pool should try the default once")
assert(A.handle == 11 and A.lastSound == first.id and db.lastPlay.status == "error")

calls = {}
PlaySoundFile = function(path) record(path) end
assert(A:Sound(true))
assert(#calls == 2 and calls[1] == second.file and calls[2] == 11 and db.lastPlay.status == "unconfirmed",
    "an unconfirmed result must end retries")
