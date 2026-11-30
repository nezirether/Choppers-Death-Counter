local _, CDC = ...
local tracker = {}
CDC.DeathTracker = tracker

local TOTAL_DEATHS = 60
local BATTLEGROUND_DEATHS = { 57, 59, 56, 64182 } -- AV, AB, WSG, Darkspear Islands
local RETRY_DELAYS = { 1, 3, 8 }

local function readStatistic(id)
    if type(GetStatistic) ~= "function" then return nil end
    local ok, value = pcall(GetStatistic, id)
    if not ok or (issecretvalue and issecretvalue(value)) then return nil end
    if type(value) == "string" then
        if value:match("^%s*%-%-%s*$") then return 0 end
        -- Grouping can use a comma, period, space, or apostrophe depending on locale.
        local digits = value:gsub("[,.'%s\194\160\226\128\175]", "")
        if not digits:match("^%d+$") then return nil end
        value = tonumber(digits)
    end
    if type(value) == "number" and value >= 0 and value <= CDC.MAX_TOTAL and value % 1 == 0 then
        return value
    end
end

function tracker:SyncGameDeaths()
    local db = CDC.db
    local gameDeaths = readStatistic(TOTAL_DEATHS)
    if gameDeaths == nil then return false end
    local battlegroundDeaths = 0
    -- Named NPC deaths in Alterac Valley are already covered by that map's total.
    for _, id in ipairs(BATTLEGROUND_DEATHS) do
        local deaths = readStatistic(id)
        if deaths == nil then return false end
        battlegroundDeaths = battlegroundDeaths + deaths
    end
    if battlegroundDeaths > gameDeaths then return false end
    local eligibleDeaths = gameDeaths - battlegroundDeaths
    local previous = db.gameDeaths
    if previous == nil then
        -- An empty statistic can be a placeholder while the character data loads.
        if gameDeaths == 0 and db.total > 0 then return false end
        local imported = CDC.Clamp(eligibleDeaths + db.beforeSyncAdjustment, 0, CDC.MAX_TOTAL)
        db.gameDeaths, db.pendingDeaths, db.beforeSyncAdjustment = gameDeaths, 0, 0
        db.battlegroundDeaths, db.pendingBattlegroundDeaths = battlegroundDeaths, 0
        if imported ~= db.total then CDC.SetTotal(imported, false) end
        return true
    end
    local bgDelta = battlegroundDeaths - db.battlegroundDeaths
    -- The two server statistics can update at different times, including across a reload.
    if gameDeaths < previous or bgDelta < db.pendingBattlegroundDeaths then return false end
    if db.pendingBattlegroundDeaths > 0 and gameDeaths - previous < bgDelta then return false end
    local delta = eligibleDeaths - (previous - db.battlegroundDeaths)
    local acknowledged = math.min(math.max(delta, 0), db.pendingDeaths)
    db.pendingDeaths = db.pendingDeaths - acknowledged
    db.pendingBattlegroundDeaths = 0
    db.gameDeaths, db.battlegroundDeaths = gameDeaths, battlegroundDeaths
    if delta ~= acknowledged then
        CDC.SetTotal(db.total + delta - acknowledged, false)
    end
    return true
end

function tracker:SyncOnLogin()
    self.loginSync = true
    self:RefreshLoginStatistic()
    for index, delay in ipairs(RETRY_DELAYS) do
        C_Timer.After(delay, function()
            self:RefreshLoginStatistic()
            if index == #RETRY_DELAYS and self.statisticReady then self.loginSync = false end
        end)
    end
end

function tracker:RefreshLoginStatistic()
    if self.loginSync then self.statisticReady = self:SyncGameDeaths() end
end

local function playerIsDead()
    if not UnitExists("player") then return nil end
    if UnitIsGhost("player") then return true end
    if UnitIsFeignDeath("player") then return false end
    return UnitIsDead("player") == true
end

function tracker:Observe(dead, deathEvent, inBattleground)
    local db = CDC.db
    if dead == nil or db.dead == dead then return end
    local wasAlive = db.dead == false
    -- Write the latch and count before the UI reacts. Releasing spirit keeps the latch set.
    db.dead = dead
    if dead and (wasAlive or deathEvent) then
        if inBattleground then
            db.pendingBattlegroundDeaths = db.pendingBattlegroundDeaths + 1
            return
        end
        db.pendingDeaths = db.pendingDeaths + 1
        CDC.SetTotal(db.total + 1, true)
    end
end

function tracker:OnEvent(event, isLogin, isReload)
    if event == "CRITERIA_UPDATE" then
        if self.loginSync then
            C_Timer.After(0, function() self:RefreshLoginStatistic() end)
        end
        return
    end

    if event == "PLAYER_DEAD" then
        local _, instanceType = IsInInstance()
        if playerIsDead() then
            self:Observe(true, true, instanceType == "pvp")
        else
            -- A synchronous notification can precede the unit-state update.
            local generation = self.generation
            C_Timer.After(0, function()
                if self.generation == generation and playerIsDead() then
                    self:Observe(true, true, instanceType == "pvp")
                end
            end)
        end
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        local _, instanceType = IsInInstance()
        self:Observe(playerIsDead(), false, instanceType == "pvp")
        if not self.enteredWorld or isLogin or isReload then self:SyncOnLogin() end
        self.enteredWorld = true
        return
    end

    -- PLAYER_ALIVE can mean spirit release. Recheck after its flags settle.
    self.generation = self.generation + 1
    local generation = self.generation
    if event == "PLAYER_UNGHOST" and playerIsDead() == false then
        self:Observe(false, false)
    end
    C_Timer.After(0, function()
        if self.generation == generation and playerIsDead() == false then
            self:Observe(false, false)
        end
    end)
end

function tracker:Initialize()
    self.generation = 0
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_DEAD")
    events:RegisterEvent("PLAYER_ALIVE")
    events:RegisterEvent("PLAYER_UNGHOST")
    events:RegisterEvent("CRITERIA_UPDATE")
    events:SetScript("OnEvent", function(_, event, ...) self:OnEvent(event, ...) end)
    if IsPlayerInWorld() then
        self:OnEvent("PLAYER_ENTERING_WORLD")
    end
end
