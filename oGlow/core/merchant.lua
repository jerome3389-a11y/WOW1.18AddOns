-- Globally used
local G = getfenv(0)
local oGlow = oGlow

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
		local _, _, buybackQ = buybackName and GetItemInfoByName(buybackName)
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
				local _, _, q = GetItemInfoByName(link)
				oGlow(button, q)
			elseif(button.bc) then
				button.bc:Hide()
			end
		end
	end
end

hooksecurefunc("MerchantFrame_Update", update)
oGlow.updateMerchant = update
