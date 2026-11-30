local CDC = ...
local A, api = CDC.Announcer, ChoppersDeathCounterAPI
local stopped, nextHandle = {}, 100
StopSound = function(handle) stopped[#stopped + 1] = handle end
local function play()
    nextHandle = nextHandle + 1
    return true, nextHandle
end
PlaySoundFile, PlaySound = play, play
assert(A:PlayById("toon_bonk_01"))
assert(api.Preview("toon_bonk_02"))
CDC.db.sound = true
SOUNDKIT = { UI_EPICLOOT_TOAST = 99 }
CDC.PlayBurstSound({})
local _, unrelated = play()
SlashCmdList.CHOPPERSDEATHCOUNTER("stop")
assert(#stopped == 3 and stopped[1] == 101 and stopped[2] == 102 and stopped[3] == 103)
assert(unrelated == 104 and not A.handle and not A.companionHandle and not A.burstHandle)

assert(A:PlayById("toon_bonk_01"))
local workingStop = StopSound
StopSound = nil
assert(not A:Stop() and A.handle == 105 and #stopped == 3)
StopSound = workingStop
assert(A:Stop() and stopped[4] == 105)

PlaySoundFile = function() return true end
local delayed = {}
C_Timer.After = function(_, fn) delayed[#delayed + 1] = fn end
A:Diagnose("toon_bonk_01")
assert(#delayed > 0 and not A:Stop())
for _, fn in ipairs(delayed) do fn() end
assert(#stopped == 4 and nextHandle == 105, "stop must cancel pending diagnostic comparisons")
