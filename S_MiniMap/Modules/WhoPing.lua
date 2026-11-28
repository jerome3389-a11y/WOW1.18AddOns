--谁点击了小地图
local WhoPingMiniMap = CreateFrame("MessageFrame", "WhoPingMiniMap", UIParent)
WhoPingMiniMap:SetWidth(200)
WhoPingMiniMap:SetHeight(35)
WhoPingMiniMap:SetPoint("TOP", 0, -80)
WhoPingMiniMap:SetInsertMode("TOP")
WhoPingMiniMap:SetFrameStrata("HIGH")
WhoPingMiniMap:SetToplevel(true)
WhoPingMiniMap:SetFontObject(GameFontNormal)

WhoPingMiniMap:RegisterEvent("MINIMAP_PING")
WhoPingMiniMap:SetScript("OnEvent", function()
	if (event == "MINIMAP_PING") then
		WhoPingMiniMap:AddMessage(UnitName(arg1).."点击了小地图")
		WhoPingMiniMap:SetTimeVisible(0.2)
	end
end)