
local function AddItemCount(db, char, pos, itemLink, itemCount)
	if not db or not char or not pos or not db[char] or not db[char][pos] then return end
	if not itemLink or not itemCount or itemCount <= 1 then return end
	local _, _, itemName = string.find(itemLink, "%[(.-)%]")
	if itemName then
		db[char][pos][itemName] = (db[char][pos][itemName] or 0) + itemCount
	end
end

function resetDB()
	S_CountDB = {}
	S_CountDB[currentCharacter] = {}
end

function InventoryCounter_UpdateBagsAndBank()
	S_Position = "银行"
	S_CountDB[currentCharacter][S_Position] = nil
	S_CountDB[currentCharacter][S_Position] = {}

	for bag = -1, 10 do
		if bag == 0 then
			S_Position = "背包"
			S_CountDB[currentCharacter][S_Position] = nil
			S_CountDB[currentCharacter][S_Position] = {}
		end
		if bag == 5 then
			S_Position = "银行"
		end
		local bagSize = GetContainerNumSlots(bag)
		if bagSize > 0 then
			for slot = 1, bagSize do
				local _, itemCount = GetContainerItemInfo(bag, slot)
				local itemLink = GetContainerItemLink(bag, slot)
				AddItemCount(S_CountDB, currentCharacter, S_Position, itemLink, itemCount)
			end
		end
	end
end

-- 每袋一份内存分表：BAG_UPDATE 只重扫变了的那只袋，再由分表汇总出保存的背包合计
--（与原来全袋重扫的合计完全一致；分表本身不存盘，登录时建一次）。
local S_ItemTip_BagCounts = {}
function S_ItemTip_RescanBag(bag)
	local counts = {}
	local bagSize = GetContainerNumSlots(bag)
	if bagSize and bagSize > 0 then
		for slot = 1, bagSize do
			local _, itemCount = GetContainerItemInfo(bag, slot)
			local itemLink = GetContainerItemLink(bag, slot)
			if itemLink and itemCount and itemCount > 1 then
				local _, _, itemName = string.find(itemLink, "%[(.-)%]")
				if itemName then counts[itemName] = (counts[itemName] or 0) + itemCount end
			end
		end
	end
	S_ItemTip_BagCounts[bag] = counts
end
function S_ItemTip_RebuildBackpack()
	if not S_CountDB or not currentCharacter or not S_CountDB[currentCharacter] then return end
	S_CountDB[currentCharacter]["背包"] = {}
	for _, counts in pairs(S_ItemTip_BagCounts) do
		for itemName, itemCount in pairs(counts) do
			S_CountDB[currentCharacter]["背包"][itemName] = (S_CountDB[currentCharacter]["背包"][itemName] or 0) + itemCount
		end
	end
end

S_ItemTip_Frame = CreateFrame("Frame", "S_ItemTip_Frame", GameTooltipTemplate)
S_ItemTip_Frame:RegisterEvent("VARIABLES_LOADED")
S_ItemTip_Frame:RegisterEvent("BAG_UPDATE")
S_ItemTip_Frame:RegisterEvent("BANKFRAME_OPENED")
S_ItemTip_Frame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
S_ItemTip_Frame:SetScript("OnEvent", function (self)
	if event == "VARIABLES_LOADED" then
		currentCharacter = UnitName("player")
		if not S_CountDB then
			S_CountDB = {}
		end
		if not S_CountDB[currentCharacter] then
			S_CountDB[currentCharacter] = {}
		end
		for b = 0, 4 do S_ItemTip_RescanBag(b) end
	end

	if event == "BAG_UPDATE" then
		if S_CountDB and currentCharacter and S_CountDB[currentCharacter] then
			local bag = arg1
			if bag and bag >= 0 and bag <= 4 then
				S_ItemTip_RescanBag(bag)
			else
				for b = 0, 4 do S_ItemTip_RescanBag(b) end
			end
			S_ItemTip_RebuildBackpack()
		end
	end
	if event == "BANKFRAME_OPENED" then
		InventoryCounter_UpdateBagsAndBank()
	end
	if event == "PLAYERBANKSLOTS_CHANGED" then
		InventoryCounter_UpdateBagsAndBank()
	end
end)

S_ItemTipCountFrame = CreateFrame("Frame", "S_ItemTipCountFrame", GameTooltip)

S_ItemTipCountFrame:SetScript("OnShow", function(self)
	if S_CountDB then
		local lbl = getglobal("GameTooltipTextLeft1")
		local lbl2 = getglobal("GameTooltipTextLeft2")
		local tipsframe = GetMouseFocus() and GetMouseFocus():GetName() or ""
		local notQuestBind = not (lbl2 and lbl2:GetText() == ITEM_BIND_QUEST)
		if lbl and (tipsframe ~= "WorldFrame") and (tipsframe ~= "Minimap") and not string.find(tipsframe, "pfMiniMapPin") and notQuestBind then
			local itemName, totalCount, initLineAdded = lbl:GetText(), 0, nil
			for char,_ in pairs(S_CountDB) do
				for slot,_ in pairs(S_CountDB[char]) do
					local count = S_CountDB[char][slot][itemName]
					if count then
						if not initLineAdded then
							GameTooltip:AddLine(" ", 0, 0, 0, 0)
							initLineAdded = true
						end
						totalCount = totalCount + count
						GameTooltip:AddDoubleLine(char .. "[" .. slot .. "]", count, 0.65, 0.75, 0.85, 0.65, 0.75, 0.85)
					end
				end
			end
			if (totalCount > 1) then
				GameTooltip:AddDoubleLine("合计", totalCount, 0, 0.8, 1, 0, 0.8, 1)
			end
			if initLineAdded then
				GameTooltip:Show()
			end
		end
	end
end)

S_ItemTipCountFrame:SetScript("OnHide", function()
	GameTooltip:Hide()
end)