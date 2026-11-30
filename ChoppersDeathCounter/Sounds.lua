local addonName, CDC = ...

-- Sound registry. Every sound is listed in a manifest file because addons cannot
-- read folders at runtime. Bad or duplicate entries are skipped, never raised.
local S = { list = {}, byId = {}, rejected = 0, version = 0 }
CDC.Sounds = S

S.ROOT = "Interface\\AddOns\\" .. addonName .. "\\Sounds\\"

S.CATEGORIES = {
    { id = "original", name = "Original DeathAnnouncer" },
    { id = "warcraft", name = "Warcraft" },
    { id = "videogames", name = "Video Games" },
    { id = "southpark", name = "South Park" },
    { id = "comedy", name = "Comedy" },
    { id = "memes", name = "Memes" },
    { id = "screams", name = "Death Screams" },
    { id = "gameover", name = "Game Over" },
    { id = "announcers", name = "Announcers & Voices" },
    { id = "retro", name = "Retro Arcade" },
    { id = "horror", name = "Horror" },
    { id = "fantasy", name = "Fantasy" },
    { id = "military", name = "Military" },
    { id = "animals", name = "Animals" },
    { id = "external", name = "Other Addons" },
    { id = "custom", name = "Custom" },
}

S.categoryName = {}
for _, category in ipairs(S.CATEGORIES) do S.categoryName[category.id] = category.name end

-- A path below Interface\\AddOns that names an audio file. Never a drive, a parent folder or markup.
function S.SafeInstalledPath(path)
    if type(path) ~= "string" or #path > 150 or #path < 5 then return nil end
    path = path:gsub("/", "\\")
    if path:find("..", 1, true) or path:find("^\\") or path:find(":", 1, true) or path:find("[%c|]") then return nil end
    if not path:find("\\", 1, true) then return nil end
    local lower = path:lower()
    if not (lower:find("%.mp3$") or lower:find("%.ogg$") or lower:find("%.wav$")) then return nil end
    return path
end

-- Accepts a path below the Sounds folder only.
local function safeFile(file)
    if type(file) ~= "string" or #file > 120 then return nil end
    file = file:gsub("/", "\\")
    if file:find("..", 1, true) or file:find("^\\") or file:find(":", 1, true) or file:find("[%c|]") then return nil end
    local lower = file:lower()
    if not (lower:find("%.mp3$") or lower:find("%.ogg$")) then return nil end
    return file
end

function S:Register(entry)
    if type(entry) ~= "table" then self.rejected = self.rejected + 1 return false end
    local id, name = entry.id, entry.name
    local file = entry.file ~= nil and safeFile(entry.file) or nil
    local direct = entry.path ~= nil and S.SafeInstalledPath(entry.path) or nil
    if direct then file = nil end
    local kit = type(entry.kit) == "number" and entry.kit > 0 and entry.kit % 1 == 0 and entry.kit or nil
    if type(id) ~= "string" or not id:find("^[a-z0-9_]+$") or id == "random" or id == "silent" or self.byId[id]
        or type(name) ~= "string" or name == "" or not (file or kit or direct or entry.lsm) then
        self.rejected = self.rejected + 1
        return false
    end
    local category = self.categoryName[entry.category] and entry.category or "custom"
    local provider = entry.provider
    if provider ~= "wow" and provider ~= "external" and provider ~= "lsm" and provider ~= "bigwigs" and provider ~= "dbm" then
        provider = (not file and kit) and "wow" or (entry.category == "custom" and "custom" or "cdc")
    end
    local sound = {
        provider = provider,
        dynamic = entry.dynamic == true or nil,
        lsm = type(entry.lsm) == "string" and entry.lsm or nil,
        id = id,
        name = name:sub(1, 60):gsub("%c", " "):gsub("|", "||"),
        category = category,
        file = direct and ("Interface\\AddOns\\" .. direct) or (file and (self.ROOT .. file)) or nil,
        kit = not file and not direct and kit or nil,
    }
    self.byId[id] = sound
    self.list[#self.list + 1] = sound
    return true
end

-- Compact form used by the shipped manifests: { id, display name, file }.
function S:AddCategory(category, rows)
    for _, row in ipairs(rows) do
        self:Register({ id = row[1], name = row[2], file = row[3], category = category })
    end
end

-- Registers the user's CustomSounds.lua entries: { name=, file=, category= }.
function S:RegisterCustom(entries)
    if self.customDone or type(entries) ~= "table" then return end
    self.customDone = true
    for _, entry in ipairs(entries) do
        if type(entry) == "table" and type(entry.file) == "string" then
            local file = entry.file:gsub("/", "\\")
            local stem = file:lower():gsub("%.%w%w%w$", ""):gsub("[^a-z0-9]+", "_")
            self:Register({
                id = "custom_" .. stem,
                name = type(entry.name) == "string" and entry.name or file,
                file = "custom\\" .. file,
                category = entry.category or "custom",
            })
        else
            self.rejected = self.rejected + 1
        end
    end
end

function S:Default()
    return self.byId.legacy_death or self.byId.rpg_death_01 or self.list[1]
end

-- filter: a category id, "all" or "favorites". search: plain text, case-insensitive.
function S:Filter(filter, search, favorites, provider)
    local needle = type(search) == "string" and search:lower():match("^%s*(.-)%s*$") or ""
    local result = {}
    for _, sound in ipairs(self.list) do
        local inFilter
        if filter == "all" then inFilter = true
        elseif filter == "favorites" then inFilter = favorites and favorites[sound.id] == true
        else inFilter = sound.category == filter end
        if provider and provider ~= "all" and sound.provider ~= provider then inFilter = false end
        if inFilter and (needle == "" or sound.name:lower():find(needle, 1, true)) then
            result[#result + 1] = sound
        end
    end
    return result
end

S.BUILD = "1.3.3 build 6"
S.CVARS = { "Sound_EnableAllSound", "Sound_MasterVolume", "Sound_EnableSFX", "Sound_SFXVolume",
    "Sound_EnableSoundWhenGameIsInBG" }

function S:CVar(name)
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(get) ~= "function" then return nil end
    local ok, value = pcall(get, name)
    if ok then return value end
end

-- A game setting that is certain to silence the channel, or nil.
function S:Blocker(channel)
    if self:CVar("Sound_EnableAllSound") == "0" then
        return "Game sound is turned off in the game's audio options."
    end
    if tonumber(self:CVar("Sound_MasterVolume")) == 0 then return "The game's Master volume is zero." end
    if channel == "SFX" then
        if self:CVar("Sound_EnableSFX") == "0" then
            return "Sound Effects are turned off in the game, so the SFX channel is silent. Set CDC's channel to Master."
        end
        if tonumber(self:CVar("Sound_SFXVolume")) == 0 then
            return "The game's Effects volume is zero. Set CDC's channel to Master."
        end
    end
end

-- Calls the client and reports what it said. Clients differ in what they return, so
-- only an explicit false counts as refused; no value at all is "unconfirmed".
--   "accepted", "unconfirmed", "refused" or "error", then the handle and raw returns.
function S:Play(sound, channel)
    local api, target
    if sound.lsm then
        -- Resolved when played, so a pack that loads late or is removed is handled.
        local lsm = S:LSM()
        local ok, value = pcall(function() return lsm and lsm:Fetch("sound", sound.lsm, true) end)
        if not ok or value == nil then return "error", nil, { n = 2, false, "shared media entry is not available" } end
        if type(value) == "number" then api, target = PlaySound, value else api, target = PlaySoundFile, value end
        if type(target) ~= "number" and type(target) ~= "string" then return "error", nil, { n = 2, false, "bad shared media value" } end
    elseif sound.file then api, target = PlaySoundFile, sound.file else api, target = PlaySound, sound.kit end
    if type(api) ~= "function" then return "error", nil, { n = 2, false, "playback function is missing" } end
    local function pack(...) return { n = select("#", ...), ... } end
    local raw = pack(pcall(api, target, channel))
    local ok, played, handle = raw[1], raw[2], raw[3]
    if not ok then return "error", nil, raw end
    if played == false then return "refused", nil, raw end
    if type(handle) ~= "number" then handle = nil end
    if played or handle then return "accepted", handle, raw end
    return "unconfirmed", nil, raw
end

-- Providers -------------------------------------------------------------------
S.PROVIDERS = {
    { id = "cdc", name = "CDC Library" },
    { id = "custom", name = "My Custom Sounds" },
    { id = "wow", name = "Game Client" },
    { id = "external", name = "Installed Addons" },
    { id = "bigwigs", name = "BigWigs" },
    { id = "dbm", name = "Deadly Boss Mods" },
    { id = "lsm", name = "SharedMedia" },
}
S.providerName = {}
for _, p in ipairs(S.PROVIDERS) do S.providerName[p.id] = p.name end

function S:AddonLoaded(name)
    local ok, loaded = pcall(function()
        local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
        return f and f(name)
    end)
    return ok and loaded and true or false
end

function S:LSM()
    local ok, lib = pcall(function() return _G.LibStub and _G.LibStub("LibSharedMedia-3.0", true) end)
    return ok and lib or nil
end

local function stem(text)
    return (text:lower():gsub("[^a-z0-9]+", "_"):gsub("^_+", ""):gsub("_+$", ""))
end

-- Providers that can appear or disappear while the game runs. Safe to call at any time.
local subscribedLSM
function S:Refresh()
    for id, sound in pairs(self.byId) do if sound.dynamic then self.byId[id] = nil end end
    local kept = {}
    for _, sound in ipairs(self.list) do if not sound.dynamic then kept[#kept + 1] = sound end end
    self.list = kept
    local loaded = {}
    local function external(row)
        local id, name, addon, path = row[1], row[2], row[3], row[4]
        if type(addon) ~= "string" or type(id) ~= "string" then self.rejected = self.rejected + 1 return end
        if loaded[addon] == nil then loaded[addon] = self:AddonLoaded(addon) end
        if loaded[addon] then
            self:Register({ id = id, name = name, path = path, category = row[5] or "external", provider = "external", dynamic = true })
        end
    end
    if type(CDC.ExternalAudio) == "table" then
        for _, row in ipairs(CDC.ExternalAudio) do if type(row) == "table" then external(row) end end
    end
    -- User manifest: { name =, addon =, path =, category = } below Interface\\AddOns.
    if type(CDC.ExternalSounds) == "table" then
        for _, row in ipairs(CDC.ExternalSounds) do
            if type(row) == "table" and type(row.name) == "string" and type(row.addon) == "string" then
                external({ "user_" .. stem(row.addon .. "_" .. row.name), row.name, row.addon, row.path, row.category })
            else
                self.rejected = self.rejected + 1
            end
        end
    end
    local lsm = self:LSM()
    if lsm then
        if lsm ~= subscribedLSM and type(lsm.RegisterCallback) == "function" then
            local ok = pcall(lsm.RegisterCallback, self, "LibSharedMedia_Registered", function(_, mediaType)
                if mediaType == "sound" then self:ScheduleRefresh() end
            end)
            if ok then subscribedLSM = lsm end
        end
        local ok, names = pcall(function() return lsm:List("sound") end)
        if ok and type(names) == "table" then
            local sorted = {}
            for _, name in ipairs(names) do
                if type(name) == "string" and name ~= "None" and name ~= "" and #name <= 80 and not (issecretvalue and issecretvalue(name)) then
                    sorted[#sorted + 1] = name
                end
            end
            table.sort(sorted)
            for _, name in ipairs(sorted) do
                local provider = name:find("^BigWigs") and "bigwigs" or (name:find("^DBM") and "dbm") or "lsm"
                local id, n = "lsm_" .. stem(name):sub(1, 70), 1
                while self.byId[id] do n = n + 1; id = "lsm_" .. stem(name):sub(1, 66) .. "_" .. n end
                self:Register({ id = id, name = name, lsm = name, category = "external", provider = provider, dynamic = true })
            end
        end
    end
    self.version = self.version + 1
    if CDC.Announcer and CDC.Announcer.RefreshLibrary then pcall(CDC.Announcer.RefreshLibrary, CDC.Announcer) end
end

-- Providers that currently have at least one sound, in display order.
function S:ActiveProviders()
    local present, result = {}, {}
    for _, sound in ipairs(self.list) do present[sound.provider] = true end
    for _, p in ipairs(self.PROVIDERS) do if present[p.id] then result[#result + 1] = p end end
    return result
end

local pending
function S:ScheduleRefresh()
    -- A timer that never fires must not block refreshes for the rest of the session.
    if pending and GetTime() - pending < 5 then return end
    pending = GetTime()
    local function run() pending = nil; S:Refresh() end
    if C_Timer and C_Timer.After then C_Timer.After(1, run) else run() end
end

function S:Initialize()
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function() S:ScheduleRefresh() end)
    self:Refresh()
end
