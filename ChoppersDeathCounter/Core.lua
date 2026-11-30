local addonName, CDC = ...

CDC.MAX_TOTAL = 999999999
CDC.DEFAULT_NAME = "Chopper"
CDC.NAME_LIMIT = 48
CDC.SCALE_MIN, CDC.SCALE_MAX = 0.60, 1.60
CDC.FIRE_MIN, CDC.FIRE_MAX = 0.50, 1.50

local defaults = {
    announce = true, annSelf = true, annParty = true,
    annDungeon = true, annRaid = false, annBG = false,
    annVisual = true, annAudio = true, annRandom = true,
    annPermanent = false, annClass = true, annPack = "legacy_death",
    annProvider = "all", annSchema = 0, annMode = "selected", annSound = "legacy_death", annCategory = "original",
    annChannel = "Master", annSize = 24, annDuration = 4, annX = 0, annY = 20,
    annOrder = "random", rotationExcludeAll = false,
    total = 0,
    displayName = CDC.DEFAULT_NAME,
    shown = true,
    locked = true,
    title = true,
    minimal = false,
    sound = false,
    scale = 1,
    intensity = 1,
    x = 0,
    y = 166,
}

function CDC.Clamp(value, low, high)
    return math.min(math.max(value, low), high)
end

function CDC.NormalizeName(value)
    local name = value:gsub("%c", " "):match("^%s*(.-)%s*$")
    local _, length = name:gsub("[^\128-\191]", "")
    if length > CDC.NAME_LIMIT then return nil end
    return name ~= "" and name or CDC.DEFAULT_NAME
end

function CDC.DisplayName()
    return (CDC.db.displayName:upper():gsub("|", "||"))
end

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local MODES = { selected = true, category = true, all = true, favorites = true, silent = true }
local ORDERS = { random = true, sequential = true, shuffle = true }

-- Converts the 1.3.2 voice pack choice once, then keeps the sound settings valid.
-- A saved sound that is not installed is kept, so it returns with its file.
function CDC.MigrateSoundSettings(db)
    local sounds = CDC.Sounds
    if db.annSchema < 2 then
        if db.annPack == "silent" then
            db.annMode = "silent"
        elseif db.annPack == "random" then
            -- 1.3.2 "Random" chose among the three original clips only.
            db.annMode, db.annCategory = "category", "original"
        elseif sounds.byId[db.annPack] or db.annPack:find("^legacy_[a-z0-9]+$") then
            -- An original clip is remembered even in a build that does not include it.
            db.annMode, db.annSound = "selected", db.annPack
        end
        db.annSchema = 2
    end
    if db.annSchema < 3 then
        -- SFX was the old default and is silent when Sound Effects are turned off.
        -- Master is what the original DeathAnnouncer used. SFX can be chosen again.
        db.annChannel = "Master"
        db.annSchema = 3
    end
    if not MODES[db.annMode] then db.annMode = "selected" end
    if not db.annSound:find("^[a-z0-9_]+$") then db.annSound = "legacy_death" end
    if not sounds.categoryName[db.annCategory] then db.annCategory = "original" end
    -- Empty categories are not offered, so a saved one moves to a category with sounds.
    if db.annCategory ~= "external" and #sounds:Filter(db.annCategory, "") == 0 then
        db.annCategory = #sounds:Filter("original", "") > 0 and "original" or "comedy"
    end
    if type(db.annProvider) ~= "string" or not db.annProvider:find("^[a-z]+$") then db.annProvider = "all" end
    if type(db.favorites) ~= "table" then db.favorites = {} end
    if type(db.assignments) ~= "table" then db.assignments = {} end
    for key, value in pairs(db.assignments) do
        if type(key) ~= "string" or not key:find("^[%w_.:-]+$") or #key > 40 or type(value) ~= "string" or not value:find("^[a-z0-9_]+$") then
            db.assignments[key] = nil
        end
    end
    for id, value in pairs(db.favorites) do
        if type(id) ~= "string" or value ~= true then db.favorites[id] = nil end
    end
    if not ORDERS[db.annOrder] then db.annOrder = "random" end
    if type(db.annTriggers) ~= "table" then db.annTriggers = {} end
    for _, trigger in ipairs({ "party", "raid" }) do
        local config = db.annTriggers[trigger]
        if type(config) ~= "table" then
            config = {}
            db.annTriggers[trigger] = config
        end
        if not MODES[config.annMode] then config.annMode = db.annMode end
        if not ORDERS[config.annOrder] then config.annOrder = db.annOrder end
        if type(config.annSound) ~= "string" or not config.annSound:find("^[a-z0-9_]+$") then
            config.annSound = db.annSound
        end
        if not sounds.categoryName[config.annCategory] then config.annCategory = db.annCategory end
        if type(config.annProvider) ~= "string" or not config.annProvider:find("^[a-z]+$") then
            config.annProvider = db.annProvider
        end
    end
    if type(db.annRaidMembers) ~= "boolean" then db.annRaidMembers = db.annParty end
    if type(db.rotationOverrides) ~= "table" then db.rotationOverrides = {} end
    for id, value in pairs(db.rotationOverrides) do
        if type(id) ~= "string" or value ~= true then db.rotationOverrides[id] = nil end
    end
end

local function loadDatabase()
    local db = ChoppersDeathCounterDB
    if type(db) ~= "table" then
        db = {}
    end
    for key, value in pairs(defaults) do
        if type(value) == "number" then
            if not finite(db[key]) then db[key] = value end
        elseif type(db[key]) ~= type(value) then
            db[key] = value
        end
    end
    db.total = math.floor(CDC.Clamp(db.total, 0, CDC.MAX_TOTAL))
    db.displayName = CDC.NormalizeName(db.displayName) or CDC.DEFAULT_NAME
    db.scale = CDC.Clamp(db.scale, CDC.SCALE_MIN, CDC.SCALE_MAX)
    db.intensity = CDC.Clamp(db.intensity, CDC.FIRE_MIN, CDC.FIRE_MAX)
    if type(db.dead) ~= "boolean" then db.dead = nil end
    if not finite(db.gameDeaths) or db.gameDeaths < 0 then db.gameDeaths = nil end
    if not finite(db.pendingDeaths) or db.pendingDeaths < 0 then db.pendingDeaths = 0 end
    if not finite(db.beforeSyncAdjustment) then db.beforeSyncAdjustment = 0 end
    if not finite(db.pendingBattlegroundDeaths) or db.pendingBattlegroundDeaths < 0 then
        db.pendingBattlegroundDeaths = 0
    end
    if not finite(db.battlegroundDeaths) or db.battlegroundDeaths < 0 then db.battlegroundDeaths = nil end
    if db.gameDeaths and db.battlegroundDeaths == nil then
        -- Older saves used the unfiltered lifetime total. Preserve their manual adjustment.
        db.beforeSyncAdjustment = db.total - db.gameDeaths - db.pendingDeaths
        db.gameDeaths = nil
        db.pendingDeaths = 0
    end
    ChoppersDeathCounterDB = db
    db.annSize = CDC.Clamp(db.annSize,14,40)
    db.annDuration = CDC.Clamp(db.annDuration,1,15)
    db.annY = CDC.Clamp(db.annY,-250,300)
    db.annX = 0
    if db.annChannel ~= "SFX" then db.annChannel = "Master" end
    CDC.Sounds:RegisterCustom(CDC.CustomSounds)
    CDC.Sounds:Initialize()
    CDC.MigrateSoundSettings(db)
    CDC.db = db
end

function CDC.CorrectTotal(total, animate)
    local db = CDC.db
    local new = CDC.Clamp(total, 0, CDC.MAX_TOTAL)
    if db.gameDeaths == nil then
        db.beforeSyncAdjustment = db.beforeSyncAdjustment + new - db.total
    end
    CDC.SetTotal(new, animate)
end

function CDC.Print(message)
    print("|cffffa34eChopper's Death Counter|r " .. message)
end

function CDC.SetTotal(total, animate)
    local old = CDC.db.total
    local new = CDC.Clamp(total, 0, CDC.MAX_TOTAL)
    if new == old then
        if not animate then CDC.Fire:Cancel() end
        return
    end
    CDC.db.total = new
    if animate and CDC.db.shown then
        CDC.Fire:Enqueue(old, new, false)
    elseif not animate then
        CDC.Fire:Cancel()
    end
end

function CDC.SetOption(key, value)
    if CDC.db[key] == value then return end
    CDC.db[key] = value
    if key == "shown" then
        CDC.Fire:Cancel()
    end
    CDC.Counter:ApplyOptions()
    CDC.Settings:Refresh()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterAllEvents()
    loadDatabase()
    CDC.Counter:Create()
    CDC.Fire:Create()
    CDC.Settings:Initialize()
    CDC.DeathTracker:Initialize()
    CDC.Announcer:Initialize()
    CDC.Counter:ApplyOptions()
end)
