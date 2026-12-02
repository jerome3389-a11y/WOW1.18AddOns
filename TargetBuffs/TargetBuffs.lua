TB_MAX_AURAS = 24
TB_NumShownBuffs = TB_NumShownBuffs or 24
TB_NumShownDebuffs = TB_NumShownDebuffs or 24
TB_ShowTargetAuras = TB_ShowTargetAuras or 1

-- 锚点偏移配置：按需调整 y 值（负数越大越靠下，越小/越接近 0 越靠上）
local TB_POS_PLAYER_OR_FRIEND = { x = 5, y = -62 }
local TB_POS_HOSTILE_MOB = { x = 5, y = -32 }

local function tb_msg(text)
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[TargetBuffs]|r " .. (text or ""))
	end
end

local function tb_parse_cmd(msg)
	msg = tostring(msg or "")
	local _, _, cmd, rest = string.find(msg, "^(%S+)%s*(.*)$")
	return string.lower(cmd or ""), string.lower(rest or "")
end

-- 按钮与子框体引用只查一次：原来每 0.25 秒刷新查 ~48 次按钮 + ~192 次子框体。
local tb_groupButtons = {}
local function tb_group_button_list(prefix)
	local list = tb_groupButtons[prefix]
	if not list then
		list = {}
		for i = 1, TB_MAX_AURAS do
			list[i] = getglobal(prefix .. i)
		end
		tb_groupButtons[prefix] = list
	end
	return list
end
local tb_btnParts = {}
local function tb_button_parts(btn)
	local parts = tb_btnParts[btn]
	if not parts then
		local name = btn:GetName()
		parts = {
			icon = getglobal(name .. "Icon"),
			count = getglobal(name .. "Count"),
			border = getglobal(name .. "Border"),
			timerTxt = getglobal(name .. "Timer"),
		}
		tb_btnParts[btn] = parts
	end
	return parts
end

local function tb_hide_group(prefix)
	local buttons = tb_group_button_list(prefix)
	for i = 1, TB_MAX_AURAS do
		local btn = buttons[i]
		if btn then
			btn:Hide()
		end
	end
end

local tb_nativeBuffsHidden = false
local tb_nativeDebuffsHidden = false

-- 隐藏暴雪原生目标框体自带的 5 个 Buff 槽位（每次刷新都重藏：TargetFrame_UpdateAuras
-- 在目标光环变化时会重新 Show 它们，一次性隐藏会被冲掉，只剩 SetAlpha(0) 挡不住鼠标）
local function tb_hide_native_target_buffs()
	tb_nativeBuffsHidden = true
	for i = 1, 5 do
		local nativeBuff = getglobal("TargetFrameBuff" .. i)
		if nativeBuff then
			nativeBuff:UnregisterEvent("UNIT_AURA")
			nativeBuff:Hide()
			nativeBuff:SetAlpha(0)
		end
	end
end

-- 隐藏暴雪原生目标框体自带的 16 个 Debuff 槽位（本插件自己显示减益 + 倒计时，
-- 原生槽位留着会重复显示；关掉本插件时由 tb_restore_native_target_auras 恢复；
-- 每次刷新都重藏：TargetFrame_UpdateAuras 会重新 Show 它们）
local function tb_hide_native_target_debuffs()
	tb_nativeDebuffsHidden = true
	for i = 1, 16 do
		local nativeDebuff = getglobal("TargetFrameDebuff" .. i)
		if nativeDebuff then
			nativeDebuff:UnregisterEvent("UNIT_AURA")
			nativeDebuff:Hide()
			nativeDebuff:SetAlpha(0)
		end
	end
end

-- 恢复暴雪原生目标框体 Buff/Debuff 槽位（/tb off 或无目标时调用）
local function tb_restore_native_target_auras()
	if not tb_nativeBuffsHidden and not tb_nativeDebuffsHidden then return end
	tb_nativeBuffsHidden = false
	tb_nativeDebuffsHidden = false
	for i = 1, 5 do
		local nativeBuff = getglobal("TargetFrameBuff" .. i)
		if nativeBuff then
			nativeBuff:RegisterEvent("UNIT_AURA")
			nativeBuff:SetAlpha(1)
		end
	end
	for i = 1, 16 do
		local nativeDebuff = getglobal("TargetFrameDebuff" .. i)
		if nativeDebuff then
			nativeDebuff:RegisterEvent("UNIT_AURA")
			nativeDebuff:SetAlpha(1)
		end
	end
	if TargetFrame_Update then TargetFrame_Update() end
end

-- 根据目标是否为怪物/敌方强制设置扩展框体位置
local tb_lastAnchorPos = nil
local function tb_update_anchor_pos()
	if not TargetAuraExtFrame or not TargetFrame then return end
	if not UnitExists("target") then return end

	local isPlayer = UnitIsPlayer("target")
	local isFriend = UnitIsFriend("player", "target")
	local pos = (not isPlayer and not isFriend) and TB_POS_HOSTILE_MOB or TB_POS_PLAYER_OR_FRIEND

	if tb_lastAnchorPos == pos then return end
	tb_lastAnchorPos = pos
	TargetAuraExtFrame:ClearAllPoints()
	TargetAuraExtFrame:SetPoint("TOPLEFT", TargetFrame, "TOPLEFT", pos.x, pos.y)
end

-- 钩住 TargetFrame_Update，防止原生界面更新把框体位置冲掉
local tb_orig_TargetFrame_Update = TargetFrame_Update
if type(tb_orig_TargetFrame_Update) == "function" then
	TargetFrame_Update = function(a1, a2, a3, a4, a5)
		tb_orig_TargetFrame_Update(a1, a2, a3, a4, a5)
		tb_update_anchor_pos()
	end
end

-- 自带计时引擎：不再读 DebuffTimers 的 timers 表，也不再调 UnitDebuffText。
-- 原理：每 0.25 秒扫一遍目标光环槽位，首次出现的光环记下出现时间 applied；
-- 剩余 = 持续时间 - (现在 - applied)。光环消失即清除记录；目标切换清空全部。
-- 光环仍在但已过预期时间时视为计时过期，不再显示数字：无法区分“被刷新”
-- 还是“记录的持续时间偏短”，剩余时间未知，显示满格数字一定是错数字。
-- 持续时间来源（DLL 优先）：nampower GetSpellDuration(spellID, 1)（毫秒，
-- ignoreModifiers=1，目标身上的光环多半是别人施的，自己的天赋修正不适用）；
-- 没有则查下面从 DebuffTimers/Debuffs.lua 移植的持续时间表（按本地化名）；
-- 都没有就不显示计时，只显示图标，绝不报错、绝不显示错数字。

-- 隐藏提示框：无 SuperWoW 时用来读光环名（标准旧方法），平时不显示。
local tb_scanTip = CreateFrame("GameTooltip", "TB_ScanTooltip", UIParent, "GameTooltipTemplate")
tb_scanTip:SetOwner(UIParent, "ANCHOR_NONE")
tb_scanTip:Hide()

local function tb_tooltip_aura_name(index, isDebuff)
	if not tb_scanTip then return nil end
	tb_scanTip:SetOwner(UIParent, "ANCHOR_NONE")
	if isDebuff then
		tb_scanTip:SetUnitDebuff("target", index)
	else
		tb_scanTip:SetUnitBuff("target", index)
	end
	local fs = getglobal("TB_ScanTooltipTextLeft1")
	if fs then return fs:GetText() end
	return nil
end

-- 取光环本地化名：DLL 优先（SuperWoW 的 UnitBuff/UnitDebuff 第 3/4 返回值是法术 ID，
-- SpellInfo 直接给名，零提示框）；没有法术 ID 时回退到提示框扫描。
local function tb_get_aura_name(index, isDebuff, spellID)
	if spellID and SpellInfo then
		local name = SpellInfo(spellID)
		if name then return name end
	end
	return tb_tooltip_aura_name(index, isDebuff)
end

-- 持续时间表（从 DebuffTimers/Debuffs.lua 的 EFFECT 表移植，按本地化名查秒数；
-- 10 个职业表里同名同持续时间的只留一条；战争践踏 9 个职业是 2 秒、仅 WARLOCK 表里
-- 写 5 秒，取多数 2 秒）。中文客户端用；英文客户端名对不上时查不到，走无计时分支。
local tb_fallbackDurations = {
	["休眠"] = 30,
	["低吼"] = 3,
	["侦测魔法"] = 120,
	["偷袭"] = 4,
	["催眠术"] = 30,
	["元素易伤"] = 30,
	["元素诅咒"] = 300,
	["冰冻"] = 5,
	["冰冻陷阱效果"] = 10,
	["冰封武器"] = 8,
	["冰锥术"] = 8,
	["冰霜新星"] = 8,
	["冰霜陷阱光环"] = 30,
	["冰霜震击"] = 8,
	["冲击波"] = 6,
	["冲锋击昏"] = 1,
	["凿击"] = 4,
	["制裁之锤"] = 5,
	["刺耳怒吼"] = 6,
	["割裂"] = 6,
	["厄运诅咒"] = 60,
	["反击"] = 5,
	["变形术"] = 20,
	["变形术：奶牛"] = 50,
	["变形术：猪"] = 50,
	["变形术：龟"] = 50,
	["吸取法力"] = 5,
	["吸取灵魂"] = 15,
	["吸取生命"] = 5,
	["吸血鬼的拥抱"] = 60,
	["嘲讽"] = 3,
	["噬灵瘟疫"] = 24,
	["地狱火效果"] = 2,
	["复仇昏迷"] = 3,
	["安抚动物"] = 15,
	["寒冰箭"] = 5,
	["强化摔绊"] = 5,
	["强化断筋"] = 5,
	["强化星火术"] = 3,
	["强化震荡射击"] = 4,
	["心灵尖啸"] = 8,
	["忏悔"] = 6,
	["恐吓野兽"] = 15,
	["恐惧嚎叫"] = 10,
	["恐惧术"] = 15,
	["惩戒痛击"] = 6,
	["战争践踏"] = 2,
	["扫击"] = 9,
	["拦截昏迷"] = 3,
	["挑战咆哮"] = 6,
	["挑战怒吼"] = 6,
	["挫志咆哮"] = 30,
	["挫志怒吼"] = 30,
	["摔绊"] = 10,
	["撒网器"] = 10,
	["撕扯"] = 12,
	["撕裂"] = 21,
	["放逐术"] = 20,
	["断筋"] = 15,
	["无畏冲锋"] = 30,
	["昏阙"] = 3,
	["暗影易伤"] = 12,
	["暗影灼烧"] = 5,
	["暗影诅咒"] = 300,
	["暗言术：痛"] = 18,
	["月火术"] = 12,
	["束缚亡灵"] = 30,
	["死亡缠绕"] = 3,
	["残废术"] = 15,
	["毒蛇钉刺"] = 15,
	["毒蝎钉刺"] = 20,
	["法术反制 - 沉默"] = 10,
	["法术封锁"] = 8,
	["清算"] = 5,
	["火焰冲撞"] = 3,
	["火球术"] = 4,
	["炎爆术"] = 12,
	["点燃"] = 4,
	["烈焰震击"] = 12,
	["烈焰风暴"] = 8,
	["爆炸陷阱效果"] = 20,
	["猎人印记"] = 120,
	["献祭"] = 15,
	["献祭陷阱效果"] = 15,
	["生命虹吸"] = 30,
	["疲劳诅咒"] = 12,
	["痛苦诅咒"] = 24,
	["破甲"] = 30,
	["破甲攻击"] = 30,
	["破胆怒吼"] = 8,
	["神圣之火"] = 10,
	["精灵之火"] = 40,
	["精灵之火（野性）"] = 40,
	["纠缠根须"] = 12,
	["绞喉"] = 18,
	["缴械"] = 10,
	["翼龙钉刺"] = 12,
	["肾击"] = 3,
	["胁迫"] = 3,
	["脚踢 - 沉默"] = 2,
	["腐坏之血效果"] = 10,
	["腐蚀术"] = 18,
	["致命毒药"] = 12,
	["致死打击"] = 10,
	["致残毒药"] = 12,
	["致盲"] = 10,
	["虚弱灵魂"] = 15,
	["虚弱诅咒"] = 120,
	["虫群"] = 12,
	["蝰蛇钉刺"] = 8,
	["血袭"] = 2,
	["语言诅咒"] = 30,
	["诱惑"] = 15,
	["诱捕"] = 5,
	["超度亡灵"] = 10,
	["还击"] = 6,
	["重击"] = 3,
	["野性冲锋"] = 4,
	["野性冲锋效果"] = 4,
	["锤类武器专精"] = 3,
	["闷棍"] = 45,
	["雷霆一击"] = 30,
	["震荡射击"] = 4,
	["震荡猛击"] = 5,
	["霜寒刺骨"] = 5,
	["风暴打击"] = 12,
	["驱散射击"] = 4,
	["鲁莽诅咒"] = 120,
}

-- PvP 持续时间表（从 DebuffTimers/Debuffs.lua 的 EFFECT 表移植：只有这 5 条有 PVP_DURATION；
-- 对玩家目标它替代 DURATION 再算递减，见 DebuffTimers.lua StartTimer）。
local tb_fallbackPvpDurations = {
	["变形术"] = 15,
	["变形术：奶牛"] = 15,
	["变形术：猪"] = 15,
	["变形术：龟"] = 15,
	["闷棍"] = 15,
}

-- 递减（DR）分类表（从 DebuffTimers/DebuffTimers.lua 的 DR_CLASS 移植，按本地化名查类别）。
-- 只对玩家目标生效（NPC 没有递减机制）；类别内 15 秒无施加则等级重置。
local tb_drClass = {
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
local tb_drFactor = { 1, 0.5, 0.25, 0 }
local TB_DR_RESET = 15

-- 跟踪表：key = 法术 ID（有 SuperWoW）或贴图路径（无 SuperWoW），value = { applied, duration }
local tb_buffTimers = {}
local tb_debuffTimers = {}
local tb_drState = {}  -- [类别] = { level, last }
local tb_currentTarget = nil

local function tb_target_id()
	if SpellInfo then
		local _, guid = UnitExists("target")
		if guid then return guid end
	end
	return UnitName("target")
end

local function tb_clear_tracking()
	tb_buffTimers = {}
	tb_debuffTimers = {}
	tb_drState = {}
	tb_currentTarget = nil
end

local function tb_prune_track(track, seen)
	for key in pairs(track) do
		if not seen[key] then
			track[key] = nil
		end
	end
end

-- 持续时间查法：玩家目标先查 PvP 持续时间表（DebuffTimers 原表 PVP_DURATION，
-- 对玩家目标它替代 DURATION 再算递减）；再 nampower GetSpellDuration（毫秒转秒），再移植表；都没有返回 nil。
local function tb_get_aura_duration(spellID, name, isPlayerTarget)
	if isPlayerTarget and name then
		local pvp = tb_fallbackPvpDurations[name]
		if pvp then return pvp end
	end
	if spellID and GetSpellDuration then
		local ok, ms = pcall(GetSpellDuration, spellID, 1)
		if ok and ms and ms > 0 then
			return ms / 1000
		end
	end
	if name then
		local dur = tb_fallbackDurations[name]
		if dur then return dur end
		-- 表里有些名带“效果”后缀，实际光环名可能不带，反之亦然，两边都试
		if string.find(name, "效果$") then
			local stripped = string.gsub(name, "效果$", "")
			if tb_fallbackDurations[stripped] then return tb_fallbackDurations[stripped] end
		else
			if tb_fallbackDurations[name .. "效果"] then return tb_fallbackDurations[name .. "效果"] end
		end
	end
	return nil
end

-- 递减：某类别首次施加按当前等级折算持续时间，等级 1→1.0、2→0.5、3→0.25、4→0（免疫）。
-- 仅玩家目标调用；15 秒内无同类施加则等级重置。
local function tb_dr_duration(name, baseDuration, now)
	local cat = name and tb_drClass[name]
	if not cat or not baseDuration then return baseDuration end
	local st = tb_drState[cat]
	if not st then
		st = { level = 1, last = now }
		tb_drState[cat] = st
	end
	if now - st.last > TB_DR_RESET then
		st.level = 1
	end
	local dur = baseDuration * (tb_drFactor[st.level] or 0)
	st.level = math.min(4, st.level + 1)
	st.last = now
	return dur
end

-- 跟踪一个光环并返回剩余秒数（ceil）。首次出现时记 applied 并定持续时间；
-- 仍在但已过预期时间时视为被刷新，重定 applied；无持续时间返回 nil（只显示图标）。
local function tb_track_aura(track, key, index, isDebuff, spellID, now, isPlayerTarget)
	local ent = track[key]
	if not ent then
		local name = tb_get_aura_name(index, isDebuff, spellID)
		local dur = tb_get_aura_duration(spellID, name, isPlayerTarget)
		if dur and isPlayerTarget and name then
			dur = tb_dr_duration(name, dur, now)
		end
		ent = { applied = now, duration = dur }
		track[key] = ent
	end
	if not ent.duration or ent.duration <= 0 then return nil end
	local rem = ent.duration - (now - ent.applied)
	if rem <= 0 then
		-- 已过预期时间：计时过期，不显示数字。记录留在表里（光环还在，
		-- 下次扫描仍是同一条目），避免删掉后把它当成新施加又重算一次递减。
		return nil
	end
	return math.ceil(rem)
end

function TB_AuraButton_OnEnter(btn)
	if not btn or not UnitExists("target") then return end
	local idx = btn:GetID()
	if not idx or idx < 1 then return end

	GameTooltip:SetOwner(btn, "ANCHOR_BOTTOMLEFT")
	if btn.auraType == "DEBUFF" then
		GameTooltip:SetUnitDebuff("target", idx)
	else
		GameTooltip:SetUnitBuff("target", idx)
	end
end

function TB_RefreshTargetAuras()
	if not TargetAuraExtFrame then return end

	if not UnitExists("target") then
		tb_hide_group("TargetAuraBuff")
		tb_hide_group("TargetAuraDebuff")
		tb_restore_native_target_auras()
		tb_clear_tracking()
		return
	end

	if TB_ShowTargetAuras == 0 or not TargetFrame or not TargetFrame:IsShown() then
		tb_hide_group("TargetAuraBuff")
		tb_hide_group("TargetAuraDebuff")
		tb_restore_native_target_auras()
		return
	end

	-- 修复（2026-12-02）：不再隐藏原生 Buff/Debuff。TargetBuffs 自己的按钮组未正常出图标，
	-- 且暴雪 TargetFrame_UpdateAuras 会反复 Show 回原生按钮，只剩 SetAlpha(0)（看不见但可点），
	-- 造成首行 Buff 无图标可点、目标 Debuff 全无。先恢复原生显示（DebuffTimers 计时仍挂原生锚点），
	-- 本插件按钮组隐藏、不重复显示；插件保留，显示逻辑暂停。
	-- （return 须是块内最后一条语句，故包在 if 块里；删掉本块即恢复 TargetBuffs 自身显示。）
	if true then
		tb_restore_native_target_auras()
		tb_hide_group("TargetAuraBuff")
		tb_hide_group("TargetAuraDebuff")
		return
	end

	-- 目标切换时清空跟踪（旧目标的计时对新目标无效）
	local tid = tb_target_id()
	if tid ~= tb_currentTarget then
		tb_clear_tracking()
		tb_currentTarget = tid
	end

	local now = GetTime()
	local isPlayerTarget = UnitIsPlayer("target")
	tb_update_anchor_pos()

	-- 刷新最多 24 个目标 Buff（每行 6 个，共 4 行）+ 自带倒计时
	local seenBuffs = {}
	local buffButtons = tb_group_button_list("TargetAuraBuff")
	for i = 1, TB_MAX_AURAS do
		local btn = buffButtons[i]
		if btn then
			btn.auraType = "BUFF"
			if i > TB_NumShownBuffs then
				btn:Hide()
			else
				local tex, stacks, spellID = UnitBuff("target", i)
				if tex then
					local key = spellID or tex
					seenBuffs[key] = true
					local rem = tb_track_aura(tb_buffTimers, key, i, false, spellID, now, isPlayerTarget)
					local parts = tb_button_parts(btn)
					local icon, count, border, timerTxt = parts.icon, parts.count, parts.border, parts.timerTxt
					if icon then icon:SetTexture(tex) end
					if border then border:Hide() end
					if timerTxt then
						if rem and rem > 0 then
							timerTxt:SetText(rem .. "s")
							timerTxt:Show()
						else
							timerTxt:SetText("")
							timerTxt:Hide()
						end
					end
					if count then
						if stacks and stacks > 1 then
							count:SetText(stacks)
							count:Show()
						else
							count:SetText("")
							count:Hide()
						end
					end
					btn:Show()
				else
					btn:Hide()
				end
			end
		end
	end
	tb_prune_track(tb_buffTimers, seenBuffs)

	-- 刷新最多 24 个目标 Debuff（每行 6 个，共 4 行）+ 自带倒计时
	local seenDebuffs = {}
	local debuffButtons = tb_group_button_list("TargetAuraDebuff")
	for i = 1, TB_MAX_AURAS do
		local btn = debuffButtons[i]
		if btn then
			btn.auraType = "DEBUFF"
			if i > TB_NumShownDebuffs then
				btn:Hide()
			else
				local tex, stacks, debuffType, spellID = UnitDebuff("target", i)
				if tex then
					local key = spellID or tex
					seenDebuffs[key] = true
					local rem = tb_track_aura(tb_debuffTimers, key, i, true, spellID, now, isPlayerTarget)
					local parts = tb_button_parts(btn)
					local icon, count, border, timerTxt = parts.icon, parts.count, parts.border, parts.timerTxt
					if icon then icon:SetTexture(tex) end
					if border then
						if debuffType == "Magic" then
							border:SetVertexColor(0.2, 0.6, 1.0, 1.0)
						elseif debuffType == "Curse" then
							border:SetVertexColor(0.6, 0.0, 1.0, 1.0)
						elseif debuffType == "Disease" then
							border:SetVertexColor(0.8, 0.4, 0.0, 1.0)
						elseif debuffType == "Poison" then
							border:SetVertexColor(0.0, 0.8, 0.0, 1.0)
						else
							border:SetVertexColor(1.0, 0.0, 0.0, 1.0)
						end
						border:Show()
					end
					if count then
						if stacks and stacks > 1 then
							count:SetText(stacks)
							count:Show()
						else
							count:SetText("")
							count:Hide()
						end
					end
					if timerTxt then
						if rem and rem > 0 then
							timerTxt:SetText(rem .. "s")
							timerTxt:Show()
						else
							timerTxt:SetText("")
							timerTxt:Hide()
						end
					end
					btn:Show()
				else
					btn:Hide()
				end
			end
		end
	end
	tb_prune_track(tb_debuffTimers, seenDebuffs)
end

function TB_OnUpdate(elapsed)
	if not this or not this.update then return end
	this.update = this.update + elapsed
	if this.update > 0.25 then
		this.update = 0
		TB_RefreshTargetAuras()
	end
end

SlashCmdList = SlashCmdList or {}
SlashCmdList["TARGETBUFFS"] = function(msg)
	local cmd, arg = tb_parse_cmd(msg)

	if cmd == "on" or cmd == "开" or cmd == "启用" then
		TB_ShowTargetAuras = 1
		TB_RefreshTargetAuras()
		tb_msg("目标全部光环显示：|cff00ff00已开启|r")
	elseif cmd == "off" or cmd == "关" or cmd == "禁用" then
		TB_ShowTargetAuras = 0
		TB_RefreshTargetAuras()
		tb_msg("目标全部光环显示：|cffff0000已关闭|r")
	elseif cmd == "number" or cmd == "num" or cmd == "数量" then
		local n = tonumber(arg)
		if n and n >= 1 and n <= TB_MAX_AURAS then
			TB_NumShownBuffs = math.floor(n)
			TB_NumShownDebuffs = math.floor(n)
			TB_RefreshTargetAuras()
			tb_msg("目标 Buff / Debuff 各最多显示 |cffffff00" .. TB_NumShownBuffs .. "|r 个（每行 6 个，最多 4 行）")
		else
			tb_msg("用法：/tb number 1-24")
		end
	else
		tb_msg("命令列表：")
		tb_msg("/tb on|off      - 开/关目标全部光环显示")
		tb_msg("/tb number 1-24 - 设置 Buff / Debuff 各最多显示几个（每行 6 个）")
	end
end
SLASH_TARGETBUFFS1 = "/tb"