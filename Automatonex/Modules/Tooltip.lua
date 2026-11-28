assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_Tooltip = Automaton:NewModule("Tooltip")
Automaton_Tooltip.modulename = "鼠标提示增强"
Automaton_Tooltip.moduledesc = "鼠标提示增强功能"
Automaton_Tooltip.options = {
    showitemid = {
        type = 'toggle',
        name = "显示物品ID",
        desc = "显示物品ID",
        get = function() return Automaton_Tooltip.db.profile.showitemid end,
        set = function(v) Automaton_Tooltip.db.profile.showitemid = v end,
    },
    showResistance = {
        type = "toggle",
        name = "目标护甲和抗性",
        desc = "鼠标提示显示目标的护甲和抗性",
        get = function() return Automaton_Tooltip.db.profile.showResistance end,
        set = function(v) Automaton_Tooltip.db.profile.showResistance = v end,
    },
    showgather = {
        type = "toggle",
        name = "采集等级",
        desc = "在鼠标放到矿或草药上时，鼠标提示中显示采集需要的技能等级。",
        get = function() return Automaton_Tooltip.db.profile.showgather end,
        set = function(v) Automaton_Tooltip.db.profile.showgather = v end,
    },
    showReputation = {  
        type = "toggle",
        name = "显示目标声望",
        desc = "鼠标提示显示目标的声望信息",
        get = function() return Automaton_Tooltip.db.profile.showReputation end,
        set = function(v) Automaton_Tooltip.db.profile.showReputation = v end,
    },
    showWishInfo = {  
        type = "toggle",
        name = "显示玩家许愿信息",
        desc = "鼠标提示显示目标玩家的许愿物品及分数",
        get = function() return Automaton_Tooltip.db.profile.showWishInfo end,
        set = function(v) Automaton_Tooltip.db.profile.showWishInfo = v end,
    },
    -- 添加玩家印象开关配置
    showImpression = {  
        type = "toggle",
        name = "显示玩家印象",
        desc = "鼠标提示显示目标玩家的印象信息",
        get = function() return Automaton_Tooltip.db.profile.showImpression end,
        set = function(v) Automaton_Tooltip.db.profile.showImpression = v end,
    },
}

------------------------------
--      Initialization      --
------------------------------
function Automaton_Tooltip:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("Automaton_Tooltip")
    Automaton:RegisterDefaults("Automaton_Tooltip", "profile", {
        disabled = false,
        showitemid = true,
        showResistance = false,
        showgather = true,
        showReputation = true,  
        showWishInfo = true,    
        showImpression = true,  -- 添加默认配置
    })
    Automaton:SetDisabledAsDefault(self, "Automaton_Tooltip")
    self:RegisterOptions(self.options)
    if not self.f then
        self.f = CreateFrame("Frame", "tipFormat", GameTooltip)
    end
end

-- 物品数量缓存（按物品链接；背包变化时清空）
local tooltipItemCountCache = {}

function Automaton_Tooltip:OnEnable()
    self:HookScript(self.f, "OnShow")
    self:HookScript(self.f, "OnHide")
    self:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    self:RegisterEvent("BAG_UPDATE")
end

function Automaton_Tooltip:BAG_UPDATE()
    for k in pairs(tooltipItemCountCache) do tooltipItemCountCache[k] = nil end
end

function Automaton_Tooltip:OnDisable()
    self.f:Hide()
    self:UnhookAll()
    self:UnregisterAllEvents()
end

function Automaton_Tooltip:OnHide(object)
    GameTooltip.itemLink = nil
    GameTooltip.itemCount = nil
    self.hooks[self.f]["OnHide"](self.f, object)
end

function Automaton_Tooltip:OnShow(object)
    if self:FormatItemTooltip(GameTooltip) then
        return
    else
        self.hooks[self.f]["OnShow"](self.f, object)
        if UnitExists("mouseover") then return end
        self:ShowObj()
    end
end

-- 添加显示抗性和护甲的函数
function Automaton_Tooltip:ShowMouseoverResist(unit)
    -- 检查单位是否敌对或中立
    local reaction = UnitReaction("player", unit)
    local isHostileOrNeutral = reaction and (reaction <= 4) -- 4及以下为中立或敌对

    local Moresist = UnitResistance
    local GetFire, GetFrost, GetNature, GetShadow, GetArmor = Moresist(unit, 2), Moresist(unit, 4), Moresist(unit, 3),
        Moresist(unit, 5), UnitArmor(unit)
    --火抗、冰抗
    if GetFire ~= 0 and GetFrost == 0 then
        GameTooltip:AddLine("|cffFF0000火抗" .. GetFire)
    elseif GetFire == 0 and GetFrost ~= 0 then
        GameTooltip:AddLine("|cff4AE8F5冰抗" .. GetFrost)
    elseif GetFire ~= 0 and GetFrost ~= 0 then
        GameTooltip:AddLine("|cffFF0000火抗" .. GetFire .. " " .. "|cff4AE8F5冰抗" .. GetFrost)
    end
    --自抗、暗抗
    if GetNature ~= 0 and GetShadow == 0 then
        GameTooltip:AddLine("|cff00FF00自抗" .. GetNature)
    elseif GetNature == 0 and GetShadow ~= 0 then
        GameTooltip:AddLine("|cffFF00FF暗抗" .. GetShadow)
    elseif GetNature ~= 0 and GetShadow ~= 0 then
        GameTooltip:AddLine("|cff00FF00自抗" .. GetNature .. " " .. "|cffFF00FF暗抗" .. GetShadow)
    end
    --护甲 - 只显示敌方和中立单位的
    if GetArmor ~= 0 and isHostileOrNeutral then
        GameTooltip:AddLine("护甲" .. GetArmor)
    end
end

-- 获取单位声望信息
local function zGetUnitFaction(unit)
    local id = UnitReaction(unit, "player")
    if not id then return "" end
    if id > 6 then
        -- 从tooltip中提取阵营标签
        local label
        for i = GameTooltip:NumLines(), 1, -1 do
            label = getglobal("GameTooltipTextLeft"..i):GetText()
            if label and label ~= PVP_ENABLED then break end
        end
        -- 匹配阵营信息以获取精确声望等级
        local name, standingId, isHeader
        for i = 1, GetNumFactions() do
            name, _, standingId, _, _, _, _,_, isHeader = GetFactionInfo(i)
            if not isHeader and name == label then
                id = standingId
                break
            end
        end
    end
    -- 格式化声望文本（带颜色）
    local ret = GetText("FACTION_STANDING_LABEL"..id, UnitSex("player"))
    if id == 5 then ret = format("|cff33CC33%s|r", ret)
    elseif id == 6 then ret = format("|cff33CCCC%s|r", ret)
    elseif id == 7 then ret = format("|cffFF6633%s|r", ret)
    elseif id == 8 then ret = format("|cffDD33DD%s|r", ret) end
    return ret
end

-- 添加处理物品第一行文本的函数
local function FirstLineText(text)
    if not text then return end
    local result
    if strfind(text, "Mailbox") then
        result = "邮箱"
    elseif strfind(text, "Grave of ") then
        local _, _, name, level = strfind(text, "Grave of (.+) %(level (%d+)%)")
        if name and level then
            result = format("%s 的坟墓(等级 %s)", name, level)
        end
    elseif Automaton.t.obj[text] then
        result = Automaton.t.obj[text]
    elseif Automaton.t.herbmini[text] then
        result = text
    elseif strfind(text, "需要") then
        result = text
    end
    return result
end

-- 添加显示物品的函数
function Automaton_Tooltip:ShowObj()
    if not self.db.profile.showgather then return end
    local lines = {}
    local text, r, g, b, a, strex
    for i = 1, GameTooltip:NumLines() do
        text = FirstLineText(getglobal('GameTooltipTextLeft' .. i):GetText())
        if not text then break end
        r, g, b, a = getglobal('GameTooltipTextLeft' .. i):GetTextColor()
        lines[i] = { text = text, r = r, g = g, b = b, a = a }
    end

    if getn(lines) > 0 then
        GameTooltip:ClearLines()
        for i, val in pairs(lines) do
            if i == 1 then
                strex = Automaton.t.herbmini[val.text] or ""
                GameTooltip:SetText(val.text)
            else
                if self.db.profile.showgather and strex then
                    GameTooltip:AddLine(val.text .. strex, val.r, val.g, val.b, val.a)
                else
                    GameTooltip:AddLine(val.text, val.r, val.g, val.b, val.a)
                end
            end
        end
        GameTooltip:Show()
    end
end

function Automaton_Tooltip:UPDATE_MOUSEOVER_UNIT()
    local unit = "mouseover"

    -- 显示鼠标提示目标抗性
    if self.db.profile.showResistance then
        self:ShowMouseoverResist("mouseover")
    end

    -- 显示目标声望
    if self.db.profile.showReputation and UnitExists(unit) 
        and not UnitIsPlayer(unit) 
        and not (UnitPlayerControlled(unit) and not UnitIsPlayer(unit)) then
        local repText = zGetUnitFaction(unit)
        if repText and repText ~= "" then
            GameTooltip:AddLine("" .. repText)
        end
    end

    -- 显示玩家许愿信息和DKP分数
    if self.db.profile.showWishInfo and UnitExists(unit) and UnitIsPlayer(unit) then
        local name = UnitName(unit)
        -- 调用XyTracker中的函数获取许愿信息
        if getXyInfo then
            local info = getXyInfo(name)
            -- 仅当存在有效许愿信息时才显示
            if info and info["xy"] and info["xy"] ~= "" and info["xy"] ~= "---未许愿---" then
                local xyText = info["xy"]
                local dkpText = info["dkp"] or 0
                -- 添加带颜色的许愿信息行
                GameTooltip:AddLine(string.format("|cffFFFF00许愿:|r %s |cffFFFF00分数:|r %d", xyText, dkpText))
            end
        end
    end

    -- 添加显示玩家印象功能
    if self.db.profile.showImpression and UnitExists(unit) and UnitIsPlayer(unit) then
        local playerName = UnitName(unit)
        -- 检查数据是否存在
        if SpiritSenseRecData then
            -- 读取特定玩家的印象
            local impression = SpiritSenseRecData[playerName]
            if impression then
                GameTooltip:AddLine(string.format("印象: %s", impression))
            end
        end
    end

    GameTooltip:Show()
end

function Automaton_Tooltip:FormatItemTooltip(tooltip)
    local self = Automaton_Tooltip
    if not tooltip.itemLink then return end

    tooltip.itemCount = IsShiftKeyDown() and tooltip.itemCount or 1
    local _, _, itemId = strfind(tooltip.itemLink, ".*item:(%d+):[%d:]+|h%[(.+)%]|h|.*")
    if not itemId then return end

    local showing = false

    --显示物品ID
    if self.db.profile.showitemid then
        tooltip:AddDoubleLine("物品ID：", itemId)
        showing = true
    end

    if showing then
        tooltip:Show();
    end
    return showing
end

-- 钩子函数，用于获取物品链接
local HookSetHyperlink = GameTooltip.SetHyperlink
function GameTooltip.SetHyperlink(self, itemstring)
    if not itemstring then return end
    local name, linkstr, quality = GetItemInfo(itemstring)
    if name then
        local hex = select(4, GetItemQualityColor(quality))
        GameTooltip.itemLink = hex .. '|H' .. itemstring .. '|h[' .. name .. ']|h' .. FONT_COLOR_CODE_CLOSE
        
        -- 物品数量：按链接缓存，背包变化时清空（原来每次 tooltip 都全扫背包）
        local itemCount = tooltipItemCountCache[linkstr]
        if itemCount == nil then
            itemCount = 0
            -- 遍历所有背包容器（0-4为背包，5-11为银行，这里只算背包）
            for container = 0, 4 do
                for slot = 1, GetContainerNumSlots(container) do
                    local itemLink = GetContainerItemLink(container, slot)
                    if itemLink and itemLink == linkstr then
                        local count = select(2, GetContainerItemInfo(container, slot))
                        itemCount = itemCount + (count or 0)
                    end
                end
            end
            tooltipItemCountCache[linkstr] = itemCount
        end
        GameTooltip.itemCount = itemCount
    end
    return HookSetHyperlink(self, itemstring)
end

local HookSetBagItem = GameTooltip.SetBagItem
function GameTooltip.SetBagItem(self, container, slot)
    GameTooltip.itemLink = GetContainerItemLink(container, slot)
    _, GameTooltip.itemCount = GetContainerItemInfo(container, slot)
    return HookSetBagItem(self, container, slot)
end

local HookSetQuestLogItem = GameTooltip.SetQuestLogItem
function GameTooltip.SetQuestLogItem(self, itemType, index)
    GameTooltip.itemLink = GetQuestLogItemLink(itemType, index)
    if not GameTooltip.itemLink then return end
    return HookSetQuestLogItem(self, itemType, index)
end

local HookSetQuestItem = GameTooltip.SetQuestItem
function GameTooltip.SetQuestItem(self, itemType, index)
    GameTooltip.itemLink = GetQuestItemLink(itemType, index)
    return HookSetQuestItem(self, itemType, index)
end

local HookSetLootItem = GameTooltip.SetLootItem
function GameTooltip.SetLootItem(self, slot)
    GameTooltip.itemLink = GetLootSlotLink(slot)
    HookSetLootItem(self, slot)
end

local HookSetInventoryItem = GameTooltip.SetInventoryItem
function GameTooltip.SetInventoryItem(self, unit, slot)
    GameTooltip.itemLink = GetInventoryItemLink(unit, slot)
    return HookSetInventoryItem(self, unit, slot)
end

local HookSetLootRollItem = GameTooltip.SetLootRollItem
function GameTooltip.SetLootRollItem(self, id)
    GameTooltip.itemLink = GetLootRollItemLink(id)
    return HookSetLootRollItem(self, id)
end