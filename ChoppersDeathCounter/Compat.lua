local addonName, CDC = ...

-- Compatibility framework for Keepers War Command. See KWC_COMPATIBILITY.md.
-- CDC never depends on KWC, sends no addon messages and never writes KWC data.
-- Coordination (death events and audio claims) is dormant until ACTIVE is true.
local C = { API_VERSION = 2, ACTIVE = false, KWC_ADDON = "KeepersWarCommand", KWC_CONTRACT = 1 }
CDC.Compat = C

local listeners, claims = {}, {}
local CLAIM_SECONDS = 5

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function key(value)
    return not secret(value) and type(value) == "string" and value ~= "" and #value <= 64
end

-- "absent", "disabled", "not_loaded", "incompatible" or "available". Read only.
function C:KWCStatus()
    local ok, status = pcall(function()
        local api = C_AddOns
        local isLoaded = (api and api.IsAddOnLoaded) or IsAddOnLoaded
        if not (isLoaded and isLoaded(self.KWC_ADDON)) then
            local info = (api and api.GetAddOnInfo) or GetAddOnInfo
            if not info then return "absent" end
            local name, _, _, loadable, reason = info(self.KWC_ADDON)
            if not name or reason == "MISSING" then return "absent" end
            if reason == "DISABLED" then return "disabled" end
            return "not_loaded"
        end
        local kwc = _G.KWC
        if type(kwc) ~= "table" or kwc.integrationVersion ~= self.KWC_CONTRACT then return "incompatible" end
        return "available"
    end)
    return ok and status or "absent"
end

function C:AudioClaimed(guid)
    if not self.ACTIVE or not key(guid) then return false end
    local untilTime = claims[guid]
    return untilTime ~= nil and GetTime() < untilTime
end

function C:DeathAnnounced(guid, name, isSelf, audioPlayed)
    if not self.ACTIVE or not next(listeners) then return end
    if not key(guid) then return end
    for _, callback in pairs(listeners) do
        -- Each listener gets its own copy; its errors never reach the announcer.
        pcall(callback, "DEATH_ANNOUNCED", {
            guid = guid,
            name = (not secret(name) and type(name) == "string") and name or nil,
            isSelf = isSelf == true,
            audioPlayed = audioPlayed == true,
            time = GetTime(),
        })
    end
end

-- Public surface. Every call is safe with bad arguments and before login finishes.
local API = { apiVersion = C.API_VERSION }

function API.GetInfo()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, version = pcall(function() return get and get(addonName, "Version") end)
    return {
        apiVersion = C.API_VERSION,
        version = ok and version or nil,
        ready = CDC.db ~= nil,
        coordinationActive = C.ACTIVE == true,
    }
end

-- page: "counter" (default), "announcer" or "library". Returns true when shown.
function API.OpenSettings(page)
    if not CDC.db then return false end
    if page ~= "announcer" and page ~= "library" then page = "counter" end
    local ok = pcall(function()
        if page == "library" then
            CDC.Settings:ShowPage("announcer")
            CDC.Announcer:ShowSubPage("library")
        else
            CDC.Settings:ShowPage(page)
        end
    end)
    return ok
end

function API.RegisterListener(owner, callback)
    if not C.ACTIVE then return false, "dormant" end
    if not key(owner) or type(callback) ~= "function" then return false, "invalid" end
    listeners[owner] = callback
    return true
end

function API.UnregisterListener(owner)
    if key(owner) then listeners[owner] = nil end
end

-- A companion about to play its own death sound for guid asks CDC to stay quiet.
function API.ClaimDeathAudio(owner, guid)
    if not C.ACTIVE then return false, "dormant" end
    if not key(owner) or not key(guid) then return false, "invalid" end
    local now = GetTime()
    for other, untilTime in pairs(claims) do if untilTime <= now then claims[other] = nil end end
    claims[guid] = now + CLAIM_SECONDS
    return true
end

-- Whether CDC's settings would produce death audio at all. A companion can use
-- this to decide which addon should make the sound. It never changes the companion.
function API.WantsDeathAudio()
    local db = CDC.db
    if not (C.ACTIVE and db and db.announce and db.annAudio) then return false end
    local announcer = CDC.Announcer
    local group = IsInRaid() and "raid" or "party"
    for _, trigger in ipairs({ "personal", group }) do
        if announcer:IsTriggerEnabled(trigger) and #announcer:Pool(trigger, true) > 0 then return true end
    end
    return false
end

-- Sound catalog (version 2). Read only and always available. Ids are stable:
-- native files and custom sounds keep their ids across updates, shared media ids are
-- "lsm_" plus the lowercased name, and an entry whose provider is not loaded is absent.
local function publicSound(sound)
    return { id = sound.id, name = sound.name, category = sound.category, provider = sound.provider,
        categoryName = CDC.Sounds.categoryName[sound.category], playable = true }
end

function API.ListProviders()
    local result = {}
    if CDC.Sounds then
        for _, p in ipairs(CDC.Sounds:ActiveProviders()) do result[#result + 1] = { id = p.id, name = p.name } end
    end
    return result
end

function API.ListCategories()
    local result = {}
    if CDC.Sounds then
        for _, c in ipairs(CDC.Sounds.CATEGORIES) do
            local count = #CDC.Sounds:Filter(c.id, "")
            if count > 0 then result[#result + 1] = { id = c.id, name = c.name, count = count } end
        end
    end
    return result
end

-- filter: { category = id or "all", provider = id or "all", search = text, favoritesOnly = bool }. Returns copies.
function API.EnumerateSounds(filter)
    local result = {}
    if not (CDC.Sounds and CDC.db) then return result end
    filter = type(filter) == "table" and filter or {}
    local category = type(filter.category) == "string" and filter.category or "all"
    if filter.favoritesOnly == true then category = "favorites" end
    local provider = type(filter.provider) == "string" and filter.provider or "all"
    for _, sound in ipairs(CDC.Sounds:Filter(category, filter.search, CDC.db.favorites, provider)) do
        result[#result + 1] = publicSound(sound)
    end
    return result
end

function API.GetSound(id)
    local sound = CDC.Sounds and type(id) == "string" and CDC.Sounds.byId[id]
    return sound and publicSound(sound) or nil
end

function API.IsAvailable(id)
    return CDC.Sounds ~= nil and type(id) == "string" and CDC.Sounds.byId[id] ~= nil
end

-- Plays one sound for the player to hear, e.g. a preview button in a companion's own options.
function API.Preview(id, channel)
    local sound = CDC.Sounds and type(id) == "string" and CDC.Sounds.byId[id]
    if not sound or not CDC.db then return false, "unknown" end
    if channel ~= "SFX" then channel = CDC.db.annChannel end
    local status = CDC.Announcer:PlayControlled(sound, channel, "companionHandle")
    return status == "accepted" or status == "unconfirmed", status
end

-- Per-alert assignments (dormant). A companion stores which sound an alert of its own should use.
-- The alert key is the companion's; CDC only stores and plays what it is told.
local function alertKey(key)
    return not secret(key) and type(key) == "string" and #key <= 40 and key:find("^[%w_.:-]+$") ~= nil
end

function API.GetAssignment(key)
    if not (CDC.db and alertKey(key)) then return nil end
    return CDC.db.assignments[key]
end

function API.SetAssignment(key, id)
    if not C.ACTIVE then return false, "dormant" end
    if not (CDC.db and alertKey(key)) then return false, "invalid" end
    if id ~= nil and not (type(id) == "string" and (id == "silent" or CDC.Sounds.byId[id])) then return false, "unknown" end
    local count = 0
    for _ in pairs(CDC.db.assignments) do count = count + 1 end
    if id ~= nil and CDC.db.assignments[key] == nil and count >= 50 then return false, "full" end
    CDC.db.assignments[key] = id
    return true
end

-- Plays the sound assigned to key, unless CDC's own death audio already covers it.
function API.PlayAssignment(key, channel)
    if not C.ACTIVE then return false, "dormant" end
    local id = API.GetAssignment(key)
    if not id or id == "silent" then return false, "none" end
    return API.Preview(id, channel)
end

-- The one global this addon exports.
if _G.ChoppersDeathCounterAPI == nil then
    _G.ChoppersDeathCounterAPI = API
end
