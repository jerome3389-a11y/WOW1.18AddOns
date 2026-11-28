-- ArchiTotem 核心模块
-- 包含主要的游戏逻辑和事件处理

if SUPERWOW_VERSION then
	SLASH_UTB1 = "/tooltip"
	SlashCmdList["UTB"] = function() end
end

local _G = getfenv()
local L = ArchiTotemLocale
local version = GetAddOnMetadata("ArchiTotem", "Version")
local author = GetAddOnMetadata("ArchiTotem", "Author")

local _, class = UnitClass("player")
local CLOCK_UPDATE_RATE = 0.1

-- 全局变量
ArchiTotemCasted = nil
ArchiTotemCastedTotem = nil
ArchiTotemCastedElement = nil
ArchiTotemCastedButton = nil
ArchiTotemActiveTotem = {}

-- 工具函数
function ArchiTotem_Print(msg, type)
	if class ~= "SHAMAN" then
		return
	end

	local prefix
	if type == "error" then
		prefix = "|CFF20B2AA[ArchiTotem] |CFFFF0000[ERROR]|r  "
	elseif type == "debug" then
		prefix = "|CFF20B2AA[ArchiTotem] |CFF0000CD[DEBUG]|r  "
	else
		prefix = "|CFF20B2AA[ArchiTotem]|r  "
	end
	return DEFAULT_CHAT_FRAME:AddMessage(prefix .. msg)
end

function ArchiTotem_IsShaman()
	return class == "SHAMAN"
end

function ArchiTotem_Noop()
	return
end

-- 主加载函数
function ArchiTotem_OnLoad()
	if class ~= "SHAMAN" then
		ArchiTotem_Options = nil
		ArchiTotem_TotemData = nil
		this:UnregisterAllEvents()
		ArchiTotemFrame:Hide()
		return
	end

	-- 初始化数据
	ArchiTotem_InitializeOptions()
	ArchiTotem_InitializeTotemData()
	ArchiTotem_CheckCompatibility()
	
	-- 确保图腾元素数组存在
	if not ArchiTotem_TotemElements then
		ArchiTotem_TotemElements = {"Earth", "Fire", "Water", "Air"}
	end

	-- 设置拖拽
	this:RegisterForDrag("RightButton")
	for _, popout in ipairs(ArchiTotem_PopoutButtons) do
		_G[popout]:SetScript("OnDragStart", ArchiTotem_Noop)
		_G[popout]:SetScript("OnDragStop", ArchiTotem_Noop)
	end

	-- 注册事件
	this:RegisterEvent("VARIABLES_LOADED")
	this:RegisterEvent("SPELLCAST_STOP")
	this:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
	this:RegisterEvent("CHAT_MSG_SPELL_FAILED_LOCALPLAYER")
	this:RegisterEvent("CHAT_MSG_SPELL_SELF_BUFF")
	this:RegisterEvent("SPELL_UPDATE_COOLDOWN")
	this:RegisterEvent("SPELLS_CHANGED")

	-- 注册命令
	SLASH_ARCHITOTEM1 = "/architotem"
	SLASH_ARCHITOTEM2 = "/at"
	SlashCmdList["ARCHITOTEM"] = ArchiTotem_Command

	DEFAULT_CHAT_FRAME:AddMessage("|cff00ffff图腾助手 已加载|r /at")

	-- 确保UI显示状态正确
	ArchiTotem_UpdateShown()

	-- 初始化预设管理器
	ArchiTotem_InitPresetManager()

	-- 初始化拖拽手柄
	ArchiTotem_LoadFramePosition()
	ArchiTotem_UpdateDragHandleVisibility()

	-- 调试信息
	if ArchiTotem_OnUpdate then
		DEFAULT_CHAT_FRAME:AddMessage("|cff00ffff[DEBUG] ArchiTotem_OnUpdate 函数存在|r")
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[ERROR] ArchiTotem_OnUpdate 函数不存在|r")
	end
end

-- 确保图腾数据完整性
function ArchiTotem_EnsureDataIntegrity()
	if not ArchiTotem_TotemData then
		return false
	end
	
	local currentTime = GetTime()
	
	-- 检查并修复所有图腾数据
	for buttonName, totemData in pairs(ArchiTotem_TotemData) do
		if totemData then
			-- 确保 casted 字段存在
			if totemData.casted == nil then
				totemData.casted = currentTime - (totemData.cooldown or 0)
			end
			
			-- 确保 cooldown 字段存在
			if totemData.cooldown == nil then
				totemData.cooldown = 0
			end
			
			-- 确保 duration 字段存在
			if totemData.duration == nil then
				totemData.duration = 0
			end
		end
	end
	
	return true
end

-- 事件处理
function ArchiTotem_OnEvent(event)
	if event == "VARIABLES_LOADED" then
		-- 确保数据完整性
		ArchiTotem_EnsureDataIntegrity()
		
		ArchiTotem_ClearAllCooldowns()
		ArchiTotem_UpdateTextures()
		ArchiTotem_UpdateShown()
		ArchiTotem_SetDirection(ArchiTotem_Options["Apperance"].direction)
		ArchiTotem_SetScale(ArchiTotem_Options["Apperance"].scale)
		ArchiTotem_Order(ArchiTotem_Options["Order"].first, ArchiTotem_Options["Order"].second,
			ArchiTotem_Options["Order"].third, ArchiTotem_Options["Order"].forth)
			
		-- 确保组合按钮的显示状态选项存在
		if ArchiTotem_Options["Apperance"].showpresetmanagerbutton == nil then
			ArchiTotem_Options["Apperance"].showpresetmanagerbutton = true
		end
		
		-- 确保召回按钮的显示状态选项存在
		if ArchiTotem_Options["Apperance"].showrecallbutton == nil then
			ArchiTotem_Options["Apperance"].showrecallbutton = false
		end
		
		-- 检查是否是第一次使用，如果是则应用PVE预设
		if ArchiTotem_Options["Apperance"].isFirstTime == true then
			ArchiTotem_Options["Apperance"].isFirstTime = false
			ArchiTotem_SetPreset("pve")
			ArchiTotem_Print("欢迎使用图腾大师！已自动设置为PVE组合")
			ArchiTotem_Print("使用 /at 查看所有命令，右键点击组合按钮打开管理界面")
		end
		
		-- 再次调用更新显示状态，确保按钮位置正确
		ArchiTotem_UpdateShown()
		
		-- 初始化拖拽手柄位置和可见性
		ArchiTotem_LoadFramePosition()
		ArchiTotem_UpdateDragHandleVisibility()
		
	elseif event == "CHAT_MSG_SPELL_FAILED_LOCALPLAYER" then
		ArchiTotemCasted = 0
	elseif event == "CHAT_MSG_SPELL_SELF_BUFF" then
		-- 检测图腾召回技能的使用
		if arg1 then
			-- 检测中文和英文的图腾召回消息
			-- if string.find(arg1, "图腾召回") or string.find(arg1, "Totemic Recall") or 
			--    string.find(arg1, "获得了.*点法力值") or string.find(arg1, "gain.*Mana from Totemic Recall") then
			-- 	-- 触发召回按钮的冷却
			-- 	if ArchiTotem_TotemData["ArchiTotemButton_Recall"] then
			-- 		ArchiTotem_TotemData["ArchiTotemButton_Recall"].cooldownstarted = GetTime()
			-- 		ArchiTotem_TotemData["ArchiTotemButton_Recall"].cooldown = 6
			-- 		ArchiTotem_Print("检测到图腾召回，触发召回按钮冷却")
			-- 	end
			-- end
		end
	elseif event == "SPELLS_CHANGED" then
		ArchiTotem_ClearSpellIdCache()
	elseif event == "SPELL_UPDATE_COOLDOWN" then
		-- 检测召回技能的冷却状态变化
		-- 这里可以添加额外的图腾召回检测逻辑
	elseif event == "SPELLCAST_STOP" then
		if ArchiTotemCasted == 1 then
			ArchiTotemActiveTotem[ArchiTotemCastedElement] = ArchiTotemCastedTotem
			ArchiTotemActiveTotem[ArchiTotemCastedElement].casted = GetTime()
			ArchiTotem_TotemData[ArchiTotemCastedButton].cooldownstarted = GetTime()

			ArchiTotem_UpdateAllCooldowns(ArchiTotemCastedButton)

			if ArchiTotem_Options["Apperance"].bottomoncast == true then
				local buttonNumber = tonumber(string.sub(ArchiTotemCastedButton, -1, -1))
				if buttonNumber > 1 then
					local topbutton, bottombutton
					for i = buttonNumber, 2, -1 do
						topbutton = string.sub(ArchiTotemCastedButton, 1, -2) .. i
						bottombutton = string.sub(ArchiTotemCastedButton, 1, -2) .. (i - 1)
						ArchiTotem_Switch(topbutton, bottombutton)
						if ArchiTotem_TotemData[topbutton].cooldownstarted == nil then
							local duration = 1.5
							CooldownFrame_SetTimer(_G[topbutton .. "Cooldown"], GetTime(), duration, 1)
						end
					end
					local duration = ArchiTotem_TotemData[bottombutton].cooldown
					if duration == 0 then duration = 1.5 end
					CooldownFrame_SetTimer(_G[bottombutton .. "Cooldown"], GetTime(), duration, 1)
				end
			end
			ArchiTotemCasted = nil
			ArchiTotemCastedTotem = nil
			ArchiTotemCastedButton = nil
		end
	end
end

-- 法术ID缓存（法术书变化时清空；GetSpellId 原来每次都扫 360 个法术书槽位）
local ArchiTotem_SpellIdCache = {}

-- 获取法术ID
function ArchiTotem_GetSpellId(spell)
	local localizeSpell = L[spell]
	if (not localizeSpell) then return 0 end
	local cached = ArchiTotem_SpellIdCache[spell]
	if cached then return cached end
	local spellID = 0
	for id = 1, 360 do
		local spellName = GetSpellName(id, BOOKTYPE_SPELL)
		if spellName and string.find(spellName, localizeSpell) then
			spellID = id
		end
	end
	ArchiTotem_SpellIdCache[spell] = spellID
	return spellID
end

function ArchiTotem_ClearSpellIdCache()
	for k in pairs(ArchiTotem_SpellIdCache) do ArchiTotem_SpellIdCache[k] = nil end
end

-- 图腾施放函数
function ArchiTotem_CastTotem()
	local totemData = ArchiTotem_TotemData[this:GetName()]
	if not totemData or not totemData.name then return end
	ArchiTotemCasted = 1
	ArchiTotemCastedTotem = totemData
	ArchiTotemCastedElement = string.sub(this:GetName(), 18, -2)
	ArchiTotemCastedButton = this:GetName()

	if ArchiTotemCastedTotem.casted == nil then 
		ArchiTotemCastedTotem.casted = GetTime() - ArchiTotemCastedTotem.cooldown 
	end
	
	local mincooldown = ArchiTotemCastedTotem.cooldown
	if mincooldown < 1.5 then mincooldown = 1.5 end
	local localizeSpell = L[ArchiTotem_TotemData[this:GetName()].name]
	CastSpellByName(localizeSpell)
end

-- 交换图腾位置
function ArchiTotem_Switch(arg1, arg2)
	local temp = ArchiTotem_TotemData[arg1]
	ArchiTotem_TotemData[arg1] = ArchiTotem_TotemData[arg2]
	ArchiTotem_TotemData[arg2] = temp
	
	_G[arg1 .. "CooldownText"]:Hide()
	_G[arg1 .. "CooldownBg"]:Hide()
	_G[arg2 .. "CooldownText"]:Hide()
	_G[arg2 .. "CooldownBg"]:Hide()
	
	-- 安全地设置冷却时间，检查数据完整性
	local spellId1 = ArchiTotem_TotemData[arg1] and ArchiTotem_GetSpellId(ArchiTotem_TotemData[arg1].name)
	if spellId1 and spellId1 ~= 0 then
		local _, duration1 = GetSpellCooldown(spellId1, BOOKTYPE_SPELL)
		-- 确保 casted 时间存在
		if ArchiTotem_TotemData[arg1].casted == nil then
			ArchiTotem_TotemData[arg1].casted = GetTime() - (ArchiTotem_TotemData[arg1].cooldown or 0)
		end
		-- 确保持续时间有效
		if duration1 and duration1 > 0 then
			CooldownFrame_SetTimer(_G[arg1 .. "Cooldown"], ArchiTotem_TotemData[arg1].casted, duration1, 1)
		end
	end
	
	local spellId2 = ArchiTotem_TotemData[arg2] and ArchiTotem_GetSpellId(ArchiTotem_TotemData[arg2].name)
	if spellId2 and spellId2 ~= 0 then
		local _, duration2 = GetSpellCooldown(spellId2, BOOKTYPE_SPELL)
		-- 确保 casted 时间存在
		if ArchiTotem_TotemData[arg2].casted == nil then
			ArchiTotem_TotemData[arg2].casted = GetTime() - (ArchiTotem_TotemData[arg2].cooldown or 0)
		end
		-- 确保持续时间有效
		if duration2 and duration2 > 0 then
			CooldownFrame_SetTimer(_G[arg2 .. "Cooldown"], ArchiTotem_TotemData[arg2].casted, duration2, 1)
		end
	end
	
	ArchiTotem_UpdateTextures()
	
	-- 实时更新图腾组合管理界面
	ArchiTotem_UpdatePresetManagerDisplay()
end

-- 清除所有冷却时间
function ArchiTotem_ClearAllCooldowns()
	for k, v in ArchiTotem_TotemData do
		v.cooldownstarted = nil
	end
end

-- 更新冷却时间
function ArchiTotem_UpdateCooldown(Buttonname, duration)
	if ArchiTotem_Options["Debug"] then 
		ArchiTotem_Print("+++++" .. Buttonname .. "+++++", "debug") 
	end
	
	local cooldown = _G[Buttonname .. "Cooldown"]
	if cooldown ~= nil then
		local start = GetTime()
		if duration == 0 then duration = 1.5 end
		local enable = 1
		CooldownFrame_SetTimer(cooldown, start, duration, enable)
		if ArchiTotem_Options["Debug"] then 
			ArchiTotem_Print(start .. "-" .. duration .. "-" .. enable) 
		end
	else
		if ArchiTotem_Options["Debug"] then 
			ArchiTotem_Print("+++++" .. Buttonname .. " NOT FOUND") 
		end
	end
end

-- 更新所有冷却时间
function ArchiTotem_UpdateAllCooldowns()
	for k, v in ArchiTotem_TotemData do
		if v.casted == nil then v.casted = GetTime() - v.cooldown end
		local duration = 1.5
		if GetTime() > (v.casted + v.cooldown) then
			if ArchiTotemCastedButton == k then 
				duration = v.cooldown 
			else 
				duration = 1.5 
			end
			ArchiTotem_UpdateCooldown(k, duration)
		end
	end
end

-- 更新循环
function ArchiTotem_OnUpdate(arg1)
	this.TimeSinceLastUpdate = (this.TimeSinceLastUpdate or 0) + arg1

	if this.TimeSinceLastUpdate > CLOCK_UPDATE_RATE then
		-- 处理激活图腾的持续时间
		local expiredTotems = {}
		for k, v in ArchiTotemActiveTotem do
			if GetTime() > (v.casted + v.duration) then
				table.insert(expiredTotems, k)
				_G[k .. "DurationText"]:Hide()
			else
				local seconds = string.format("%.0f", (v.duration + (v.casted - GetTime())))
				local minutes = string.format("0%.0f", ((seconds - mod(seconds, 60)) / 60))
				local seconds = mod(seconds, 60)
				_G[k .. "DurationText"]:Show()
				if seconds < 10 then 
					seconds = string.format("0%.0f", seconds) 
				else 
					seconds = string.format("%.0f", seconds) 
				end
				_G[k .. "DurationText"]:SetText(minutes .. ":" .. seconds)
			end
		end
		for _, k in ipairs(expiredTotems) do
			ArchiTotemActiveTotem[k] = nil
		end
		
		-- 处理所有图腾的冷却时间
		for k, v in ArchiTotem_TotemData do
			if ArchiTotem_Options["Apperance"].shownumericcooldowns == true then
				if v.cooldownstarted == nil then
					-- 无冷却
					-- 如果是召回按钮，确保按钮文字显示
					if k == "ArchiTotemButton_Recall" then
						local buttonText = _G["RecallButtonText"]
						if buttonText then
							buttonText:Show()
						end
					end
				else
					if GetTime() > (v.cooldownstarted + v.cooldown) then
						_G[k .. "CooldownText"]:Hide()
						_G[k .. "CooldownBg"]:Hide()
						v.cooldownstarted = nil
						-- 如果是召回按钮，冷却结束后重新显示按钮文字
						if k == "ArchiTotemButton_Recall" then
							local buttonText = _G["RecallButtonText"]
							if buttonText then
								buttonText:Show()
							end
						end
					else
						_G[k .. "CooldownBg"]:Show()
						_G[k .. "CooldownText"]:Show()
						local totalSeconds = (v.cooldown + (v.cooldownstarted - GetTime()))
						local minutes = math.floor(totalSeconds / 60)
						local seconds = math.floor(totalSeconds - (minutes * 60))
						if minutes > 0 then
							local secondsStr = tostring(seconds)
							if seconds < 10 then
								secondsStr = "0" .. tostring(seconds)
							end
							_G[k .. "CooldownText"]:SetText(tostring(minutes) .. ":" .. secondsStr)
						else
							_G[k .. "CooldownText"]:SetText(tostring(seconds))
						end
						-- 如果是召回按钮，倒计时显示时隐藏按钮文字
						if k == "ArchiTotemButton_Recall" then
							local buttonText = _G["RecallButtonText"]
							if buttonText then
								buttonText:Hide()
							end
						end
					end
				end
			end
		end
		this.TimeSinceLastUpdate = 0
	end
end

-- 拖拽手柄相关函数
function ArchiTotem_DragHandle_OnLoad()
	-- 调试信息
	ArchiTotem_Print("拖拽手柄已加载")
	
	-- 设置初始可见性
	ArchiTotem_UpdateDragHandleVisibility()
	
	-- 强制显示（用于调试）
	local dragHandle = getglobal("ArchiTotemDragHandle")
	if dragHandle then
		dragHandle:Show()
		ArchiTotem_Print("拖拽手柄已强制显示")
	else
		ArchiTotem_Print("错误：无法找到拖拽手柄对象", "error")
	end
end

function ArchiTotem_DragHandle_OnDragStart()
	-- 拖拽整个 ArchiTotemFrame 而不是手柄本身
	local mainFrame = getglobal("ArchiTotemFrame")
	if mainFrame then
		mainFrame:StartMoving()
	end
end

function ArchiTotem_DragHandle_OnDragStop()
	-- 停止拖拽整个 ArchiTotemFrame
	local mainFrame = getglobal("ArchiTotemFrame")
	if mainFrame then
		mainFrame:StopMovingOrSizing()
		-- 保存位置
		ArchiTotem_SaveFramePosition()
	end
end

function ArchiTotem_DragHandle_OnClick(button)
	if button == "RightButton" then
		-- 右键切换锁定状态
		ArchiTotem_ToggleLock()
	elseif button == "LeftButton" and IsShiftKeyDown() then
		-- Shift+左键重置位置
		ArchiTotem_ResetFramePosition()
	end
end

function ArchiTotem_DragHandle_OnEnter()
	GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
	GameTooltip:SetText("ArchiTotem 拖拽手柄", 1, 1, 1)
	GameTooltip:AddLine("拖拽移动整个界面", 0.8, 0.8, 0.8)
	GameTooltip:AddLine("Shift+左键: 重置位置", 0.8, 0.8, 0.8)
	if ArchiTotem_Options and ArchiTotem_Options.locked then
		GameTooltip:AddLine("状态: 已锁定", 1, 0.2, 0.2)
	else
		GameTooltip:AddLine("状态: 未锁定", 0.2, 1, 0.2)
	end
	GameTooltip:Show()
end

function ArchiTotem_UpdateDragHandleVisibility()
	local dragHandle = getglobal("ArchiTotemDragHandle")
	if not ArchiTotem_Options then
		ArchiTotem_Print("警告：ArchiTotem_Options 不存在")
		return
	end
	
	if not dragHandle then
		ArchiTotem_Print("警告：无法找到拖拽手柄对象")
		return
	end
	
	ArchiTotem_Print("当前锁定状态: " .. tostring(ArchiTotem_Options.locked))
	
	if ArchiTotem_Options.locked then
		dragHandle:Hide()
		ArchiTotem_Print("拖拽手柄已隐藏")
	else
		dragHandle:Show()
		ArchiTotem_Print("拖拽手柄已显示")
	end
end

function ArchiTotem_ToggleLock()
	if not ArchiTotem_Options then
		return
	end
	
	ArchiTotem_Options.locked = not ArchiTotem_Options.locked
	ArchiTotem_UpdateDragHandleVisibility()
	
	if ArchiTotem_Options.locked then
		ArchiTotem_Print("图腾界面已锁定，拖拽手柄已隐藏")
	else
		ArchiTotem_Print("图腾界面已解锁，拖拽手柄已显示")
	end
end

function ArchiTotem_SaveFramePosition()
	local mainFrame = getglobal("ArchiTotemFrame")
	if not ArchiTotem_Options or not mainFrame then
		return
	end
	
	local point, _, relativePoint, xOfs, yOfs = mainFrame:GetPoint()
	ArchiTotem_Options.framePosition = {
		point = point,
		relativePoint = relativePoint,
		xOffset = xOfs,
		yOffset = yOfs
	}
end

function ArchiTotem_LoadFramePosition()
	local mainFrame = getglobal("ArchiTotemFrame")
	if not ArchiTotem_Options or not ArchiTotem_Options.framePosition or not mainFrame then
		return
	end
	
	local pos = ArchiTotem_Options.framePosition
	mainFrame:ClearAllPoints()
	mainFrame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.xOffset, pos.yOffset)
end

function ArchiTotem_ResetFramePosition()
	local mainFrame = getglobal("ArchiTotemFrame")
	if not mainFrame then
		return
	end
	
	mainFrame:ClearAllPoints()
	mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	ArchiTotem_SaveFramePosition()
	ArchiTotem_Print("图腾界面位置已重置到屏幕中央")
end

function ArchiTotem_TestDragHandle()
	local dragHandle = getglobal("ArchiTotemDragHandle")
	ArchiTotem_Print("=== 拖拽手柄调试信息 ===")
	
	if dragHandle then
		ArchiTotem_Print("拖拽手柄对象存在")
		ArchiTotem_Print("当前可见状态: " .. tostring(dragHandle:IsVisible()))
		ArchiTotem_Print("当前显示状态: " .. tostring(dragHandle:IsShown()))
		
		-- 强制显示
		dragHandle:Show()
		ArchiTotem_Print("已强制显示拖拽手柄")
		
		-- 检查位置
		local point, _, relativePoint, x, y = dragHandle:GetPoint()
		if point then
			ArchiTotem_Print("位置: " .. point .. " -> " .. relativePoint .. " (" .. x .. ", " .. y .. ")")
		else
			ArchiTotem_Print("无法获取位置信息")
		end
	else
		ArchiTotem_Print("错误：拖拽手柄对象不存在", "error")
	end
	
	if ArchiTotem_Options then
		ArchiTotem_Print("锁定状态: " .. tostring(ArchiTotem_Options.locked))
	else
		ArchiTotem_Print("ArchiTotem_Options 不存在")
	end
	
	ArchiTotem_Print("=== 调试信息结束 ===")
end
