--[[
	 << zBar >>
	 Zero's Action Bar.
	 炽火动作条 - 感受燃烧的快感！
	 Written by 炽火 Zero ℃ from Beijing, China
	 You may not use this work for commercial purposes.
	 CopyRight © 2005-2006 炽火 Zero ℃ (Zero Fire). Some rights reserved.
--]]
-- 补齐缺失的空函数防止报错中断
function zBar_UpdateMinimize() end
function zBar_UpdateHotkeys() end
function zBar_SetAlpha() end
ZBAR_VERSION = GetAddOnMetadata("zBar", "Version")
ZBAR_AUTHOR  = GetAddOnMetadata("zBar", "Author")

------------------------------------
--~ constances
ZBARS = {"zBar1","zBar2","zBar3","zBar4",[9]="zBar9"}

-- var for warrior class, will be valued when init
ZBAR_IS_WARRIOR = nil

-- [[ Debug ]] --
local zIsDebug = true

-- [[ Default Options ]] --
function zGetDefaultBar()
	return {num = 12, inset = 0, arrangement = "line", linenum = 2}
end
--[[
	 < UpdateX >
	 global functions, call for update
--]]
-- [[ buttons ]] --
function zBar_UpdateButtons(bar,from,to,showGrid)
	if (not bar or not bar:IsShown()) then return end
	local button
	local value = zBar.Bars[bar:GetID()]
	if (not value) then return end
	from = from or value.from or 1
	to = to or value.max or NUM_ACTIONBAR_BUTTONS
	local num = value.num or 1
	if (value.from) then num = num + value.from - 1 end
	for i=from,to do
		button = getglobal(ZBARS[bar:GetID()].."Button"..i)
		if i <= num and not value.minimized then
			button.hide = nil
			if bar:GetID()<=10 then
				if ( ALWAYS_SHOW_MULTIBARS == "1" or ALWAYS_SHOW_MULTIBARS == 1) then
					ActionButton_ShowGrid(button)
				else
					ActionButton_HideGrid(button)
				end
				if (showGrid == 1) then
					ActionButton_ShowGrid(button)
				elseif (showGrid == 0) then
					ActionButton_HideGrid(button)
				end
			else
				button:Show()
			end
		else
			button:Hide()
			button.hide = 1
		end
	end
end
-- [[ arrangement ]] --
function zBar_UpdateArrangement(bar)
	 if (not bar or not zBar.Bars[bar:GetID()]) then return end
	 -- get the button spacing
	 if not zBar.Bars[bar:GetID()].inset then
		  zBar.Bars[bar:GetID()].inset = 6
	 end
	 local value = zBar.Bars[bar:GetID()]
	 -- call function for arrangement changing
	if value.arrangement == "funny1" then
		zBar_SetFunny(bar, value.inset)
	elseif value.arrangement == "funny2" then
		zBar_SetFunny2(bar, value.inset)
	elseif value.arrangement == "line" then
		zBar_SetLineNum(bar, value.inset)
	end
	 -- auto adjust grid size, only if inset < 2
	 if bar:GetID() > 10 then return end
	 for i = 1, zBar.Bars[bar:GetID()].num or 12 do
		local texture = getglobal(ZBARS[bar:GetID()].."Button"..i)
		texture = getglobal(texture:GetName().."NormalTexture" )
		if value.inset >= 4 then
			texture:SetWidth(66)
			texture:SetHeight(66)
		else
			texture:SetWidth(60)
			texture:SetHeight(60)
		end
	 end
end
-- [[ minimize ]] --
function zBar_UpdateMinimize(bar,show,condition)
	if bar and zBar.Bars[bar:GetID()] and zBar.Bars[bar:GetID()].minimized == show and not condition then
		zBar.Bars[bar:GetID()].minimized = not show or nil
		zBar_UpdateButtons(bar)
	end
end
-- [[ hotkeys ]] --
function zBar_UpdateHotkeys(bar)
	 if bar:GetID() > 10 then return end

	 local hotkey
	 local Macroname
	 
	 for i = 1, 12 do
		-- get hotkey text object
		if bar:GetID() == 10 then
			hotkey = getglobal("ActionButton"..i.."HotKey")
			Macroname = getglobal("ActionButton"..i.."Name")
		else
			hotkey = getglobal(ZBARS[bar:GetID()].."Button"..i.."HotKey")
			Macroname = getglobal(ZBARS[bar:GetID()].."Button"..i.."Name")
		end
		if bar.isZBar and hotkey then
			hotkey:SetText(GetBindingText(GetBindingKey("ACTIONBUTTON"..
			ActionButton_GetPagedID(getglobal(bar:GetName().."Button"..i))), "KEY_", 1))
		end
		if hotkey then hotkey:Show() end
		
		if Macroname then
			if zBar.Bars[bar:GetID()] and zBar.Bars[bar:GetID()].hideMacroname then
				Macroname:Hide()
			else
				Macroname:Show()
			end
		end
	 end
end
-- [[ alpha ]] --
function zBar_SetAlpha(alpha,bar)
	if not bar then return end
	if (zBar and zBar.Bars[bar:GetID()].autoAlpha) then
		bar:SetAlpha(alpha)
		getglobal(ZBARS[bar:GetID()].."Tab"):SetAlpha(0.3)
	end
end
--[[
	 < Initialization >
	 This is the Only Function to init all bars
--]]
local function zBar_Init()
	for key in ZBARS do
		if not zBar.Bars[key] then
			zBar.Bars[key] = zGetDefaultBar()
			zBar.Bars[key].hide = true
		end
	end
	-- zbar1默认隐藏 (bar 12 does not exist in this version; the old
	-- zBar.Bars[12].hide line indexed a nil entry and errored on fresh installs)
	if zBar.Bars[1] then zBar.Bars[1].hide = true end
	-- the great loop
	for key,value in zBar.Bars do
		-- locals
		local bar,tab,button
		if ZBARS[key] then
			bar = getglobal(ZBARS[key])
			tab = getglobal(ZBARS[key].."Tab")
		end

		if ( not bar or not tab ) then
			-- continue if this bar no longer exist
			zBar.Bars[key] = nil
		else
			-- read options
			if (value.scale) then bar:SetScale(value.scale) end
			if (value.autoPop) then zBar.Bars[key].minimized = true end
			if (value.autoAlpha) then zBar_SetAlpha(0.3, bar) end
			if (value.hideTab) then tab:Hide() end
			if (value.name) then tab:SetText(ZBAR_NAMES[key]) end
			if (value.hide) then
				bar:Hide()
			else
				bar:Show()
			end

			-- update appearance
			zBar_UpdateButtons(bar)
			zBar_UpdateArrangement(bar)
			zBar_UpdateHotkeys(bar)

			-- particular settings for action buttons
			if key <= 10 then
--~		if not IsSon(bar) then
				for i=1,12 do
					button = getglobal(ZBARS[key].."Button"..i)
					-- set button scripts
					button:SetScript("OnEnter",zActionButton_OnEnter)
					button:SetScript("OnLeave",zActionButton_OnLeave)
					button:SetScript("OnEvent",zActionButton_OnEvent)
					button:SetScript("OnShow",ActionButton_Update)
				end
--~     	end
			end
		end
	end
end
--[[
	 Frame Entrance
	 zBarFrame contains all bars, this is the main entrance of this addon
--]]
function zBarFrame_OnEvent()
	if ( event == "VARIABLES_LOADED" ) then
		if not zBar or zBar.version ~= ZBAR_VERSION then
			zBar = {version = ZBAR_VERSION}
		end
		zBar.Bars = zBar.Bars or {zGetDefaultBar()}
		
		local class
		_, class = UnitClass("player")
		if class == "WARRIOR" then
			ZBAR_IS_WARRIOR = true
		end

	elseif ( event == "PLAYER_ENTERING_WORLD" ) then
		zActionButton()
--~ 		if (zBar and zBar_SplitCreate) then
--~ 			for key,value in zBar.Bars do
--~ 				zBar_SplitCreate(key,value.from)
--~ 			end
--~ 		end
		zBar_Init()
		-- 登录时主动作条必须回到第 1 页:接管(改 parent、换 OnEvent、覆写
		-- GetPagedID)完成前主条的首次绘制用的是旧映射,而整个登录流程里
		-- 没有任何一步会重新应用页码——CURRENT_ACTIONBAR_PAGE 只在翻页
		-- 按键里才被改,登录时它是多少主条就显示哪一页(实测为第 2 页 =
		-- 主2 的技能),直到手动翻页才重算。在接管完成后把页码定为 1 并
		-- 应用一次,主条、姿态条、页码数字一次重算;本分支只跑一次,之后
		-- 不再碰页码(进副本/换地图不再触发,页码由玩家自己控制)。
		-- 根因已确认(roy 2026-12-02:战士战斗姿态登录):旧代码只在
		-- GetShapeshiftForm() == 0 时才置 1,战斗姿态下该 API 返回 1,
		-- 守卫跳过了修复,页码停在 Turtle 客户端初始化的错值 2;出姿态
		-- 后也无补纠路径。所以登录时无条件置 1,不再按形态/姿态跳过:
		-- 登录时不存在"用户选好的页"可保留(2 是错值)。加成条不受影响:
		-- Show/HideBonusActionBar 不读写页码变量,形态中主条本身被隐
		-- 藏,置变量不改变可见内容;出形态后主条显示第 1 页,正是正确
		-- 的登录页。
		-- 三重保障:(1)登录时无条件置 1;(2)置 1 后逐个刷新主条 12 个
		-- 按钮,不依赖 ChangeActionBarPage 的函数体是否重算按钮;
		-- (3)登录后 5 秒内持续守卫:一次性的监听抓不住页码被改回 2 的
		-- 时机(实测手动切页一次后才正常),改成双事件加轮询,仅战斗
		-- 姿态/无姿态时强制 1,防御/狂暴不碰。5 秒后注销。
		-- 逐个刷新主条 12 个按钮:1.12 的 ActionButton_Update 读 this
		-- (它就是按钮的 OnShow 处理函数,调用时不带参数),把按钮当
		-- 参数传进去会被忽略,反而按 this(zBarFrame)去刷新;所以轮流
		-- 把 this 换成每个按钮再调,调完恢复。
		local refreshMainBar = function()
			local savedThis = this
			for i = 1, 12 do
				this = getglobal("ActionButton"..i)
				ActionButton_Update()
			end
			this = savedThis
		end
		if ( CURRENT_ACTIONBAR_PAGE ~= 1 ) then
			CURRENT_ACTIONBAR_PAGE = 1
		end
		ChangeActionBarPage()
		refreshMainBar()
		-- 姿态系统加载后持续再纠:一次性的监听抓不住页码被写回 2 的
		-- 时机(实测手动切页一次后才正常,说明登录后仍有一步把
		-- 页码写回 2)。改成登录后 5 秒内持续守卫:监听
		-- UPDATE_SHAPESHIFT_FORMS 与 UPDATE_SHAPESHIFT_FORM(单数,姿态切换才触发)
		-- 两个事件,外加每 0.25 秒轮询一次;只要当前是战斗姿态(1)/
		-- 无姿态(0)且页码不是 1,就置 1 并刷新。防御(2)/狂暴(3)不碰。
		-- 5 秒后注销,不再干预玩家手动切页。
		local stanceFix = CreateFrame("Frame")
		local fixElapsed, fixLeft = 0, 5
		local function zBarFixPage()
			local form = GetShapeshiftForm()
			if ( form == 0 or form == 1 ) and ( CURRENT_ACTIONBAR_PAGE ~= 1 ) then
				CURRENT_ACTIONBAR_PAGE = 1
				ChangeActionBarPage()
				refreshMainBar()
			end
		end
		stanceFix:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
		stanceFix:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
		stanceFix:SetScript("OnEvent", zBarFixPage)
		stanceFix:SetScript("OnUpdate", function(elapsed)
			fixElapsed = fixElapsed + elapsed
			if fixElapsed >= 0.25 then
				fixElapsed = 0
				zBarFixPage()
			end
			fixLeft = fixLeft - elapsed
			if fixLeft <= 0 then
				stanceFix:UnregisterAllEvents()
				stanceFix:SetScript("OnEvent", nil)
				stanceFix:SetScript("OnUpdate", nil)
				stanceFix:Hide()
			end
		end)
		stanceFix:Show()
		DEFAULT_CHAT_FRAME:AddMessage(
			"zBar written by "..ZBAR_AUTHOR.." Version: "..ZBAR_VERSION.." Loaded, type /zbar",0.0,1.0,0.0)
		this:UnregisterAllEvents()
	end
end
--[[
	 Bar Entrance
--]]
function zBar_OnLoad()
	this:RegisterEvent("PLAYER_REGEN_ENABLED")
	this:RegisterEvent("PLAYER_REGEN_DISABLED")
	this:RegisterEvent("PLAYER_TARGET_CHANGED")
	this:RegisterEvent("PLAYER_LEAVING_WORLD")
end
-- bar event handler, for [ auto pop mode / auto hide mode ]
local inCombat,targetEnemy
function zBar_OnEvent()
	local var = zBar.Bars[this:GetID()]
	if not var or (not var.autoPop and not var.autoHide) then return end
	local show = var.autoPop
	if event == "PLAYER_TARGET_CHANGED" then
		if UnitExists("target") and show
		  and not UnitIsFriend("player","target")
		  and not UnitIsDead("target") then
			zBar_UpdateMinimize(this,show,inCombat)
			targetEnemy = true
		else
			zBar_UpdateMinimize(this,not show or nil,inCombat)
			targetEnemy = nil
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
		zBar_UpdateMinimize(this,show,targetEnemy)
	elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_LEAVING_WORLD" then
		inCombat = nil
		zBar_UpdateMinimize(this,not show or nil,targetEnemy)
	end
end
--[[
	 Tab Entrance
--]]
function zBarTab_OnLoad()
	this:RegisterForDrag("LeftButton")
	this:RegisterForClicks("LeftButtonUp", "RightButtonUp")
end
function zBarTab_OnClick()
	local bar = this:GetParent()
	if arg1 == "LeftButton" then
		if ( zBar.Bars[bar:GetID()] and zBar.Bars[bar:GetID()].minimized ) then
			zBar_UpdateMinimize(bar,true)
		else
			zBar_UpdateMinimize(bar)
		end
	end
	if not zBarOption then return end
	if zBarOption:IsVisible() then
		zBarOption:Hide()
	end
	 if arg1 == "RightButton" then
		zBarOption:OpenForBar(bar)
	end
end
function zBarTab_OnDragStart()
	if this:GetName() == "zPetBarTab" and MouseIsOver(PetActionButton1) then
		PetActionButton1:Hide()
		PetActionButton1:Show()
	end
	
	local x, y = GetCursorPosition()
	x = x / this:GetParent():GetScale() / UIParent:GetScale()
	y = y / this:GetParent():GetScale() / UIParent:GetScale()
	this:GetParent():ClearAllPoints()
	this:GetParent():SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y-6)
	this:GetParent():StartMoving()
end
function zBarTab_OnDragStop()
	this:GetParent():StopMovingOrSizing()
end
--[[
	< Arrangements >
	 All functions in this part is for arrangement changing,
	 funny arrangement function is too big, so put it at the EOF
--]]
local function SetButtonPoint(bar,index,point,referIndex,relativePoint,offx,offy)
	local value = zBar.Bars[bar:GetID()]
	if (not value) then return end
	if(value.from) then
		index = index + value.from - 1
		referIndex = referIndex + value.from - 1
	end

	local button = getglobal(ZBARS[bar:GetID()].."Button"..index)
	button:ClearAllPoints()
	button:SetPoint(point,ZBARS[bar:GetID()].."Button"..referIndex,relativePoint,offx,offy)
end
--~ line arrangement
function zBar_SetLineNum(bar, inset)
	bar = bar or zGetCurrentBar()
	if ( not bar ) then
		return
	end

	local value = zBar.Bars[bar:GetID()]
	if (not value) then return end

	if not value.linenum then
		zBar.Bars[bar:GetID()].linenum = 1
	end

	-- loop to settle every button
	local cur_id
	-- row
	for i = 1, ceil(value.num/value.linenum) do
		-- column
		for j = 1, value.linenum do
			-- get current button id first
			cur_id = (i-1)*value.linenum + j
			-- break when loop out of index
			if cur_id > value.num then break end

			-- skip the first button
			if cur_id > 1 then
				-- place them one by one
				if j == 1 then
					-- first button in each line should be placed to left edge
					SetButtonPoint( bar, cur_id, "TOP", cur_id - value.linenum, "BOTTOM", 0, -inset)
				else
					-- siblings goes my right side
					SetButtonPoint( bar, cur_id, "LEFT", cur_id - 1, "RIGHT", inset, 0)
				end
			end
		end
	end
end
--[[
	 those following two function is for funny arrangement
	 ~~ ++ The Great Big Fat Ugly Chunks ++ ~~
--]]
function zBar_SetFunny(bar, inset)
	bar = bar or zGetCurrentBar()
	if ( not bar ) then
		return
	end

	local haf = inset/2
	if (not zBar.Bars[bar:GetID()]) then return end
	local num = zBar.Bars[bar:GetID()].num
	if ( num == 1 ) then
		return
	elseif ( num == 2 ) then
		SetButtonPoint( bar, 2, "TOPLEFT", 1, "BOTTOMRIGHT", inset, -inset)
	elseif ( num == 3 ) then
		SetButtonPoint( bar, 2, "TOPRIGHT", 1, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 3, "TOPLEFT", 1, "BOTTOM", haf, -inset)
	elseif ( num == 4 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
	elseif ( num == 5 ) then
		SetButtonPoint( bar, 3, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 2, "RIGHT", 3, "LEFT", -inset, 0)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOP", 3, "BOTTOM", 0, -inset)
	elseif ( num == 6 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
	elseif ( num == 7 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "TOPRIGHT", 1, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "TOPLEFT", 3, "BOTTOM", haf, -inset)
		SetButtonPoint( bar, 7, "LEFT", 6, "RIGHT", inset, 0)
	elseif ( num == 8 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "LEFT", 6, "RIGHT", inset, 0)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
	elseif ( num == 9 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 4, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
	elseif ( num == 10 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "TOPRIGHT", 1, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "LEFT", 6, "RIGHT", inset, 0)
		SetButtonPoint( bar, 8, "TOPLEFT", 4, "BOTTOM", haf, -inset)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
		SetButtonPoint( bar, 10, "LEFT", 9, "RIGHT", inset, 0)
	elseif ( num == 11 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOPLEFT", 1, "BOTTOM", haf, -inset)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "LEFT", 6, "RIGHT", inset, 0)
		SetButtonPoint( bar, 8, "TOPRIGHT", 5, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
		SetButtonPoint( bar, 10, "LEFT", 9, "RIGHT", inset, 0)
		SetButtonPoint( bar, 11, "LEFT", 10, "RIGHT", inset, 0)
	elseif ( num == 12 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 4, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
		SetButtonPoint( bar, 10, "TOP", 7, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 11, "LEFT", 10, "RIGHT", inset, 0)
		SetButtonPoint( bar, 12, "LEFT", 11, "RIGHT", inset, 0)
	end
end
function zBar_SetFunny2(bar, inset)
	bar = bar or zGetCurrentBar()
	if ( not bar ) then
		return
	end

	local haf = inset/2
	if (not zBar.Bars[bar:GetID()]) then return end
	local num = zBar.Bars[bar:GetID()].num
	if ( num == 1 ) then
		return
	elseif ( num == 2 ) then
		SetButtonPoint( bar, 2, "TOPRIGHT", 1, "BOTTOMLEFT", -inset, -inset)
	elseif ( num == 3 ) then
		SetButtonPoint( bar, 2, "TOPRIGHT", 1, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 3, "TOPLEFT", 1, "BOTTOM", haf, -inset)
	elseif ( num == 4 ) then
		SetButtonPoint( bar, 2, "TOPRIGHT", 1, "LEFT", -inset, -haf)
		SetButtonPoint( bar, 3, "TOPLEFT", 1, "RIGHT", inset, -haf)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
	elseif ( num == 5 ) then
		SetButtonPoint( bar, 3, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 2, "TOPLEFT", 1, "BOTTOM", haf, -inset)
		SetButtonPoint( bar, 4, "TOPRIGHT", 2, "BOTTOM", -haf, -inset)
		SetButtonPoint( bar, 5, "TOPLEFT", 2, "BOTTOM", haf, -inset)
	elseif ( num == 6 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOP", 3, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
	elseif ( num == 7 ) then
		SetButtonPoint( bar, 2, "TOPRIGHT", 1, "LEFT", -inset, -haf)
		SetButtonPoint( bar, 3, "TOPLEFT", 1, "RIGHT", inset, -haf)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 5, "TOPRIGHT", 4, "LEFT", -inset, -haf)
		SetButtonPoint( bar, 6, "TOPLEFT", 4, "RIGHT", inset, -haf)
		SetButtonPoint( bar, 7, "TOP", 4, "BOTTOM", 0, -inset)
	elseif ( num == 8 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOP", 3, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 5, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
	elseif ( num == 9 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 4, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
	elseif ( num == 10 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "TOP", 3, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 5, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
		SetButtonPoint( bar, 9, "TOP", 7, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 10, "LEFT", 9, "RIGHT", inset, 0)
	elseif ( num == 11 ) then
		SetButtonPoint( bar, 2, "BOTTOMRIGHT", 1, "LEFT", -inset, haf)
		SetButtonPoint( bar, 3, "BOTTOMRIGHT", 2, "LEFT", -inset, haf)
		SetButtonPoint( bar, 4, "BOTTOMRIGHT", 3, "TOP", -haf, inset)
		SetButtonPoint( bar, 5, "BOTTOMRIGHT", 4, "TOP", -haf, inset)
		SetButtonPoint( bar, 6, "BOTTOMLEFT", 5, "TOP", haf, inset)
		SetButtonPoint( bar, 7, "BOTTOMLEFT", 1, "RIGHT", inset, haf)
		SetButtonPoint( bar, 8, "BOTTOMLEFT", 7, "RIGHT", inset, haf)
		SetButtonPoint( bar, 9, "BOTTOMLEFT", 8, "TOP", haf, inset)
		SetButtonPoint( bar, 10, "BOTTOMLEFT", 9, "TOP", haf, inset)
		SetButtonPoint( bar, 11, "BOTTOMRIGHT", 10, "TOP", -haf, inset)
	elseif ( num == 12 ) then
		SetButtonPoint( bar, 2, "LEFT", 1, "RIGHT", inset, 0)
		SetButtonPoint( bar, 3, "LEFT", 2, "RIGHT", inset, 0)
		SetButtonPoint( bar, 4, "LEFT", 3, "RIGHT", inset, 0)
		SetButtonPoint( bar, 5, "LEFT", 4, "RIGHT", inset, 0)
		SetButtonPoint( bar, 6, "LEFT", 5, "RIGHT", inset, 0)
		SetButtonPoint( bar, 7, "TOP", 1, "BOTTOM", 0, -inset)
		SetButtonPoint( bar, 8, "LEFT", 7, "RIGHT", inset, 0)
		SetButtonPoint( bar, 9, "LEFT", 8, "RIGHT", inset, 0)
		SetButtonPoint( bar, 10, "LEFT", 9, "RIGHT", inset, 0)
		SetButtonPoint( bar, 11, "LEFT", 10, "RIGHT", inset, 0)
		SetButtonPoint( bar, 12, "LEFT", 11, "RIGHT", inset, 0)
	end
end