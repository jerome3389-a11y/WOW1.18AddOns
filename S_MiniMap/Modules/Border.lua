--参考EKMinimap
local border = S_MiniMap:NewModule("S_MiniMapBorder")

function border:OnInitialize()
	local CreateShadow = function(parent, anchor, size)
		local sd = CreateFrame("Frame", nil, parent)
		local framelvl = parent:GetFrameLevel()
			
		sd:ClearAllPoints()
		sd:SetPoint("TOPLEFT", anchor, -size, size)
		sd:SetPoint("BOTTOMRIGHT", anchor, size, -size)
		sd:SetFrameLevel(framelvl == 0 and 0 or framelvl-1)
		sd:SetBackdrop({
			edgeFile = "Interface\\AddOns\\S_MiniMap\\media\\glow.tga",
			edgeSize = size + 1,
		})
			
		sd:SetBackdropBorderColor(0, 0, 0, 1)
			
		return sd
	end
	
	Minimap.BG = CreateShadow(Minimap, Minimap, 8)	--数值控制阴影的厚重程度
end