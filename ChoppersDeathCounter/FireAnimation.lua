local _, CDC = ...
local fire = {}
CDC.Fire = fire

local IMPACT, BURN, REVEAL, COOLDOWN = 0.20, 0.70, 0.60, 1.00

local function element(group, kind, order, duration, delay)
    local animation = group:CreateAnimation(kind)
    animation:SetOrder(order)
    animation:SetDuration(duration)
    if delay then animation:SetStartDelay(delay) end
    return animation
end

local function opacity(group, order, duration, from, to, delay)
    local animation = element(group, "Alpha", order, duration, delay)
    animation:SetFromAlpha(from)
    animation:SetToAlpha(to)
    return animation
end

local function move(group, order, duration, x, y, delay)
    local animation = element(group, "Translation", order, duration, delay)
    animation:SetOffset(x, y)
    return animation
end

local function scale(group, order, duration, fromX, fromY, toX, toY, delay)
    local animation = element(group, "Scale", order, duration, delay)
    animation:SetOrigin("CENTER", 0, 0)
    animation:SetScaleFrom(fromX, fromY)
    animation:SetScaleTo(toX, toY)
    return animation
end

local function clock(frame, duration, callback)
    local group = frame:CreateAnimationGroup()
    element(group, "Animation", 1, duration)
    group:SetScript("OnFinished", callback)
    return group
end

local function effect(body, filename, layer, sublevel)
    local texture = CDC.Texture(body, layer, filename, sublevel)
    texture:SetBlendMode("ADD")
    texture:Hide()
    local group = texture:CreateAnimationGroup()
    group:SetScript("OnFinished", function() texture:Hide() end)
    return texture, group
end

function fire:Create()
    local body, digits = CDC.Counter.body, CDC.Counter.digits
    self.queue = {}
    self.first, self.last = 1, 0

    -- Use a separate, always-visible frame for the timeline clocks.
    local timeline = CreateFrame("Frame", nil, UIParent)
    self.revealClock = clock(timeline, IMPACT + BURN, function() self:Reveal() end)
    self.endClock = clock(timeline, IMPACT + BURN + REVEAL + COOLDOWN, function()
        self:Finish()
    end)

    self.shake = body:CreateAnimationGroup()
    move(self.shake, 1, 0.04, 7, 1)
    move(self.shake, 2, 0.04, -13, -3)
    move(self.shake, 3, 0.04, 11, 4)
    move(self.shake, 4, 0.04, -8, -4)
    move(self.shake, 5, 0.04, 3, 2)

    self.flash, self.flashGroup = effect(body, "Glow", "ARTWORK", 4)
    self.flash:SetPoint("CENTER", body, "CENTER", 0, -12)
    self.flash:SetVertexColor(1, 0.30, 0.05)
    self.flashHit = opacity(self.flashGroup, 1, 0.18, 0.9, 0)

    self.pulse, self.pulseGroup = effect(body, "Glow", "ARTWORK", 4)
    self.pulse:SetPoint("CENTER", body, "CENTER", 0, -20)
    self.pulse:SetVertexColor(1, 0.42, 0.08)
    self.pulseIn = opacity(self.pulseGroup, 1, 0.14, 0, 0.6)
    self.pulseOut = opacity(self.pulseGroup, 2, 0.46, 0.6, 0)
    scale(self.pulseGroup, 1, 0.14, 0.55, 0.55, 1, 1)
    scale(self.pulseGroup, 2, 0.46, 1, 1, 1.38, 1.26)

    self.heat, self.heatGroup = effect(body, "Iron", "ARTWORK", 2)
    self.heat:SetAllPoints(body)
    self.heat:SetVertexColor(1, 0.14, 0.03)
    opacity(self.heatGroup, 1, IMPACT, 0, 0.8)
    opacity(self.heatGroup, 2, BURN, 0.8, 0)

    self.flames, self.flameGroup = effect(body, "Fire", "ARTWORK", 3)
    self.flames:SetPoint("CENTER", body, "CENTER", 0, -3)
    self.flameIn = opacity(self.flameGroup, 1, 0.18, 0, 1, 0.02)
    scale(self.flameGroup, 1, IMPACT, 0.72, 0.65, 1, 1)
    self.flameBurn = opacity(self.flameGroup, 2, BURN, 1, 0.76)
    scale(self.flameGroup, 2, BURN, 1, 1, 1.08, 1.21)
    self.flameReveal = opacity(self.flameGroup, 3, REVEAL, 0.76, 0.48)
    scale(self.flameGroup, 3, REVEAL, 1.08, 1.21, 1.12, 1.06)
    self.flameOut = opacity(self.flameGroup, 4, COOLDOWN, 0.48, 0)
    scale(self.flameGroup, 4, COOLDOWN, 1.12, 1.06, 0.85, 0.72)

    self.halo, self.haloGroup = effect(body, "Fire", "ARTWORK", 5)
    self.halo:SetPoint("CENTER", body, "CENTER", 0, 5)
    self.halo:SetVertexColor(1, 0.43, 0.14)
    opacity(self.haloGroup, 1, 0.16, 0, 0.58)
    scale(self.haloGroup, 1, 0.16, 0.86, 0.84, 1, 1)
    opacity(self.haloGroup, 2, 1.13, 0.58, 0)
    scale(self.haloGroup, 2, 1.13, 1, 1, 1.14, 1.14)

    self.embers = {}
    for index = 1, 32 do
        local spark, group = effect(body, "Ember", "OVERLAY", 2)
        local delay = 0.12 + (index % 10) * 0.067
        local duration = 0.86 + (index % 7) * 0.105
        local tint = (index % 4) * 0.14
        spark:SetVertexColor(1, 0.41 + tint, 0.12 + tint * 0.65)
        spark:SetSize(6 + index % 6, 8 + index % 9)
        self.embers[index] = {
            texture = spark,
            group = group,
            travel = move(group, 2, duration, 0, 0),
            ignite = opacity(group, 1, delay, 0, 0.85),
            fade = opacity(group, 2, duration, 0.85, 0),
        }
    end

    self.burn = digits:CreateAnimationGroup()
    scale(self.burn, 1, BURN, 1, 1, 1.23, 0.72, IMPACT)
    move(self.burn, 1, BURN, 0, 11, IMPACT)
    opacity(self.burn, 1, BURN, 1, 0, IMPACT)

    self.bloom = digits:CreateAnimationGroup()
    opacity(self.bloom, 1, 0.18, 0, 1)
    local grow = scale(self.bloom, 1, 0.18, 0.85, 0.85, 1.19, 1.19)
    grow:SetSmoothing("OUT")
    local settle = scale(self.bloom, 2, 0.42, 1.19, 1.19, 1, 1)
    settle:SetSmoothing("IN_OUT")

    self.banner = CDC.Label(body, 25, "")
    self.banner:SetWidth(222)
    self.banner:SetNonSpaceWrap(true)
    self.banner:SetDrawLayer("OVERLAY", 3)
    self.banner:SetPoint("TOP", body, "BOTTOM", 0, -2)
    self.banner:Hide()
    self.bannerGroup = self.banner:CreateAnimationGroup()
    opacity(self.bannerGroup, 1, 0.20, 0, 1)
    opacity(self.bannerGroup, 2, 0.55, 1, 0, 0.71)
end

function fire:Enqueue(old, new, preview)
    self.last = self.last + 1
    self.queue[self.last] = { old = old, new = new, preview = preview }
    if not self.active then self:StartNext() end
end

function fire:StartNext()
    if self.first > self.last then
        self.first, self.last = 1, 0
        CDC.Counter:SetTotal(CDC.db.total)
        CDC.Counter:UpdateVisibility()
        return
    end

    local item = self.queue[self.first]
    self.queue[self.first] = nil
    self.first = self.first + 1
    self.active = item
    self.preview = item.preview
    CDC.Counter:UpdateVisibility()
    CDC.Counter:SetTotal(item.old)
    CDC.Counter.digits:SetTextColor(1, 0.72, 0.36)

    local milestone = CDC.GetMilestone(item.new)
    local intensity = CDC.db.intensity
    local power = milestone.power * (0.82 + intensity * 0.18)
    local mode = CDC.db.minimal and 0.67 or 1
    local radius = power * mode
    local light = math.min(1, 0.53 + intensity * 0.31)
    self.flash:SetSize(254 * mode, 167 * mode)
    self.flashHit:SetFromAlpha(light)
    self.flash:Show()
    self.pulse:SetSize(200 * radius, 141 * radius)
    self.pulseIn:SetToAlpha(light * 0.58)
    self.pulseOut:SetFromAlpha(light * 0.58)
    self.flames:SetSize(347 * radius, 233 * radius)
    self.flameIn:SetToAlpha(light)
    self.flameBurn:SetFromAlpha(light)
    self.flameBurn:SetToAlpha(light * 0.76)
    self.flameReveal:SetFromAlpha(light * 0.76)
    self.flameReveal:SetToAlpha(light * 0.48)
    self.flameOut:SetFromAlpha(light * 0.48)
    self.flames:Show()
    self.flameGroup:Play()
    self.flashGroup:Play()
    if not CDC.db.minimal then
        self.heat:Show()
        self.heatGroup:Play()
    end
    self.shake:Play()
    self.burn:Play()

    local count = math.min(#self.embers, math.floor(milestone.embers * (0.75 + 0.25 * intensity)))
    for index = 1, count do
        local spark = self.embers[index]
        local angle = index * 2.39996
        local x, y = math.cos(angle), math.sin(angle)
        spark.texture:ClearAllPoints()
        spark.texture:SetPoint("CENTER", CDC.Counter.body, "CENTER", x * 99 * mode, y * 60 * mode - 10)
        spark.travel:SetOffset(x * (28 + index % 6 * 11) * radius, (57 + index % 7 * 10 + y * 29) * radius)
        spark.ignite:SetToAlpha(light)
        spark.fade:SetFromAlpha(light)
        spark.texture:Show()
        spark.group:Play()
    end

    self.halo:SetSize(414 * radius, 256 * radius)
    CDC.PlayBurstSound(milestone)
    self.revealClock:Play()
    self.endClock:Play()
end

function fire:Reveal()
    local item = self.active
    if not item then return end
    self.burn:Stop()
    CDC.Counter:SetTotal(item.new)
    CDC.Counter.digits:SetTextColor(1, 0.89, 0.65)
    self.bloom:Play()
    self.pulse:Show()
    self.pulseGroup:Play()
    local milestone = CDC.GetMilestone(item.new)
    if milestone.halo then
        self.halo:Show()
        self.haloGroup:Play()
    end
    if milestone.banner then
        self.banner:SetText(CDC.DisplayName() .. " HAS BEEN\nBURNINATED!")
        local body = CDC.Counter.body
        local bottom = body:GetBottom()
        self.banner:ClearAllPoints()
        if bottom and bottom < 67 then
            self.banner:SetPoint("BOTTOM", body, "TOP", 0, 2)
        else
            self.banner:SetPoint("TOP", body, "BOTTOM", 0, -2)
        end
        self.banner:Show()
        self.bannerGroup:Play()
    end
end

function fire:ClearEffects()
    self.revealClock:Stop()
    self.endClock:Stop()
    self.shake:Stop()
    self.flashGroup:Stop()
    self.pulseGroup:Stop()
    self.heatGroup:Stop()
    self.flameGroup:Stop()
    self.haloGroup:Stop()
    self.burn:Stop()
    self.bloom:Stop()
    self.bannerGroup:Stop()
    self.flash:Hide()
    self.pulse:Hide()
    self.heat:Hide()
    self.flames:Hide()
    self.halo:Hide()
    self.banner:Hide()
    for _, spark in ipairs(self.embers) do
        spark.group:Stop()
        spark.texture:Hide()
    end
    CDC.Counter.digits:SetTextColor(1, 0.88, 0.69)
    self.active, self.preview = nil, nil
end

function fire:Finish()
    self:ClearEffects()
    self:StartNext()
end

function fire:Cancel()
    self.queue = {}
    self.first, self.last = 1, 0
    self:Finish()
end

function fire:Test()
    if self.active and self.active.preview then return end
    for index = self.first, self.last do
        if self.queue[index].preview then return end
    end
    local total = CDC.db.total
    if total == CDC.MAX_TOTAL then
        self:Enqueue(total - 1, total, true)
    else
        self:Enqueue(total, total + 1, true)
    end
end
