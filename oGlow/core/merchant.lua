-- Globally used
local G = getfenv(0)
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

-- Merchant
local GetMerchantItemLink = GetMerchantItemLink

local numPage = MERCHANT_ITEMS_PER_PAGE

-- Addon
local MerchantFrame = MerchantFrame

local update = function()
	if(MerchantFrame.selectedTab == 1) then
		-- 回购栏每页只查一次（原来循环里每格都查 GetBuybackItemInfo + GetItemInfoByName）。
		local buybackName = GetBuybackItemInfo(GetNumBuybackItems())
		local BuyBackbutton = G["MerchantBuyBackItemItemButton"]
		local buybackQ = buybackName and oGlow_GetQualityByName(buybackName)
		for i=1, numPage do
			local index = (((MerchantFrame.page - 1) * numPage) + i)
			local link = GetMerchantItemLink(index)
			local button = G["MerchantItem"..i.."ItemButton"]
			
			if(link and not oGlow.preventMerchant) then
				local _, _, q = GetItemInfo(string.match(link, "item:(%d+)"))
				oGlow(button, q)
			elseif(button.bc) then
				button.bc:Hide()
			end
			
			if buybackName and not oGlow.preventMerchant then
				oGlow(BuyBackbutton, buybackQ)
			elseif(BuyBackbutton.bc) then
				BuyBackbutton.bc:Hide()
			end
		end
	else
		for i=1, 12 do
			local index = (((MerchantFrame.page - 1) * 12) + i)
			local link = GetBuybackItemInfo(index)
			local button = G["MerchantItem"..i.."ItemButton"]

			if(link and not oGlow.preventBuyback) then
				local q = oGlow_GetQualityByName(link)
				oGlow(button, q)
			elseif(button.bc) then
				button.bc:Hide()
			end
		end
	end
end

hooksecurefunc("MerchantFrame_Update", update)
oGlow.updateMerchant = update
