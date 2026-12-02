local InCasting_SpellName, S_icon = nil, false
-- Lua 5.0 has no select(); 3rd-return helper for GetSpellInfo/GetNetStats
local function third(a, b, c) return c end
-- 9th-return helper for GetItemInfo (vanilla 1.12 returns 9 values: name, link, rarity, level, type, subType, stack, equipLoc, texture; the 10th is a TBC+ addition)
local function ninth(a, b, c, d, e, f, g, h, i) return i end
local dir = "Interface\\Icons\\"
CastingBarFrame:RegisterEvent("VARIABLES_LOADED")

--没有技能图标的请在这里添加
local DefaultIcons = {
	["采集草药"]	= "spell_nature_naturetouchgrow",
	["采矿"]		= "trade_mining",
	["剥皮"]		= "inv_misc_pelt_wolf_01",
	["开锁"]		= "INV_Misc_Gear_03",
	["火炮"]		= "INV_Ammo_Bullet_01",
}

--支持Clique点击施法插件显示技能图标
local Clique_Click_Frame = {
	"PlayerFrame",
	"PetFrame",
	"PartyMemberFrame",
	"TargetFrame",
	"TargetofTargetFrame",
	"NotGridContainer",
}

-- 施法条外框：位置与拖动都挂在外框上，CastingBarFrame 只做内容显示，不再覆盖 SetPoint/ClearAllPoints
local S_CastBar_Wrapper = CreateFrame("Frame", "S_CastBarWrapper", UIParent)
S_CastBar_Wrapper:SetMovable(true)
S_CastBar_Wrapper:EnableMouse(true)
S_CastBar_Wrapper:RegisterForDrag("LeftButton")
S_CastBar_Wrapper:SetScript("OnDragStart", function()
	if not UnitAffectingCombat("player") then
		this:StartMoving()
	end
end)
S_CastBar_Wrapper:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)

--引导法术增加跳数（表里 4 条是核实过的值，优先用；表外的引导法术从 DBC 算）
SpellToTicks = {
    -- 术士
	["吸取灵魂"]	= 5,
	["火焰之雨"]	= 4,
    -- 德鲁伊
	["宁静"]		= 4,
    -- 牧师
	["精神鞭笞"]	= 3,
}

-- A43: spell name -> channel ticks memo (DBC data is static within a
-- session; cleared on SPELLS_CHANGED / LEARNED_SPELL_IN_TAB, see the
-- cache frame below). SpellToTicks table values take priority at the call
-- site and are unaffected.
local S_CastBar_TicksCache = {}
-- B7: cast name -> item icon memo. Positive hits are permanent (same-name
-- item icon never changes); negative results live in a separate table
-- cleared on BAG_UPDATE, so a newly acquired item shows its icon.
local S_CastBar_ItemIconCache = {}
local S_CastBar_ItemIconNeg = {}
local S_CastBar_CacheFrame = CreateFrame("Frame")
S_CastBar_CacheFrame:RegisterEvent("SPELLS_CHANGED")
S_CastBar_CacheFrame:RegisterEvent("LEARNED_SPELL_IN_TAB")
S_CastBar_CacheFrame:RegisterEvent("BAG_UPDATE")
S_CastBar_CacheFrame:SetScript("OnEvent", function()
	if event == "BAG_UPDATE" then
		S_CastBar_ItemIconNeg = {}
	else
		S_CastBar_TicksCache = {}
	end
end)

-- Nampower：从 DBC 算引导法术跳数（持续时间/跳间隔），算不出返回 nil；effectAmplitude 是 nampower DBC_FIELDS.md 所列 SpellRec 数组字段（跳间隔）
local function S_CastBar_GetTicks(spellName)
	if S_CastBar_TicksCache[spellName] then return S_CastBar_TicksCache[spellName] end
	if not GetSpellIdForName or not GetSpellDuration or not GetSpellRec then return nil end
	local ok, spellId = pcall(GetSpellIdForName, spellName)
	if not ok or not spellId or spellId == 0 then return nil end
	local ok2, ms = pcall(GetSpellDuration, spellId)
	if not ok2 or not ms or ms <= 0 then return nil end
	local ok3, rec = pcall(GetSpellRec, spellId)
	if not ok3 or not rec or not rec.effectAmplitude then return nil end
	local amp = nil
	for _, a in ipairs(rec.effectAmplitude) do
		if a and a > 0 then amp = a break end
	end
	if not amp or amp <= 0 then return nil end
	local n = math.floor(ms / amp + 0.5)
	if n > 0 then
		S_CastBar_TicksCache[spellName] = n
		return n
	end
	return nil
end
		
--图标
CastingBarFrame.Icon = CreateFrame("Frame", nil, CastingBarFrame)
CastingBarFrame.Icon:SetWidth(22)
CastingBarFrame.Icon:SetHeight(22)
CastingBarFrame.Icon:SetPoint("RIGHT", CastingBarFrame, "LEFT", -10, 2.5)
CastingBarFrame.Icon.Texture = CastingBarFrame.Icon:CreateTexture(nil, "ARTWORK")
CastingBarFrame.Icon.Texture:SetAllPoints()
CastingBarFrame.Icon.Texture:SetTexCoord(.1, .9, .1, .9)
CastingBarText:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
CastingBarText:SetShadowOffset(0, 0)
CastingBarText:ClearAllPoints()
CastingBarText:SetPoint("TOP", 0, 5)

--延迟条
CastingBarFrame.lag = CastingBarFrame:CreateTexture(nil, "BACKGROUND")
CastingBarFrame.lag:SetHeight(CastingBarFrame:GetHeight() - 2)
CastingBarFrame.lag:SetPoint("RIGHT", CastingBarFrame, "RIGHT", 0, 2)
CastingBarFrame.lag:SetTexture(.9, 0, 0, 1)
	
Barticks = setmetatable({},{
    __index = function(t,k)
        local spark = CastingBarFrame:CreateTexture(nil, "OVERLAY")
        t[k] = spark
        spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        spark:SetVertexColor(1, 1, 1, 0.8)
        spark:SetBlendMode("ADD")
        spark:SetWidth(15)
        return spark
    end
})

function CastingBarFrameTicksSet(ticks)
    if (ticks and ticks > 0) then
        local delta = (CastingBarFrame:GetWidth() / ticks)
        for k = 1, ticks do
            local tick = Barticks[k]
            tick:ClearAllPoints()
            tick:SetHeight(CastingBarFrame:GetHeight() * 2.0)
            tick:SetPoint("CENTER", CastingBarFrame, "LEFT", delta * (k - 1), 0)
            tick:Show()
        end
    else
        for _, tick in ipairs(Barticks) do
            tick:Hide()
        end
    end
end
	
--hook UseAction函数
hooksecurefunc("UseAction", function(slot, checkCursor, onSelf)
	if not GetActionText(slot) then
		S_icon = GetActionTexture(slot)
	end
end)

--hook UseContainerItem函数
hooksecurefunc("UseContainerItem", function(bag, slot)
	S_icon = GetContainerItemInfo(bag, slot)
end)

--hook CastSpell函数
hooksecurefunc("CastSpell", function(id, bookType)
	S_icon = GetSpellTexture(id, bookType)
end)

--hook CastSpellByName函数
hooksecurefunc("CastSpellByName", function(spell)
	local _, _, spellName = string.find(spell, "^([^%(]+)")

	local castIcon = third(GetSpellInfo(spellName))
	if castIcon and castIcon ~= "" then S_icon = castIcon end
end)

-- 交易技能图标：技能列表只在数量或专业变化时重建，不再每次施法都全扫 GetNumTradeSkills。
local S_CastBar_TradeSkillIcons = {}
local S_CastBar_TradeSkillCount = -1
local S_CastBar_TradeSkillLine = nil

--hook CastingBarFrame_OnEvent事件
hooksecurefunc("CastingBarFrame_OnEvent", function()
	local GetFocus_Frame, Clique_spellname, Clique_spellrank = GetMouseFocus() and GetMouseFocus():GetName() or "", nil
	
	if event == "SPELLCAST_START" then
		InCasting_SpellName = arg1
		
		if TradeSkillFrame then
			local tradeLine = nil
			if GetTradeSkillLine then tradeLine = GetTradeSkillLine() end
			local numTradeSkills = GetNumTradeSkills()
			if numTradeSkills ~= S_CastBar_TradeSkillCount or tradeLine ~= S_CastBar_TradeSkillLine then
				S_CastBar_TradeSkillCount = numTradeSkills
				S_CastBar_TradeSkillLine = tradeLine
				S_CastBar_TradeSkillIcons = {}
				for i = 1, numTradeSkills do
					local skillName = GetTradeSkillInfo(i)
					if skillName then S_CastBar_TradeSkillIcons[skillName] = GetTradeSkillIcon(i) end
				end
			end
			if S_CastBar_TradeSkillIcons[arg1] then S_icon = S_CastBar_TradeSkillIcons[arg1] end
		end

		if (SpellBookFrame and string.find(GetFocus_Frame, "SpellButton")) or arg1 == ATTACK then
			local spellIcon = third(GetSpellInfo(arg1))
			if spellIcon and spellIcon ~= "" then S_icon = spellIcon end
		end

		CastingBarFrameTicksSet(0)
	elseif event == "SPELLCAST_CHANNEL_START" then
		InCasting_SpellName = arg2

		if arg2 ~= CHANNELING then
			local spellIcon = third(GetSpellInfo(arg2))
			if spellIcon and spellIcon ~= "" then S_icon = spellIcon end
		end
		
		--引导法术增加跳数（表优先，表外从 DBC 算）
		local ticks = SpellToTicks[arg2] or S_CastBar_GetTicks(arg2)
		CastingBarFrameTicksSet(ticks or 0)
	end
		
	if event == "VARIABLES_LOADED" then
		--默认位置：外框定位置，施法条挂在外框中央；不再覆盖 SetPoint/ClearAllPoints
		S_CastBar_Wrapper:SetFrameStrata(CastingBarFrame:GetFrameStrata())
		S_CastBar_Wrapper:SetWidth(CastingBarFrame:GetWidth())
		S_CastBar_Wrapper:SetHeight(CastingBarFrame:GetHeight())
		S_CastBar_Wrapper:ClearAllPoints()
		S_CastBar_Wrapper:SetPoint("BOTTOM", UIParent, "BOTTOM", 15, 140)
		CastingBarFrame:SetParent(S_CastBar_Wrapper)
		CastingBarFrame:ClearAllPoints()
		CastingBarFrame:SetPoint("CENTER", S_CastBar_Wrapper, "CENTER")
		CastingBarFrame:EnableMouse(false)
	end

	if CastingBarFrame.casting or CastingBarFrame.channeling then
		local GetBarText = tostring(CastingBarText:GetText())

		--指定的技能图标
		-- Game first: icon from the game's own spell data; DefaultIcons is the fallback.
		-- 用干净的施法名查：读条文字会被 OnUpdate 改写成“法术名 1.2s”，
		-- 受伤延迟（SPELLCAST_DELAYED）时直接用它查 GetSpellInfo 永远查不到，
		-- 还会走到下面的“?”分支把好图标盖掉；InCasting_SpellName 就是干净法术名。
		local cleanText = InCasting_SpellName or GetBarText
		local gameIcon = third(GetSpellInfo(cleanText))
		if gameIcon and gameIcon ~= "" then
			S_icon = gameIcon
		elseif DefaultIcons[cleanText] then
			S_icon = dir .. DefaultIcons[cleanText]
		elseif string.find(cleanText, "打开") then
			S_icon = dir .. "Spell_Nature_MoonKey"
		elseif (string.byte(cleanText) or 127) < 127 then -- empty text: string.byte returns nil
			S_icon = dir .. "INV_Misc_QuestionMark"
		end

		-- 物品施法（如炉石）：法术不在技能书里，GetSpellInfo 查不到图标，
		-- 且部分触发方式（如宏 /use）可能不经过 UseAction/UseContainerItem；
		-- 物品名与法术名相同，用本次施法名查 GetItemInfo 取物品图标。
		-- 只在图标仍为空时补，绝不覆盖已有图标；按名查物品，不按法术名特判。
		-- GetItemInfo 按名查是一次性查询，缓存未命中时返回 nil，且本次施法内
		-- 未必再有事件重试（只有受伤的 SPELLCAST_DELAYED 才会再跑这里）；
		-- 查不到时扫背包：背包数据是本地的，格子贴图直接取，不依赖物品查询。
		if not S_icon then
			local castName = InCasting_SpellName or GetBarText
			if castName and S_CastBar_ItemIconCache[castName] then
				S_icon = S_CastBar_ItemIconCache[castName]
			elseif castName and S_CastBar_ItemIconNeg[castName] then
				-- B7: negative result cached this bag state; BAG_UPDATE clears it.
			elseif castName then
				local itemIcon = ninth(GetItemInfo(castName))
				if itemIcon and itemIcon ~= "" then
					S_icon = itemIcon
				else
					for bag = 0, 4 do
						for slot = 1, GetContainerNumSlots(bag) do
							local link = GetContainerItemLink(bag, slot)
							if link then
								local _, _, bagItemName = string.find(link, "%[(.-)%]")
								if bagItemName == castName then
									local texture = GetContainerItemInfo(bag, slot)
									if texture then
										S_icon = texture
										break
									end
								end
							end
						end
						if S_icon then break end
					end
				end
				if S_icon then
					S_CastBar_ItemIconCache[castName] = S_icon
				else
					S_CastBar_ItemIconNeg[castName] = true
				end
			end
		end

		--支持Clique点击施法插件显示技能图标（Clique 1.12：db.char 是点击集名→绑定数组，
		--每条绑定有 name/rank/button/modifiers；只取与当前施法同名的绑定，不取首条）
		if IsAddOnLoaded("Clique") and Clique and Clique.db and type(Clique.db.char) == "table" and InCasting_SpellName then
			local onCliqueFrame = false
			for i = 1, table.getn(Clique_Click_Frame) do
				if string.find(GetFocus_Frame, Clique_Click_Frame[i]) then
					onCliqueFrame = true
					break
				end
			end
			if onCliqueFrame then
				for _, clickset in pairs(Clique.db.char) do
					if type(clickset) == "table" then
						for _, entry in ipairs(clickset) do
							if type(entry) == "table" and entry.name == InCasting_SpellName then
								Clique_spellname = entry.name
								if entry.rank then
									Clique_spellrank = (RANK or "Rank") .. " " .. entry.rank
								else
									Clique_spellrank = nil
								end
								break
							end
						end
					end
					if Clique_spellname then break end
				end
				if Clique_spellname then
					local id, bookType = GetSpellIndex(Clique_spellname, Clique_spellrank)
					if id and bookType then
						local tex = GetSpellTexture(id, bookType)
						if tex then S_icon = tex end
					end
				end
			end
		end

		local lag = third(GetNetStats())
		local min, max = CastingBarFrame:GetMinMaxValues()
		local lagvalue = ( lag / 1000 ) / ( max - min )		

		--显示延迟条
		if lagvalue < 0 then
			lagvalue = 0
		elseif lagvalue > 1 then
			lagvalue = 1
		end
		CastingBarFrame.lag:SetWidth(CastingBarFrame:GetWidth() * lagvalue)
		
		if S_icon then
			CastingBarFrame.Icon:Show()
			CastingBarFrame.Icon.Texture:SetTexture(S_icon)
			S_iconBorder(CastingBarFrame.Icon)
		end
	end
end)

CastingBarFrame:SetScript("OnHide", function()
	if S_icon then
		S_icon = false
	end
end)

local function CastingBarTime_toString(end_time)
	return string.format("%.1fs", end_time - GetTime())
end

--施法条变色
local gradient = function(v, f, min, max)
	local r, g, b
	if v < min or v > max then return end
	if (max - min) > 0 then
		v = (v - min)/(max - min)
	else
		v = 0
	end
	if v > .5 then
		r = (1 - v)*2
		g = 1
	else
		r = 1
		g = v*2
	end
	b = 0
	if f:GetObjectType() == "StatusBar" then
		f:SetStatusBarColor(r, g, b)
	elseif f:GetObjectType() == "FontString" then
		f:SetTextColor(r*1.5, g*1.5, b*1.5)
	else
		f:SetVertexColor(r, g, b)
	end
end

hooksecurefunc("CastingBarFrame_OnUpdate", function()
	local v = CastingBarFrameStatusBar:GetValue()
	local min, max = CastingBarFrameStatusBar:GetMinMaxValues()	
	gradient(v, CastingBarFrameStatusBar, min, max)
	if  CastingBarText:GetText() == INTERRUPTED or CastingBarText:GetText() == FAILED then
		CastingBarFrameStatusBar:SetStatusBarColor(1, 0, 0)
	end
		
	--施法条计时（文字没变不重设：原来每帧都 SetText，"%.1fs" 大多数帧都相同）
	if ( CastingBarFrame.casting ) then
		local newText = (InCasting_SpellName or "").." "..CastingBarTime_toString(CastingBarFrame.maxValue)
		if CastingBarText:GetText() ~= newText then CastingBarText:SetText(newText) end
	elseif ( CastingBarFrame.channeling ) then
		local newText = (InCasting_SpellName or "").." "..CastingBarTime_toString(CastingBarFrame.endTime)
		if CastingBarText:GetText() ~= newText then CastingBarText:SetText(newText) end
	end
end)