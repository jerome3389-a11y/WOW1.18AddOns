-- ArchiTotem 图腾组合管理模块
-- 包含图腾组合管理界面的逻辑

local L = ArchiTotemLocale

-- 应用预设
function ArchiTotem_ApplyPreset(presetName)
	-- 检查预设是否存在
	if not presetName or not ArchiTotem_Options["Presets"][presetName] then
		ArchiTotem_Print("预设不存在: " .. (presetName or "nil"), "error")
		return
	end
	
	-- 检查必要的数据结构
	if not ArchiTotem_TotemData then
		ArchiTotem_Print("图腾数据未初始化", "error")
		return
	end
	
	-- 检查图腾元素数组
	if not ArchiTotem_TotemElements then
		ArchiTotem_Print("图腾元素数组未初始化", "error")
		return
	end
	
	ArchiTotem_SetPreset(presetName)
	
	-- 获取预设的显示名称
	local displayName = ArchiTotem_GetPresetDisplayName(presetName)
	ArchiTotem_Print("已切换到预设: " .. displayName)
	
	-- 可选：自动关闭管理界面
	if ArchiTotem_Options["Apperance"] and ArchiTotem_Options["Apperance"].autoClosePresetManager then
		local frame = _G["ArchiTotemPresetFrame"]
		if frame then
			frame:Hide()
		end
	end
end

-- 召唤预设图腾
function ArchiTotem_CastPresetFromManager(presetName)
	-- 检查预设是否存在
	if not presetName or not ArchiTotem_Options["Presets"][presetName] then
		ArchiTotem_Print("预设不存在: " .. (presetName or "nil"), "error")
		return
	end
	
	-- 检查是否是萨满
	if not ArchiTotem_IsShaman() then
		ArchiTotem_Print("只有萨满祭司才能召唤图腾", "error")
		return
	end
	
	ArchiTotem_CastPresetTotems(presetName)
	
	-- 获取预设的显示名称
	local displayName = ArchiTotem_GetPresetDisplayName(presetName)
	ArchiTotem_Print("召唤预设: " .. displayName)
	
	-- 自动关闭管理界面
	local frame = _G["ArchiTotemPresetFrame"]
	if frame then
		frame:Hide()
	end
end

-- 保存当前配置为新预设
function ArchiTotem_SaveCurrentAsPreset()
	-- 显示输入框让用户输入预设名称
	StaticPopup_Show("ARCHITOTEM_SAVE_PRESET")
end

-- 删除预设
function ArchiTotem_DeletePreset(presetName)
	-- 不允许删除默认预设
	if presetName == "pve" or presetName == "pvp" or presetName == "resist" or presetName == "custom" then
		ArchiTotem_Print("无法删除默认预设", "error")
		return
	end
	
	ArchiTotem_Options["Presets"][presetName] = nil
	ArchiTotem_Print("预设 '" .. presetName .. "' 已删除")
	
	-- 立即刷新UI
	ArchiTotem_RefreshPresetManagerUI()
	
	-- 重新注册按键绑定
	ArchiTotem_RegisterCustomPresetBindings()
end

-- 获取预设显示名称
function ArchiTotem_GetPresetDisplayName(presetName)
	if presetName == "pve" then
		return "PVE组合"
	elseif presetName == "pvp" then
		return "PVP组合"
	elseif presetName == "resist" then
		return "抗性组合"
	elseif presetName == "custom" then
		return "自定义组合"
	else
		return presetName
	end
end

-- 刷新预设管理界面
function ArchiTotem_RefreshPresetManagerUI()
	-- 重新创建预设按钮
	ArchiTotem_CreatePresetButtons()
	ArchiTotem_UpdateCurrentTotemDisplay()
end

-- 创建预设按钮
function ArchiTotem_CreatePresetButtons()
	local frame = _G["ArchiTotemPresetFrame"]
	if not frame then return end
	
	-- 清除现有按钮和删除按钮
	for i = 1, 20 do
		local button = _G["ArchiTotemPresetButton" .. i]
		if button then
			button:Hide()
		end
		
		-- 清除删除按钮
		local deleteButton = _G["ArchiTotemPresetButton" .. i .. "_Delete"]
		if deleteButton then
			deleteButton:Hide()
		end
	end
	
	local buttonIndex = 1
	local yOffset = -240  -- 调整起始位置，避免与帮助文字重叠
	
	-- 创建默认预设按钮
	local defaultPresets = {"pve", "pvp", "resist", "custom"}
	for _, presetName in ipairs(defaultPresets) do
		ArchiTotem_CreatePresetButton(buttonIndex, presetName, yOffset)
		buttonIndex = buttonIndex + 1
		yOffset = yOffset - 32  -- 增加按钮间距
	end
	
	-- 创建自定义预设按钮
	for presetName, _ in pairs(ArchiTotem_Options["Presets"]) do
		if presetName ~= "pve" and presetName ~= "pvp" and presetName ~= "resist" and presetName ~= "custom" then
			ArchiTotem_CreatePresetButton(buttonIndex, presetName, yOffset)
			buttonIndex = buttonIndex + 1
			yOffset = yOffset - 32
		end
	end
	
	-- 调整框架高度以适应所有按钮
	local frameHeight = math.max(400, 260 + (buttonIndex - 1) * 32 + 40)
	frame:SetHeight(frameHeight)
end

-- 创建单个预设按钮
function ArchiTotem_CreatePresetButton(index, presetName, yOffset)
	local frame = _G["ArchiTotemPresetFrame"]
	local buttonName = "ArchiTotemPresetButton" .. index
	local button = _G[buttonName]
	
	if not button then
		button = CreateFrame("Button", buttonName, frame, "UIPanelButtonTemplate")
		button:SetWidth(150)
		button:SetHeight(28)
	end
	
	-- 完全重置按钮状态
	button:ClearAllPoints()
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, yOffset)
	button:SetText(ArchiTotem_GetPresetDisplayName(presetName))
	button:Show()
	button:Enable()
	
	-- 存储预设名称
	button.presetName = presetName
	
	-- 清除所有脚本和事件
	button:SetScript("OnClick", nil)
	button:SetScript("OnEnter", nil)
	button:SetScript("OnLeave", nil)
	button:UnregisterAllEvents()
	
	-- 重新注册点击事件
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	
	-- 设置点击事件 - 使用更安全的逻辑
	button:SetScript("OnClick", function()
		-- 防止重复点击
		if this.lastClickTime and GetTime() - this.lastClickTime < 0.5 then
			return
		end
		this.lastClickTime = GetTime()
		
		local currentPresetName = this.presetName
		if not currentPresetName then 
			ArchiTotem_Print("预设名称为空", "error")
			return 
		end
		
		-- 检查预设是否存在
		if not ArchiTotem_Options["Presets"][currentPresetName] then
			ArchiTotem_Print("预设不存在: " .. currentPresetName, "error")
			return
		end
		
		-- 确保必要的数据结构已初始化
		if not ArchiTotem_TotemData then
			ArchiTotem_Print("图腾数据未初始化", "error")
			return
		end
		
		if arg1 == "RightButton" and IsControlKeyDown() and 
		   currentPresetName ~= "pve" and currentPresetName ~= "pvp" and 
		   currentPresetName ~= "resist" and currentPresetName ~= "custom" then
			-- Ctrl+右键删除自定义预设
			ArchiTotem_DeletePreset(currentPresetName)
		elseif arg1 == "LeftButton" then
			if IsShiftKeyDown() then
				-- Shift+左键召唤预设
				ArchiTotem_CastPresetFromManager(currentPresetName)
			else
				-- 普通左键应用预设
				ArchiTotem_ApplyPreset(currentPresetName)
			end
		end
	end)
	
	-- 设置工具提示
	button:SetScript("OnEnter", function()
		local currentPresetName = this.presetName
		if not currentPresetName then return end
		
		GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
		GameTooltip:SetText(ArchiTotem_GetPresetDisplayName(currentPresetName), 1, 1, 1)
		GameTooltip:AddLine("左键: 切换到此预设", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("Shift+左键: 召唤此预设", 0.8, 0.8, 0.8)
		if currentPresetName ~= "pve" and currentPresetName ~= "pvp" and currentPresetName ~= "resist" and currentPresetName ~= "custom" then
			GameTooltip:AddLine("Ctrl+右键: 删除此预设", 1, 0.5, 0.5)
		end
		GameTooltip:Show()
	end)
	
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	-- 处理删除按钮
	local deleteButtonName = buttonName .. "_Delete"
	local deleteButton = _G[deleteButtonName]
	
	if presetName ~= "pve" and presetName ~= "pvp" and presetName ~= "resist" and presetName ~= "custom" then
		-- 创建删除按钮（仅自定义预设）
		if not deleteButton then
			deleteButton = CreateFrame("Button", deleteButtonName, frame)
			deleteButton:SetWidth(20)
			deleteButton:SetHeight(20)
			deleteButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
			deleteButton:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
			deleteButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
		end
		
		deleteButton:ClearAllPoints()
		deleteButton:SetPoint("LEFT", button, "RIGHT", 5, 0)
		deleteButton:Show()
		deleteButton:Enable()
		
		deleteButton.presetName = presetName
		
		-- 清除之前的脚本
		deleteButton:SetScript("OnClick", nil)
		deleteButton:SetScript("OnEnter", nil)
		deleteButton:SetScript("OnLeave", nil)
		
		deleteButton:SetScript("OnClick", function()
			-- 防止重复点击
			if this.lastClickTime and GetTime() - this.lastClickTime < 0.5 then
				return
			end
			this.lastClickTime = GetTime()
			
			if this.presetName then
				ArchiTotem_DeletePreset(this.presetName)
			end
		end)
		
		deleteButton:SetScript("OnEnter", function()
			GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
			GameTooltip:SetText("删除预设", 1, 0.5, 0.5)
			GameTooltip:Show()
		end)
		
		deleteButton:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
	else
		-- 隐藏删除按钮（默认预设）
		if deleteButton then
			deleteButton:Hide()
		end
	end
end

-- 更新图腾组合管理界面
function ArchiTotem_UpdatePresetManagerUI()
	-- 清除所有现有按钮，确保完全重建
	for i = 1, 20 do
		local button = _G["ArchiTotemPresetButton" .. i]
		if button then
			button:Hide()
			button:SetScript("OnClick", nil)
			button:SetScript("OnEnter", nil)
			button:SetScript("OnLeave", nil)
		end
		
		local deleteButton = _G["ArchiTotemPresetButton" .. i .. "_Delete"]
		if deleteButton then
			deleteButton:Hide()
			deleteButton:SetScript("OnClick", nil)
			deleteButton:SetScript("OnEnter", nil)
			deleteButton:SetScript("OnLeave", nil)
		end
	end
	
	-- 重新创建所有按钮
	ArchiTotem_CreatePresetButtons()
	
	-- 显示当前图腾配置
	ArchiTotem_UpdateCurrentTotemDisplay()
end

-- 初始化预设管理器
function ArchiTotem_InitPresetManager()
	-- 确保选项存在
	if not ArchiTotem_Options["Apperance"] then
		ArchiTotem_Options["Apperance"] = {}
	end
	
	if ArchiTotem_Options["Apperance"].autoClosePresetManager == nil then
		ArchiTotem_Options["Apperance"].autoClosePresetManager = false
	end
	
	-- 确保组合按钮显示选项存在
	if ArchiTotem_Options["Apperance"].showpresetmanagerbutton == nil then
		ArchiTotem_Options["Apperance"].showpresetmanagerbutton = true
	end
	
	-- 设置预设管理框架的背景色
	local frame = _G["ArchiTotemPresetFrame"]
	if frame then
		-- 强制设置为黑色背景
		frame:SetBackdropColor(0, 0, 0, 0.9)
		frame:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
		
		-- 设置当前图腾显示区域背景
		local currentFrame = _G["ArchiTotemCurrentFrame"]
		if currentFrame then
			-- 创建一个纯色背景纹理
			if not currentFrame.bgTexture then
				currentFrame.bgTexture = currentFrame:CreateTexture(nil, "BACKGROUND")
				currentFrame.bgTexture:SetAllPoints(currentFrame)
				currentFrame.bgTexture:SetTexture(0.05, 0.05, 0.05, 0.8)
			end
		end
	end
	
	-- 创建静态弹出窗口用于保存预设
	StaticPopupDialogs["ARCHITOTEM_SAVE_PRESET"] = {
		text = "请输入预设名称:",
		button1 = "保存",
		button2 = "取消",
		hasEditBox = 1,
		timeout = 0,
		whileDead = 1,
		hideOnEscape = 1,
		OnAccept = function()
			local editBox = getglobal(this:GetParent():GetName().."EditBox")
			if editBox then
				local presetName = editBox:GetText()
				if presetName and presetName ~= "" then
					-- 检查名称是否已存在
					if ArchiTotem_Options["Presets"][presetName] then
						ArchiTotem_Print("预设名称已存在，将覆盖原预设")
					end
					ArchiTotem_SavePreset(presetName)
					ArchiTotem_RefreshPresetManagerUI()
				end
			end
		end,
		EditBoxOnEnterPressed = function()
			local editBox = getglobal(this:GetParent():GetName().."EditBox")
			if editBox then
				local presetName = editBox:GetText()
				if presetName and presetName ~= "" then
					if ArchiTotem_Options["Presets"][presetName] then
						ArchiTotem_Print("预设名称已存在，将覆盖原预设")
					end
					ArchiTotem_SavePreset(presetName)
					ArchiTotem_RefreshPresetManagerUI()
				end
			end
			this:GetParent():Hide()
		end,
		EditBoxOnEscapePressed = function()
			this:GetParent():Hide()
		end,
	}
end
