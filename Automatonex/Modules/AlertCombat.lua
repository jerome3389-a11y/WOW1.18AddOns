assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

Automaton_AlertCombat = Automaton:NewModule("AlertCombat")
Automaton_AlertCombat.modulename = "战斗提示"
Automaton_AlertCombat.moduledesc = "战斗时屏幕打印提示"
Automaton_AlertCombat.options = {
    enableSound = {
        type = "toggle",
        name = "进入战斗提示音",
        desc = "进入战斗时是否播放提示音",
        get = function() return Automaton_AlertCombat.db.profile.enableSound end,
        set = function(v)
            Automaton_AlertCombat.db.profile.enableSound = v
            if Automaton.SaveDatabase then
                Automaton.SaveDatabase("AutomatonDB")
            end
        end,
    },
    enablePetAlert = {
        type = "toggle",
        name = "宠物血量预警",
        desc = "宠物血量过低时提示",
        get = function() return Automaton_AlertCombat.db.profile.enablePetAlert end,
        set = function(v)
            Automaton_AlertCombat.db.profile.enablePetAlert = v
            if Automaton.SaveDatabase then
                Automaton.SaveDatabase("AutomatonDB")
            end
        end,
    },
}

------------------------------
--      Initialization      --
------------------------------
function Automaton_AlertCombat:OnInitialize()
    self.db = AutomatonDB or {}
    self.db.profile = self.db.profile or { enableSound = false, enablePetAlert = true }

    self:RegisterOptions(self.options)
    self.frame = CreateFrame("Frame")
    self.frame:Hide()
    self.frame.Bg = self.frame:CreateTexture(nil, "BACKGROUND")
    self.frame.Bg:SetTexture("Interface\\AddOns\\Automatonex\\Texture\\CombatBG.blp")
    self.frame.Bg:Show()
    self.frame.Bg:SetPoint("TOP", "UIParent", 0, -170)
    self.frame.Bg:SetWidth(150)
    self.frame.Bg:SetHeight(65)
    self.frame.Bg:SetVertexColor(1, 1, 0, 0.6)
    self.frame.text = self.frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    self.frame.text:SetFont(STANDARD_TEXT_FONT, 20)
    self.frame.text:SetPoint("CENTER", self.frame.Bg, "CENTER", 0, 3)

    -- 初始化计时器变量
    self.stimer = 0
    self.totalTime = 10
    
    -- 使用简单的时间戳方式处理显示时间，而不是OnUpdate
    self.lastShowTime = 0
    
    -- 宠物预警相关变量
    self.lastPetAlert = 0  -- 上次宠物预警时间，用于防止频繁提示
end

function Automaton_AlertCombat:OnEnable()
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_DEAD")
    -- 新增：监听buff变化以检测假死状态变化
    self:RegisterEvent("UNIT_AURA")
    -- 新增：监听宠物血量变化
    self:RegisterEvent("UNIT_HEALTH")
    self:RegisterEvent("UNIT_MAXHEALTH")
    
    -- 创建一个定时器来检查是否需要隐藏提示
    self.checkTimer = C_Timer.NewTicker(0.1, function()
        self:CheckHideAlert()
    end)
    
    -- 新增：创建宠物血量检查定时器（每0.5秒检查一次）
    self.petCheckTimer = C_Timer.NewTicker(0.5, function()
        self:CheckPetHealth()
    end)
end

function Automaton_AlertCombat:OnDisable()
    self:UnregisterAllEvents()
    if self.checkTimer then
        self.checkTimer:Cancel()
    end
    if self.petCheckTimer then
        self.petCheckTimer:Cancel()
    end
end

-- 使用简单的定时器检查而不是OnUpdate
function Automaton_AlertCombat:CheckHideAlert()
    if self.frame:IsShown() then
        self.stimer = self.stimer + 0.1
        if self.stimer > self.totalTime then
            self.frame:Hide()
        elseif self.stimer <= 0.5 then
            self.frame:SetAlpha(self.stimer * 2)
        elseif self.stimer > 2 then
            self.frame:SetAlpha(1 - self.stimer / self.totalTime)
        end
    end
end

local function IsPlayerFeignDeath()
    for i = 1, 40 do
        local buffName = UnitBuff("player", i)
        if buffName then
            local feignNames = {
                ["假死"] = true,
                ["Feign Death"] = true,
            }
            if feignNames[buffName] then
                return true
            end
        end
    end
    return false
end

function Automaton_AlertCombat:PLAYER_REGEN_ENABLED()
    if not UnitIsGhost("player") then
        self.frame.Bg:Show()
        self.frame.text:SetText("离开战斗")
        self.frame.text:SetTextColor(0, 1, 0)
        self.frame:Show()
        self.stimer = 0
    end
end

function Automaton_AlertCombat:PLAYER_REGEN_DISABLED()
    self.frame.Bg:Show()
    self.frame.text:SetText("进入战斗")
    self.frame.text:SetTextColor(1, 0, 0)
    self.frame:Show()
    self.stimer = 0
    if self.db and self.db.profile and self.db.profile.enableSound then
        self:enableSound()
    end
end

function Automaton_AlertCombat:enableSound()
    PlaySoundFile("Interface\\AddOns\\Automatonex\\Sound\\Enter the battle.ogg")
end

function Automaton_AlertCombat:PLAYER_DEAD()
    self.frame.Bg:Hide()
    self.frame.text:SetText("菜就多练~")
    self.frame.text:SetTextColor(1, 0, 0)
    self.frame:Show()
    self.stimer = 0
end

-- 新增：处理buff变化事件，应对假死中途失效的情况
function Automaton_AlertCombat:UNIT_AURA(event, unit)
    if unit ~= "player" then return end
    -- 假死状态消失且玩家处于战斗中时无需额外操作，由战斗事件自然处理
end

-- 新增：宠物血量预警功能
function Automaton_AlertCombat:UNIT_HEALTH(event, unit)
    if unit == "pet" then
        self:CheckPetHealth()
    end
end

function Automaton_AlertCombat:UNIT_MAXHEALTH(event, unit)
    if unit == "pet" then
        self:CheckPetHealth()
    end
end

function Automaton_AlertCombat:CheckPetHealth()
    -- 检查是否启用宠物预警
    if not self.db.profile.enablePetAlert then 
        return 
    end
    
    -- 检查是否有宠物
    if not UnitExists("pet") then 
        return 
    end
    
    -- 防止频繁提示（至少间隔10秒）
    if GetTime() - self.lastPetAlert < 10 then 
        return 
    end
    
    local health = UnitHealth("pet")
    local maxHealth = UnitHealthMax("pet")
    
    if maxHealth > 0 then
        local healthPercent = (health / maxHealth) * 100
        
        if healthPercent <= 20 then
            -- 宠物血量低于20%时隐藏背景
            self.frame.Bg:Hide()
            self.frame.text:SetText("！！宝宝我快噶了！！")
            self.frame.text:SetTextColor(1, 0, 0) -- 红色
            self.frame:Show()
            self.stimer = 0
            self.lastPetAlert = GetTime()
        elseif healthPercent <= 50 then
            -- 宠物血量低于50%时隐藏背景
            self.frame.Bg:Hide()
            self.frame.text:SetText("宝宝我半血了快奶我！")
            self.frame.text:SetTextColor(1, 1, 0) -- 黄色
            self.frame:Show()
            self.stimer = 0
            self.lastPetAlert = GetTime()
        end
    end
end