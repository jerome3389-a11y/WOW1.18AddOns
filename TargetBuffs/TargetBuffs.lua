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

local function tb_hide_group(prefix)
	for i = 1, TB_MAX_AURAS do
		local btn = getglobal(prefix .. i)
		if btn then
			btn:Hide()
		end
	end
end

-- 隐藏暴雪原生目标框体自带的 5 个 Buff 槽位（保留 Debuff 槽位以免影响原计时插件）
local function tb_hide_native_target_buffs()
	for i = 1, 5 do
		local nativeBuff = getglobal("TargetFrameBuff" .. i)
		if nativeBuff then
			nativeBuff:UnregisterEvent("UNIT_AURA")
			nativeBuff:Hide()
			nativeBuff:SetAlpha(0)
		end
	end
end

-- 根据目标是否为怪物/敌方强制设置扩展框体位置
local function tb_update_anchor_pos()
	if not TargetAuraExtFrame or not TargetFrame then return end
	if not UnitExists("target") then return end

	local isPlayer = UnitIsPlayer("target")
	local isFriend = UnitIsFriend("player", "target")
	local pos = (not isPlayer and not isFriend) and TB_POS_HOSTILE_MOB or TB_POS_PLAYER_OR_FRIEND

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

-- 取目标某 Debuff 的本地化名：DLL 优先（SuperWoW 的 UnitDebuff 第 4 返回值是法术 ID，
-- SpellInfo 直接给名，零提示框）；无 SuperWoW 时回退到 DebuffTimers 的 UnitDebuffText
--（它自己内部也是先 SpellInfo 再提示框）；都没有时返回 nil，计时不显示。
local function tb_get_debuff_name(i)
	if SpellInfo then
		local _, _, _, spellID = UnitDebuff("target", i)
		if spellID then
			local name = SpellInfo(spellID)
			if name then return name end
		end
	end
	if UnitDebuffText then
		return UnitDebuffText("target", i)
	end
	return nil
end

-- 从全局 timers（若存在）查找当前目标某 Debuff 的剩余时间
local function tb_get_debuff_remaining(debuffName)
	if not debuffName or type(timers) ~= "table" then return nil end
	local tName = UnitName("target")
	if not tName then return nil end

	local now = GetTime()
	for _, timer in pairs(timers) do
		if type(timer) == "table" and not timer.DR and timer.END and timer.END > now and timer.UNIT == tName then
			if timer.EFFECT == debuffName then
				return math.ceil(timer.END - now)
			end
		end
	end
	return nil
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

	tb_hide_native_target_buffs()

	if TB_ShowTargetAuras == 0 or not UnitExists("target") or not TargetFrame or not TargetFrame:IsShown() then
		tb_hide_group("TargetAuraBuff")
		tb_hide_group("TargetAuraDebuff")
		return
	end

	tb_update_anchor_pos()

	-- 刷新最多 24 个目标 Buff（每行 6 个，共 4 行）
	for i = 1, TB_MAX_AURAS do
		local btn = getglobal("TargetAuraBuff" .. i)
		if btn then
			btn.auraType = "BUFF"
			if i > TB_NumShownBuffs then
				btn:Hide()
			else
				local tex, stacks = UnitBuff("target", i)
				if tex then
					local icon = getglobal(btn:GetName() .. "Icon")
					local count = getglobal(btn:GetName() .. "Count")
					local border = getglobal(btn:GetName() .. "Border")
					local timerTxt = getglobal(btn:GetName() .. "Timer")
					if icon then icon:SetTexture(tex) end
					if border then border:Hide() end
					if timerTxt then timerTxt:Hide() end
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

	-- 刷新最多 24 个目标 Debuff（每行 6 个，共 4 行）+ 同步 Debuff 倒计时秒数
	for i = 1, TB_MAX_AURAS do
		local btn = getglobal("TargetAuraDebuff" .. i)
		if btn then
			btn.auraType = "DEBUFF"
			if i > TB_NumShownDebuffs then
				btn:Hide()
			else
				local tex, stacks, debuffType = UnitDebuff("target", i)
				if tex then
					local icon = getglobal(btn:GetName() .. "Icon")
					local count = getglobal(btn:GetName() .. "Count")
					local border = getglobal(btn:GetName() .. "Border")
					local timerTxt = getglobal(btn:GetName() .. "Timer")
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
						local dName = tb_get_debuff_name(i)
						local rem = dName and tb_get_debuff_remaining(dName)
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