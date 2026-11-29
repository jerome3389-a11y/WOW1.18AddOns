local _ok, S_CastBar_Tooltip = pcall(AceLibrary, "Gratuity-2.0")
local S_CastBar_SpellName, InCasting_SpellName, S_icon = nil, nil, false
-- Lua 5.0 has no select(); 3rd-return helper for GetSpellInfo/GetNetStats
local function third(a, b, c) return c end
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

-- Nampower：从 DBC 算引导法术跳数（持续时间/跳间隔），算不出返回 nil
local function S_CastBar_GetTicks(spellName)
	if not GetSpellIdForName or not GetSpellDuration or not GetSpellRec then return nil end
	local ok, spellId = pcall(GetSpellIdForName, spellName)
	if not ok or not spellId or spellId == 0 then return nil end
	local ok2, ms = pcall(GetSpellDuration, spellId)
	if not ok2 or not ms or ms <= 0 then return nil end
	local rec = GetSpellRec(spellId)
	if not rec or not rec.effectAmplitude then return nil end
	local amp = nil
	for _, a in ipairs(rec.effectAmplitude) do
		if a and a > 0 then amp = a break end
	end
	if not amp or amp <= 0 then return nil end
	local n = math.floor(ms / amp + 0.5)
	if n > 0 then return n end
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
		S_CastBar_Tooltip:SetAction(slot)
		S_CastBar_SpellName = S_CastBar_Tooltip:GetLine(1)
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
	local _,_,spellrank = string.find(spell,"(%d+)")

	if spellrank then
		S_icon = third(GetSpellInfo(spellName))
	else
		S_icon = third(GetSpellInfo(spellName))
	end

	if spellName then
		S_CastBar_SpellName = spellName
	end
end)

--hook CastingBarFrame_OnEvent事件
hooksecurefunc("CastingBarFrame_OnEvent", function()
	local GetFocus_Frame, Clique_spellname, Clique_spellrank = GetMouseFocus() and GetMouseFocus():GetName() or "", nil
	
	if event == "SPELLCAST_START" then
		InCasting_SpellName = arg1
		
		if TradeSkillFrame then
			for i=1, GetNumTradeSkills(), 1 do
				local skillName = GetTradeSkillInfo(i)
				if skillName == arg1 then
					S_icon = GetTradeSkillIcon(i)
				end
			end
		end

		if (SpellBookFrame and string.find(GetFocus_Frame, "SpellButton")) or arg1 == ATTACK then
			S_icon = third(GetSpellInfo(arg1))
		end

		CastingBarFrameTicksSet(0)
	elseif event == "SPELLCAST_CHANNEL_START" then
		InCasting_SpellName = arg2

		if arg2 ~= CHANNELING then
			S_icon = third(GetSpellInfo(arg2))
		end
		
		--引导法术增加跳数（表优先，表外从 DBC 算）
		local ticks = SpellToTicks[arg2] or S_CastBar_GetTicks(arg2)
		CastingBarFrameTicksSet(ticks or 0)
	end
		
	if event == "VARIABLES_LOADED" then
		--默认位置
		CastingBarFrame:ClearAllPoints()
		CastingBarFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 15, 140)
		CastingBarFrame.SetPoint = function() end
		CastingBarFrame.ClearAllPoints = function() end
		
		--可移动施法条
		CastingBarFrame:RegisterForDrag("LeftButton")
		CastingBarFrame:SetMovable(true)
		CastingBarFrame:EnableMouse(true)
		CastingBarFrame:SetScript("OnDragStart", function()
			if not UnitAffectingCombat("player") then
				this:StartMoving()
			end
		end)
		CastingBarFrame:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
	end

	if CastingBarFrame.casting or CastingBarFrame.channeling then
		local GetBarText = tostring(CastingBarText:GetText())

		--指定的技能图标
		-- Game first: icon from the game's own spell data; DefaultIcons is the fallback.
		local gameIcon = third(GetSpellInfo(GetBarText))
		if gameIcon then
			S_icon = gameIcon
		elseif DefaultIcons[GetBarText] then
			S_icon = dir .. DefaultIcons[GetBarText]
		elseif string.find(GetBarText, "打开") then
			S_icon = dir .. "Spell_Nature_MoonKey"
		elseif (string.byte(GetBarText) or 127) < 127 then -- empty text: string.byte returns nil
			S_icon = dir .. "INV_Misc_QuestionMark"
		end

		--支持Clique点击施法插件显示技能图标		
		if IsAddOnLoaded("Clique") then
			for _,v in Clique.db.char do
				for i=1, table.getn(Clique_Click_Frame) do
					if string.find(GetFocus_Frame, Clique_Click_Frame[i]) then
						for _,entry in ipairs(v) do
							Clique_spellname = entry.name
							if entry.rank then
								Clique_spellrank = LEVEL.." "..entry.rank
							else
								Clique_spellrank = ""
							end
							break
						end
					end
				end
			end
			if Clique_spellname then
				local id, bookType = GetSpellIndex(Clique_spellname, Clique_spellrank)
				S_icon = GetSpellTexture(id, bookType)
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
		
	--施法条计时
	if ( CastingBarFrame.casting ) then
		CastingBarText:SetText((InCasting_SpellName or "").." "..CastingBarTime_toString(CastingBarFrame.maxValue))
	elseif ( CastingBarFrame.channeling ) then
		CastingBarText:SetText((InCasting_SpellName or "").." "..CastingBarTime_toString(CastingBarFrame.endTime))
	end
end)