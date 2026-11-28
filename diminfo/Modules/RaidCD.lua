-- =============================================================================
-- 通用副本配置（不再区分服务器名，适用于所有私服）
-- =============================================================================
local UNIVERSAL_RAID_CONFIG = {
    -- 7天冷却副本
    [409] = {name = "熔火之心", resetDays = 7, baseResetTime = 1757476800},
    [469] = {name = "黑翼之巢", resetDays = 7, baseResetTime = 1757476800},
    [719] = {name = "安其拉神殿", resetDays = 7, baseResetTime = 1757476800},
    [533] = {name = "纳克萨玛斯", resetDays = 7, baseResetTime = 1757476800},
    [540] = {name = "翡翠圣地", resetDays = 7, baseResetTime = 1757476800},
    [536] = {name = "卡拉赞之塔", resetDays = 7, baseResetTime = 1757476800},
    
    -- 5天冷却副本
    [535] = {name = "卡拉赞下层大厅", resetDays = 5, baseResetTime = 1757476800},
    [509] = {name = "奥妮克希亚的巢穴", resetDays = 5, baseResetTime = 1757476800},
    
    -- 3天冷却副本
    [531] = {name = "祖尔格拉布", resetDays = 3, baseResetTime = 1757476800},
    [718] = {name = "安其拉废墟", resetDays = 3, baseResetTime = 1757476800}
}

-- 按重置周期分组显示[cite: 1]
local RAID_GROUPS = {
    {
        name = "7天CD副本",
        color = "|cFFFF8000", -- 橙色
        raids = {409, 469, 719, 533, 540, 536}
    },
    {
        name = "5天CD副本",
        color = "|cFF9370DB", -- 紫色
        raids = {535, 509}
    },
    {
        name = "3天CD副本",
        color = "|cFF0070DE", -- 蓝色
        raids = {531, 718}
    }
}

-- 时区偏移处理[cite: 1]
local SERVER_TIMEZONE_OFFSET = 0 * 3600

-- 获取当前副本配置（直接返回通用配置，解决 nil 报错）[cite: 1]
local function GetCurrentServerConfig()
    local serverName = GetRealmName() or "未知服务器"
    return UNIVERSAL_RAID_CONFIG, serverName
end

local RAID_CONFIG, CURRENT_SERVER_NAME = GetCurrentServerConfig()

-- =============================================================================
-- 工具函数
-- =============================================================================

-- 获取当前时间[cite: 1]
local function GetCurrentTime()
    return time()
end

-- 格式化剩余时间[cite: 1]
local function FormatTimeLeft(timeLeft)
    if timeLeft <= 0 then return "已重置" end
    local days = math.floor(timeLeft / 86400)
    local hours = math.floor(math.mod(timeLeft, 86400) / 3600)
    local minutes = math.floor(math.mod(timeLeft, 3600) / 60)

    if days > 0 then
        return string.format("%d天%d小时", days, hours)
    elseif hours > 0 then
        return string.format("%d小时%d分", hours, minutes)
    else
        return string.format("%d分钟", minutes)
    end
end

-- 计算下一个重置时间[cite: 1]
local function CalculateNextResetTime(raidID)
    local config = RAID_CONFIG[raidID]
    if not config or not config.baseResetTime then return nil end
    
    local currentTime = GetCurrentTime() + SERVER_TIMEZONE_OFFSET
    local cycle = config.resetDays * 24 * 3600
    local baseTime = config.baseResetTime
    
    local timeSinceBase = currentTime - baseTime
    local cyclesSinceBase = math.floor(timeSinceBase / cycle)
    local nextReset = baseTime + (cyclesSinceBase + 1) * cycle
    
    return nextReset - SERVER_TIMEZONE_OFFSET
end

-- 获取副本名称到ID的映射（修复 pairs 报错的关键函数）[cite: 1]
local function CreateRaidNameToIDMap()
    local map = {}
    if not RAID_CONFIG then return map end -- 容错处理[cite: 1]
    
    for id, config in pairs(RAID_CONFIG) do
        map[config.name] = id
        -- 中英文名称兼容[cite: 1]
        if config.name == "熔火之心" then map["Molten Core"] = id
        elseif config.name == "黑翼之巢" then map["Blackwing Lair"] = id
        elseif config.name == "安其拉神殿" then map["Temple of Ahn'Qiraj"] = id
        elseif config.name == "纳克萨玛斯" then map["Naxxramas"] = id
        elseif config.name == "翡翠圣地" then map["Emerald Sanctum"] = id
        elseif config.name == "卡拉赞之塔" then map["Tower of Karazhan"] = id
        elseif config.name == "卡拉赞下层大厅" then map["Lower Karazhan Halls"] = id
        elseif config.name == "奥妮克希亚的巢穴" then map["Onyxia's Lair"] = id
        elseif config.name == "祖尔格拉布" then map["Zul'Gurub"] = id
        elseif config.name == "安其拉废墟" then map["Ruins of Ahn'Qiraj"] = id
        end
    end
    return map
end

local RAID_NAME_TO_ID = CreateRaidNameToIDMap()

-- =============================================================================
-- 界面创建[cite: 1]
-- =============================================================================

local diminfo_Instance = CreateFrame("Button", "diminfo_Instance", UIParent)
local Text = diminfo_Instance:CreateFontString(nil, "OVERLAY")
Text:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")

if diminfo_Performance then
    Text:SetPoint("RIGHT", diminfo_Performance, "RIGHT", -115, 0)
else
    Text:SetPoint("RIGHT", UIParent, "RIGHT", -20, 0)
end

diminfo_Instance:SetAllPoints(Text)

local myList = {}
local myReset = {}
local lastUpdateTime = 0

-- =============================================================================
-- 核心功能[cite: 1]
-- =============================================================================

-- 获取副本锁定状态[cite: 1]
local function GetMySavedInstances()
    local n = GetNumSavedInstances()
    
    for id, _ in pairs(RAID_CONFIG) do
        myList[id] = 0 
    end
    
    for id, _ in pairs(RAID_CONFIG) do
        myReset[id] = nil
    end
    for i = 1, n do
        local instanceName, lockedId, reset = GetSavedInstanceInfo(i)
        if instanceName then
            local raidID = RAID_NAME_TO_ID[instanceName]
            if not raidID then
                for name, id in pairs(RAID_NAME_TO_ID) do
                    if string.find(instanceName, name) then
                        raidID = id
                        break
                    end
                end
            end
            if raidID then
                myList[raidID] = lockedId
                myReset[raidID] = reset
            end
        end
    end
    lastUpdateTime = GetCurrentTime()
end

-- 更新显示文本[cite: 1]
local function UpdateDisplay()
    GetMySavedInstances()
    local lockedCount = 0
    for _, locked in pairs(myList) do
        if locked ~= 0 then
            lockedCount = lockedCount + 1
        end
    end
    Text:SetText("|cff00ff00团本CD (" .. lockedCount .. ")|r")
end

-- 强制刷新副本信息[cite: 1]
local function ForceUpdateRaidData()
    RequestRaidInfo()
    UpdateDisplay()
end

-- 显示工具提示[cite: 1]
local function ShowRaidCDTooltip()
    GameTooltip:SetOwner(diminfo_Instance, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("团本锁定状态 - " .. CURRENT_SERVER_NAME)
    GameTooltip:AddLine(" ")
    
    local currentTime = GetCurrentTime()
    for _, group in ipairs(RAID_GROUPS) do
        GameTooltip:AddLine(group.color .. group.name .. "|r")
        for _, raidId in ipairs(group.raids) do
            local raidInfo = RAID_CONFIG[raidId]
            if raidInfo then
                -- Locked raids: the game gives the remaining reset time directly.
                -- Unlocked raids are not in GetSavedInstanceInfo, keep the computed cycle.
                local timeLeft
                if myList[raidId] ~= 0 and myReset[raidId] then
                    timeLeft = myReset[raidId]
                else
                    local nextReset = CalculateNextResetTime(raidId)
                    timeLeft = nextReset and (nextReset - currentTime) or 0
                end
                if myList[raidId] ~= 0 then
                    GameTooltip:AddLine("  |cffff0000" .. raidInfo.name .. "|cffff0000 - 锁定ID: " .. myList[raidId] .. " (重置: " .. FormatTimeLeft(timeLeft) .. ")")
                else
                    GameTooltip:AddLine("  |cff00ff00" .. raidInfo.name .. "|r - 未锁定 (重置: " .. FormatTimeLeft(timeLeft) .. ")")
                end
            end
        end
        GameTooltip:AddLine(" ")
    end
    
    GameTooltip:AddLine("|cffaaaaaa最后更新: " .. date("%H:%M:%S", lastUpdateTime) .. "|r")
    GameTooltip:AddLine("|cffaaaaaa右键点击手动刷新|r")
    GameTooltip:Show()
end

diminfo_Instance:SetScript("OnEnter", ShowRaidCDTooltip)
diminfo_Instance:SetScript("OnLeave", function() GameTooltip:Hide() end)

diminfo_Instance:SetScript("OnMouseDown", function()
    if arg1 == "RightButton" then
        ForceUpdateRaidData()
        ShowRaidCDTooltip()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00团本CD信息已手动刷新|r")
    end
end)

-- =============================================================================
-- 事件触发[cite: 1]
-- =============================================================================

local function Schedule(delay, func)
    local frame = CreateFrame("Frame")
    local elapsed = 0
    frame:SetScript("OnUpdate", function()        
        local sinceLastUpdate = arg1 or 0
        elapsed = elapsed + sinceLastUpdate
        if elapsed >= delay then
            func()
            this:SetScript("OnUpdate", nil)
        end
    end)
end

diminfo_Instance:RegisterEvent("PLAYER_ENTERING_WORLD")
diminfo_Instance:RegisterEvent("PLAYER_REGEN_ENABLED")
diminfo_Instance:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        RAID_CONFIG, CURRENT_SERVER_NAME = GetCurrentServerConfig()
        RAID_NAME_TO_ID = CreateRaidNameToIDMap()
        Schedule(1, function() ForceUpdateRaidData() end)
    end
end)

UpdateDisplay()