assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_FreeBagSlots = Automaton:NewModule("FreeBagSlots")
Automaton_FreeBagSlots.modulename = "背包剩余栏位显示"
Automaton_FreeBagSlots.moduledesc = "在背包栏位处显示背包剩余空位"
Automaton_FreeBagSlots.options = {}

-- 包类型名（GetItemInfo 第 5/6 返回是本地化名；取值与 OneStorage-2.0 的 L 表一致）
local bagTypeNames
if GetLocale() == "zhCN" then
	bagTypeNames = { Quiver = "箭袋", SoulBag = "灵魂袋", Container = "背包", Bag = "包裹" }
else
	bagTypeNames = { Quiver = "Quiver", SoulBag = "Soul Bag", Container = "Container", Bag = "Bag" }
end

-- 内联自 OneStorage-2.0:GetBagTypes（:157-165）：纯原版 API，
-- 不再依赖 OneStorage 库。bag <= 0（背包本体）返回空，与原库一致。
local function GetBagTypes(bag)
	if bag <= 0 then return end
	local _, _, id = strfind(GetInventoryItemLink("player", ContainerIDToInventoryID(bag)) or "", "item:(%d+)")
	if id then
		local _, _, _, _, itemType, subType = GetItemInfo(id)
		return (itemType == bagTypeNames.Quiver or false), (subType == bagTypeNames.SoulBag or false), ((itemType == bagTypeNames.Container and not (subType == bagTypeNames.Bag or subType == bagTypeNames.SoulBag)) or false)
	end
end

------------------------------
--      Initialization      --
------------------------------
function Automaton_FreeBagSlots:OnInitialize()
    self:RegisterOptions(self.options)
end

function Automaton_FreeBagSlots:OnEnable()
    self:RegisterEvent('BAG_UPDATE')
    self:RegisterEvent('PLAYER_LOGIN')
    self:RegisterEvent('BANKFRAME_OPENED')
    self:RegisterEvent('BANKFRAME_CLOSED')
    self:UpdateDisplay()
end

function Automaton_FreeBagSlots:OnDisable()
    self:UnregisterAllEvents()
end

-- 获取背包信息（包类型分类已内联，不再依赖 OneStorage 库）
function Automaton_FreeBagSlots:GetBagInfo()
    local usedSlots, usedAmmoSlots, usedSoulSlots, usedProfSlots, ammoQuantity, totalSlots = 0, 0, 0, 0, 0, 0
    local Bags = {0, 1, 2, 3, 4}
    
    for _, bag in ipairs(Bags) do
        local tmp, qty = 0, 0
        for slot = 1, GetContainerNumSlots(bag) do
            local texture, itemCount = GetContainerItemInfo(bag, slot)
            if texture then
                tmp = tmp + 1
                qty = qty + itemCount
            end
        end
            
        local isAmmo, isSoul, isProf = GetBagTypes(bag)
            
        if isAmmo then
            usedAmmoSlots = usedAmmoSlots + tmp
            ammoQuantity = ammoQuantity + qty
        elseif isSoul then
            usedSoulSlots = usedSoulSlots + tmp
        elseif isProf then
            usedProfSlots = usedProfSlots + tmp
        else
            usedSlots = usedSlots + tmp
            totalSlots = totalSlots + GetContainerNumSlots(bag)
        end
    end
    
    local freeSlots = totalSlots - usedSlots
    return freeSlots, totalSlots
end

-- 更新显示的函数
function Automaton_FreeBagSlots:UpdateDisplay()
    local freeSlots, totalSlots = self:GetBagInfo()
    
    local bagIconBtn = MainMenuBarBackpackButton or MyBagButton
    if MyBagButton and MyBagButton:IsVisible() then
        bagIconBtn = MyBagButton
    end
    if not bagIconBtn then return end
    
    if not bagIconBtn.text then
        bagIconBtn.text = bagIconBtn:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
        bagIconBtn.text:SetTextColor(1, 1, 1)
        bagIconBtn.text:SetFont(STANDARD_TEXT_FONT, 24, 'OUTLINE')
        bagIconBtn.text:SetPoint('CENTER', bagIconBtn, 'CENTER', 0, 0)
        bagIconBtn.text:SetDrawLayer('OVERLAY', 2)
    end
    
    local slotText
    if freeSlots == 0 then
        slotText = "|CFFFF0000已满|r"  -- 红色显示"已满"
    else
        slotText = string.format('|CFF00FF00%s|r', freeSlots)  -- 绿色显示数字
    end
    
    bagIconBtn.text:SetText(slotText)
end

-- 事件处理
function Automaton_FreeBagSlots:BAG_UPDATE()
    self:UpdateDisplay()
end

function Automaton_FreeBagSlots:PLAYER_LOGIN()
    self:UpdateDisplay()
end

function Automaton_FreeBagSlots:BANKFRAME_OPENED()
    self:UpdateDisplay()
end

function Automaton_FreeBagSlots:BANKFRAME_CLOSED()
    self:UpdateDisplay()
end
---------------------------------------------------


---------------------------------------------------
