-- Minimal headless World of Warcraft API stub for CDC tests (Lua 5.1).
-- It only lets the addon files load and register data. It does NOT emulate
-- the game: nothing here proves in-game behaviour.

local function mock(name)
    local m = {}
    return setmetatable(m, {
        __index = function(t, k)
            local child = mock((name or "?") .. "." .. tostring(k))
            rawset(t, k, child)
            return child
        end,
        __call = function() return nil end,
        __tostring = function() return "mock<" .. tostring(name) .. ">" end,
    })
end

STUB_CALLS = { PlaySoundFile = {}, PlaySound = {}, slash = {} }

STUB_FRAMES = {}

-- Deliver events only to frames that registered them.
function STUB_FIRE(event, ...)
    for _, f in ipairs(STUB_FRAMES) do
        local fn = rawget(f, "scripts") and f.scripts.OnEvent
        if fn and f.events[event] then fn(f, event, ...) end
    end
end
local function newFrame(kind, fname)
    local f = mock("frame:" .. tostring(fname))
    rawset(f, "scripts", {})
    rawset(f, "events", {})
    rawset(f, "SetScript", function(self, ev, fn) self.scripts[ev] = fn end)
    rawset(f, "GetScript", function(self, ev) return self.scripts[ev] end)
    rawset(f, "HookScript", function(self, ev, fn) self.scripts[ev] = fn end)
    rawset(f, "RegisterEvent", function(self, event) self.events[event] = true end)
    rawset(f, "UnregisterEvent", function(self, event) self.events[event] = nil end)
    rawset(f, "UnregisterAllEvents", function(self) self.events = {} end)
    rawset(f, "IsShown", function() return false end)
    rawset(f, "GetWidth", function() return 100 end)
    rawset(f, "GetHeight", function() return 100 end)
    rawset(f, "GetText", function() return "" end)
    rawset(f, "GetNumPoints", function() return 0 end)
    rawset(f, "GetValue", function() return 0 end)
    rawset(f, "SetThumbTexture", function(self, texture) self.thumbTexture = texture end)
    rawset(f, "GetThumbTexture", function(self) return self.thumbTexture end)
    rawset(f, "GetChecked", function() return false end)
    rawset(f, "GetVerticalScroll", function() return 0 end)
    rawset(f, "GetStringWidth", function() return 10 end)
    rawset(f, "GetLeft", function() return 0 end)
    rawset(f, "GetTop", function() return 0 end)
    rawset(f, "GetEffectiveScale", function() return 1 end)
    rawset(f, "GetScale", function() return 1 end)
    rawset(f, "GetAlpha", function() return 1 end)
    rawset(f, "GetName", function() return fname end)
    rawset(f, "GetFrameLevel", function() return 1 end)
    rawset(f, "CreateTexture", function() return newFrame("Texture") end)
    rawset(f, "CreateFontString", function() return newFrame("FontString") end)
    rawset(f, "CreateAnimationGroup", function() return newFrame("AnimationGroup") end)
    rawset(f, "CreateAnimation", function() return newFrame("Animation") end)
    if fname then _G[fname] = f end
    STUB_FRAMES[#STUB_FRAMES + 1] = f
    return f
end

CreateFrame = function(kind, fname) return newFrame(kind, fname) end
UIParent = newFrame("Frame", "UIParent")
WorldFrame = newFrame("Frame", "WorldFrame")
Minimap = newFrame("Frame", "Minimap")
GameTooltip = newFrame("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) STUB_CHAT = (STUB_CHAT or "") .. tostring(msg) .. "\n" end }
SlashCmdList = {}
StaticPopupDialogs = {}
StaticPopup_Show = function() end
StaticPopup_Hide = function() end
Settings = nil
InterfaceOptions_AddCategory = function() end
UISpecialFrames = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"

GetTime = function() return 0 end
time = os.time
date = os.date
GetBuildInfo = function() return "1.0.0", "00000", "Jan 1 2026", 16001 end
UnitName = function() return "Tester", nil end
UnitGUID = function() return "Player-0-00000000" end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitLevel = function() return 60 end
UnitIsDeadOrGhost = function() return false end
UnitIsDead = function() return false end
UnitIsGhost = function() return false end
UnitExists = function() return true end
UnitAffectingCombat = function() return false end
InCombatLockdown = function() return false end
IsInGroup = function() return false end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
GetNumSubgroupMembers = function() return 0 end
UnitIsConnected = function() return true end
UnitIsUnit = function(a, b) return a == b end
UnitIsFeignDeath = function() return false end
IsPlayerInWorld = function() return true end
IsInInstance = function() return false, "none" end
GetRealmName = function() return "Forever" end
GetCVar = function() return "1" end
GetCVarBool = function() return true end
SetCVar = function() end
GetLocale = function() return "enUS" end
GetScreenWidth = function() return 1920 end
GetScreenHeight = function() return 1080 end
GetCursorPosition = function() return 0, 0 end
IsShiftKeyDown = function() return false end
IsControlKeyDown = function() return false end
IsAltKeyDown = function() return false end
PlaySoundFile = function(path, channel) table.insert(STUB_CALLS.PlaySoundFile, { path, channel }); return true, 1 end
PlaySound = function(kit, channel) table.insert(STUB_CALLS.PlaySound, { kit, channel }); return true, 1 end
StopSound = function() end
C_Timer = { After = function() end, NewTimer = function() return { Cancel = function() end } end,
            NewTicker = function() return { Cancel = function() end } end }
C_AddOns = { IsAddOnLoaded = function() return false end, GetAddOnMetadata = function() return nil end,
             GetNumAddOns = function() return 0 end, GetAddOnInfo = function() return nil end }
IsAddOnLoaded = C_AddOns.IsAddOnLoaded
GetAddOnMetadata = C_AddOns.GetAddOnMetadata
LibStub = nil
hooksecurefunc = function() end
securecall = function(fn, ...) return fn(...) end
strtrim = function(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end
strsplit = function(sep, s, n)
    local out, i = {}, 1
    for piece in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[i] = piece; i = i + 1 end
    return unpack(out)
end
strlower, strupper, strfind, strsub, strlen, format = string.lower, string.upper, string.find, string.sub, string.len, string.format
tinsert, tremove, wipe = table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end; return t end
floor, ceil, abs, min, max, random = math.floor, math.ceil, math.abs, math.min, math.max, math.random
sort = table.sort

-- Anything else the addon touches becomes a harmless mock.
setmetatable(_G, { __index = function(t, k)
    if type(k) == "string" and k:match("^[A-Z_][A-Z0-9_]*$") then return nil end -- constants
    STUB_MISSING = STUB_MISSING or {}
    STUB_MISSING[k] = true
    return nil
end })
