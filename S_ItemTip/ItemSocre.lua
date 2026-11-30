--Shagu的装备评分，修改by狗血编剧男
--鼠标
--20261123修复多插件抢参数判定
local LIDL = LibStub("LibItemLevel-1.0")

ItemSocre = CreateFrame( "Frame" , "ItemSocreTooltip", GameTooltip )
ItemSocre:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
ItemSocre:SetScript("OnEvent", function()
	local score, r, g, b = ItemSocre:ScanUnit("mouseover")
	if score and score > 0 then
		GameTooltip:AddLine("装备等级 " .. score, r,g,b)
		GameTooltip:Show()
	end
end)

ItemSocre:SetScript("OnShow", function()
	if GameTooltip.itemLink then
		local _, _, itemID = string.find(GameTooltip.itemLink, "item:(%d+)")
		local _, _, itemLink = string.find(GameTooltip.itemLink, "(item:%d+:%d+:%d+:%d+)")

		local n = tonumber(itemID)
		local query = itemLink or n
		-- Game API gives the item level directly (4th return of GetItemInfo);
		-- the hardcoded table is only the fallback for uncached items.
		local _, _, itemRarity, itemLevel
		if query then
			_, _, itemRarity, itemLevel = GetItemInfo(query)
		end
		if not itemLevel or itemLevel == 0 then
			itemLevel = n and LIDL and LIDL.Item_Level and LIDL.Item_Level[n] or 0
		end
		if query and itemLevel > 0 then
			if itemRarity then
				local score = ItemSocre:Calculate(itemRarity, itemLevel)
				if score and score > 0 then
					GameTooltip:AddLine("物品等级 " .. score, 1, 1, 0)
					GameTooltip:Show()
				end
			end
		end
	end
end)

ItemSocre:SetScript("OnHide", function()
	GameTooltip.itemLink = nil
end)

--玩家
-- StatCompareSelfFrame 未必存在：StatCompare.xml 的 CharStats.lua /
-- SpellsStats.lua 两处 <Script> 路径失效（文件在子目录），XML 在此中止加载，
-- 帧从未创建。只在帧存在时才挂事件，否则此处报错会中止整文件，后面的
-- Calculate / ScanUnit / 提示钩子都无法定义，悬停就一直报错。
if IsAddOnLoaded("StatCompare") and StatCompareSelfFrame then
	StatCompareSelfFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	StatCompareSelfFrame:RegisterEvent("UNIT_NAME_UPDATE")
	StatCompareSelfFrame:RegisterEvent("UNIT_PORTRAIT_UPDATE")
	StatCompareSelfFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
	StatCompareSelfFrame:RegisterEvent("BAG_UPDATE")
	StatCompareSelfFrame:SetScript("OnEvent", function()
		local score, r, g, b = ItemSocre:ScanUnit("player")
		if score and score > 0 then
			PlayerItemGS:SetText("装备等级: " .. score)
			PlayerItemGS:SetTextColor(r, g, b)
		else
			PlayerItemGS:SetText()
		end
	end)
end

--目标
ItemSocreHookInspectUnit = InspectUnit
function InspectUnit(unit)
	ItemSocreHookInspectUnit(unit)
	local score, r, g, b = ItemSocre:ScanUnit("target")
	-- TargetItemGS 与 StatCompareSelfFrame 同一份 XML 所建，帧不存在时它也是 nil；
	-- 不判空的话，本钩子一装上，第一次 InspectUnit 就会在这里报错。
	if IsAddOnLoaded("StatCompare") and TargetItemGS then
		if score and score > 0 then
			TargetItemGS:SetText("装备等级 " .. score)
			TargetItemGS:SetTextColor(r, g, b)
		else
			TargetItemGS:SetText()
		end
	end
end

function ItemSocre:Calculate(rarity, ilvl)
	if not rarity then return nil end
	return ilvl
end

function ItemSocre:ScanUnit(unit)
	if not unit or not UnitIsPlayer(unit) then return nil end

	local count, score, r, g, b = 0, 0, 1, 1, 0
	local itemTbl = LIDL and LIDL.Item_Level
	if not itemTbl then return nil end

	for i = 1, 19 do
		local link = GetInventoryItemLink(unit, i)
		if link then
			local _, _, itemID = string.find(link, "item:(%d+)")
			local _, _, itemLink = string.find(link, "(item:%d+:%d+:%d+:%d+)")
			local n = tonumber(itemID)
			local query = itemLink or n
			-- Game API gives the item level directly (4th return of GetItemInfo);
			-- the hardcoded table is only the fallback for uncached items.
			local itemName, _, itemRarity, itemLevel
			if query then
				itemName, _, itemRarity, itemLevel = GetItemInfo(query)
			end
			if not itemLevel or itemLevel == 0 then
				itemLevel = n and itemTbl[n] or 0
			end

			if query and itemLevel > 0 then
				if itemName and itemRarity then
					score = score + ItemSocre:Calculate(itemRarity, itemLevel)
					count = count + 1
				end
			end
		end
	end

	if count <= 0 then return nil end
	score = tonumber(string.format("%0.1f", (score / count)))

	if score and score > 0 then
		return score, r, g, b
	end
	return nil
end

-- 按名取链接：直接问游戏（GetItemInfo 接受物品名，Automatonex/Gossip.lua:224、
-- MTSL skill_detail_frame.lua:290 同款用法），命中才缓存；未缓存时返回 nil，
-- 下次悬停再问（与原来全表扫不到未缓存物品的结果一致）。
local itemLinkByNameCache = {}
function ItemSocre:GetItemLinkByName(name)
	if not name then return nil end
	local cached = itemLinkByNameCache[name]
	if cached then return cached end
	local itemName, hyperLink, itemQuality = GetItemInfo(name)
	if itemName and hyperLink and itemQuality then
		local _, _, _, hex = GetItemQualityColor(tonumber(itemQuality))
		local link = hex.. "|H"..hyperLink.."|h["..itemName.."]|h|r"
		itemLinkByNameCache[name] = link
		return link
	end
	return nil
end

-- hooks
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

local HookSetInboxItem = GameTooltip.SetInboxItem
function GameTooltip.SetInboxItem(self, mailID, attachmentIndex)
	local itemName, itemTexture, inboxItemCount, inboxItemQuality = GetInboxItem(mailID)
	GameTooltip.itemLink = ItemSocre:GetItemLinkByName(itemName)
	return HookSetInboxItem(self, mailID, attachmentIndex)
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

local HookSetMerchantItem = GameTooltip.SetMerchantItem
function GameTooltip.SetMerchantItem(self, merchantIndex)
	GameTooltip.itemLink = GetMerchantItemLink(merchantIndex)
	return HookSetMerchantItem(self, merchantIndex)
end

local HookSetCraftItem = GameTooltip.SetCraftItem
function GameTooltip.SetCraftItem(self, skill, slot)
	GameTooltip.itemLink = GetCraftReagentItemLink(skill, slot)
	return HookSetCraftItem(self, skill, slot)
end

local HookSetCraftSpell = GameTooltip.SetCraftSpell
function GameTooltip.SetCraftSpell(self, slot)
	GameTooltip.itemLink = GetCraftItemLink(slot)
	return HookSetCraftSpell(self, slot)
end

local HookSetTradeSkillItem = GameTooltip.SetTradeSkillItem
function GameTooltip.SetTradeSkillItem(self, skillIndex, reagentIndex)
	if reagentIndex then
		GameTooltip.itemLink = GetTradeSkillReagentItemLink(skillIndex, reagentIndex)
	else
		GameTooltip.itemLink = GetTradeSkillItemLink(skillIndex)
	end
	return HookSetTradeSkillItem(self, skillIndex, reagentIndex)
end

local HookSetAuctionSellItem = GameTooltip.SetAuctionSellItem
function GameTooltip.SetAuctionSellItem(self)
	local itemName, _, itemCount = GetAuctionSellItemInfo()
	GameTooltip.itemCount = itemCount
	GameTooltip.itemLink = ItemSocre:GetItemLinkByName(itemName)
	return HookSetAuctionSellItem(self)
end

local HookSetTradePlayerItem = GameTooltip.SetTradePlayerItem
function GameTooltip.SetTradePlayerItem(self, index)
	GameTooltip.itemLink = GetTradePlayerItemLink(index)
	return HookSetTradePlayerItem(self, index)
end

local HookSetTradeTargetItem = GameTooltip.SetTradeTargetItem
function GameTooltip.SetTradeTargetItem(self, index)
	GameTooltip.itemLink = GetTradeTargetItemLink(index)
	return HookSetTradeTargetItem(self, index)
end