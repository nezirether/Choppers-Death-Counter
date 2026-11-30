local _, CDC = ...

local routine = { power = 1, embers = 12 }
local ten = { power = 1.24, embers = 20 }
local fifty = { power = 1.40, embers = 26, halo = true }
local burnination = {
    power = 1.58,
    embers = 32,
    halo = true,
    banner = true,
}

function CDC.GetMilestone(total)
    if total > 0 then
        if total % 100 == 0 then return burnination end
        if total % 50 == 0 then return fifty end
        if total % 10 == 0 then return ten end
    end
    return routine
end

function CDC.PlayBurstSound(milestone)
    if not CDC.db.sound then return end
    local kit = milestone.banner and SOUNDKIT.RAID_WARNING or SOUNDKIT.UI_EPICLOOT_TOAST
    local channel = milestone.banner and "Master" or "SFX"
    CDC.Announcer:PlayControlled({ kit = kit }, channel, "burstHandle")
end
