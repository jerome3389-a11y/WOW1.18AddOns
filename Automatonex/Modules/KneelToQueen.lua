-- 配置变量
local targetName = "皇后"           -- 目标名称
local debuffName = "黑暗屈从"      -- DEBUFF名称
local bossName = "国王"            -- BOSS名称
local bossSpell = "国王之怒"       -- BOSS技能名称
local DEBUG = false                -- 调试模式开关
-- BOSS 施放句式只拼一次：原来每条生物战斗消息都重拼一次。
local bossCastPattern = bossName .. "开始施放" .. bossSpell

assert(Automaton, "Automaton not found!")

------------------------------
--      Localization      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_KneelToQueen")

L:RegisterTranslations("zhCN", function() return {
    ["KneelToQueen"] = "自动下跪",
    ["Automatically kneel to the queen when debuffed"] = "当受到特定debuff时自动向皇后下跪，有unitxp模组还会提示是否正确遮挡国王之怒。",
    ["Debug Mode"] = "调试模式",
    ["Toggle debug mode"] = "切换调试模式"
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_KneelToQueen = Automaton:NewModule("KneelToQueen")
Automaton_KneelToQueen.modulename = L["KneelToQueen"]
Automaton_KneelToQueen.moduledesc = L["Automatically kneel to the queen when debuffed"]
Automaton_KneelToQueen.options = {
    debugMode = {
        type = "toggle",
        name = L["Debug Mode"],
        desc = L["Toggle debug mode"],
        get = function() return Automaton_KneelToQueen.db.profile.debugMode end,
        set = function(v) 
            Automaton_KneelToQueen.db.profile.debugMode = v 
            DEBUG = v
        end,
    }
}

------------------------------
--      Initialization      --
------------------------------

function Automaton_KneelToQueen:OnInitialize()
    -- 初始化数据库
    self.db = Automaton:AcquireDBNamespace("KneelToQueen")
    Automaton:RegisterDefaults("KneelToQueen", "profile", {
        disabled = true,           -- 默认禁用
        debugMode = false,         -- 调试模式默认关闭
    })
    Automaton:SetDisabledAsDefault(self, "KneelToQueen")
    self:RegisterOptions(self.options)
    
    -- 同步全局变量
    DEBUG = self.db.profile.debugMode
    
    -- 创建中央大型提示窗口
    self:CreateAlertFrame()
    
    -- 创建视野监测框架
    self:CreateLOSMonitor()
    
    -- 注册命令（仅用于调试和帮助）
    self:RegisterSlashCommands()
    
    -- 计时器变量
    self.updateTimer = 0
    self.kneelCheckFrame = nil
end

function Automaton_KneelToQueen:OnEnable()
    -- 模块启用时的初始化操作
    self:RegisterEvent("PLAYER_LOGIN")
    self:RegisterEvent("PLAYER_AURAS_CHANGED")
    self:RegisterEvent("CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE")
    self:RegisterEvent("CHAT_MSG_SPELL_AURA_GONE_SELF")
    self:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE")
    
    DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[自动下跪]|r |cFF00FF00<<< 模块已启用！>>>|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
    PlaySound("igQuestListOpen")
end

function Automaton_KneelToQueen:OnDisable()
    -- 模块禁用时的清理操作
    self:UnregisterAllEvents()
    if self.alertFrame then
        self.alertFrame:Hide()
    end
    if self.losMonitorFrame then
        self.losMonitorFrame:Hide()
    end
    if self.kneelCheckFrame then
        self.kneelCheckFrame:SetScript("OnUpdate", nil)
    end
    
    DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[自动下跪]|r |cFFFF0000<<< 模块已禁用！>>>|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
    PlaySound("igQuestFailed")
end

------------------------------
--      UI Creation        --
------------------------------

function Automaton_KneelToQueen:CreateAlertFrame()
    -- 创建中央大型提示窗口
    self.alertFrame = CreateFrame("Frame", "KneelToQueenAlert", UIParent)
    self.alertFrame:SetWidth(800)
    self.alertFrame:SetHeight(100)
    self.alertFrame:SetPoint("CENTER", 0, 300)
    self.alertFrame:Hide()

    -- 创建背景
    self.alertFrame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = nil,
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    self.alertFrame:SetBackdropColor(0, 0, 0, 0.9)

    -- 创建文本
    self.alertFrame.text = self.alertFrame:CreateFontString(nil, "OVERLAY")
    self.alertFrame.text:SetFontObject(GameFontNormalLarge)
    self.alertFrame.text:SetPoint("CENTER", self.alertFrame, "CENTER")
    self.alertFrame.text:SetTextColor(1, 0, 0)  -- 红色文字
    self.alertFrame.text:SetFont("Fonts\\FRIZQT__.TTF", 30, "OUTLINE, THICKOUTLINE")
    self.alertFrame.text:SetShadowOffset(2,  -2)
    self.alertFrame.text:SetShadowColor(0, 0, 0, 1)
    
    -- 提示框闪烁效果
    self.alertFrame.timeLeft = 0
    self.alertFrame.flashTimer = 0
    self.alertFrame.flashState = true
    self.alertFrame:SetScript("OnUpdate", function()
        if not this:IsVisible() then return end
        
        -- 倒计时
        this.timeLeft = this.timeLeft - arg1
        if this.timeLeft <= 0 then
            this:Hide()
            return
        end
        
        -- 闪烁效果
        this.flashTimer = this.flashTimer + arg1
        if this.flashTimer >= 0.5 then
            this.flashTimer = 0
            this.flashState = not this.flashState
            if this.flashState then
                this.text:SetTextColor(1, 0, 0)  -- 红色
            else
                this.text:SetTextColor(1, 1, 0)  -- 黄色
            end
        end
    end)
end

function Automaton_KneelToQueen:CreateLOSMonitor()
    -- 创建视野监测框架
    self.losMonitorFrame = CreateFrame("Frame")
    self.losMonitorFrame:Hide()
    self.losMonitorFrame.timeLeft = 0
    self.losMonitorFrame.checkTimer = 0
    self.losMonitorFrame.bossName = nil
    self.losMonitorFrame.bossSpell = nil
    self.losMonitorFrame.warned = false

    -- 视野监测框架的更新函数
    self.losMonitorFrame:SetScript("OnUpdate", function()
        -- 倒计时
        this.timeLeft = this.timeLeft - arg1
        if this.timeLeft <= 0 then
            Automaton_KneelToQueen:DebugMessage("--- 视野监测结束 ---")
            this:Hide()
            return
        end
        
        -- 每0.2秒检查一次视野
        this.checkTimer = this.checkTimer + arg1
        if this.checkTimer >= 0.2 then
            this.checkTimer = 0
            
            -- 确保目标仍然是BOSS
            if not UnitExists("target") or UnitName("target") ~= this.bossName then
                if not TargetByName(this.bossName, true) then
                    Automaton_KneelToQueen:DebugMessage("--- 视野监测中找不到BOSS，停止监测 ---")
                    this:Hide()
                    return
                end
            end
            
            -- 检查视野：UnitXP 存在时用真视线（先例 GTCT:63），
            -- 不存在时保持默认有视野；inSight 返回 nil（未知）也视为有视野。
            local hasLOS = true
            if UnitXP then
                hasLOS = UnitXP("inSight", "player", "target") ~= false
            end
            
            -- 如果视野未遮挡且尚未警告，显示警告
            if hasLOS and not this.warned then
                Automaton_KneelToQueen:ShowAlert("|cFFFF0000!!! 警告 !!!|r\n" .. this.bossSpell .. "即将爆发，注意躲避！", 4)
                PlaySound("RAID_WARNING")
                Automaton_KneelToQueen:DebugMessage("+++ 视野未遮挡，发出警告 +++")
                this.warned = true
            elseif not hasLOS and this.warned then
                -- 如果视野已遮挡且之前已警告，重置警告状态
                Automaton_KneelToQueen:ShowAlert("--- 视野已遮挡，你安全了 ---")
                this.warned = false
            end
        end
    end)
end

------------------------------
--      Core Functions      --
------------------------------

-- 命令处理函数（仅用于调试和帮助）
function Automaton_KneelToQueen:KneelCommand(msg)
    msg = string.lower(msg or "")
    if msg == "help" or msg == "?" then
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[自动下跪]|r |cFFFFFF00命令使用说明：|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00>>> |r |cFFFFFF00/kneel debug - 切换调试模式|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00>>> |r |cFFFFFF00/kneel help - 显示帮助信息|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00注意：主要功能通过Automaton配置界面启用/禁用|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
        PlaySound("igQuestListOpen")
    elseif msg == "debug" then
        self.db.profile.debugMode = not self.db.profile.debugMode
        DEBUG = self.db.profile.debugMode
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[自动下跪]|r |cFFFFFF00调试模式: " .. (DEBUG and "|cFF00FF00已开启|r" or "|cFFFF0000已关闭|r"))
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
        PlaySound("igMainMenuOption")
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[自动下跪]|r |cFFFFFF00模块状态: " .. (Automaton:IsModuleActive("KneelToQueen") and "|cFF00FF00已启用|r" or "|cFFFF0000已禁用|r"))
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00使用 /automaton 配置界面来启用/禁用此功能|r")
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000<<<<<<<<<<<<<<<<<<<<<<<<<<<<>>>>>>>>>>>>>>>>>>>>>>>>>>>>|r")
    end
end

-- 注册斜杠命令
function Automaton_KneelToQueen:RegisterSlashCommands()
    SlashCmdList["KNEELTOQUEEN"] = function(msg) self:KneelCommand(msg) end
    SLASH_KNEELTOQUEEN1 = "/kneel"
    SLASH_KNEELTOQUEEN2 = "/不想跪"
    
    -- 测试命令
    SlashCmdList["KNEELTOQUEENTEST"] = function(msg)
        local testMsg = bossName .. "开始施放" .. bossSpell .. "。"
        self:DebugMessage("测试消息: " .. testMsg)
        self:CheckBossSpellCast(testMsg)
    end
    SLASH_KNEELTOQUEENTEST1 = "/kneeltest"
end

-- 调试信息函数
function Automaton_KneelToQueen:DebugMessage(msg)
    if DEBUG then
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF9900[调试]|r |cFFFFFF00>>> " .. msg .. " <<<|r")
    end
end

-- 显示警告信息
function Automaton_KneelToQueen:ShowAlert(msg, duration)
    if self.alertFrame then
        self.alertFrame.text:SetText(msg)
        self.alertFrame.timeLeft = duration or 3
        self.alertFrame.flashTimer = 0
        self.alertFrame.flashState = true
        self.alertFrame:Show()
        PlaySound("RAID_WARNING")
    end
end

-- 开始视野监测
function Automaton_KneelToQueen:StartLOSMonitoring(bossName, bossSpell, duration)
    if self.losMonitorFrame then
        self.losMonitorFrame.timeLeft = duration or 4
        self.losMonitorFrame.checkTimer = 0
        self.losMonitorFrame.bossName = bossName
        self.losMonitorFrame.bossSpell = bossSpell
        self.losMonitorFrame.warned = false
        self.losMonitorFrame:Show()
        self:ShowAlert("+++ 开始视野监测，持续" .. duration .. "秒 +++")
    end
end

-- 检查目标并下跪
function Automaton_KneelToQueen:CheckAndKneel()
    -- 检查玩家是否死亡，如果死亡则直接返回
    if UnitIsGhost("player") then
        self:DebugMessage("--- 玩家已死亡，停止下跪检查 --- ")
        if self.kneelCheckFrame then
            self.kneelCheckFrame:SetScript("OnUpdate", nil)
        end
        self.updateTimer = 0
        return true
    end
    
    -- 检查是否有"黑暗屈从"debuff，没有则直接返回
    if not self:IsBuffActive(debuffName) then
        return true
    end
 
    -- 如果当前目标不是指定目标，尝试选中目标
    if not UnitExists("target") or UnitName("target") ~= targetName then
        if not TargetByName(targetName, true) then
            self:ShowAlert("未找到目标：" .. targetName)
            PlaySound("igQuestFailed")
            return false
        end
    end
    
    -- 检查距离（使用CheckInteractDistance，参数3代表10码范围）
    if CheckInteractDistance("target", 3) then
        TargetUnit("target")
        DoEmote("KNEEL")
        self:DebugMessage("+++ 目标在范围内，执行下跪 +++")
        self:ShowAlert("成功对" .. targetName .. "下跪！", 2)
        PlaySound("igQuestListComplete")
       if not self:IsBuffActive(debuffName) then
        return true
       end
    else
        self:ShowAlert("--- 目标不在范围内 ---")
        return false
    end
end

-- 检查buff/debuff状态
function Automaton_KneelToQueen:IsBuffActive(buffName)
    if IsBuffActive then
        return IsBuffActive(buffName, "player")
    end
    return false
end

-- 检查消息中是否包含指定的debuff名称
function Automaton_KneelToQueen:CheckMessageForDebuff(message, debuffName)
    if string.find(message, debuffName, 1, true) then
        self:DebugMessage(">>> 检测到debuff消息: " .. message)
        return true
    end
    return false
end

-- 检查BOSS技能施放
function Automaton_KneelToQueen:CheckBossSpellCast(message)
    if string.find(message, bossCastPattern, 1, true) then
        self:ShowAlert(">>> 检测到BOSS技能: " .. message)
        self:DebugMessage(">>> 检测到BOSS技能: " .. message)
        self:StartLOSMonitoring(bossName, bossSpell, 4)
        -- 检查当前目标是否已经是BOSS
        local currentTarget = UnitName("target")
        self:DebugMessage("当前目标: " .. (currentTarget or "无"))
        
        if currentTarget and currentTarget == bossName then
            self:DebugMessage("+++ 当前目标已经是BOSS +++")
        else
            -- 如果当前目标不是BOSS，尝试选中BOSS
            local oldTarget = currentTarget
            if not TargetByName(bossName, true) then
                self:DebugMessage("--- 尝试选择BOSS失败 ---")
                -- 如果有之前的目标，尝试恢复
                if oldTarget then
                    TargetByName(oldTarget, true)
                end
                return false
            end
            self:DebugMessage("+++ 成功选中BOSS +++")
        end
        return true
    end
    return false
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_KneelToQueen:PLAYER_LOGIN()
    self:DebugMessage(">>> 玩家登录，自动下跪模块准备就绪 <<<")
    self:UnregisterEvent("PLAYER_LOGIN")
end

-- Debuff gained: start looking for the kneel target. Guarded by
-- kneelDebuffActive so the aura event and the chat message (both fire
-- for the same gain) cannot trigger it twice.
function Automaton_KneelToQueen:OnDebuffGained()
    if self.kneelDebuffActive then return end
    self.kneelDebuffActive = true
    self:DebugMessage(">>> 检测到" .. debuffName .. "效果，开始寻找目标... <<<")
    self:ShowAlert("检测到" .. debuffName .. "！\n正在寻找" .. targetName .. "...", 3)
    PlaySound("RAID_WARNING")

    -- 开始检查目标
    self.updateTimer = 0
    if not self.kneelCheckFrame then
        self.kneelCheckFrame = CreateFrame("Frame")
    end
    self.kneelCheckFrame:SetScript("OnUpdate", function()
        self.updateTimer = self.updateTimer + arg1
        if self.updateTimer >= 0.5 then  -- 改为每0.5秒检查一次
            self.updateTimer = 0

            -- 检查玩家是否死亡，如果死亡则停止寻找目标
            if UnitIsDead("player") or UnitIsGhost("player") then
                self:DebugMessage("--- 玩家已死亡，停止寻找目标 --- ")
                self.kneelCheckFrame:SetScript("OnUpdate", nil)
                self.updateTimer = 0
                self:ShowAlert("玩家已死亡，停止寻找目标。")
            else
                if self:CheckAndKneel() then
                    self:DebugMessage("+++ 成功执行下跪动作 +++")
                end
            end
        end
    end)
end

-- Debuff faded: stop looking.
function Automaton_KneelToQueen:OnDebuffFaded()
    if not self.kneelDebuffActive then return end
    self.kneelDebuffActive = false
    self:DebugMessage(">>> " .. debuffName .. "效果已消失，停止寻找目标 <<<")
    if self.kneelCheckFrame then
        self.kneelCheckFrame:SetScript("OnUpdate", nil)
    end
    self.updateTimer = 0
end

function Automaton_KneelToQueen:CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE()
    if self:CheckMessageForDebuff(arg1, debuffName) then
        self:OnDebuffGained()
    end
end

function Automaton_KneelToQueen:CHAT_MSG_SPELL_AURA_GONE_SELF()
    if self:CheckMessageForDebuff(arg1, debuffName) then
        self:OnDebuffFaded()
    end
end

-- Game event gives the aura state directly (IsBuffActive reads the spell ID);
-- the chat handlers above stay as the fallback. Guarded: if IsBuffActive
-- is not loaded, this is a no-op and only the chat path runs.
function Automaton_KneelToQueen:PLAYER_AURAS_CHANGED()
    if not IsBuffActive then return end
    if self:IsBuffActive(debuffName) then
        self:OnDebuffGained()
    else
        self:OnDebuffFaded()
    end
end

function Automaton_KneelToQueen:CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE()
    if arg1 then
        self:DebugMessage("收到施法事件: " .. arg1)
        if self:CheckBossSpellCast(arg1) then
            self:DebugMessage(">>> 检测到BOSS技能施放 <<<")
        end
    end
end