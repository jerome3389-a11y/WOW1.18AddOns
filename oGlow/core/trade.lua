-- Globally used
local _G = getfenv(0)
local oGlow = oGlow

-- A40: name -> item quality, only real (non-nil) results stored; quality 0
-- is a valid cached value, distinguished from nil. Whole-table drop at
-- 500 entries.
local oGlow_QualityByName = {}
local oGlow_QualityByNameCount = 0
local function oGlow_GetQualityByName(name)
	local q = oGlow_QualityByName[name]
	if q ~= nil then return q end
	local _, _, quality = GetItemInfoByName(name)
	if quality ~= nil then
		if oGlow_QualityByNameCount >= 500 then
			oGlow_QualityByName = {}
			oGlow_QualityByNameCount = 0
		end
		oGlow_QualityByName[name] = quality
		oGlow_QualityByNameCount = oGlow_QualityByNameCount + 1
	end
	return quality
end

hooksecurefunc("TradeFrame_UpdatePlayerItem", function(id)
	local tradeItemButton = _G["TradePlayerItem"..id.."ItemButton"]
	local tradeItemName = _G["TradePlayerItem"..id.."Name"]

	local name, _, _, quality = GetTradePlayerItemInfo(id)

	if name and not oGlow.preventTrade then
		tradeItemName:SetTextColor(GetItemQualityColor(quality))
		
		local q = oGlow_GetQualityByName(name)
		oGlow(tradeItemButton, q or quality)
	elseif(tradeItemButton.bc) then
		tradeItemButton.bc:Hide()
	end
end)

hooksecurefunc("TradeFrame_UpdateTargetItem", function(id)
	local tradeItemButton = _G["TradeRecipientItem"..id.."ItemButton"]
	local tradeItemName = _G["TradeRecipientItem"..id.."Name"]

	local name, _, _, quality = GetTradeTargetItemInfo(id)

	if name and not oGlow.preventTrade then
		tradeItemName:SetTextColor(GetItemQualityColor(quality))

		local q = oGlow_GetQualityByName(name)
		oGlow(tradeItemButton, q or quality)
	elseif(tradeItemButton.bc) then
		tradeItemButton.bc:Hide()
	end
end)
