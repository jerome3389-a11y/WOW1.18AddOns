local onestorage = AceLibrary("OneStorage-2.0")
local lastmoney, income = 0, 0

-- 背包
local diminfo_Bag = CreateFrame("Button", "diminfo_Bag", UIParent)
local Text = diminfo_Bag:CreateFontString(nil, "OVERLAY")
Text:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
Text:SetPoint("LEFT", diminfo_Durability, "RIGHT", 20, 0)
diminfo_Bag:SetAllPoints(Text)

local usedSlots, usedAmmoSlots, usedSoulSlots, usedProfSlots, ammoQuantity, totalSlots
-- 每袋记一份：BAG_UPDATE 只重扫变了的那只袋，其余用缓存（原来每 BAG_UPDATE 全扫 5 袋）。
local diminfo_BagCache = {}
local function diminfo_ScanBag(bag)
	local slots = GetContainerNumSlots(bag) or 0
	local tmp, qty = 0, 0
	for slot = 1, slots do
		local texture, itemCount = GetContainerItemInfo(bag, slot)
		if( texture) then
			tmp = tmp + 1
			qty = qty + itemCount
		end
	end
	local isAmmo, isSoul, isProf = onestorage:GetBagTypes(bag)
	local kind = isAmmo and "ammo" or isSoul and "soul" or isProf and "prof" or "normal"
	diminfo_BagCache[bag] = { used = tmp, qty = qty, total = slots, kind = kind }
end
local function OnEvent()
	-- 是否有箭袋、灵魂袋、专业袋的情况
	if event == "BAG_UPDATE" and arg1 and arg1 >= 0 and arg1 <= 4 and diminfo_BagCache[arg1] then
		diminfo_ScanBag(arg1)
	else
		for bag = 0, 4 do diminfo_ScanBag(bag) end
	end
	usedSlots, usedAmmoSlots, usedSoulSlots, usedProfSlots, ammoQuantity, totalSlots = 0, 0, 0, 0, 0, 0
	for bag = 0, 4 do
		local entry = diminfo_BagCache[bag]
		if entry then
			if entry.kind == "ammo" then
				usedAmmoSlots = usedAmmoSlots + entry.used
				ammoQuantity = ammoQuantity + entry.qty
			elseif entry.kind == "soul" then
				usedSoulSlots = usedSoulSlots + entry.used
			elseif entry.kind == "prof" then
				usedProfSlots = usedProfSlots + entry.used
			else
				usedSlots = usedSlots + entry.used
				totalSlots = totalSlots + entry.total
			end
		end
	end
	
	freeSlots = totalSlots - usedSlots

	Text:SetText("背包"..HexColors(SetPercentColor(freeSlots, totalSlots))..freeSlots.."|r")
end

--鼠标提示
diminfo_Bag:SetScript("OnEnter", function()
	GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT")
	GameTooltip:ClearLines()
	GameTooltip:AddLine("背包")
	GameTooltip:AddLine("左键:背包", .3, 1, .6)
	if IsAddOnLoaded("Bagnon_Forever") then
		GameTooltip:AddLine("右键:银行", .3, 1, .6)
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("容量 "..usedSlots.."/"..totalSlots)
	if ammoQuantity and ammoQuantity > 0 then
		GameTooltip:AddLine("弹药 "..ammoQuantity)
	elseif usedSoulSlots and usedSoulSlots > 0 then
		GameTooltip:AddLine("灵魂碎片 "..usedSoulSlots)
	end
	GameTooltip:Show()
end)

diminfo_Bag:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function OnClick()
	if arg1 == "LeftButton" then
		OpenAllBags()
	else
		if IsAddOnLoaded("Bagnon_Forever") and BagnonFrame_Toggle then
			BagnonFrame_Toggle("Banknon")
		end
	end
end

diminfo_Bag:RegisterEvent("PLAYER_LOGIN")
diminfo_Bag:RegisterEvent("BAG_UPDATE")
diminfo_Bag:SetScript("OnEvent", OnEvent)
diminfo_Bag:SetScript("OnMouseDown", function() OnClick() end)