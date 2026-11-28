-- Babel-style chrome for ATSW2 (self-contained; same pack on Capycraft and Turtle).
-- Outer / chrome controls: dark + DF gold. Materials parchment / reagent icons: frozen.

ATSW_BabelChrome = ATSW_BabelChrome or {}

local GOLD = { 1, 0.85, 0.1, 1 }
local GOLD_MUTED = { 0.55, 0.5, 0.2, 1 }
local PANEL_BG = { 0.08, 0.08, 0.08, 0.92 }
local WINDOW_BG = { 0, 0, 0, 0.95 }
local CONTENT_BG = { 0.05, 0.05, 0.05, 0.75 }
-- Recipe list wash: warmer dark + clearer gold edge.
local LIST_BG = { 0.09, 0.08, 0.05, 0.90 }
local LIST_BORDER = { 0.82, 0.68, 0.18, 0.95 }
-- Vertical geometry (px from ATSWFrame top / bottom).
local SORT_ROW_Y = -48
local SEARCH_ROW_Y = -64
local LIST_TOP_Y = -86
-- Keep a few px above the bottom action strip so the gold list edge is not covered by rows.
local LIST_BOTTOM_Y = 18
local RECIPE1_Y = -91
-- Inner pad under last recipe row (backdrop edge + breathing room).
local LIST_ROW_BOTTOM_PAD = 10

-- Category +/- : gold rounded box + font glyph (not stock Plus/Minus plates).
-- Call: ATSW_BabelChrome_StyleCategoryIcon(button, isHeader [, expanded])
function ATSW_BabelChrome_StyleCategoryIcon(button, isHeader, expanded)
	-- Back-compat: old (texture, highlight, isHeader) calls.
	if button and button.GetObjectType and button:GetObjectType() == "Texture" then
		local texture, highlight, hdr = button, isHeader, expanded
		if hdr then
			if texture.SetDesaturated then
				texture:SetDesaturated(true)
			end
			texture:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
			if highlight then
				highlight:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
			end
		else
			if texture.SetDesaturated then
				texture:SetDesaturated(false)
			end
			texture:SetVertexColor(1, 1, 1, 1)
			if highlight then
				highlight:SetVertexColor(1, 1, 1, 1)
			end
		end
		return
	end

	if not button then
		return
	end
	local name = button.GetName and button:GetName()
	local texture = name and getglobal(name .. "Texture")
	local highlight = name and getglobal(name .. "Highlight")

	if not isHeader then
		if button.BabelCatBox then
			button.BabelCatBox:Hide()
		end
		if texture then
			texture:SetAlpha(1)
			if texture.SetDesaturated then
				texture:SetDesaturated(false)
			end
			texture:SetVertexColor(1, 1, 1, 1)
		end
		if highlight then
			highlight:SetAlpha(1)
			highlight:SetVertexColor(1, 1, 1, 1)
		end
		return
	end

	if texture then
		texture:SetTexture(nil)
		texture:SetAlpha(0)
	end
	if highlight then
		highlight:SetTexture(nil)
		highlight:SetAlpha(0)
	end

	local box = button.BabelCatBox
	if not box then
		box = CreateFrame("Frame", nil, button)
		box:SetWidth(14)
		box:SetHeight(14)
		box:SetPoint("LEFT", button, "LEFT", 3, 0)
		box:SetFrameLevel((button:GetFrameLevel() or 1) + 2)
		local fs = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", box, "CENTER", 0.5, 0)
		box.Label = fs
		button.BabelCatBox = box
	end
	if box.SetBackdrop then
		box:SetBackdrop(THIN_BACKDROP)
		box:SetBackdropColor(0.10, 0.08, 0.03, 0.96)
		box:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
	end
	box.Label:SetText(expanded and "-" or "+")
	box.Label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	box:Show()
end

local WINDOW_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local PANEL_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local CONTENT_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 10,
	insets = { left = 2, right = 2, top = 2, bottom = 2 },
}

local THIN_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 8,
	insets = { left = 2, right = 2, top = 2, bottom = 2 },
}

-- Named textures kept on ATSWFrame (no portrait, no ClassTrainer scroll tracks).
-- ATSWBackground / Shadow / Web are stripped — they are the old list “frame” under BabelListPanel.
local KEEP_TEXTURE = {
	ATSWParchment = true,
	ATSWHorizontalBar1Left = true,
	ATSWHorizontalBar1LeftAddon = true,
	ATSWHorizontalBar2Left = true,
	ATSWHorizontalBar2LeftAddon = true,
	ATSWSearchIcon = true,
	ATSWProgressBarGlow = true,
}

local function ApplyBackdrop(frame, backdrop, bg, border)
	if not frame or not frame.SetBackdrop then
		return
	end
	frame:SetBackdrop(backdrop)
	if frame.SetBackdropColor and bg then
		frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
	end
	if frame.SetBackdropBorderColor and border then
		frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
	end
end

local function HideTextureRegion(region)
	if not region then
		return
	end
	region:Hide()
	if region.SetTexture then
		region:SetTexture(nil)
	end
end

local function StripFrameChrome(frame)
	if not frame or not frame.GetRegions then
		return
	end
	local regions = { frame:GetRegions() }
	local i
	for i = 1, table.getn(regions) do
		local region = regions[i]
		if region and region.GetObjectType and region:GetObjectType() == "Texture" then
			local name = region:GetName()
			if not (name and KEEP_TEXTURE[name]) then
				HideTextureRegion(region)
			end
		end
	end
end

local function HideAllTextures(frame)
	if not frame or not frame.GetRegions then
		return
	end
	local regions = { frame:GetRegions() }
	local i
	for i = 1, table.getn(regions) do
		local region = regions[i]
		if region and region.GetObjectType and region:GetObjectType() == "Texture" then
			HideTextureRegion(region)
		end
	end
end

local function HidePortrait(tex)
	HideTextureRegion(tex)
end

local function EnsureListPanel()
	local f = ATSWBabelListPanel
	if not f then
		f = CreateFrame("Frame", "ATSWBabelListPanel", ATSWFrame)
	end
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 18, LIST_TOP_Y)
	f:SetPoint("BOTTOMRIGHT", ATSWFrame, "BOTTOMLEFT", 338, LIST_BOTTOM_Y)
	-- Stay at parent level so recipe rows (siblings) still draw above this wash.
	f:SetFrameLevel(ATSWFrame:GetFrameLevel() or 1)
	f:EnableMouse(false)
	-- No inset plate: list sits on the window wash (no gold edge / list fill).
	if f.SetBackdrop then
		f:SetBackdrop(nil)
	end
	return f
end

local function StyleListFontSizeButton(btn, label)
	if not btn then
		return
	end
	local nt = btn:GetNormalTexture()
	local pt = btn:GetPushedTexture()
	local ht = btn:GetHighlightTexture()
	local dt = btn:GetDisabledTexture()
	if nt then
		nt:SetTexture(nil)
		nt:SetAlpha(0)
	end
	if pt then
		pt:SetTexture(nil)
		pt:SetAlpha(0)
	end
	if ht then
		ht:SetTexture(nil)
		ht:SetAlpha(0)
	end
	if dt then
		dt:SetTexture(nil)
		dt:SetAlpha(0)
	end
	btn.BabelLabelText = label or btn.BabelLabelText or ""
	btn:SetWidth(20)
	btn:SetHeight(16)
	ApplyBackdrop(btn, THIN_BACKDROP, { 0.12, 0.1, 0.04, 0.95 }, { GOLD[1], GOLD[2], GOLD[3], 0.95 })
	-- Bare Button has no font; set FontString + SetFont before any SetText.
	local fs = btn.BabelLabelFS
	if not fs then
		fs = btn:CreateFontString(nil, "OVERLAY")
		fs:SetPoint("CENTER", btn, "CENTER", 0.5, 0)
		fs:SetFont("Fonts\\FRIZQT__.ttf", 11)
		btn.BabelLabelFS = fs
		if btn.SetFontString then
			btn:SetFontString(fs)
		end
	end
	fs:SetFont("Fonts\\FRIZQT__.ttf", 11)
	fs:SetText(btn.BabelLabelText)
	fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	if not btn.BabelListFontHoverHooked then
		btn.BabelListFontHoverHooked = true
		btn:SetScript("OnEnter", function()
			ApplyBackdrop(this, THIN_BACKDROP, { 0.18, 0.14, 0.05, 0.98 }, { 1, 0.92, 0.25, 1 })
			if this.BabelLabelFS then
				this.BabelLabelFS:SetTextColor(1, 0.95, 0.45)
			end
			GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT")
			GameTooltip:SetText(this.BabelTip or "", 1, 0.82, 0)
			GameTooltip:Show()
		end)
		btn:SetScript("OnLeave", function()
			StyleListFontSizeButton(this, this.BabelLabelText)
			GameTooltip:Hide()
		end)
	end
end

-- First list row, right: 大 / 小 — recipe list font size.
local function EnsureListFontSizeButtons()
	if not ATSWFrame then
		return
	end
	local panel = EnsureListPanel()
	local big = getglobal("ATSWListFontBiggerButton")
	local small = getglobal("ATSWListFontSmallerButton")
	if not big then
		big = CreateFrame("Button", "ATSWListFontBiggerButton", ATSWFrame)
		big:SetScript("OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			ATSW_AdjustListFontSize(1)
		end)
	end
	if not small then
		small = CreateFrame("Button", "ATSWListFontSmallerButton", ATSWFrame)
		small:SetScript("OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			ATSW_AdjustListFontSize(-1)
		end)
	end
	big.BabelTip = ATSW_LISTFONT_BIGGER_TIP or "Larger list text"
	small.BabelTip = ATSW_LISTFONT_SMALLER_TIP or "Smaller list text"
	StyleListFontSizeButton(big, ATSW_LISTFONT_BIGGER or "大")
	StyleListFontSizeButton(small, ATSW_LISTFONT_SMALLER or "小")
	local lvl = (ATSWFrame:GetFrameLevel() or 1) + 50
	big:SetFrameLevel(lvl)
	small:SetFrameLevel(lvl)
	big:EnableMouse(true)
	small:EnableMouse(true)
	big:ClearAllPoints()
	-- Leave room for the scrollbar on the panel's right edge (~18px).
	big:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -22, -3)
	small:ClearAllPoints()
	small:SetPoint("RIGHT", big, "LEFT", -3, 0)
	big:Show()
	small:Show()
end

local function LayoutRecipeListRows()
	local rowH = ATSW_TRADESKILL_HEIGHT or 18
	local frameH = 512
	if ATSWFrame and ATSWFrame.GetHeight then
		frameH = ATSWFrame:GetHeight() or 512
	end
	-- panelH = frame − top band − bottom margin
	local panelH = frameH + LIST_TOP_Y - LIST_BOTTOM_Y
	local topInset = (-RECIPE1_Y) + LIST_TOP_Y
	if topInset < 0 then
		topInset = 0
	end
	local avail = panelH - topInset - LIST_ROW_BOTTOM_PAD
	local maxRows = math.floor(avail / rowH)
	if maxRows < 1 then
		maxRows = 1
	end
	-- Never exceed buttons already created; shrink display so rows stay inside the gold box.
	local created = 0
	local r
	for r = 1, 40 do
		if getglobal("ATSWRecipe" .. r) then
			created = r
		else
			break
		end
	end
	if created < 1 then
		created = ATSW_RECIPES_DISPLAYED or 22
	end
	if maxRows > created then
		maxRows = created
	end
	ATSW_RECIPES_DISPLAYED = maxRows

	if ATSWRecipe1 then
		ATSWRecipe1:ClearAllPoints()
		ATSWRecipe1:SetPoint("TOP", ATSWFrame, "TOP", 0, RECIPE1_Y)
		ATSWRecipe1:SetPoint("LEFT", ATSWFrame, "LEFT", ATSWRecipe1.XOffset or 22, 0)
	end
	for r = 1, created do
		local b = getglobal("ATSWRecipe" .. r)
		if b then
			if r <= maxRows then
				b:SetHeight(rowH)
			else
				b:Hide()
			end
		end
	end
	-- Scrollbar: top at first row, bottom flush with gold list panel edge.
	local panel = EnsureListPanel()
	if ATSWListScrollFrame and panel then
		local topOff = RECIPE1_Y - LIST_TOP_Y
		-- Height from recipe1 top down to panel bottom (small inset for border).
		local scrollH = panelH + topOff - 4
		if scrollH < maxRows * rowH then
			scrollH = maxRows * rowH
		end
		ATSWListScrollFrame:ClearAllPoints()
		ATSWListScrollFrame:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, topOff)
		ATSWListScrollFrame:SetWidth(300)
		ATSWListScrollFrame:SetHeight(scrollH)
		local sb = getglobal("ATSWListScrollFrameScrollBar")
		if sb then
			sb:ClearAllPoints()
			sb:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -3, topOff + 2)
			sb:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 4)
		end
	end
	EnsureListFontSizeButtons()
end

local HEADER_BAR_H = 36
-- Same gold wash as BabelAH gui.paint_modern_header_bar (no tooltip border plate).
local HEADER_STRIPE_BLP = "Interface\\AddOns\\AdvancedTradeSkillWindow2\\Textures\\WorldStateFinalScore-Highlight"

local function EnsureHeaderWash()
	-- Full title strip: BabelAH-style amber wash, no 1px/Tooltip gold box.
	local f = ATSWBabelHeaderWash
	if not f then
		f = CreateFrame("Frame", "ATSWBabelHeaderWash", ATSWFrame)
		f:EnableMouse(false)
	end
	if f.SetBackdrop then
		f:SetBackdrop(nil)
	end
	-- Drop legacy backdrop plate / wrong solid wash once.
	if not f.BabelHeaderAhStyle then
		if f.WashTex then
			f.WashTex:Hide()
			f.WashTex:SetTexture(nil)
		end
		local regions = { f:GetRegions() }
		local i
		for i = 1, table.getn(regions) do
			local r = regions[i]
			if r and r.GetObjectType and r:GetObjectType() == "Texture" then
				if r ~= f.BabelHeaderUnder and r ~= f.BabelHeaderStripe then
					r:Hide()
					r:SetTexture(nil)
				end
			end
		end
		f.BabelHeaderAhStyle = true
	end
	if not f.BabelHeaderUnder then
		local under = f:CreateTexture(nil, "BACKGROUND")
		under:SetAllPoints(f)
		f.BabelHeaderUnder = under
		local stripe = f:CreateTexture(nil, "BORDER")
		stripe:SetAllPoints(f)
		f.BabelHeaderStripe = stripe
	end
	-- Soft amber underlay {1, 0.85, 0.1} @ ~0.18 — matches BabelAH title bar.
	f.BabelHeaderUnder:SetTexture(1, 0.85, 0.1, 0.18)
	f.BabelHeaderUnder:SetTexCoord(0, 1, 0, 1)
	f.BabelHeaderUnder:SetAlpha(1)
	f.BabelHeaderUnder:SetVertexColor(1, 1, 1)
	f.BabelHeaderUnder:Show()
	f.BabelHeaderStripe:SetTexture(HEADER_STRIPE_BLP)
	f.BabelHeaderStripe:SetTexCoord(0.017, 1, 0.083, 0.909)
	f.BabelHeaderStripe:SetAlpha(0.35)
	f.BabelHeaderStripe:SetVertexColor(1, 0.9, 0.45)
	f.BabelHeaderStripe:Show()
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 5, -3)
	f:SetPoint("TOPRIGHT", ATSWFrame, "TOPRIGHT", -5, -3)
	f:SetHeight(HEADER_BAR_H)
	f:SetFrameLevel(1)
	f:EnableMouse(false)
	return f
end

local function SoftenKeptDecor()
	-- Old list art must stay gone (StripFrameChrome + explicit hide).
	HideTextureRegion(ATSWBackground)
	HideTextureRegion(ATSWBackgroundShadow)
	HideTextureRegion(ATSWWeb)
	-- Queue-area ClassTrainer dividers (the two horizontal “green/gold” bars).
	-- Alpha 0 only: task rows / scroll still SetPoint to these textures.
	local bars = {
		ATSWHorizontalBar1Left,
		ATSWHorizontalBar1LeftAddon,
		ATSWHorizontalBar2Left,
		ATSWHorizontalBar2LeftAddon,
	}
	local i
	for i = 1, table.getn(bars) do
		local b = bars[i]
		if b then
			b:SetVertexColor(1, 1, 1, 0)
			b:SetAlpha(0)
		end
	end
end

local function StyleSearchBox()
	if not ATSWSearchBox then
		return
	end
	-- Remove stock Common-Input-Border trilogy (ghost under gold edge).
	if ATSWSearchBoxLeft then
		HideTextureRegion(ATSWSearchBoxLeft)
	end
	if ATSWSearchBoxRight then
		HideTextureRegion(ATSWSearchBoxRight)
	end
	if ATSWSearchBoxMiddle then
		HideTextureRegion(ATSWSearchBoxMiddle)
	end
	ApplyBackdrop(ATSWSearchBox, THIN_BACKDROP, { 0.1, 0.1, 0.1, 0.92 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 })

	-- Icon + "搜索" sit left of the edit box; below sort row for breathing room.
	if ATSWSearchIcon then
		ATSWSearchIcon:ClearAllPoints()
		ATSWSearchIcon:SetWidth(12)
		ATSWSearchIcon:SetHeight(12)
		ATSWSearchIcon:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 22, SEARCH_ROW_Y - 4)
	end
	if ATSWSearchLabel then
		ATSWSearchLabel:ClearAllPoints()
		if ATSWSearchIcon then
			ATSWSearchLabel:SetPoint("LEFT", ATSWSearchIcon, "RIGHT", 3, 0)
		else
			ATSWSearchLabel:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 36, SEARCH_ROW_Y - 6)
		end
		ATSWSearchLabel:SetTextColor(0.85, 0.85, 0.85)
	end
	ATSWSearchBox:ClearAllPoints()
	if ATSWSearchLabel then
		ATSWSearchBox:SetPoint("LEFT", ATSWSearchLabel, "RIGHT", 6, 0)
	elseif ATSWSearchIcon then
		ATSWSearchBox:SetPoint("LEFT", ATSWSearchIcon, "RIGHT", 6, 0)
	else
		ATSWSearchBox:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 75, SEARCH_ROW_Y)
	end
	ATSWSearchBox:SetPoint("TOP", ATSWFrame, "TOP", 0, SEARCH_ROW_Y)
	ATSWSearchBox:SetWidth(150)
	ATSWSearchBox:SetHeight(20)
end

-- Rank fill bar removed; "300/300" sits after the profession title (tabs → 毒药 → 300/300).
local function LayoutRankAfterTitle()
	local rank = ATSWRankFrameRank
	local title = ATSWFrameTitleText
	if not rank then
		return
	end
	if not rank.BabelReparented and ATSWFrame then
		rank:SetParent(ATSWFrame)
		rank.BabelReparented = true
	end
	rank:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	rank:SetJustifyH("LEFT")
	rank:ClearAllPoints()
	if title then
		local tw = 40
		if title.GetStringWidth then
			tw = title:GetStringWidth() or 40
		end
		if tw < 8 then
			tw = 40
		end
		rank:SetPoint("LEFT", title, "LEFT", tw + 8, 0)
	else
		rank:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 120, -12)
	end
	local text = nil
	if rank.GetText then
		text = rank:GetText()
	end
	if text and text ~= "" then
		rank:Show()
		rank:SetAlpha(1)
	end
end

local function StyleRankBar()
	if ATSWRankFrame then
		-- Keep the StatusBar for value updates, but never draw it.
		ATSWRankFrame:ClearAllPoints()
		ATSWRankFrame:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", -200, 200)
		ATSWRankFrame:SetWidth(1)
		ATSWRankFrame:SetHeight(1)
		ATSWRankFrame:SetAlpha(0)
		ATSWRankFrame:EnableMouse(false)
		ATSWRankFrame:Hide()
		local barTex = getglobal("ATSWRankFrameBar")
		if barTex then
			barTex:SetTexture(nil)
			barTex:SetAlpha(0)
		end
		local bg = getglobal("ATSWRankFrameBackground")
		if bg then
			bg:SetTexture(nil)
			bg:SetAlpha(0)
			bg:Hide()
		end
		if ATSWRankFrameSpark then
			ATSWRankFrameSpark:Hide()
			ATSWRankFrameSpark:SetAlpha(0)
		end
	end
	LayoutRankAfterTitle()
end

-- Replace stock red UIPanelCloseButton art with dark panel + gold ×.
-- quiet=true: smaller / muted (queue delete); window chrome uses quiet=false.
-- Plate lives on a child Frame so GetRegions wipes / UIPanelCloseButton textures
-- cannot kill hover fill (SetBackdrop on the Button alone was unreliable).
local function StyleBabelCloseButton(btn, size, quiet)
	if not btn then
		return
	end
	size = size or 18
	btn:SetWidth(size)
	btn:SetHeight(size)
	btn.BabelCloseQuiet = quiet and true or false

	if not btn.BabelCloseStripped then
		btn.BabelCloseStripped = true
		local nt = btn:GetNormalTexture()
		local pt = btn:GetPushedTexture()
		local dt = btn:GetDisabledTexture()
		local ht = btn:GetHighlightTexture()
		if nt then
			nt:SetTexture(nil)
			nt:SetAlpha(0)
			nt:Hide()
		end
		if pt then
			pt:SetTexture(nil)
			pt:SetAlpha(0)
			pt:Hide()
		end
		if dt then
			dt:SetTexture(nil)
			dt:SetAlpha(0)
			dt:Hide()
		end
		if ht then
			ht:SetTexture(nil)
			ht:SetAlpha(0)
			ht:Hide()
		end
		-- Kill leftover unnamed close-plate regions from the template (once).
		if btn.GetRegions then
			local regions = { btn:GetRegions() }
			local i
			for i = 1, table.getn(regions) do
				local region = regions[i]
				if region and region.GetObjectType and region:GetObjectType() == "Texture" then
					region:SetTexture(nil)
					region:SetAlpha(0)
					region:Hide()
				end
			end
		end
		-- Disable engine highlight; we paint the whole plate ourselves.
		btn:SetHighlightTexture("")
		if btn.SetHitRectInsets then
			btn:SetHitRectInsets(0, 0, 0, 0)
		end
	end

	if not btn.BabelChrome then
		local chrome = CreateFrame("Frame", nil, btn)
		chrome:SetAllPoints(btn)
		chrome:EnableMouse(false)
		local bl = btn:GetFrameLevel()
		if bl and chrome.SetFrameLevel then
			chrome:SetFrameLevel(bl)
		end
		btn.BabelChrome = chrome

		local wash = chrome:CreateTexture(nil, "ARTWORK")
		wash:SetAllPoints(chrome)
		wash:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
		wash:Hide()
		btn.BabelWash = wash
	end

	local function paintNormal()
		local chrome = btn.BabelChrome
		if btn.BabelCloseQuiet then
			ApplyBackdrop(chrome, THIN_BACKDROP, { 0.06, 0.06, 0.06, 0.75 }, { GOLD_MUTED[1], GOLD_MUTED[2], GOLD_MUTED[3], 0.75 })
			if btn.BabelX then
				btn.BabelX:SetTextColor(0.65, 0.58, 0.28)
			end
		else
			ApplyBackdrop(chrome, THIN_BACKDROP, { 0.10, 0.08, 0.03, 0.96 }, { GOLD[1], GOLD[2], GOLD[3], 1 })
			if btn.BabelX then
				btn.BabelX:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
			end
		end
		if btn.BabelWash then
			btn.BabelWash:Hide()
		end
	end

	local function paintHover()
		local chrome = btn.BabelChrome
		ApplyBackdrop(chrome, THIN_BACKDROP, { 0.32, 0.26, 0.08, 1 }, { 1, 0.96, 0.40, 1 })
		if btn.BabelWash then
			btn.BabelWash:SetVertexColor(1, 0.88, 0.15, 0.65)
			btn.BabelWash:Show()
		end
		if btn.BabelX then
			btn.BabelX:SetTextColor(1, 0.98, 0.55)
		end
	end

	if not btn.BabelX then
		local font = quiet and "GameFontNormalSmall" or "GameFontNormalLarge"
		local fs = btn:CreateFontString(nil, "OVERLAY", font)
		fs:SetPoint("CENTER", btn, "CENTER", 0.5, 0.5)
		fs:SetText("×")
		btn.BabelX = fs
	end
	btn.BabelX:Show()
	paintNormal()

	btn.BabelPaintNormal = paintNormal
	btn.BabelPaintHover = paintHover
	if not btn.BabelCloseHoverHooked then
		btn.BabelCloseHoverHooked = true
		btn:SetScript("OnEnter", function()
			if this.BabelPaintHover then
				this.BabelPaintHover()
			end
		end)
		btn:SetScript("OnLeave", function()
			if this.BabelPaintNormal then
				this.BabelPaintNormal()
			end
		end)
	end
end

local function StyleCloseButton()
	local btn = ATSWFrameCloseButton
	if not btn then
		return
	end
	btn:ClearAllPoints()
	btn:SetPoint("TOPRIGHT", ATSWFrame, "TOPRIGHT", -6, -6)
	StyleBabelCloseButton(btn, 18, false)
end

local function StyleTaskDeleteButtons()
	local maxTasks = ATSW_TASKS_DISPLAYED or 5
	local i
	for i = 1, maxTasks do
		local d = getglobal("ATSWTask" .. i .. "DeleteButton")
		if d then
			-- Quieter than window chrome X.
			StyleBabelCloseButton(d, 14, true)
			d:ClearAllPoints()
			local row = getglobal("ATSWTask" .. i)
			-- Row width shrinks to text in UpdateTasks — never anchor X to row RIGHT
			-- or it sits inside the name/[count] string. Pin to the queue strip edge.
			if ATSWTaskScrollFrame then
				d:SetPoint("RIGHT", ATSWTaskScrollFrame, "RIGHT", -4, 0)
			elseif row then
				d:SetPoint("RIGHT", row, "LEFT", 310, 0)
			end
			if row then
				d:SetPoint("TOP", row, "TOP", 0, 1)
				d:SetFrameLevel((row:GetFrameLevel() or 1) + 5)
			end
		end
	end
end

local function StyleReagentsCloseButton()
	if ATSWReagentsFrameCloseButton then
		StyleBabelCloseButton(ATSWReagentsFrameCloseButton, 18, false)
	end
end

local function StripCheckButtonArt(cb)
	if not cb then
		return
	end
	local nt = cb:GetNormalTexture()
	local ct = cb:GetCheckedTexture()
	local dt = cb:GetDisabledCheckedTexture()
	local ht = cb:GetHighlightTexture()
	-- Lua 5.0: cannot write `cb:GetPushedTexture and ...` (needs call args).
	local pt = nil
	if cb.GetPushedTexture then
		pt = cb:GetPushedTexture()
	end
	local function clear(tex)
		if tex then
			tex:SetTexture(nil)
			tex:SetAlpha(0)
		end
	end
	clear(nt)
	clear(ct)
	clear(dt)
	clear(ht)
	clear(pt)
	if cb.GetRegions then
		local regions = { cb:GetRegions() }
		local i
		for i = 1, table.getn(regions) do
			local region = regions[i]
			if region and region.GetObjectType and region:GetObjectType() == "Texture" then
				region:SetTexture(nil)
				region:SetAlpha(0)
			end
		end
	end
end

local function StyleOneSortRadio(cb)
	if not cb then
		return
	end
	StripCheckButtonArt(cb)
	cb:SetWidth(16)
	cb:SetHeight(16)
	ApplyBackdrop(cb, THIN_BACKDROP, { 0.10, 0.08, 0.03, 0.96 }, GOLD_MUTED)

	if not cb.BabelDot then
		local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", cb, "CENTER", 0.5, 0)
		cb.BabelDot = fs
	end

	local checked = cb:GetChecked()
	if checked then
		ApplyBackdrop(cb, THIN_BACKDROP, { 0.14, 0.11, 0.04, 0.98 }, GOLD)
		cb.BabelDot:SetText("●")
		cb.BabelDot:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		cb.BabelDot:Show()
	else
		cb.BabelDot:SetText("")
		cb.BabelDot:Hide()
	end

	local label = getglobal(cb:GetName() .. "Text2")
	if label then
		label:SetTextColor(checked and GOLD[1] or 0.85, checked and GOLD[2] or 0.85, checked and GOLD[3] or 0.8)
	end
end

function ATSW_BabelChrome_StyleSortRadios()
	if ATSWCustomSortCheckbox then
		ATSWCustomSortCheckbox:Hide()
	end

	local cat = ATSWCategorySortCheckbox
	local diff = ATSWDifficultySortCheckbox
	local name = ATSWNameSortCheckbox
	if not (cat and diff and name) then
		return
	end

	-- Left-align: 排序方式: [●]分类  [ ]难度  [ ]名称  [自定义]
	if ATSWSortByText then
		ATSWSortByText:ClearAllPoints()
		ATSWSortByText:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 22, SORT_ROW_Y)
		ATSWSortByText:SetTextColor(0.85, 0.85, 0.85)
	end

	cat:ClearAllPoints()
	if ATSWSortByText then
		cat:SetPoint("LEFT", ATSWSortByText, "RIGHT", 8, 0)
	else
		cat:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 78, SORT_ROW_Y + 2)
	end

	StyleOneSortRadio(cat)
	StyleOneSortRadio(diff)
	StyleOneSortRadio(name)

	local catLabel = getglobal("ATSWCategorySortCheckboxText2")
	local diffLabel = getglobal("ATSWDifficultySortCheckboxText2")
	local nameLabel = getglobal("ATSWNameSortCheckboxText2")

	diff:ClearAllPoints()
	if catLabel then
		diff:SetPoint("LEFT", catLabel, "RIGHT", 14, 0)
	else
		diff:SetPoint("LEFT", cat, "RIGHT", 48, 0)
	end

	name:ClearAllPoints()
	if diffLabel then
		name:SetPoint("LEFT", diffLabel, "RIGHT", 14, 0)
	else
		name:SetPoint("LEFT", diff, "RIGHT", 48, 0)
	end

	if ATSWCustomEditorButton then
		ATSWCustomEditorButton:ClearAllPoints()
		if nameLabel then
			ATSWCustomEditorButton:SetPoint("LEFT", nameLabel, "RIGHT", 12, 0)
		else
			ATSWCustomEditorButton:SetPoint("LEFT", name, "RIGHT", 48, 0)
		end
		ATSWCustomEditorButton:SetHeight(18)
	end
end

local function StyleSortRadios()
	ATSW_BabelChrome_StyleSortRadios()
end

local function StyleEditButton()
	local btn = ATSWCustomEditorButton
	if not btn then
		return
	end
	local nt = btn:GetNormalTexture()
	local pt = btn:GetPushedTexture()
	local ht = btn:GetHighlightTexture()
	local dt = btn:GetDisabledTexture()
	if nt then
		nt:SetTexture(nil)
		nt:SetAlpha(0)
	end
	if pt then
		pt:SetTexture(nil)
		pt:SetAlpha(0)
	end
	if ht then
		ht:SetTexture(nil)
		ht:SetAlpha(0)
	end
	if dt then
		dt:SetTexture(nil)
		dt:SetAlpha(0)
	end
	ApplyBackdrop(btn, THIN_BACKDROP, { 0.12, 0.1, 0.04, 0.95 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 })
	btn:SetHeight(18)
	if btn.SetTextColor then
		btn:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	local fs = btn:GetFontString()
	if fs then
		fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
end

local function TintArrowButton(btn)
	if not btn then
		return
	end
	local nt = btn:GetNormalTexture()
	local pt = btn:GetPushedTexture()
	local dt = btn:GetDisabledTexture()
	local ht = btn:GetHighlightTexture()
	if nt then
		nt:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
	end
	if pt then
		pt:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
	end
	if dt then
		dt:SetVertexColor(0.35, 0.32, 0.15, 0.6)
	end
	if ht then
		ht:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.4)
	end
end

-- Same asset as AutoLogin 置顶 (UI-ChatIcon-ScrollEnd + flip), rotated for L/R stack.
-- AutoLogin: SetTexCoord(0,1,1,0). Here: that 置顶 pose × 90° → |◀◀ / ▶▶|.
local function StyleStackEndButton(btn, facing)
	if not btn then
		return
	end
	-- Match single-step ◀ / ▶ hit box (23×23).
	btn:SetWidth(23)
	btn:SetHeight(23)
	btn:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Up")
	btn:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Down")
	btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
	local ht = btn:GetHighlightTexture()
	if ht then
		ht:SetBlendMode("ADD")
	end
	local function orient(tex)
		if not tex then
			return
		end
		if facing == "right" then
			-- 置顶 (flip V) then 90° CW → point right, bar on right
			tex:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
		else
			-- 置顶 then 90° CCW → point left, bar on left
			tex:SetTexCoord(1, 1, 0, 1, 1, 0, 0, 0)
		end
		-- Fill the 23×23 button; ChatIcon art is padded otherwise looks larger.
		tex:ClearAllPoints()
		tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
		tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
		tex:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
	end
	orient(btn:GetNormalTexture())
	orient(btn:GetPushedTexture())
	if ht then
		ht:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.4)
	end
end

local function StyleAmountButtons()
	if ATSWDecrementButton then
		ATSWDecrementButton:SetWidth(23)
		ATSWDecrementButton:SetHeight(23)
	end
	if ATSWIncrementButton then
		ATSWIncrementButton:SetWidth(23)
		ATSWIncrementButton:SetHeight(23)
	end
	TintArrowButton(ATSWDecrementButton)
	TintArrowButton(ATSWIncrementButton)
	StyleStackEndButton(ATSWDecrementStackButton, "left")
	StyleStackEndButton(ATSWIncrementStackButton, "right")

	-- 「材料」was a fixed 90px plate and collided with「数量:」.
	if ATSWReagentsButton then
		local tw = 28
		if ATSWReagentsButton.GetTextWidth then
			tw = ATSWReagentsButton:GetTextWidth() or 28
		end
		ATSWReagentsButton:SetWidth(math.max(tw + 18, 44))
		ATSWReagentsButton:SetHeight(20)
		-- StylePanelButton is a later local — call it from ApplyMain, not here.
	end
end

local function StyleScrollBar(sb)
	if not sb then
		return
	end
	HideAllTextures(sb)
	local thumb = nil
	if sb.GetThumbTexture then
		thumb = sb:GetThumbTexture()
	end
	if not thumb then
		thumb = getglobal(sb:GetName() .. "ThumbTexture")
	end
	if thumb then
		thumb:Show()
		thumb:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.85)
	end
	local up = getglobal(sb:GetName() .. "ScrollUpButton")
	local down = getglobal(sb:GetName() .. "ScrollDownButton")
	local function TintBtn(b)
		if not b then
			return
		end
		local n = b:GetNormalTexture()
		local p = b:GetPushedTexture()
		local d = b:GetDisabledTexture()
		local h = b:GetHighlightTexture()
		if n then
			n:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
		end
		if p then
			p:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
		end
		if d then
			d:SetVertexColor(0.35, 0.32, 0.15, 0.6)
		end
		if h then
			h:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.35)
		end
	end
	TintBtn(up)
	TintBtn(down)
end

local function StyleScrollbars()
	-- Hide ClassTrainer faux tracks.
	if ATSWScrollBackgroundTop then
		HideTextureRegion(ATSWScrollBackgroundTop)
	end
	if ATSWScrollBackgroundMiddle then
		HideTextureRegion(ATSWScrollBackgroundMiddle)
	end
	if ATSWScrollBackgroundBottom then
		HideTextureRegion(ATSWScrollBackgroundBottom)
	end
	if ATSWTaskScrollFrameBackground then
		HideAllTextures(ATSWTaskScrollFrameBackground)
	end
	if ATSWListScrollFrame then
		StyleScrollBar(getglobal("ATSWListScrollFrameScrollBar"))
	end
	if ATSWTaskScrollFrame then
		StyleScrollBar(getglobal("ATSWTaskScrollFrameScrollBar"))
	end
end

local function StyleOneSideTab(tab, host)
	if not tab then
		return
	end
	-- Strip SpellBook-SkillLineTab plate; keep NormalTexture icon.
	local regions = { tab:GetRegions() }
	local i
	for i = 1, table.getn(regions) do
		local region = regions[i]
		if region and region.GetObjectType and region:GetObjectType() == "Texture" then
			local path = nil
			if region.GetTexture then
				path = region:GetTexture()
			end
			if path and type(path) == "string" and string.find(string.lower(path), "skilllinetab") then
				HideTextureRegion(region)
			end
		end
	end

	tab:EnableMouse(true)
	tab:RegisterForClicks("LeftButtonUp")

	local ht = tab:GetHighlightTexture()
	local ct = tab:GetCheckedTexture()
	if ht then
		ht:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		ht:SetBlendMode("ADD")
		ht:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.55)
		ht:SetAlpha(1)
	end
	-- Selected = gold square highlight (no dark overlay frame stealing clicks / dimming icon).
	if ct then
		ct:SetTexture("Interface\\Buttons\\CheckButtonHilight")
		ct:SetBlendMode("ADD")
		ct:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.85)
		ct:SetAlpha(1)
	end

	-- Border ring parented to host UNDER the tab (not a child covering the icon).
	if not tab.BabelOutline then
		local outline = CreateFrame("Frame", nil, host or tab:GetParent())
		outline:EnableMouse(false)
		tab.BabelOutline = outline
	else
		if host and tab.BabelOutline:GetParent() ~= host then
			tab.BabelOutline:SetParent(host)
		end
		tab.BabelOutline:EnableMouse(false)
	end
	local outline = tab.BabelOutline
	outline:ClearAllPoints()
	outline:SetPoint("TOPLEFT", tab, "TOPLEFT", -2, 2)
	outline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 2, -2)
	local tabLevel = tab:GetFrameLevel()
	if tabLevel > 1 then
		outline:SetFrameLevel(tabLevel - 1)
	else
		outline:SetFrameLevel(1)
	end
	outline:Show()
	-- Transparent fill — border only, so icons stay bright.
	if tab:GetChecked() then
		ApplyBackdrop(outline, THIN_BACKDROP, { 0, 0, 0, 0 }, { GOLD[1], GOLD[2], GOLD[3], 1 })
	else
		ApplyBackdrop(outline, THIN_BACKDROP, { 0, 0, 0, 0 }, { GOLD_MUTED[1], GOLD_MUTED[2], GOLD_MUTED[3], 0.9 })
	end

	local nt = tab:GetNormalTexture()
	if nt then
		nt:SetVertexColor(1, 1, 1, 1)
		nt:SetAlpha(1)
	end
end

-- Profession switchers: horizontal mini-icon tabs in the top title bar (not right rail).
function ATSW_BabelChrome_StyleSideTabs()
	local host = ATSWFrameSideTabsFrame
	local parent = ATSWFrame
	if host and host.GetParent then
		local p = host:GetParent()
		if p then
			parent = p
		end
	end
	if not host or not parent then
		return
	end

	-- Keep decorative wash below / clear of this strip.
	if ATSWBabelHeaderWash then
		ATSWBabelHeaderWash:EnableMouse(false)
		ATSWBabelHeaderWash:SetFrameLevel(1)
	end

	host:SetParent(parent)
	host:EnableMouse(false)
	host:ClearAllPoints()
	-- Vertically centered in the taller header strip.
	host:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -7)
	host:SetWidth(220)
	host:SetHeight(28)
	-- High level so HeaderWash / list chrome cannot sit on top.
	host:SetFrameLevel(parent:GetFrameLevel() + 40)
	host:Show()

	local maxTabs = ATSW_MAX_TRADESKILL_TABS or 8
	local tabSize = 24
	local prev = nil
	local t
	for t = 1, maxTabs do
		local tab = getglobal("ATSWFrameTab" .. t)
		if tab and tab:IsShown() then
			tab:SetParent(host)
			tab:SetWidth(tabSize)
			tab:SetHeight(tabSize)
			tab:SetFrameLevel(host:GetFrameLevel() + 2)
			tab:EnableMouse(true)
			tab:ClearAllPoints()
			if prev then
				tab:SetPoint("LEFT", prev, "RIGHT", 4, 0)
			else
				tab:SetPoint("LEFT", host, "LEFT", 0, -1)
			end
			local nt = tab:GetNormalTexture()
			if nt then
				nt:SetTexCoord(0.07, 0.93, 0.07, 0.93)
				nt:SetVertexColor(1, 1, 1, 1)
				nt:ClearAllPoints()
				nt:SetPoint("TOPLEFT", tab, "TOPLEFT", 1, -1)
				nt:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, 1)
			end
			StyleOneSideTab(tab, host)
			if tab.Raise then
				tab:Raise()
			end
			prev = tab
		elseif tab and tab.BabelOutline then
			tab.BabelOutline:Hide()
		end
	end

	-- Title sits after the icon tabs.
	local title = nil
	if parent == ATSWFrame then
		title = ATSWFrameTitleText
	elseif parent == ATSWCSFrame then
		title = ATSWCSFrameTitleText
	end
	if title and prev then
		title:ClearAllPoints()
		title:SetPoint("LEFT", prev, "RIGHT", 10, 0)
		title:SetJustifyH("LEFT")
		if title.SetTextColor then
			title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		end
	elseif title then
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -10)
		title:SetJustifyH("LEFT")
	end
	if parent == ATSWFrame then
		LayoutRankAfterTitle()
	end
end

local function StyleHeaderCheck(cb)
	if not cb then
		return
	end
	StripCheckButtonArt(cb)
	cb:SetWidth(16)
	cb:SetHeight(16)
	local checked = cb:GetChecked()
	if checked then
		ApplyBackdrop(cb, THIN_BACKDROP, { 0.14, 0.11, 0.04, 0.98 }, GOLD)
	else
		ApplyBackdrop(cb, THIN_BACKDROP, { 0.10, 0.08, 0.03, 0.96 }, GOLD_MUTED)
	end
	if not cb.BabelMark then
		local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", cb, "CENTER", 0.5, 0)
		cb.BabelMark = fs
	end
	if checked then
		cb.BabelMark:SetText("√")
		cb.BabelMark:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		cb.BabelMark:Show()
	else
		cb.BabelMark:SetText("")
		cb.BabelMark:Hide()
	end
	if cb.BabelLabel then
		if checked then
			cb.BabelLabel:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		else
			cb.BabelLabel:SetTextColor(0.85, 0.85, 0.8)
		end
	end
end

local function EnsureHeaderOptCheck(name, shortText, tipText, onToggle)
	local cb = getglobal(name)
	if not cb then
		cb = CreateFrame("CheckButton", name, ATSWFrame)
		cb:SetWidth(16)
		cb:SetHeight(16)
		-- Label is a sibling on ATSWFrame (not a child of cb) so packing can
		-- anchor cb → label → previous without parent/child cycles.
		local label = ATSWFrame:CreateFontString(name .. "Label", "OVERLAY", "GameFontNormalSmall")
		label:SetJustifyH("LEFT")
		cb.BabelLabel = label
		cb:SetScript("OnClick", function()
			local on = this:GetChecked() and true or false
			if on then
				PlaySound("igMainMenuOptionCheckBoxOn")
			else
				PlaySound("igMainMenuOptionCheckBoxOff")
			end
			if this.BabelToggle then
				this.BabelToggle(on)
			end
			StyleHeaderCheck(this)
		end)
		cb:SetScript("OnEnter", function()
			if this.BabelTipTitle then
				GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT")
				GameTooltip:SetText(this.BabelTipTitle, 1, 0.82, 0)
				if this.BabelTipBody then
					GameTooltip:AddLine(this.BabelTipBody, 1, 1, 1, 1)
				end
				GameTooltip:Show()
			end
		end)
		cb:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
	end
	cb.BabelToggle = onToggle
	cb.BabelTipTitle = shortText
	cb.BabelTipBody = tipText
	if cb.BabelLabel then
		cb.BabelLabel:SetText(shortText or "")
		cb.BabelLabel:Show()
		cb.BabelLabel:SetAlpha(1)
	end
	cb:SetFrameLevel((ATSWFrame:GetFrameLevel() or 1) + 45)
	cb:EnableMouse(true)
	cb:Show()
	return cb
end

local function HeaderIncludeOnToggle(optKey, ofButtonName)
	return function(on)
		if ATSW_Options then
			ATSW_Options[optKey] = on
		end
		local ofBtn = getglobal(ofButtonName)
		if ofBtn then
			ofBtn:SetChecked(on and true or false)
		end
		if ATSWFrame and ATSWFrame:IsVisible() and ATSW_UpdateRecipes then
			ATSW_UpdateRecipes()
		end
	end
end

function ATSW_BabelChrome_RefreshHeaderOpts()
	local buy = getglobal("ATSWHeaderAutoBuyButton")
	local tip = getglobal("ATSWHeaderTooltipButton")
	local shop = getglobal("ATSWHeaderShopListButton")
	local bank = getglobal("ATSWHeaderIncludeBankButton")
	local alts = getglobal("ATSWHeaderIncludeAltsButton")
	local merch = getglobal("ATSWHeaderIncludeMerchantsButton")
	if buy and ATSW_Options then
		buy:SetChecked(ATSW_Options.AutoBuy and true or false)
		StyleHeaderCheck(buy)
	end
	if tip and ATSW_Options then
		tip:SetChecked(ATSW_Options.RecipeTooltip and true or false)
		StyleHeaderCheck(tip)
	end
	if shop and ATSW_Options then
		shop:SetChecked(ATSW_Options.DisplayShoppingList and true or false)
		StyleHeaderCheck(shop)
	end
	if bank and ATSW_Options then
		bank:SetChecked(ATSW_Options.ConsiderBank and true or false)
		StyleHeaderCheck(bank)
	end
	if alts and ATSW_Options then
		alts:SetChecked(ATSW_Options.ConsiderAlts and true or false)
		StyleHeaderCheck(alts)
	end
	if merch and ATSW_Options then
		merch:SetChecked(ATSW_Options.ConsiderMerchants and true or false)
		StyleHeaderCheck(merch)
	end
end

local function StyleHeaderOptionChecks()
	if not ATSWFrame then
		return
	end

	-- Old bottom-row autobuy merged into header; hide the duplicate control.
	if ATSWAutoBuyButton then
		ATSWAutoBuyButton:Hide()
		ATSWAutoBuyButton:EnableMouse(false)
		ATSWAutoBuyButton:SetAlpha(0)
	end
	local oldBuyText = getglobal("ATSWAutoBuyButtonText")
	if oldBuyText then
		oldBuyText:Hide()
		oldBuyText:SetAlpha(0)
	end
	-- List「属性」removed: attributes always sit under the craft row on the right.
	if ATSWAttributesButton then
		ATSWAttributesButton:Hide()
		ATSWAttributesButton:EnableMouse(false)
		ATSWAttributesButton:SetAlpha(0)
	end
	local attrText = getglobal("ATSWAttributesButtonText")
	if attrText then
		attrText:Hide()
		attrText:SetAlpha(0)
	end

	local buy = EnsureHeaderOptCheck(
		"ATSWHeaderAutoBuyButton",
		ATSW_AUTOBUY_SHORT or "Autobuy",
		ATSW_AUTOBUY_TIP or "",
		function(on)
			if ATSW_SetAutoBuy then
				ATSW_SetAutoBuy(on, false)
			elseif ATSW_Options then
				ATSW_Options.AutoBuy = on
			end
			ATSW_BabelChrome_RefreshHeaderOpts()
		end
	)
	local tip = EnsureHeaderOptCheck(
		"ATSWHeaderTooltipButton",
		ATSW_HEADER_TOOLTIP_SHORT or "Tooltips",
		ATSW_HEADER_TOOLTIP_TIP or "",
		function(on)
			if ATSW_Options then
				ATSW_Options.RecipeTooltip = on
			end
			if ATSWOFTooltipButton then
				ATSWOFTooltipButton:SetChecked(on and true or false)
			end
		end
	)
	local shop = EnsureHeaderOptCheck(
		"ATSWHeaderShopListButton",
		ATSW_HEADER_SHOPLIST_SHORT or "AH list",
		ATSW_HEADER_SHOPLIST_TIP or "",
		function(on)
			if ATSW_Options then
				ATSW_Options.DisplayShoppingList = on
			end
			if ATSWOFShoppingListButton then
				ATSWOFShoppingListButton:SetChecked(on and true or false)
			end
			if on then
				if ATSW_ShowAuctionShoppingList then
					ATSW_ShowAuctionShoppingList()
				end
			elseif ATSWShoppingListFrame then
				ATSWShoppingListFrame:Hide()
			end
		end
	)

	-- 总计数包括: [银行] [小号] [商人] — title left, checks on one baseline.
	local includeTitle = getglobal("ATSWHeaderIncludeTitle")
	if not includeTitle then
		includeTitle = ATSWFrame:CreateFontString("ATSWHeaderIncludeTitle", "OVERLAY", "GameFontNormalSmall")
		includeTitle:SetJustifyH("LEFT")
	end
	includeTitle:SetText(ATSWOFTOTALINCLUDE_TEXT or "Include:")
	includeTitle:SetTextColor(0.92, 0.9, 0.78)
	includeTitle:Show()
	includeTitle:SetAlpha(1)

	local bank = EnsureHeaderOptCheck(
		"ATSWHeaderIncludeBankButton",
		ATSWOFIB_TEXT or "Bank",
		ATSWOFTOTALINCLUDE_TEXT or "",
		HeaderIncludeOnToggle("ConsiderBank", "ATSWOFIncludeBankButton")
	)
	local alts = EnsureHeaderOptCheck(
		"ATSWHeaderIncludeAltsButton",
		ATSWOFIA_TEXT or "Alts",
		ATSWOFTOTALINCLUDE_TEXT or "",
		HeaderIncludeOnToggle("ConsiderAlts", "ATSWOFIncludeAltsButton")
	)
	local merch = EnsureHeaderOptCheck(
		"ATSWHeaderIncludeMerchantsButton",
		ATSWOFIM_TEXT or "Merchant",
		ATSWOFTOTALINCLUDE_TEXT or "",
		HeaderIncludeOnToggle("ConsiderMerchants", "ATSWOFIncludeMerchantsButton")
	)

	ATSW_BabelChrome_RefreshHeaderOpts()

	-- Left/mid first (defines the header text baseline).
	local anchor = ATSWRankFrameRank
	if not (anchor and anchor.IsShown and anchor:IsShown()) then
		anchor = ATSWFrameTitleText
	end
	includeTitle:ClearAllPoints()
	if anchor then
		local aw = 40
		if anchor.GetStringWidth then
			aw = anchor:GetStringWidth() or 40
		end
		if aw < 8 then
			aw = 40
		end
		-- Use LEFT+stringWidth (not RIGHT): title/rank FontStrings have wide fixed Size.
		includeTitle:SetPoint("LEFT", anchor, "LEFT", aw + 12, 0)
	else
		includeTitle:SetPoint("TOPLEFT", ATSWFrame, "TOPLEFT", 160, -12)
	end

	-- Title → [cb]银行 [cb]小号 [cb]商人 on one baseline with the title.
	local leftPack = { bank, alts, merch }
	local prev = includeTitle
	local i
	for i = 1, table.getn(leftPack) do
		local cb = leftPack[i]
		local label = cb.BabelLabel
		if prev == includeTitle and includeTitle.GetStringWidth then
			local pw = includeTitle:GetStringWidth() or 36
			cb:ClearAllPoints()
			cb:SetPoint("LEFT", includeTitle, "LEFT", pw + 6, 0)
		else
			cb:ClearAllPoints()
			cb:SetPoint("LEFT", prev, "RIGHT", 10, 0)
		end
		if label then
			label:ClearAllPoints()
			label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
			prev = label
		else
			prev = cb
		end
	end

	-- Right cluster: X from close, Y locked to left baseline (close sits higher in the strip).
	local close = ATSWFrameCloseButton
	local vRef = includeTitle
	local rightOrder = { shop, tip, buy }
	prev = close
	for i = 1, table.getn(rightOrder) do
		local cb = rightOrder[i]
		local label = cb.BabelLabel
		local xGap = -10
		if prev == close then
			xGap = -8
		end
		if label then
			label:ClearAllPoints()
			if prev == close then
				label:SetPoint("RIGHT", close, "LEFT", xGap, 0)
			else
				label:SetPoint("RIGHT", prev, "LEFT", xGap, 0)
			end
			-- Second point pins Y to left-side title (close center is ~6px higher).
			label:SetPoint("TOP", vRef, "TOP", 0, 0)
		end
		cb:ClearAllPoints()
		if label then
			cb:SetPoint("RIGHT", label, "LEFT", -3, 0)
		elseif prev == close then
			cb:SetPoint("RIGHT", close, "LEFT", xGap, 0)
		else
			cb:SetPoint("RIGHT", prev, "LEFT", xGap, 0)
		end
		cb:SetPoint("TOP", vRef, "TOP", 0, -2)
		prev = cb
	end
end

local function HideRelocatedConfigChecks()
	-- Options relocated to the main header.
	local names = {
		"ATSWOFAutoBuyButton",
		"ATSWOFTooltipButton",
		"ATSWOFShoppingListButton",
		"ATSWOFABText",
		"ATSWOFTTText",
		"ATSWOFSLText",
		"ATSWOFIncludeBankButton",
		"ATSWOFIncludeAltsButton",
		"ATSWOFIncludeMerchantsButton",
		"ATSWOFIBText",
		"ATSWOFIAText",
		"ATSWOFIMText",
	}
	local i
	for i = 1, table.getn(names) do
		local f = getglobal(names[i])
		if f then
			f:Hide()
			if f.EnableMouse then
				f:EnableMouse(false)
			end
			f:SetAlpha(0)
		end
	end
	if ATSWOptionsTotalInclude then
		ATSWOptionsTotalInclude:Hide()
		ATSWOptionsTotalInclude:SetAlpha(0)
		ATSWOptionsTotalInclude:EnableMouse(false)
	end
	if ATSWOptionsAddonsCompat then
		ATSWOptionsAddonsCompat:ClearAllPoints()
		ATSWOptionsAddonsCompat:SetPoint("TOPLEFT", ATSWConfigFrame, "TOPLEFT", 12, -150)
		ATSWOptionsAddonsCompat:SetPoint("BOTTOMRIGHT", ATSWConfigFrame, "BOTTOMRIGHT", -12, 50)
	end
end

function ATSW_BabelChrome_ApplyDialog(frame)
	if not frame then
		return
	end
	ApplyBackdrop(frame, WINDOW_BACKDROP, WINDOW_BG, GOLD)
end

local function PaintInnerPanels(parent)
	if not parent or not parent.GetChildren then
		return
	end
	local kids = { parent:GetChildren() }
	local i
	for i = 1, table.getn(kids) do
		local child = kids[i]
		if child and child.GetBackdrop and child:GetBackdrop() then
			ApplyBackdrop(child, PANEL_BACKDROP, PANEL_BG, GOLD_MUTED)
		end
		if child and child.GetChildren then
			PaintInnerPanels(child)
		end
	end
end

function ATSW_BabelChrome_ApplyMain()
	if not ATSWFrame then
		return
	end

	StripFrameChrome(ATSWFrame)
	HidePortrait(ATSWFramePortrait)
	ApplyBackdrop(ATSWFrame, WINDOW_BACKDROP, WINDOW_BG, GOLD)

	EnsureListPanel()
	LayoutRecipeListRows()
	EnsureHeaderWash()
	SoftenKeptDecor()
	StyleSearchBox()
	StyleCloseButton()
	StyleTaskDeleteButtons()
	StyleReagentsCloseButton()
	StyleSortRadios()
	StyleEditButton()
	StyleAmountButtons()
	StyleScrollbars()
	ATSW_BabelChrome_StyleSideTabs()
	StyleRankBar()
	StyleHeaderOptionChecks()

	if ATSWFrameTitleText and ATSWFrameTitleText.SetTextColor then
		ATSWFrameTitleText:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end

	-- Trial: hide parchment so the right pane uses the dark Babel panel only.
	if ATSWParchment then
		ATSWParchment:Hide()
	end

	-- Recipe detail body text (names / counts / description) on dark panel.
	local bodyR, bodyG, bodyB = 0.92, 0.9, 0.78
	if ATSWRecipeName then
		ATSWRecipeName:SetTextColor(bodyR, bodyG, bodyB)
	end
	if ATSWCraftDescription then
		ATSWCraftDescription:SetTextColor(0.85, 0.85, 0.8)
	end
	if ATSWCostText then
		ATSWCostText:SetTextColor(0.85, 0.85, 0.8)
	end
	local ri
	for ri = 1, (MAX_TRADE_SKILL_REAGENTS or 8) do
		local title = getglobal("ATSWReagent" .. ri .. "Title")
		local amt = getglobal("ATSWReagent" .. ri .. "Amount")
		if title then
			title:SetTextColor(bodyR, bodyG, bodyB)
		end
		if amt then
			amt:SetTextColor(bodyR, bodyG, bodyB)
		end
	end
end

function ATSW_BabelChrome_ApplyConfig()
	if ATSWConfigFrame then
		ATSW_BabelChrome_ApplyDialog(ATSWConfigFrame)
		PaintInnerPanels(ATSWConfigFrame)
		HideRelocatedConfigChecks()
	end
	if ATSWSearchHelpFrame then
		ATSW_BabelChrome_ApplyDialog(ATSWSearchHelpFrame)
	end
	if ATSWBuyNecessaryFrame and ATSWBuyNecessaryFrame.SetBackdrop then
		ApplyBackdrop(ATSWBuyNecessaryFrame, PANEL_BACKDROP, PANEL_BG, GOLD_MUTED)
	end
end

local function StylePanelButton(btn)
	if not btn then
		return
	end
	local nt = btn:GetNormalTexture()
	local pt = btn:GetPushedTexture()
	local ht = btn:GetHighlightTexture()
	local dt = btn:GetDisabledTexture()
	if nt then
		nt:SetTexture(nil)
		nt:SetAlpha(0)
	end
	if pt then
		pt:SetTexture(nil)
		pt:SetAlpha(0)
	end
	if ht then
		ht:SetTexture(nil)
		ht:SetAlpha(0)
	end
	if dt then
		dt:SetTexture(nil)
		dt:SetAlpha(0)
	end
	ApplyBackdrop(btn, THIN_BACKDROP, { 0.12, 0.1, 0.04, 0.95 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 })
	if btn.SetTextColor then
		btn:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	-- Lua 5.0: use btn.GetFontString, never `btn:GetFontString and ...`.
	local fs = nil
	if btn.GetFontString then
		fs = btn:GetFontString()
	end
	if fs then
		fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
end

local function ClearStockButtonArt(btn)
	if not btn then
		return
	end
	local nt = btn:GetNormalTexture()
	local pt = btn:GetPushedTexture()
	local ht = btn:GetHighlightTexture()
	local dt = btn:GetDisabledTexture()
	if nt then
		nt:SetTexture(nil)
		nt:SetAlpha(0)
	end
	if pt then
		pt:SetTexture(nil)
		pt:SetAlpha(0)
	end
	if ht then
		ht:SetTexture(nil)
		ht:SetAlpha(0)
	end
	if dt then
		dt:SetTexture(nil)
		dt:SetAlpha(0)
	end
	-- UIPanelButtonTemplate plates + scroll-arrow leftovers.
	local name = btn.GetName and btn:GetName()
	if name then
		HideTextureRegion(getglobal(name .. "Left"))
		HideTextureRegion(getglobal(name .. "Middle"))
		HideTextureRegion(getglobal(name .. "Right"))
	end
	if btn.GetRegions then
		local regions = { btn:GetRegions() }
		local i
		for i = 1, table.getn(regions) do
			local region = regions[i]
			if region and region.GetObjectType and region:GetObjectType() == "Texture" then
				if region ~= btn.BabelXBg then
					region:SetTexture(nil)
					region:SetAlpha(0)
					region:Hide()
				end
			end
		end
	end
	if btn.BabelX then
		btn.BabelX:Hide()
	end
end

local function PaintCSActionButton(btn, hover)
	if not btn then
		return
	end
	local enabled = btn:IsEnabled() == 1
	local fs = nil
	if btn.GetFontString then
		fs = btn:GetFontString()
	end
	if not enabled then
		ApplyBackdrop(btn, THIN_BACKDROP, { 0.06, 0.06, 0.06, 0.75 }, { GOLD_MUTED[1], GOLD_MUTED[2], GOLD_MUTED[3], 0.55 })
		if btn.SetTextColor then
			btn:SetTextColor(GOLD_MUTED[1], GOLD_MUTED[2], GOLD_MUTED[3])
		end
		if fs then
			fs:SetTextColor(GOLD_MUTED[1], GOLD_MUTED[2], GOLD_MUTED[3])
		end
		return
	end
	if hover then
		ApplyBackdrop(btn, THIN_BACKDROP, { 0.18, 0.14, 0.05, 0.98 }, { 1, 0.92, 0.25, 1 })
		if btn.SetTextColor then
			btn:SetTextColor(1, 0.95, 0.45)
		end
		if fs then
			fs:SetTextColor(1, 0.95, 0.45)
		end
	else
		ApplyBackdrop(btn, THIN_BACKDROP, { 0.12, 0.1, 0.04, 0.95 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 })
		if btn.SetTextColor then
			btn:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		end
		if fs then
			fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		end
	end
end

-- CS bottom row: gold text buttons (重命名 / 向上 / 向下 / 删除), not stock icon+label.
local function StyleCSActionButton(btn, labelText)
	if not btn or not labelText then
		return
	end
	ClearStockButtonArt(btn)

	local name = btn.GetName and btn:GetName()
	local sideLabel = name and getglobal(name .. "Label")
	if sideLabel then
		sideLabel:Hide()
		sideLabel:SetAlpha(0)
	end

	local fs = nil
	if btn.GetFontString then
		fs = btn:GetFontString()
	end
	if not fs then
		fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
		if btn.SetFontString then
			btn:SetFontString(fs)
		end
	end
	btn:SetText(labelText)
	local tw = 40
	if btn.GetTextWidth then
		tw = btn:GetTextWidth() or 40
	end
	btn:SetWidth(math.max(tw + 22, 52))
	btn:SetHeight(20)
	btn:EnableMouse(true)
	btn:SetAlpha(1)
	PaintCSActionButton(btn, false)

	if not btn.BabelCSActionHoverHooked then
		btn.BabelCSActionHoverHooked = true
		btn:SetScript("OnEnter", function()
			if this:IsEnabled() == 1 then
				PaintCSActionButton(this, true)
			end
		end)
		btn:SetScript("OnLeave", function()
			PaintCSActionButton(this, false)
		end)
	end
end

-- Recipe/category rows are CreateFrame'd in ATSWCS_OnLoad after these XML
-- buttons, so they sit higher in the stack and steal clicks. Keep the action
-- row well above that band (+60) and Raise() after every refresh.
local CS_ACTION_LEVEL = 60

local function RaiseCSActionButton(btn)
	if not btn or not ATSWCSFrame then
		return
	end
	btn:EnableMouse(true)
	btn:SetFrameLevel((ATSWCSFrame:GetFrameLevel() or 1) + CS_ACTION_LEVEL)
	if btn.Raise then
		btn:Raise()
	end
end

local function StyleCSActionRow()
	local rename = getglobal("ATSWCSFrameRename")
	local up = getglobal("ATSWCSFrameMoveUp")
	local down = getglobal("ATSWCSFrameMoveDown")
	local del = getglobal("ATSWCSFrameDelete")

	StyleCSActionButton(rename, ATSWCS_RENAME or "Rename")
	StyleCSActionButton(up, ATSWCS_MOVEUP or "Move up")
	StyleCSActionButton(down, ATSWCS_MOVEDOWN or "Move down")
	StyleCSActionButton(del, ATSWCS_DELETE or "Delete")

	-- Right-align under the category list; compact gold-button spacing.
	if del then
		del:ClearAllPoints()
		del:SetPoint("BOTTOMRIGHT", ATSWCSFrame, "BOTTOMRIGHT", -14, 16)
	end
	if down and del then
		down:ClearAllPoints()
		down:SetPoint("RIGHT", del, "LEFT", -6, 0)
	end
	if up and down then
		up:ClearAllPoints()
		up:SetPoint("RIGHT", down, "LEFT", -6, 0)
	end
	if rename and up then
		rename:ClearAllPoints()
		rename:SetPoint("RIGHT", up, "LEFT", -6, 0)
	end
	RaiseCSActionButton(del)
	RaiseCSActionButton(down)
	RaiseCSActionButton(up)
	RaiseCSActionButton(rename)
end

local function RefreshCSActionRow()
	local names = { "ATSWCSFrameRename", "ATSWCSFrameMoveUp", "ATSWCSFrameMoveDown", "ATSWCSFrameDelete" }
	local i
	for i = 1, table.getn(names) do
		local btn = getglobal(names[i])
		if btn and btn.BabelCSActionHoverHooked then
			PaintCSActionButton(btn, false)
			RaiseCSActionButton(btn)
		end
	end
end

local function StyleCustomSortControls()
	-- ClassTrainer faux tracks beside the two lists.
	if ATSWCSRecipesListScrollFrameBackground then
		HideAllTextures(ATSWCSRecipesListScrollFrameBackground)
		-- Stock list is 418px and overlaps the bottom action row (~y=16).
		ATSWCSRecipesListScrollFrameBackground:SetHeight(378)
		if ATSWCSRecipesListScrollFrameBackground.EnableMouse then
			ATSWCSRecipesListScrollFrameBackground:EnableMouse(false)
		end
	end
	if ATSWCSRecipesListScrollFrame then
		ATSWCSRecipesListScrollFrame:SetHeight(378)
	end
	if ATSWCSCategoriesListScrollFrameBackground then
		HideAllTextures(ATSWCSCategoriesListScrollFrameBackground)
		if ATSWCSCategoriesListScrollFrameBackground.EnableMouse then
			ATSWCSCategoriesListScrollFrameBackground:EnableMouse(false)
		end
	end
	StyleScrollBar(getglobal("ATSWCSRecipesListScrollFrameScrollBar"))
	StyleScrollBar(getglobal("ATSWCSCategoriesListScrollFrameScrollBar"))

	-- Stock horizontal bars under lists.
	HideTextureRegion(getglobal("ATSWCSHorizontalBar1Left"))
	HideTextureRegion(getglobal("ATSWCSHorizontalBar1LeftAddon"))
	HideTextureRegion(getglobal("ATSWCSHorizontalBar2Left"))
	HideTextureRegion(getglobal("ATSWCSHorizontalBar2LeftAddon"))

	StylePanelButton(ATSWCSAddButton)
	StylePanelButton(ATSWCSRenameButton)
	StyleCSActionRow()

	-- Category name edit: no Babel gold plate — keep stock Common-Input-Border.
	local box = ATSWCSNewCategoryBox
	if box then
		if box.SetBackdrop then
			box:SetBackdrop(nil)
		end
		local left = getglobal("ATSWCSNewCategoryBoxLeft")
		local right = getglobal("ATSWCSNewCategoryBoxRight")
		local middle = getglobal("ATSWCSNewCategoryBoxMiddle")
		if left then
			left:SetTexture("Interface\\Common\\Common-Input-Border")
			left:SetTexCoord(0, 0.0625, 0, 0.625)
			left:SetAlpha(1)
			left:Show()
		end
		if right then
			right:SetTexture("Interface\\Common\\Common-Input-Border")
			right:SetTexCoord(0.9375, 1.0, 0, 0.625)
			right:SetAlpha(1)
			right:Show()
		end
		if middle then
			middle:SetTexture("Interface\\Common\\Common-Input-Border")
			middle:SetTexCoord(0.0625, 0.9375, 0, 0.625)
			middle:SetAlpha(1)
			middle:Show()
		end
	end

	if ATSWRecipes and ATSWRecipes.SetTextColor then
		ATSWRecipes:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	if ATSWCategories and ATSWCategories.SetTextColor then
		ATSWCategories:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	if ATSWCatName and ATSWCatName.SetTextColor then
		ATSWCatName:SetTextColor(0.85, 0.85, 0.8)
	end
end

function ATSW_BabelChrome_ApplyCustomSort()
	if not ATSWCSFrame then
		return
	end
	StripFrameChrome(ATSWCSFrame)
	HidePortrait(ATSWCSFramePortrait)
	ApplyBackdrop(ATSWCSFrame, WINDOW_BACKDROP, WINDOW_BG, GOLD)
	if ATSWCSFrameTitleText and ATSWCSFrameTitleText.SetTextColor then
		ATSWCSFrameTitleText:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	-- Return to main ATSW: labeled「返回」button (not an X).
	if ATSWCSFrameCloseButton then
		ATSWCSFrameCloseButton:Hide()
		ATSWCSFrameCloseButton:EnableMouse(false)
		ATSWCSFrameCloseButton:SetAlpha(0)
	end
	local back = ATSWCSFrameBackButton
	if not back then
		back = CreateFrame("Button", "ATSWCSFrameBackButton", ATSWCSFrame, "UIPanelButtonTemplate")
		back:SetScript("OnClick", function()
			ATSW_SwitchToFrame(ATSWFrame)
		end)
	end
	back:SetText(ATSWCS_BACK or "Back")
	local tw = back:GetTextWidth() or 36
	back:SetWidth(math.max(tw + 28, 56))
	back:SetHeight(20)
	back:ClearAllPoints()
	back:SetPoint("TOPRIGHT", ATSWCSFrame, "TOPRIGHT", -8, -8)
	back:SetFrameLevel((ATSWCSFrame:GetFrameLevel() or 1) + 20)
	StylePanelButton(back)
	if not back.BabelBackHoverHooked then
		back.BabelBackHoverHooked = true
		back:SetScript("OnEnter", function()
			ApplyBackdrop(back, THIN_BACKDROP, { 0.18, 0.14, 0.05, 0.98 }, { 1, 0.92, 0.25, 1 })
			if back.SetTextColor then
				back:SetTextColor(1, 0.95, 0.45)
			end
			local fs = nil
			if back.GetFontString then
				fs = back:GetFontString()
			end
			if fs then
				fs:SetTextColor(1, 0.95, 0.45)
			end
		end)
		back:SetScript("OnLeave", function()
			StylePanelButton(back)
		end)
	end
	back:Show()
	StyleCustomSortControls()
	-- CustomSorting.lua loads after this file — hook enable paint on first CS show.
	if not ATSW_BabelChrome.CSButtonsHooked and ATSWCS_UpdateButtons then
		ATSW_BabelChrome.CSButtonsHooked = true
		local origCSButtons = ATSWCS_UpdateButtons
		function ATSWCS_UpdateButtons()
			origCSButtons()
			RefreshCSActionRow()
		end
	end
	RefreshCSActionRow()
	-- Profession tabs may reattach when switching frames.
	if ATSW_BabelChrome_StyleSideTabs then
		ATSW_BabelChrome_StyleSideTabs()
	end
end

function ATSW_BabelChrome_OnMainShow()
	ATSW_BabelChrome_ApplyMain()
end

function ATSW_BabelChrome_OnConfigShow()
	ATSW_BabelChrome_ApplyConfig()
end

function ATSW_BabelChrome_OnCustomSortShow()
	ATSW_BabelChrome_ApplyCustomSort()
end

-- Selection / hover gold wash.
if ATSW_SetHighlight then
	local origSetHighlight = ATSW_SetHighlight
	function ATSW_SetHighlight(Name)
		origSetHighlight(Name)
		if ATSWHighlightTexture and ATSWHighlight and ATSWHighlight:IsVisible() then
			ATSWHighlightTexture:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.38)
		end
	end
end

-- Keep profession tabs in the title bar after scan / selection / reattach.
if ATSW_ConfigureSkillButtons then
	local origConfigure = ATSW_ConfigureSkillButtons
	function ATSW_ConfigureSkillButtons(Exception)
		origConfigure(Exception)
		ATSW_BabelChrome_StyleSideTabs()
	end
end

if ATSW_SelectTab then
	local origSelect = ATSW_SelectTab
	function ATSW_SelectTab(Name)
		origSelect(Name)
		ATSW_BabelChrome_StyleSideTabs()
	end
end

if ATSW_AttachTabsTo then
	local origAttach = ATSW_AttachTabsTo
	function ATSW_AttachTabsTo(Frame)
		origAttach(Frame)
		ATSW_BabelChrome_StyleSideTabs()
	end
end

-- Rank values change after caption update — keep bar hidden, number after title.
if ATSW_UpdateStatusBarRank then
	local origRank = ATSW_UpdateStatusBarRank
	function ATSW_UpdateStatusBarRank()
		origRank()
		StyleRankBar()
		-- Rank string width changes — keep「总计数包括」cluster aligned.
		StyleHeaderOptionChecks()
	end
end

-- Keep header autobuy check in sync with the merged option.
if ATSW_SyncAutoBuyButtons then
	local origSyncBuy = ATSW_SyncAutoBuyButtons
	function ATSW_SyncAutoBuyButtons()
		origSyncBuy()
		if ATSW_BabelChrome_RefreshHeaderOpts then
			ATSW_BabelChrome_RefreshHeaderOpts()
		end
	end
end

-- Task row delete X is created/shown with the queue list — restyle after each refresh.
if ATSW_UpdateTasks then
	local origTasks = ATSW_UpdateTasks
	function ATSW_UpdateTasks()
		origTasks()
		StyleTaskDeleteButtons()
	end
end
