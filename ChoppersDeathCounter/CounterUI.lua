local addonName, CDC = ...
local counter = {}
CDC.Counter = counter

CDC.ART = "Interface\\AddOns\\" .. addonName .. "\\Textures\\"
local DISPLAY_FONT = "Fonts\\FRIZQT__.TTF"

function CDC.Texture(parent, layer, filename, sublevel)
    local texture = parent:CreateTexture(nil, layer, nil, sublevel)
    texture:SetTexture(CDC.ART .. filename .. ".tga")
    return texture
end

function CDC.Label(parent, size, text)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(DISPLAY_FONT, size, "OUTLINE")
    label:SetTextColor(1, 0.88, 0.69)
    label:SetShadowColor(0.08, 0.02, 0, 1)
    label:SetShadowOffset(0, -2)
    label:SetText(text)
    return label
end

function counter:Create()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("MEDIUM")
    frame:SetMovable(true)
    -- Keep the normalized center offset under addon control.
    frame:SetDontSavePosition(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        if not CDC.db.locked then
            frame:StartMoving()
            self.dragging = true
        end
    end)
    frame:SetScript("OnDragStop", function() self:FinishDrag() end)
    frame:SetScript("OnHide", function() self:FinishDrag() end)
    self.frame = frame

    local body = CreateFrame("Frame", nil, frame)
    body:SetAllPoints(frame)
    self.body = body

    self.iron = CDC.Texture(body, "BACKGROUND", "Iron")
    self.iron:SetAllPoints(body)

    self.underline = CDC.Texture(body, "ARTWORK", "Seam")
    self.underline:SetSize(136, 20)
    self.underline:SetPoint("BOTTOM", body, "BOTTOM", 0, 2)
    self.underline:SetBlendMode("ADD")

    self.idle = CDC.Texture(body, "ARTWORK", "Seam", 1)
    self.idle:SetSize(184, 26)
    self.idle:SetPoint("BOTTOM", body, "BOTTOM", 0, 13)
    self.idle:SetAlpha(0.34)
    self.idle:SetBlendMode("ADD")

    self.title = CDC.Label(body, 15, "")
    self.title:SetPoint("TOP", body, "TOP", 0, -49)
    self.title:SetWidth(161)
    self.title:SetWordWrap(false)

    self.digits = CDC.Label(body, 58, "")
    self:SetTotal(CDC.db.total)
end

function counter:SetTotal(total)
    self.digits:SetText(tostring(total))
    self:FitDigits()
end

function counter:FitDigits()
    local size = CDC.db.minimal and 52 or 58
    local available = CDC.db.minimal and 120 or 160
    self.digits:SetTextHeight(size)
    local width = self.digits:GetStringWidth()
    if width > available then
        self.digits:SetTextHeight(math.floor(size * available / width))
    end
end

function counter:FinishDrag()
    if not self.dragging then return end
    self.dragging = false
    self.frame:StopMovingOrSizing()
    local x, y = self.frame:GetCenter()
    local centerX, centerY = UIParent:GetCenter()
    if x and centerX then
        local scale = self.frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        CDC.db.x = x * scale - centerX
        CDC.db.y = y * scale - centerY
    end
end

function counter:ApplyOptions()
    local db = CDC.db
    local frame = self.frame
    self:FinishDrag()
    frame:SetSize(db.minimal and 148 or 242, db.minimal and 78 or 181)
    frame:SetScale(db.scale)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", db.x / db.scale, db.y / db.scale)
    frame:EnableMouse(not db.locked)
    self.iron:SetShown(not db.minimal)
    self.idle:SetShown(not db.minimal)
    self.underline:SetShown(db.minimal)
    local name = CDC.DisplayName()
    self.title:SetText(name .. (name:sub(-1) == "'" and " DEATHS" or "'S DEATHS"))
    self.title:SetTextHeight(15)
    local titleWidth = self.title:GetStringWidth()
    if titleWidth > 161 then
        self.title:SetTextHeight(math.max(8, math.floor(15 * 161 / titleWidth)))
    end
    self.title:SetShown(db.title and not db.minimal)
    self.digits:ClearAllPoints()
    self.digits:SetPoint("CENTER", self.body, "CENTER", 0, db.minimal and 2 or -26)
    self:FitDigits()
    self:UpdateVisibility()
end

function counter:UpdateVisibility()
    self.frame:SetShown(CDC.db.shown or CDC.Fire.preview == true)
end
