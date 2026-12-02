-- UnitFrames Timer Module (Native TargetFrame Enhanced for WoW 1.12)
----------------------------------------------------------------------

local _G, _M = getfenv(0), {}
setfenv(1, setmetatable(_M, { __index = _G }))

do
	local f = CreateFrame("Frame")
	f:SetScript("OnEvent", function()
		if _M[event] then
			_M[event](this)
		end
	end)
	local events = {
		"CHAT_MSG_COMBAT_HONOR_GAIN",
		"CHAT_MSG_COMBAT_HOSTILE_DEATH",
		"PLAYER_REGEN_ENABLED",
		"CHAT_MSG_SPELL_AURA_GONE_OTHER",
		"CHAT_MSG_SPELL_BREAK_AURA",
		"CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE",
		"CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_BUFFS",
		"CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE",
		"SPELLCAST_STOP",
		"SPELLCAST_INTERRUPTED",
		"CHAT_MSG_SPELL_SELF_DAMAGE",
		"CHAT_MSG_SPELL_FAILED_LOCALPLAYER",
		"PLAYER_TARGET_CHANGED",
		"UPDATE_BATTLEFIELD_SCORE",
	}
	for _, ev in ipairs(events) do
		f:RegisterEvent(ev)
	end
end

if not getglobal("AUF_Tooltip") then
	CreateFrame("GameTooltip", "AUF_Tooltip", nil, "GameTooltipTemplate")
end

_G.AUF_settings = _G.AUF_settings or {}

local COMBO = 0
local _, CLASS = UnitClass("player")
local bonuses = {}

local DR_CLASS = {
	["重击"] = 1,
	["制裁之锤"] = 1,
	["偷袭"] = 1,
	["冲锋击昏"] = 1,
	["拦截昏迷"] = 1,
	["震荡猛击"] = 1,

	["恐惧术"] = 2,
	["恐惧嚎叫"] = 2,
	["诱惑"] = 2,
	["破胆怒吼"] = 2,
	["心灵尖啸"] = 2,

	["变形术"] = 3,
	["闷棍"] = 3,
	["凿击"] = 3,

	["纠缠根须"] = 4,
	["冰霜新星"] = 4,

	["冰冻陷阱效果"] = 5,
	["翼龙钉刺"] = 5,

	["致盲"] = 6,
	["休眠"] = 7,
	["精神控制"] = 8,
	["肾击"] = 9,
	["死亡缠绕"] = 10,
	["冰霜震击"] = 11,
}

local timers = {}

-- A37: ResolveEffectKey memo. The result only depends on the static
-- _G.AUFdebuff.EFFECT table, so it is cleared in AUF:UpdateDatabase.
local resolvedKeyCache = {}

local function ResolveEffectKey(name)
	if not name then return nil end
	local cached = resolvedKeyCache[name]
	if cached ~= nil then
		if cached == false then return nil end
		return cached
	end
	local effMap = _G.AUFdebuff and _G.AUFdebuff.EFFECT
	if not effMap then return nil end
	local result = nil
	if effMap[name] then
		result = name
	else
		local stripped = string.gsub(name, "效果$", "")
		if stripped ~= name and effMap[stripped] then
			result = stripped
		else
			local withEffect = name .. "效果"
			if effMap[withEffect] then
				result = withEffect
			end
		end
	end
	resolvedKeyCache[name] = result or false
	return result
end

local function GetSafeEffectInfo(name)
	local key = ResolveEffectKey(name)
	if not key then return nil, nil end
	return _G.AUFdebuff.EFFECT[key], key
end

local function GetSafeSpellInfo(spell)
	if not spell then return nil end
	if _G.AUFdebuff and _G.AUFdebuff.SPELL and _G.AUFdebuff.SPELL[spell] then
		return _G.AUFdebuff.SPELL[spell]
	end
	return nil
end

do
	local factor = { 1, 1/2, 1/4, 0 }

	function DiminishedDuration(unit, effect, full_duration)
		local class = DR_CLASS[effect]
		if class then
			StartDR(effect, unit)
			local drEntry = timers[class .. "@" .. tostring(unit)]
			local drLevel = (drEntry and drEntry.DR) or 1
			return (full_duration or 0) * (factor[drLevel] or 0)
		end
		return full_duration or 0
	end
end

function UnitDebuffs(unit)
	local debuffs = {}
	local i = 1
	while UnitDebuff(unit, i) do
		-- DLL first: with SuperWoW, UnitDebuff returns the spell ID;
		-- SpellInfo gives the localized name, zero tooltip work.
		local txt
		if SpellInfo then
			local _, _, _, spellID = UnitDebuff(unit, i)
			if spellID then txt = SpellInfo(spellID) end
		end
		if not txt then
			AUF_Tooltip:SetOwner(UIParent, "ANCHOR_NONE")
			AUF_Tooltip:ClearLines()
			AUF_Tooltip:SetUnitDebuff(unit, i)
			txt = AUF_TooltipTextLeft1 and AUF_TooltipTextLeft1:GetText()
		end
		if txt then
			debuffs[txt] = true
			local resolved = ResolveEffectKey(txt)
			if resolved then
				debuffs[resolved] = true
			end
		end
		i = i + 1
	end
	return debuffs
end

function UnitDebuffText(unit, position)
	-- DLL first: with SuperWoW, UnitDebuff returns the spell ID;
	-- SpellInfo gives the localized name, zero tooltip work.
	if SpellInfo then
		local _, _, _, spellID = UnitDebuff(unit, position)
		if spellID then
			local name = SpellInfo(spellID)
			if name then return name end
		end
	end
	AUF_Tooltip:SetOwner(UIParent, "ANCHOR_NONE")
	AUF_Tooltip:ClearLines()
	AUF_Tooltip:SetUnitDebuff(unit, position)
	return AUF_TooltipTextLeft1 and AUF_TooltipTextLeft1:GetText()
end

function SetActionRank(name, rank)
	if not name then return end
	local _, _, rNum = strfind(tostring(rank or ""), "等级 (%d+)")
	rNum = tonumber(rNum)
	local sp = GetSafeSpellInfo(name)
	if rNum and sp and sp.DURATION and sp.DURATION[rNum] then
		local effName = sp.EFFECT or name
		local eff = GetSafeEffectInfo(effName)
		if eff then
			eff.DURATION = sp.DURATION[rNum]
		end
	end
end

do
	local casting = {}
	local last_cast
	local pending = {}

	do
		local orig = UseAction
		function _G.UseAction(slot, clicked, onself)
			if HasAction(slot) and not GetActionText(slot) then
				AUF_Tooltip:SetOwner(UIParent, "ANCHOR_NONE")
				AUF_Tooltip:ClearLines()
				if AUF_TooltipTextRight1 then AUF_TooltipTextRight1:SetText("") end
				AUF_Tooltip:SetAction(slot)
				local name = AUF_TooltipTextLeft1 and AUF_TooltipTextLeft1:GetText()
				if name then
					casting[name] = TARGET
					SetActionRank(name, AUF_TooltipTextRight1 and AUF_TooltipTextRight1:GetText())
				end
			end
			local cp = GetComboPoints()
			if cp and cp > 0 then
				COMBO = cp
			end
			return orig(slot, clicked, onself)
		end
	end

	do
		local orig = CastSpell
		function _G.CastSpell(index, booktype)
			local name, rank = GetSpellName(index, booktype)
			if name then
				casting[name] = TARGET
				SetActionRank(name, rank)
			end
			local cp = GetComboPoints()
			if cp and cp > 0 then
				COMBO = cp
			end
			return orig(index, booktype)
		end
	end

	do
		local orig = CastSpellByName
		function _G.CastSpellByName(text, onself)
			if not onself and text then
				local name = text
				local rank = 1
				for a, b in string.gfind(text, "(.-)%(等级 (%d+)%)") do
					name = a
					rank = b
				end
				casting[name] = TARGET
				SetActionRank(name, rank)
			end
			local cp = GetComboPoints()
			if cp and cp > 0 then
				COMBO = cp
			end
			return orig(text, onself)
		end
	end

	function CHAT_MSG_SPELL_FAILED_LOCALPLAYER()
		if not arg1 then return end
		-- The spell names in `casting` come from the game (tooltip/GetSpellName);
		-- plain-find them in the message instead of parsing a hardcoded sentence.
		-- (The old pattern used %a, which only matches ASCII letters and can
		-- never match Chinese text, so it never fired.)
		for action in pairs(casting) do
			if string.find(arg1, action, 1, true) then
				casting[action] = nil
			end
		end
	end

	function SPELLCAST_STOP()
		for action, target in pairs(casting) do
			local sp = GetSafeSpellInfo(action)
			if sp then
				local effect = sp.EFFECT or action
				local eff, resolvedKey = GetSafeEffectInfo(effect)
				local finalKey = resolvedKey or effect
				if eff and (not IsPlayer(target) or EffectActive(finalKey, target)) then
					if pending[finalKey] then
						last_cast = nil
					else
						pending[finalKey] = {
							target = target,
							time = GetTime() + (sp.DELAY or 0),
						}
						last_cast = finalKey
					end
				end
			end
		end
		casting = {}
	end

	local pendingFrame = CreateFrame("Frame")
	pendingFrame:SetScript("OnUpdate", function()
		if not next(pending) then return end
		local now = GetTime()
		for effect, info in pairs(pending) do
			if info and now >= info.time then
				StartTimer(effect, info.target, info.time)
				pending[effect] = nil
			end
		end
	end)

	function AbortCast(effect, unit)
		local key = ResolveEffectKey(effect) or effect
		for k, v in pairs(pending) do
			if k == key and v.target == unit then
				pending[k] = nil
			end
		end
	end

	function AbortUnitCasts(unit)
		for k, v in pairs(pending) do
			if v.target == unit or (not unit and not IsPlayer(v.target)) then
				pending[k] = nil
			end
		end
	end

	function SPELLCAST_INTERRUPTED()
		if last_cast then
			pending[last_cast] = nil
		end
	end

	do
		local patterns = {
			"对你的(.*)%免疫。",
			"你的(.*)没有击中",
			"你的(.*)被(.+)%抵抗了",
			"你的(.*)被(.+)%闪避过去",
			"你的(.*)被(.+)%躲闪过去",
			"你的(.*)被(.+)%偏斜了",
			"你的(.*)被(.+)%反弹回来",
			"你的(.*)被(.+)%招架了",
		}
		function CHAT_MSG_SPELL_SELF_DAMAGE()
			if not arg1 then return end
			for _, pattern in ipairs(patterns) do
				local _, _, effect = strfind(arg1, pattern)
				if effect then
					local key = ResolveEffectKey(effect) or effect
					pending[key] = nil
					return
				end
			end
		end
	end
end

function CHAT_MSG_SPELL_AURA_GONE_OTHER()
	if not arg1 then return end
	for effect, unit in string.gfind(arg1, "(.+)效果从(.+)身上消失。") do
		AuraGone(unit, effect)
	end
end

function CHAT_MSG_SPELL_BREAK_AURA()
	if not arg1 then return end
	for unit, effect in string.gfind(arg1, "(.+)的(.+)被移除了。") do
		AuraGone(unit, effect)
	end
end

function ActivateDRTimer(effect, unit)
	local key = ResolveEffectKey(effect) or effect
	local drClass = DR_CLASS[key]
	if not drClass then return end
	for k, v in pairs(DR_CLASS) do
		if v == drClass and EffectActive(k, unit) then
			return
		end
	end
	local timer = timers[drClass .. "@" .. tostring(unit)]
	if timer then
		timer.START = GetTime()
		timer.END = timer.START + 15
	end
end

function AuraGone(unit, effect)
	local eff, key = GetSafeEffectInfo(effect)
	if not eff or not key then return end

	if IsPlayer(unit) then
		AbortCast(key, unit)
		StopTimer(key .. "@" .. unit)
		if DR_CLASS[key] then
			ActivateDRTimer(key, unit)
		end
	elseif unit == UnitName("target") and TARGET then
		local debuffs = UnitDebuffs("target")
		for k, timer in pairs(timers) do
			if timer.UNIT == TARGET and not debuffs[timer.EFFECT] then
				StopTimer(timer.EFFECT .. "@" .. timer.UNIT)
			end
		end
	end
end

function CHAT_MSG_COMBAT_HOSTILE_DEATH()
	if not arg1 then return end
	for unit in string.gfind(arg1, "(.+)死亡") do
		if IsPlayer(unit) then
			UnitDied(unit)
		elseif unit == UnitName("target") and UnitIsDead("target") and TARGET then
			UnitDied(TARGET)
		end
	end
end

function CHAT_MSG_COMBAT_HONOR_GAIN()
	if not arg1 then return end
	for unit in string.gfind(arg1, "(.+)死亡") do
		UnitDied(unit)
	end
end

function UpdateTimers()
	local t = GetTime()
	for k, timer in pairs(timers) do
		if timer.END and t > timer.END then
			StopTimer(k)
			if DR_CLASS[timer.EFFECT] and not timer.DR then
				ActivateDRTimer(timer.EFFECT, timer.UNIT)
			end
		end
	end
end

function EffectActive(effect, unit)
	local key = ResolveEffectKey(effect) or effect
	if not key or not unit then return false end
	return timers[key .. "@" .. unit] and true or false
end

function StartTimer(effect, unit, start)
	if not effect or not unit then return end
	local effInfo, key = GetSafeEffectInfo(effect)
	if not effInfo or not key then return end

	local timerKey = key .. "@" .. unit
	local timer = timers[timerKey] or {}
	timers[timerKey] = timer

	timer.EFFECT = key
	timer.UNIT = unit
	timer.START = start or GetTime()

	local duration = effInfo.DURATION or 0
	local spInfo = GetSafeSpellInfo(key) or GetSafeSpellInfo(effect)
	if spInfo and spInfo.COMBO and COMBO > 0 and spInfo.COMBO[COMBO] then
		duration = duration + spInfo.COMBO[COMBO]
	end

	if bonuses[key] then
		duration = duration + (bonuses[key](duration) or 0)
	elseif bonuses[effect] then
		duration = duration + (bonuses[effect](duration) or 0)
	end

	if IsPlayer(unit) then
		local basePvp = effInfo.PVP_DURATION or duration
		timer.END = timer.START + DiminishedDuration(unit, key, basePvp)
	else
		timer.END = timer.START + duration
	end

	timer.stopped = nil
	if AUF and AUF.UpdateDebuffs then
		AUF:UpdateDebuffs()
	end
end

function StartDR(effect, unit)
	local key = ResolveEffectKey(effect) or effect
	local drClass = DR_CLASS[key]
	if not drClass or not unit then return end
	local timerKey = drClass .. "@" .. unit
	local timer = timers[timerKey] or {}

	if not timer.DR or timer.DR < 4 then
		timers[timerKey] = timer
		timer.EFFECT = key
		timer.UNIT = unit
		timer.START = nil
		timer.END = nil
		timer.DR = min(4, (timer.DR or 0) + 1)
	end
end

function PLAYER_REGEN_ENABLED()
	AbortUnitCasts()
	for k, timer in pairs(timers) do
		if not IsPlayer(timer.UNIT) then
			StopTimer(k)
		end
	end
end

function StopTimer(key)
	if key and timers[key] then
		timers[key].stopped = GetTime()
		timers[key] = nil
	end
end

function UnitDied(unit)
	if not unit then return end
	AbortUnitCasts(unit)
	for k, timer in pairs(timers) do
		if timer.UNIT == unit then
			StopTimer(k)
		end
	end
end

do
	local bgFrame = CreateFrame("Frame")
	local elapsedAcc = 0
	bgFrame:SetScript("OnUpdate", function()
		elapsedAcc = elapsedAcc + (arg1 or 0)
		if elapsedAcc >= 5 then
			elapsedAcc = 0
			if GetNumBattlefieldScores and GetNumBattlefieldScores() > 0 and RequestBattlefieldScoreData then
				RequestBattlefieldScoreData()
			end
		end
	end)
end

do
	local player = {}

	local function hostilePlayer(msg)
		if not msg then return nil end
		local _, _, name = strfind(msg, "^([^%s']*)")
		return name
	end

	function CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_BUFFS()
		local hp = hostilePlayer(arg1)
		if hp and player[hp] == nil then player[hp] = true end
	end

	function CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE()
		if not arg1 then return end
		local hp = hostilePlayer(arg1)
		if hp and player[hp] == nil then player[hp] = true end
		for unit, effect in string.gfind(arg1, "(.+)受到了(.+)效果的影响。") do
			if GetSafeEffectInfo(effect) then
				StartTimer(effect, unit, GetTime())
			end
		end
	end

	function CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE()
		if not arg1 then return end
		for unit, effect in string.gfind(arg1, "(.+)受到了(.+)效果的影响。") do
			if GetSafeEffectInfo(effect) then
				StartTimer(effect, unit, GetTime())
			end
		end
	end

	function PLAYER_TARGET_CHANGED()
		local unit = UnitName("target")
		TARGET = unit
		if unit then
			player[unit] = UnitIsPlayer("target") and true or false
		end
		if AUF and AUF.OnTarget then
			AUF:OnTarget()
		end
	end

	function UPDATE_BATTLEFIELD_SCORE()
		for i = 1, GetNumBattlefieldScores() do
			local name = GetBattlefieldScore(i)
			if name then
				player[name] = true
			end
		end
	end

	function IsPlayer(unit)
		return unit and player[unit] or false
	end
end

do
	local timerTickFrame = CreateFrame("Frame")
	local tickAcc = 0
	timerTickFrame:SetScript("OnUpdate", function()
		tickAcc = tickAcc + (arg1 or 0)
		if tickAcc >= 0.1 then
			tickAcc = 0
			UpdateTimers()
		end
	end)
end

do
	local function rank(i, j)
		local _, _, _, _, r = GetTalentInfo(i, j)
		return r or 0
	end

	if CLASS == "ROGUE" then
		bonuses = {
			["凿击"] = function() return rank(2, 1) * 0.5 end,
			["绞喉"] = function() return rank(3, 8) * 3 end,
		}
	elseif CLASS == "WARLOCK" then
		bonuses = {
			["暗言术：痛"] = function() return rank(2, 7) * 1.5 end,
			["诱惑"] = function() return rank(2, 7) * 1.5 end,
		}
	elseif CLASS == "WARRIOR" then
		bonuses = {
			["挫志怒吼"] = function() return rank(2, 1) * 3 end,
		}
	elseif CLASS == "HUNTER" then
		bonuses = {
			["冰冻陷阱效果"] = function(t) return t * rank(3, 7) * 0.15 end,
			["冰霜陷阱光环"] = function(t) return t * rank(3, 7) * 0.15 end,
		}
	elseif CLASS == "PRIEST" then
		bonuses = {
			["暗言术：痛"] = function() return rank(3, 4) * 3 end,
		}
	elseif CLASS == "MAGE" then
		bonuses = {
			["冰锥术"] = function() return min(1, rank(3, 2)) * 0.5 + rank(3, 2) * 0.5 end,
			["寒冰箭"] = function() return min(1, rank(3, 2)) * 0.5 + rank(3, 2) * 0.5 end,
			["变形术"] = function() return (_G.AUF_settings and _G.AUF_settings.arcanist) and 15 or 0 end,
		}
	elseif CLASS == "DRUID" then
		bonuses = {
			["血袭"] = function() return rank(2, 4) * 0.5 end,
			["重击"] = function() return rank(2, 4) * 0.5 end,
		}
	end
end

function AUFPromt(msg)
	if AUF and AUF.Options then
		AUF.Options:Show()
	end
end

_G.SLASH_DEBUFFTIMERS1 = "/DebuffTimers"
_G.SLASH_DEBUFFTIMERS2 = "/debufftimers"
SlashCmdList.DEBUFFTIMERS = AUFPromt

AUF = CreateFrame("Frame")
AUF.Debuff = CreateFrame("Frame")
AUF.Buff = CreateFrame("Frame", nil, UIParent)
AUF.DR = CreateFrame("Frame", nil, UIParent)
AUF:RegisterEvent("PLAYER_TARGET_CHANGED")
AUF:RegisterEvent("ADDON_LOADED")
AUF.UnitDebuff = UnitDebuff
AUF.UnitBuff = UnitBuff
AUF.UnitName = UnitName

-- 锁定原生默认目标框体锚点
AUF.DebuffAnchor = "TargetFrameDebuff"
AUF.BuffAnchor = "TargetFrameBuff"
AUF.ClickCast = {}
AUF.DoubleCheck = {}

local function ApplyFontStyle(fs, size)
	if not fs then return end
	local fontPath = "Fonts\\ARIALN.TTF"
	local ok = fs:SetFont(fontPath, size or 20, "OUTLINE")
	if not ok and STANDARD_TEXT_FONT then
		fs:SetFont(STANDARD_TEXT_FONT, size or 20, "OUTLINE")
	end
end

local function AUF_CreateTimerText(parentFrame, size)
	local txtFrame = CreateFrame("Frame", nil, parentFrame)
	txtFrame:SetAllPoints(parentFrame)
	txtFrame:SetFrameStrata("HIGH")
	txtFrame:SetFrameLevel((parentFrame:GetFrameLevel() or 1) + 5)

	local fs = txtFrame:CreateFontString(nil, "OVERLAY")
	fs:SetPoint("CENTER", txtFrame, "CENTER", 0, 0)
	ApplyFontStyle(fs, size)
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("CENTER")
	fs:SetTextColor(1, 1, 1)
	fs:SetText("")

	txtFrame.text = fs
	txtFrame:Show()
	return txtFrame
end

function AUF.Debuff:Build()
	for i = 1, 16 do
		local anchor = getglobal(AUF.DebuffAnchor .. i)
		AUF.Debuff[i] = CreateFrame("Model", "AUFDebuff" .. i, nil, "CooldownFrameTemplate")
		AUF.Debuff[i].parent = CreateFrame("Frame", "AUFDebuff" .. i .. "Cooldown", anchor or UIParent)
		AUF.Debuff[i].parent:SetPoint("CENTER", anchor or UIParent, "CENTER", 0, 0)
		AUF.Debuff[i].parent:SetWidth(100)
		AUF.Debuff[i].parent:SetHeight(100)
		AUF.Debuff[i].parent:SetFrameStrata("DIALOG")
		if anchor then
			AUF.Debuff[i].parent:SetFrameLevel(anchor:GetFrameLevel() + 1)
		end
		AUF.Debuff[i]:SetParent(AUF.Debuff[i].parent)
		AUF.Debuff[i]:SetAllPoints(AUF.Debuff[i].parent)
		AUF.Debuff[i].parent:SetScript("OnUpdate", nil)

		AUF.Debuff[i].textHolder = AUF_CreateTimerText(AUF.Debuff[i].parent, _G.AUF_settings.TextSize)
		AUF.Debuff[i].Font = AUF.Debuff[i].textHolder.text
		AUF.Debuff[i].parent:Hide()
	end
end

function AUF.Buff:Build()
	for i = 1, 16 do
		local anchor = getglobal(AUF.BuffAnchor .. i)
		AUF.Buff[i] = CreateFrame("Model", "AUFBuff" .. i, nil, "CooldownFrameTemplate")
		AUF.Buff[i].parent = CreateFrame("Frame", "AUFBuff" .. i .. "Cooldown", anchor or UIParent)
		AUF.Buff[i].parent:SetPoint("CENTER", anchor or UIParent, "CENTER", 0, 0)
		AUF.Buff[i].parent:SetWidth(100)
		AUF.Buff[i].parent:SetHeight(100)
		AUF.Buff[i].parent:SetFrameStrata("DIALOG")
		if anchor then
			AUF.Buff[i].parent:SetFrameLevel(anchor:GetFrameLevel() + 1)
		end
		AUF.Buff[i]:SetParent(AUF.Buff[i].parent)
		AUF.Buff[i]:SetAllPoints(AUF.Buff[i].parent)
		AUF.Buff[i].parent:SetScript("OnUpdate", nil)

		AUF.Buff[i].textHolder = AUF_CreateTimerText(AUF.Buff[i].parent, _G.AUF_settings.TextSize)
		AUF.Buff[i].Font = AUF.Buff[i].textHolder.text
		AUF.Buff[i].parent:Hide()
	end
end

function AUF:UpdateFont(button, endTime, style)
	local holder = (style == "Debuff") and AUF.Debuff[button] or AUF.Buff[button]
	if not holder or not holder.parent or not holder.Font then return end

	holder.endTime = endTime
	if holder.textHolder then
		holder.textHolder:Show()
	end
	holder.Font:Show()

	holder.parent:SetScript("OnUpdate", function()
		local rem = (holder.endTime or 0) - GetTime()
		if rem > 0 then
			local sec = math.floor(rem + 0.5)
			if sec < 1 then sec = 1 end
			if sec <= 60 then
				holder.Font:SetText(tostring(sec) .. "s")
			else
				holder.Font:SetText(tostring(math.floor(sec / 60)) .. "m")
			end
			if rem > 3 then
				holder.Font:SetTextColor(1, 1, 1)
			else
				holder.Font:SetTextColor(1, 0.35, 0.35)
			end
		else
			holder.Font:SetText("")
			holder.parent:SetScript("OnUpdate", nil)
		end
	end)
end

function AUF:OnEvent()
	if event == "PLAYER_TARGET_CHANGED" then
		AUF:OnTarget()
	elseif event == "UNIT_AURA" and arg1 == "target" then
		for _, timer in pairs(timers) do
			timer.DOUBLE = nil
		end
		AUF:UpdateDebuffs()
	elseif event == "ADDON_LOADED" and arg1 == "DebuffTimers" then
		AUF:DatabasePreload()
		AUF:UpdateSavedVariables()
		AUF:BuildOptions()
		AUF:BuildClassWindow()
		AUF:UpdateDatabase()
		AUF.Debuff:Build()
		AUF.Buff:Build()
	end
end
AUF:SetScript("OnEvent", AUF.OnEvent)

function AUF:OnTarget()
	if UnitExists("target") then
		AUF:RegisterEvent("UNIT_AURA")
		AUF:UpdateDebuffs()
	else
		AUF:UnregisterEvent("UNIT_AURA")
		for i = 1, 16 do
			if AUF.Debuff[i] and AUF.Debuff[i].parent then
				AUF.Debuff[i].parent:SetScript("OnUpdate", nil)
				if AUF.Debuff[i].Font then AUF.Debuff[i].Font:SetText("") end
				AUF.Debuff[i].parent:Hide()
			end
			if AUF.Buff[i] and AUF.Buff[i].parent then
				AUF.Buff[i].parent:SetScript("OnUpdate", nil)
				if AUF.Buff[i].Font then AUF.Buff[i].Font:SetText("") end
				AUF.Buff[i].parent:Hide()
			end
		end
	end
end

function AUF:UpdateDebuffs()
	for i = 1, 16 do
		if AUF.Debuff[i] then
			CooldownFrame_SetTimer(AUF.Debuff[i], 0, 0, 0)
			if AUF.Debuff[i].Font then AUF.Debuff[i].Font:SetText("") end
			if AUF.Debuff[i].parent then
				AUF.Debuff[i].parent:SetScript("OnUpdate", nil)
				AUF.Debuff[i].parent:Hide()
			end
		end
		if AUF.Buff[i] then
			CooldownFrame_SetTimer(AUF.Buff[i], 0, 0, 0)
			if AUF.Buff[i].Font then AUF.Buff[i].Font:SetText("") end
			if AUF.Buff[i].parent then
				AUF.Buff[i].parent:SetScript("OnUpdate", nil)
				AUF.Buff[i].parent:Hide()
			end
		end
	end

	for effect in pairs(AUF.DoubleCheck) do
		AUF.DoubleCheck[effect] = nil
	end

	if not UnitExists("target") then return end

	local targetName = AUF.UnitName("target")
	local now = GetTime()

	-- Scan the target's debuffs once (16 tooltip reads max), then match timers
	-- against the lookup. Was: up to 16 tooltip reads per timer, every 0.1 s.
	-- A37: anchors fetched once per slot; slotByEffect inverts the scan so
	-- each timer is one table lookup instead of a 16-slot loop.
	local anchors = {}
	local debuffBySlot = {}
	for i = 1, 16 do
		local dAnchor = getglobal(AUF.DebuffAnchor .. i)
		anchors[i] = dAnchor
		if dAnchor then
			local debuffName = UnitDebuffText("target", i)
			if debuffName then
				debuffBySlot[i] = ResolveEffectKey(debuffName) or debuffName
			end
		end
	end
	local slotByEffect = {}
	for i, key in pairs(debuffBySlot) do
		if not slotByEffect[key] then slotByEffect[key] = i end
	end

	for _, timer in pairs(timers) do
		if not timer.DR and timer.END and timer.END > now and targetName == timer.UNIT then
			local effInfo, resolvedKey = GetSafeEffectInfo(timer.EFFECT)
			local matchKey = resolvedKey or timer.EFFECT
			local i = slotByEffect[matchKey]
			if i then
				local dAnchor = anchors[i]
				if dAnchor and not AUF.DoubleCheck[matchKey] then
					if matchKey ~= "破胆怒吼" then
						AUF.DoubleCheck[matchKey] = true
					end
					local w, h = dAnchor:GetWidth(), dAnchor:GetHeight()
					AUF.Debuff[i].parent:SetWidth(w)
					AUF.Debuff[i].parent:SetHeight(h)
					AUF.Debuff[i]:SetScale(h / 36)
					AUF.Debuff[i].parent:SetPoint("CENTER", dAnchor, "CENTER", 0, 0)
					AUF.Debuff[i].parent:Show()

					local dur = math.max(0.1, (timer.END - (timer.START or now)))
					CooldownFrame_SetTimer(AUF.Debuff[i], timer.START or now, dur, 1)
					AUF:UpdateFont(i, timer.END, "Debuff")
				end
			end
		end
	end
end

function AUF:UpdateSavedVariables()
	if type(_G.AUF_settings) ~= "table" then _G.AUF_settings = {} end
	if not _G.AUF_settings.TextSize then _G.AUF_settings.TextSize = 20 end
	if type(_G.AUF_settings.effects) ~= "table" then _G.AUF_settings.effects = {} end
	if type(_G.AUF_settings.CLASS) ~= "table" then _G.AUF_settings.CLASS = {} end

	if CLASS and _G.AUF_settings.CLASS[CLASS] == nil then
		_G.AUF_settings.CLASS[CLASS] = true
	end

	local allClasses = { "WARRIOR", "MAGE", "ROGUE", "DRUID", "HUNTER", "SHAMAN", "PRIEST", "WARLOCK", "PALADIN", "GENERAL" }
	for _, cls in ipairs(allClasses) do
		if _G.AUF_settings.CLASS[cls] == nil then
			_G.AUF_settings.CLASS[cls] = (cls == "GENERAL") and true or false
		end
	end

	if type(_G.AUF_Debuff) == "table" then
		for cls, effects in pairs(_G.AUF_Debuff) do
			if type(_G.AUF_settings.effects[cls]) ~= "table" then
				_G.AUF_settings.effects[cls] = {}
			end
			if type(_G.AUF_settings.effects[cls].effect) ~= "table" then
				_G.AUF_settings.effects[cls].effect = {}
			end
			if effects and type(effects.EFFECT) == "table" then
				for aura in pairs(effects.EFFECT) do
					if _G.AUF_settings.effects[cls].effect[aura] == nil then
						_G.AUF_settings.effects[cls].effect[aura] = true
					end
				end
			end
		end
	end
end

function AUF:UpdateDatabase()
	resolvedKeyCache = {}
	_G.AUFdebuff = { SPELL = {}, EFFECT = {} }
	if type(_G.AUF_Debuff) ~= "table" then return end

	for cls, effects in pairs(_G.AUF_Debuff) do
		if _G.AUF_settings.CLASS and _G.AUF_settings.CLASS[cls] and type(effects) == "table" then
			if type(effects.EFFECT) == "table" then
				for name, tab in pairs(effects.EFFECT) do
					if _G.AUF_settings.effects[cls] and _G.AUF_settings.effects[cls].effect and _G.AUF_settings.effects[cls].effect[name] then
						_G.AUFdebuff.EFFECT[name] = tab
					end
				end
			end
			if type(effects.SPELL) == "table" then
				for name, tab in pairs(effects.SPELL) do
					_G.AUFdebuff.SPELL[name] = tab
				end
			end
		end
	end
end

function AUF:BuildOptions()
	AUF.Options = CreateFrame("Frame", nil, UIParent)
	AUF.Options:SetPoint("CENTER", 0, 0)
	AUF.Options:SetBackdrop(StaticPopup1:GetBackdrop())
	AUF.Options:SetMovable(true)
	AUF.Options:EnableMouse(true)
	AUF.Options:RegisterForDrag("LeftButton")
	AUF.Options:SetScript("OnDragStart", function() AUF.Options:StartMoving() end)
	AUF.Options:SetScript("OnDragStop", function() AUF.Options:StopMovingOrSizing() end)
	AUF.Options:SetHeight(320)
	AUF.Options:SetWidth(330)

	AUF.Options.CloseButton = CreateFrame("Button", nil, AUF.Options, "UIPanelCloseButton")
	AUF.Options.CloseButton:SetPoint("TOPRIGHT", -5, -5)
	AUF.Options.CloseButton:SetScript("OnClick", function() AUF.Options:Hide() end)

	AUF.Options.Headline = AUF.Options:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	AUF.Options.Headline:SetPoint("TOP", 0, -15)
	AUF.Options.Headline:SetText("DebuffTimers 设置")

	AUF.Options.DebuffFont = AUF.Options:CreateFontString(nil, "OVERLAY", "GameFontWhite")
	AUF.Options.DebuffFont:SetPoint("TOPLEFT", 20, -35)
	AUF.Options.DebuffFont:SetText("显示的Debuff:")

	local function makeClassBtn(key, anchorTo, point, xOff, yOff, texCoords)
		local tbl = {}
		tbl.Checkbox = CreateFrame("CheckButton", nil, AUF.Options, "UICheckButtonTemplate")
		tbl.Checkbox:SetPoint(point, anchorTo, point, xOff, yOff)
		tbl.Checkbox:SetChecked(_G.AUF_settings.CLASS[key])
		tbl.Button = CreateFrame("CheckButton", nil, tbl.Checkbox, "UIPanelButtonTemplate")
		tbl.Button:SetHeight(48)
		tbl.Button:SetWidth(48)
		tbl.Button:SetPoint("LEFT", tbl.Checkbox, "RIGHT", 5, 0)
		tbl.Button:SetNormalTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
		tbl.Button:SetPushedTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
		tbl.Button:GetNormalTexture():SetTexCoord(texCoords[1], texCoords[2], texCoords[3], texCoords[4])
		tbl.Button:GetPushedTexture():SetTexCoord(texCoords[1], texCoords[2], texCoords[3], texCoords[4])
		tbl.Button:SetScript("OnClick", function()
			local panel = getglobal("AUF_ClassOptions_" .. key)
			if panel and not panel:IsVisible() then
				AUF:OpenClassOption(key)
			elseif panel then
				panel:Hide()
			end
		end)
		return tbl
	end

	AUF.Options.Warrior = makeClassBtn("WARRIOR", AUF.Options, "TOPLEFT", 20, -70, { 0, 0.25, 0, 0.25 })
	AUF.Options.Mage = makeClassBtn("MAGE", AUF.Options.Warrior.Checkbox, "TOPLEFT", 100, 0, { 0.25, 0.5, 0, 0.25 })
	AUF.Options.Rogue = makeClassBtn("ROGUE", AUF.Options.Mage.Checkbox, "TOPLEFT", 100, 0, { 0.5, 0.75, 0, 0.25 })

	AUF.Options.Druid = makeClassBtn("DRUID", AUF.Options.Warrior.Checkbox, "TOPLEFT", 0, -60, { 0.75, 1, 0, 0.25 })
	AUF.Options.Hunter = makeClassBtn("HUNTER", AUF.Options.Druid.Checkbox, "TOPLEFT", 100, 0, { 0, 0.25, 0.25, 0.5 })
	AUF.Options.Shaman = makeClassBtn("SHAMAN", AUF.Options.Hunter.Checkbox, "TOPLEFT", 100, 0, { 0.25, 0.5, 0.25, 0.5 })

	AUF.Options.Priest = makeClassBtn("PRIEST", AUF.Options.Druid.Checkbox, "TOPLEFT", 0, -60, { 0.5, 0.75, 0.25, 0.5 })
	AUF.Options.Warlock = makeClassBtn("WARLOCK", AUF.Options.Priest.Checkbox, "TOPLEFT", 100, 0, { 0.75, 1, 0.25, 0.5 })
	AUF.Options.Paladin = makeClassBtn("PALADIN", AUF.Options.Warlock.Checkbox, "TOPLEFT", 100, 0, { 0, 0.25, 0.5, 0.75 })

	AUF.Options.SizeFont = AUF.Options.Priest.Button:CreateFontString(nil, "OVERLAY", "GameFontWhite")
	AUF.Options.SizeFont:SetPoint("BOTTOM", 0, -35)
	AUF.Options.SizeFont:SetText("计时器字体大小:")

	AUF.Options.SizeEditBox = CreateFrame("EditBox", nil, AUF.Options.Priest.Button, "InputBoxTemplate")
	AUF.Options.SizeEditBox:SetWidth(30)
	AUF.Options.SizeEditBox:SetHeight(20)
	AUF.Options.SizeEditBox:SetPoint("LEFT", AUF.Options.SizeFont, "RIGHT", 15, 0)
	AUF.Options.SizeEditBox:SetMaxLetters(2)
	AUF.Options.SizeEditBox:SetAutoFocus(false)
	AUF.Options.SizeEditBox:SetNumeric(1)
	AUF.Options.SizeEditBox:SetNumber(_G.AUF_settings.TextSize)

	AUF.Options.OkButton = CreateFrame("Button", nil, AUF.Options, "UIPanelButtonTemplate")
	AUF.Options.OkButton:SetHeight(30)
	AUF.Options.OkButton:SetWidth(100)
	AUF.Options.OkButton:SetPoint("BOTTOM", 0, 15)
	AUF.Options.OkButton:SetText("保存")
	AUF.Options.OkButton:SetScript("OnClick", function() AUF:SaveOptions() end)

	AUF.Options:Hide()
end

function AUF:SaveOptions()
	local map = {
		WARRIOR = AUF.Options.Warrior.Checkbox,
		MAGE = AUF.Options.Mage.Checkbox,
		ROGUE = AUF.Options.Rogue.Checkbox,
		DRUID = AUF.Options.Druid.Checkbox,
		HUNTER = AUF.Options.Hunter.Checkbox,
		SHAMAN = AUF.Options.Shaman.Checkbox,
		PRIEST = AUF.Options.Priest.Checkbox,
		WARLOCK = AUF.Options.Warlock.Checkbox,
		PALADIN = AUF.Options.Paladin.Checkbox,
	}
	for cls, cb in pairs(map) do
		_G.AUF_settings.CLASS[cls] = cb:GetChecked() and true or false
	end

	local newSize = AUF.Options.SizeEditBox:GetNumber()
	if newSize and newSize >= 8 and newSize <= 48 then
		_G.AUF_settings.TextSize = newSize
	end

	for i = 1, 16 do
		if AUF.Debuff[i] and AUF.Debuff[i].Font then
			ApplyFontStyle(AUF.Debuff[i].Font, _G.AUF_settings.TextSize)
		end
		if AUF.Buff[i] and AUF.Buff[i].Font then
			ApplyFontStyle(AUF.Buff[i].Font, _G.AUF_settings.TextSize)
		end
	end

	for i = 1, 9 do
		local panel = AUF.ClassOptions and AUF.ClassOptions[i]
		local clsName = panel and panel.className
		if clsName and panel.Spell then
			for _, cb in ipairs(panel.Spell) do
				if cb.Effect then
					_G.AUF_settings.effects[clsName].effect[cb.Effect] = cb:GetChecked() and true or false
				end
			end
		end
	end

	AUF:UpdateDatabase()
	if UnitExists("target") then
		AUF:UpdateDebuffs()
	end
	DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00Debuff Timers:|r 设置已保存")
	AUF.Options:Hide()
end

function AUF:OpenClassOption(class)
	for i = 1, 9 do
		if AUF.ClassOptions[i] then
			AUF.ClassOptions[i]:Hide()
		end
	end
	local targetPanel = getglobal("AUF_ClassOptions_" .. class)
	if targetPanel then
		targetPanel:Show()
	end
end

function AUF:BuildClassWindow()
	local classes = {
		"WARRIOR", "MAGE", "ROGUE",
		"DRUID", "HUNTER", "SHAMAN",
		"PRIEST", "WARLOCK", "PALADIN",
	}
	AUF.ClassOptions = {}

	for i, clsName in ipairs(classes) do
		local panel = CreateFrame("Frame", "AUF_ClassOptions_" .. clsName, AUF.Options)
		panel.className = clsName
		panel:SetID(i)
		panel:SetPoint("TOPLEFT", AUF.Options, "TOPRIGHT", 0, 0)
		panel:SetBackdrop(StaticPopup1:GetBackdrop())
		panel:SetMovable(true)
		panel:EnableMouse(true)
		panel:RegisterForDrag("LeftButton")
		panel:SetScript("OnDragStart", function() AUF.Options:StartMoving() end)
		panel:SetScript("OnDragStop", function() AUF.Options:StopMovingOrSizing() end)
		panel:SetHeight(320)
		panel:SetWidth(470)
		panel.Spell = {}

		local classData = _G.AUF_Debuff and _G.AUF_Debuff[clsName]
		local effectList = classData and classData.EFFECT or {}

		local sortedEffects = {}
		for effName in pairs(effectList) do
			table.insert(sortedEffects, effName)
		end
		table.sort(sortedEffects)

		local count = 0
		local oddcount = 0
		for _, effect in ipairs(sortedEffects) do
			count = count + 1
			local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
			if count == 1 then
				cb:SetPoint("TOPLEFT", 15, -15)
				oddcount = oddcount + 1
			elseif math.mod(count, 2) == 0 then
				cb:SetPoint("LEFT", panel.Spell[count - 1], "RIGHT", 220, 0)
			else
				cb:SetPoint("TOP", panel.Spell[count - 2], "BOTTOM", 0, -4)
				oddcount = oddcount + 1
			end

			cb:SetHeight(24)
			cb:SetWidth(24)
			cb.Effect = effect
			cb:SetChecked(_G.AUF_settings.effects[clsName].effect[effect])

			cb.Icon = CreateFrame("Button", nil, cb)
			cb.Icon:SetHeight(24)
			cb.Icon:SetWidth(24)
			cb.Icon:SetPoint("LEFT", cb, "RIGHT", 5, 0)
			local iconName = effectList[effect] and effectList[effect].ICON or "INV_Misc_QuestionMark"
			cb.Icon:SetNormalTexture("Interface\\Icons\\" .. iconName)
			cb.Icon:SetPushedTexture("Interface\\Icons\\" .. iconName)

			cb.Font = cb.Icon:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			cb.Font:SetPoint("LEFT", cb.Icon, "RIGHT", 10, 0)
			cb.Font:SetText(effect)
			cb.Font:SetJustifyH("LEFT")
			cb.Font:SetJustifyV("CENTER")

			table.insert(panel.Spell, cb)
		end

		panel:SetHeight(math.max(120, oddcount * 28 + 25))
		panel:Hide()
		AUF.ClassOptions[i] = panel
	end
end

function AUF:DatabasePreload()
	if CLASS == "MAGE" and _G.AUF_Debuff and _G.AUF_Debuff["MAGE"] then
		local mageEff = _G.AUF_Debuff["MAGE"].EFFECT
		local mageSpell = _G.AUF_Debuff["MAGE"].SPELL

		local _, _, _, _, talent210 = GetTalentInfo(2, 10)
		local scorchRank = talent210
		if scorchRank == 3 and mageEff and mageSpell then
			mageEff["痛苦诅咒"] = {
				ICON = "Spell_Fire_SoulBurn",
				DURATION = 30,
			}
			mageSpell["灼烧"] = {
				DURATION = { 30, 30, 30, 30, 30, 30, 30 },
				EFFECT = "痛苦诅咒",
			}
		end

		local chillRank = talent210
		if chillRank == 3 and mageEff and mageEff["冰冻"] then
			mageEff["冰冻"].DURATION = 8
		end

		local _, _, _, _, csRank = GetTalentInfo(1, 11)
		if csRank == 2 and mageEff and mageEff["法术反制 - 沉默"] then
			mageEff["法术反制 - 沉默"].DURATION = 4
		end

		local _, _, _, _, wcRank = GetTalentInfo(3, 16)
		if wcRank and wcRank >= 1 and mageEff then
			mageEff["深冬之寒"] = {
				ICON = "Spell_Frost_ChillingBlast",
				DURATION = 15,
			}
		end
	end
end