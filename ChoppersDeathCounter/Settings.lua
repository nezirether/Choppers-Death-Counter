local _, CDC = ...
local settings = {}
CDC.Settings = settings

local RESET_DIALOG = "CHOPPERS_DEATH_COUNTER_RESET"

local function setDisplayName(value)
    local name = CDC.NormalizeName(value)
    if not name then
        CDC.Print("Display names can use up to " .. CDC.NAME_LIMIT .. " characters.")
        return
    end
    CDC.SetOption("displayName", name)
end

local function buttonTexture(button, filename)
    return CDC.Texture(button, "ARTWORK", filename)
end

local function makeCheck(panel, key, title, row)
    local check = CreateFrame("CheckButton", nil, panel)
    check:SetSize(22, 22)
    check:SetPoint("TOPLEFT", panel, "TOPLEFT", 77, -68 - row * 27)
    check:SetHitRectInsets(0, -132, 0, 0)
    check:SetNormalTexture(buttonTexture(check, "Box"))
    check:SetCheckedTexture(buttonTexture(check, "Checked"))
    check:SetHighlightTexture(buttonTexture(check, "Box"), "ADD")
    local label = CDC.Label(check, 14, title)
    label:SetPoint("LEFT", check, "RIGHT", 8, 0)
    check:SetScript("OnClick", function(self)
        CDC.SetOption(key, self:GetChecked())
    end)
    return check
end

local function makeSlider(panel, key, title, row, low, high)
    local slider = CreateFrame("Slider", nil, panel)
    slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 259, -94 - row * 59)
    slider:SetSize(166, 21)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(0.05)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)

    local track = CDC.Texture(slider, "BACKGROUND", "Track")
    track:SetPoint("LEFT")
    track:SetSize(166, 12)
    local fill = CDC.Texture(slider, "ARTWORK", "Fill")
    fill:SetPoint("LEFT", track, "LEFT", 4, 0)
    fill:SetHeight(6)
    slider:SetThumbTexture(CDC.Texture(slider, "OVERLAY", "Thumb"))
    slider:GetThumbTexture():SetSize(13, 24)

    local label = CDC.Label(slider, 14, title)
    label:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 2)
    local valueLabel = CDC.Label(slider, 13, "")
    valueLabel:SetPoint("LEFT", slider, "RIGHT", 8, 0)
    slider:SetScript("OnValueChanged", function(_, value)
        local fraction = (value - low) / (high - low)
        fill:SetWidth(math.max(1, fraction * 157))
        fill:SetShown(fraction > 0)
        valueLabel:SetText(string.format("%.2f", value))
        if not settings.refreshing then CDC.SetOption(key, value) end
    end)
    return slider
end

function settings:Create()
    local panel = CreateFrame("Frame", "ChoppersDeathCounterSettings", UIParent)
    panel:SetSize(530, 570)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:Hide()
    table.insert(UISpecialFrames, panel:GetName())
    self.panel = panel

    local background = CDC.Texture(panel, "BACKGROUND", "UnifiedSettings")
    background:SetAllPoints(panel)
    local heading = CDC.Label(panel, 16, "CHOPPER'S DEATH COUNTER")
    heading:SetPoint("TOP", panel, "TOP", 0, -34)
    local close = CreateFrame("Button", nil, panel)
    close:SetSize(23, 23)
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -40, -29)
    local cross = CDC.Label(close, 18, "×")
    cross:SetPoint("CENTER")
    close:SetScript("OnEnter", function() cross:SetTextColor(1, 0.57, 0.20) end)
    close:SetScript("OnLeave", function() cross:SetTextColor(1, 0.88, 0.69) end)
    close:SetScript("OnClick", function() panel:Hide() end)

    local counter = CreateFrame("Frame", nil, panel)
    counter:SetSize(530, 280)
    counter:SetPoint("TOP", panel, "TOP", 0, -94)
    self.counterPage = counter
    local divider = counter:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.63, 0.39, 0.15, 0.6)
    divider:SetPoint("TOPLEFT", counter, "TOPLEFT", 238, -71)
    divider:SetSize(1, 119)

    self.checks = {
        shown = makeCheck(counter, "shown", "Show counter", 0),
        locked = makeCheck(counter, "locked", "Lock position", 1),
        title = makeCheck(counter, "title", "Show title", 2),
        minimal = makeCheck(counter, "minimal", "Minimal HUD", 3),
        sound = makeCheck(counter, "sound", "Play sound", 4),
    }
    self.sliders = {
        scale = makeSlider(counter, "scale", "Scale", 0, CDC.SCALE_MIN, CDC.SCALE_MAX),
        intensity = makeSlider(counter, "intensity", "Fire intensity", 1, CDC.FIRE_MIN, CDC.FIRE_MAX),
    }

    local nameLabel = CDC.Label(counter, 13, "Display name (Enter to save)")
    nameLabel:SetPoint("TOPLEFT", counter, "TOPLEFT", 77, -207)
    local nameBox = CreateFrame("EditBox", nil, counter, "InputBoxTemplate")
    nameBox:SetSize(157, 22)
    nameBox:SetPoint("TOPLEFT", counter, "TOPLEFT", 82, -223)
    nameBox:SetAutoFocus(false)
    nameBox:SetMaxLetters(CDC.NAME_LIMIT)
    nameBox:SetScript("OnEnterPressed", function(self)
        setDisplayName(self:GetText())
        self:SetText(CDC.db.displayName)
        self:ClearFocus()
    end)
    nameBox:SetScript("OnEscapePressed", function(self)
        self:SetText(CDC.db.displayName)
        self:ClearFocus()
    end)
    counter:SetScript("OnShow", function() nameBox:SetText(CDC.db.displayName) end)
    self.nameBox = nameBox

    local test = CreateFrame("Button", nil, counter)
    test:SetSize(162, 29)
    test:SetPoint("TOPLEFT", counter, "TOPLEFT", 273, -211)
    test:SetNormalTexture(buttonTexture(test, "Test"))
    test:SetHighlightTexture(buttonTexture(test, "Test"), "ADD")
    test:SetScript("OnClick", function() CDC.Fire:Test() end)

    local announcer = CreateFrame("Frame", nil, panel)
    announcer:SetSize(440, 450)
    announcer:SetPoint("TOP", panel, "TOP", 0, -94)
    self.announcerPage = announcer
    CDC.Announcer:CreateSettings(announcer)
    local function tab(text, x, page)
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(175, 25)
        b:SetPoint("TOP", panel, "TOP", x, -72)
        b:SetText(text)
        b:SetScript("OnClick", function() settings:ShowPage(page) end)
        return b
    end
    self.counterTab = tab("Death Counter", -92, "counter")
    self.announcerTab = tab("Death Announcer", 92, "announcer")
    self:SelectPage("counter")
    self:Refresh()
end

function settings:Refresh()
    if not self.panel then return end
    self.refreshing = true
    if not self.nameBox:HasFocus() then self.nameBox:SetText(CDC.db.displayName) end
    for key, check in pairs(self.checks) do check:SetChecked(CDC.db[key]) end
    for key, slider in pairs(self.sliders) do
        local value = CDC.db[key]
        slider:SetValue(value)
        slider:GetScript("OnValueChanged")(slider, value)
    end
    self.refreshing = false
end

function settings:SelectPage(page)
    self.activePage = page
    self.counterPage:SetShown(page == "counter")
    self.announcerPage:SetShown(page == "announcer")
    if page == "counter" then
        self.counterTab:Disable(); self.announcerTab:Enable()
    else
        self.counterTab:Enable(); self.announcerTab:Disable()
    end
    self:Refresh()
end

function settings:ShowPage(page)
    if not self.panel then self:Create() end
    self:SelectPage(page)
    self.panel:Show()
end

function settings:Toggle()
    if self.panel and self.panel:IsShown() then self.panel:Hide()
    else self:ShowPage("counter") end
end

local function setTotal(total, animate)
    CDC.CorrectTotal(total, animate)
    CDC.Print("Total deaths: " .. CDC.db.total)
end

local function help()
    CDC.Print("/cdc opens settings. /cdc announcer, /cdc sounds, /cdc sounddiag, /cdc voice, /cdc stop. /cdc name <display name>, show, hide, lock, unlock, test, add, undo, set <total>, reset, help.")
end

local commands = {
    [""] = function() settings:Toggle() end,
    announcer = function() CDC.Announcer:ToggleSettings() end,
    voice = function() CDC.Announcer:Preview() end,
    stop = function() CDC.Announcer:Stop() end,
    sounddiag = function(argument) CDC.Announcer:Diagnose(argument:lower()) end,
    sounds = function() settings:ShowPage("announcer"); CDC.Announcer:ShowSubPage("library") end,
    show = function() CDC.SetOption("shown", true) end,
    hide = function() CDC.SetOption("shown", false) end,
    lock = function()
        CDC.SetOption("locked", true)
        CDC.Print("Position locked.")
    end,
    unlock = function()
        CDC.SetOption("locked", false)
        CDC.Print("Drag the counter to move it.")
    end,
    test = function() CDC.Fire:Test() end,
    name = setDisplayName,
    add = function() setTotal(CDC.db.total + 1, true) end,
    undo = function() setTotal(CDC.db.total - 1, false) end,
    set = function(argument)
        local total = argument:match("^%d+$") and tonumber(argument)
        if not total or total > CDC.MAX_TOTAL then
            CDC.Print("Use /cdc set <whole number from 0 to " .. CDC.MAX_TOTAL .. ">.")
            return
        end
        setTotal(total, false)
    end,
    reset = function() StaticPopup_Show(RESET_DIALOG) end,
    help = help,
}

function settings:Initialize()
    StaticPopupDialogs[RESET_DIALOG] = {
        text = "Reset the death counter to zero for this character?",
        button1 = "Reset",
        button2 = CANCEL,
        OnAccept = function() setTotal(0, false) end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    SLASH_CHOPPERSDEATHCOUNTER1 = "/cdc"
    SlashCmdList.CHOPPERSDEATHCOUNTER = function(input)
        local command, argument = input:match("^%s*(%S*)%s*(.-)%s*$")
        command = command:lower()
        local action = commands[command]
        if action and (argument == "" or command == "set" or command == "name" or command == "sounddiag") then
            action(argument)
        else
            help()
        end
    end
end
