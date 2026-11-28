assert(Automaton, "Automaton not found!")

------------------------------
--      Localization      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_ExpBar")

L:RegisterTranslations("zhCN", function() return {
    ["ExpBar"] = "美观经验条",
    ["Displays a customized experience bar with additional information."] = "显示自定义经验条及额外信息（含每小时经验、双倍经验提示等）",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_ExpBar = Automaton:NewModule("ExpBar")
Automaton_ExpBar.modulename = L["ExpBar"]
Automaton_ExpBar.moduledesc = L["Displays a customized experience bar with additional information."]
Automaton_ExpBar.options = {
    -- 可添加经验条相关配置选项（如位置、大小等）
    lockPosition = {
        type = "toggle",
        name = "锁定位置",
        desc = "锁定经验条位置，防止误拖动",
        get = function() return Automaton_ExpBar.db.profile.lockPosition end,
        set = function(v) 
            Automaton_ExpBar.db.profile.lockPosition = v 
            Automaton_ExpBar:UpdateLockState()
        end,
    },
}

------------------------------
--      Local Variables      --
------------------------------

-- 经验条相关UI元素
local expContainer, expBg, expBorder, expBar, restedBar
local expText, restedTextFont, expStatFont, levelText

-- 经验统计变量
local expTrack = {
    startXP = 0,
    startTime = 0,
    level = 0,
}

------------------------------
--      Initialization      --
------------------------------

function Automaton_ExpBar:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("ExpBar")
    Automaton:RegisterDefaults("ExpBar", "profile", {
        disabled = false,
        lockPosition = true,
        -- 可添加位置、大小等保存的配置
        position = {
            point = "TOP",
            relativePoint = "TOP",
            x = 0,
            y = -50,
        },
        width = 400,
        height = 13,
    })
    Automaton:SetDisabledAsDefault(self, "ExpBar")
    self:RegisterOptions(self.options)
    
    self:CreateExpBar()
    self:LoadPosition()
end

function Automaton_ExpBar:OnEnable()
    self:RegisterEvent("PLAYER_XP_UPDATE")
    self:RegisterEvent("PLAYER_LEVEL_UP")
    self:RegisterEvent("UPDATE_EXHAUSTION")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    expContainer:Show()
    self:UpdateExpBar()
end

function Automaton_ExpBar:OnDisable()
    self:UnregisterAllEvents()
    expContainer:Hide()
end

------------------------------
--      UI Creation      --
------------------------------

function Automaton_ExpBar:CreateExpBar()
    -- 创建经验条容器
    expContainer = CreateFrame("Frame", "Automaton_ExpBarContainer", UIParent)
    expContainer:SetWidth(self.db.profile.width)
    expContainer:SetHeight(self.db.profile.height)
    expContainer:SetFrameStrata("HIGH")
    
    -- 允许拖动（如果未锁定）
    expContainer:SetMovable(true)
    expContainer:EnableMouse(true)
    expContainer:SetScript("OnMouseDown", function(frame, button)
        if not self.db.profile.lockPosition and button == "LeftButton" then
            frame:StartMoving()
        end
    end)
    expContainer:SetScript("OnMouseUp", function(frame)
        frame:StopMovingOrSizing()
        self:SavePosition()
    end)

    -- 经验条背景
    expBg = expContainer:CreateTexture(nil, "BACKGROUND")
    expBg:SetAllPoints()
    if expBg.SetColorTexture then
        expBg:SetColorTexture(0.1, 0.1, 0.1, 0.8)
    else
        expBg:SetTexture(0.1, 0.1, 0.1, 0.8)
    end

    -- 经验条边框
    expBorder = CreateFrame("Frame", nil, expContainer)
    expBorder:SetPoint("TOPLEFT", expContainer, "TOPLEFT", -2, 2)
    expBorder:SetPoint("BOTTOMRIGHT", expContainer, "BOTTOMRIGHT", 2, -2)
    expBorder:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
    })
    expBorder:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)

    -- 主经验条
    expBar = CreateFrame("StatusBar", nil, expContainer)
    expBar:SetWidth(self.db.profile.width - 4)
    expBar:SetHeight(self.db.profile.height - 1)
    expBar:SetPoint("CENTER", expContainer, "CENTER", 0, 0)
    expBar:SetStatusBarTexture("Interface\\AddOns\\Automatonex\\Texture\\bar_gradient.tga")
    expBar:SetStatusBarColor(0.5, 0.3, 0.7)
    expBar:SetMinMaxValues(0, 100)
    expBar:SetValue(0)

    -- 双倍经验条
    restedBar = CreateFrame("StatusBar", nil, expContainer)
    restedBar:SetWidth(self.db.profile.width - 4)
    restedBar:SetHeight(self.db.profile.height - 1)
    restedBar:SetPoint("LEFT", expBar, "LEFT", 0, 0)
    restedBar:SetStatusBarTexture("Interface\\AddOns\\Automatonex\\Texture\\bar_gradient.tga")
    restedBar:SetStatusBarColor(0.95, 0.8, 0.3)
    restedBar:SetMinMaxValues(0, 100)
    restedBar:SetValue(0)
    restedBar:SetFrameLevel(expBar:GetFrameLevel() - 1)

    -- 经验文字
    expText = expBar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    expText:SetPoint("CENTER", expBar, "CENTER", 0, 7)
    expText:SetText("")
    expText:SetTextColor(1, 1, 1)
    expText:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")

    -- 双倍经验文字
    restedTextFont = expBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    restedTextFont:SetPoint("BOTTOMRIGHT", expBar, "BOTTOMRIGHT", -2, -14)
    restedTextFont:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
    restedTextFont:SetText("")

    -- 每小时经验文字
    expStatFont = expBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    expStatFont:SetPoint("BOTTOMLEFT", expBar, "BOTTOMLEFT", 2, -14)
    expStatFont:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    expStatFont:SetText("")

    -- 等级文字
    levelText = expContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    levelText:SetPoint("LEFT", expContainer, "LEFT", 10, 7)
    levelText:SetText("Level.1")
    levelText:SetTextColor(1, 1, 1)
    levelText:SetFont("Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
    levelText:SetDrawLayer("OVERLAY")
    levelText:SetParent(expBar)
end

------------------------------
--      Position Management      --
------------------------------

function Automaton_ExpBar:LoadPosition()
    local pos = self.db.profile.position
    expContainer:SetPoint(pos.point, UIParent, pos.relativePoint, pos.x, pos.y)
end

function Automaton_ExpBar:SavePosition()
    local point, _, relativePoint, x, y = expContainer:GetPoint()
    self.db.profile.position = {
        point = point,
        relativePoint = relativePoint,
        x = x,
        y = y,
    }
end

function Automaton_ExpBar:UpdateLockState()
    if self.db.profile.lockPosition then
        expContainer:EnableMouse(false)
    else
        expContainer:EnableMouse(true)
    end
end

------------------------------
--      Exp Bar Logic      --
------------------------------

local function FormatLargeNumber(number)
    if type(number) ~= "number" then
        return tostring(number)
    end
    
    local numString = tostring(number)
    local len = string.len(numString)
    local formatted = ""
    local counter = 0
    
    for i = len, 1, -1 do
        counter = counter + 1
        formatted = string.sub(numString, i, i) .. formatted
        
        if counter == 3 and i > 1 then
            formatted = "," .. formatted
            counter = 0
        end
    end
    
    return formatted
end

function Automaton_ExpBar:UpdateExpBar()
    local playerLevel = UnitLevel("player")
    
    -- 60级以上隐藏
    if playerLevel >= 60 then
        expContainer:Hide()
        return
    else
        expContainer:Show()
    end
    
    -- 更新等级文字
    levelText:SetText("Level." .. playerLevel)
    
    local currentXP = UnitXP("player")
    local maxXP = UnitXPMax("player")
    local restedXP = GetXPExhaustion() or 0
    
    -- 计算百分比
    local percentXP = (currentXP / maxXP) * 100
    local percentText = string.format("%.1f", percentXP) .. "%"
    local restedPercent = (restedXP / maxXP) * 100
    
    -- 设置经验条值
    expBar:SetMinMaxValues(0, maxXP)
    expBar:SetValue(currentXP)
    
    restedBar:SetMinMaxValues(0, maxXP)
    restedBar:SetValue(math.min(currentXP + restedXP, maxXP))
    
    -- 格式化文字显示
    local formattedCurrent = FormatLargeNumber(currentXP)
    local formattedMax = FormatLargeNumber(maxXP)
    expText:SetText(formattedCurrent .. " / " .. formattedMax .. " (" .. percentText .. ")")
    
    -- 双倍经验文字
    restedTextFont:SetText("")
    if restedXP > 0 then
        local displayPercent = math.min(restedPercent, 150)
        restedTextFont:SetText("|cFFFFFFFF双倍经验|r |cFFFFD700" .. string.format("%.1f", displayPercent) .. "%|r")
    end

    -- 经验统计
    local now = time()
    if expTrack.level ~= playerLevel or expTrack.startXP == 0 then
        expTrack.startXP = currentXP
        expTrack.startTime = now
        expTrack.level = playerLevel
    end

    local elapsed = now - expTrack.startTime
    local gained = currentXP - expTrack.startXP
    local xpPerHour = elapsed > 0 and (gained * 3600 / elapsed) or 0
    expStatFont:SetText("每小时经验: " .. FormatLargeNumber(math.floor(xpPerHour)))
end

-- 事件处理
function Automaton_ExpBar:PLAYER_XP_UPDATE()
    self:UpdateExpBar()
end

function Automaton_ExpBar:PLAYER_LEVEL_UP()
    self:UpdateExpBar()
end

function Automaton_ExpBar:UPDATE_EXHAUSTION()
    self:UpdateExpBar()
end

function Automaton_ExpBar:PLAYER_ENTERING_WORLD()
    self:UpdateExpBar()
end