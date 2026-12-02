--鼠标旋转模型
function EnableClickRotate(frame)
	frame:EnableMouse(true)
	HookScript(frame, "OnUpdate", function()
		if this.rotate then
			local x,_ = GetCursorPosition()
			if this.curx > x then
				this.rotation = this.rotation - abs(x-this.curx) * 0.025
			elseif this.curx < x then
				this.rotation = this.rotation + abs(x-this.curx) * 0.025
			end
		this:SetRotation(this.rotation)
		this.curx, this.cury = x, y
		end
	end)

	HookScript(frame, "OnMouseDown", function()
		if arg1 == "LeftButton" then
			this.rotate = true
			this.curx, this.cury = GetCursorPosition()
		end
	end)

	HookScript(frame, "OnMouseUp", function()
		this.rotate, this.curx, this.cury = nil, nil, nil
	end)
end
		
local MyAddons_Frame = CreateFrame("Frame")
MyAddons_Frame:RegisterEvent("ADDON_LOADED")
MyAddons_Frame:SetScript("OnEvent", function()
	if (arg1 == "MyAddons") then
		ClearTutorials()
		TutorialFrame_HideAllAlerts()
		--战斗记录的取值范围到150(0-150)
		SlashCmdList["CONSOLE"]("CombatLogRangePartyPet 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeFriendlyPlayers 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeFriendlyPlayersPets 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeHostilePlayers 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeHostilePlayersPets 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeCreature 150")
		SlashCmdList["CONSOLE"]("CombatLogRangeParty 150")
		SlashCmdList["CONSOLE"]("CombatDeathLogRange 150")
		--截图质量10(0-10)
		SlashCmdList["CONSOLE"]("screenshotQuality 10")

		--只显示两行错误提示
		UIErrorsFrame:SetHeight(35)

		--移动任务计时框架
		QuestTimerFrame:ClearAllPoints()
		QuestTimerFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
		QuestTimerFrame.SetPoint = function() end
		QuestTimerFrame.ClearAllPoints = function() end

		QuestTimerFrame:SetMovable(true)
		QuestTimerFrame:EnableMouse(true)
		QuestTimerFrame:RegisterForDrag("LeftButton")
		QuestTimerFrame:SetScript("OnDragStart", function() this:StartMoving() end)
		QuestTimerFrame:SetScript("OnDragStop",  function() this:StopMovingOrSizing() end)	
		
		--角色旋转
		EnableClickRotate(CharacterModelFrame)
		CharacterModelFrameRotateLeftButton:Hide()
		CharacterModelFrameRotateRightButton:Hide()
		--宠物旋转
		EnableClickRotate(PetModelFrame)
		PetModelFrameRotateLeftButton:Hide()
		PetModelFrameRotateRightButton:Hide()
		PetPaperDollPetInfo:ClearAllPoints()
		PetPaperDollPetInfo:SetPoint("TOPLEFT", PetModelFrame, "TOPLEFT")
		PetPaperDollPetInfo:SetFrameLevel(255)
		--兽栏旋转
		EnableClickRotate(PetStableModel)
		PetStableModelRotateLeftButton:Hide()
		PetStableModelRotateRightButton:Hide()
		PetStablePetInfo:ClearAllPoints()
		PetStablePetInfo:SetPoint("TOPLEFT", PetStableFrame, 25, -80)
		--试衣间旋转
		EnableClickRotate(DressUpModel)
		DressUpModelRotateLeftButton:Hide()
		DressUpModelRotateRightButton:Hide()
		--公会徽章旋转
		EnableClickRotate(TabardModel)
		TabardCharacterModelRotateLeftButton:Hide()
		TabardCharacterModelRotateRightButton:Hide()

		--拍卖行试衣间旋转
		hooksecurefunc("AuctionFrame_LoadUI", function()
			if AuctionDressUpFrame then
				EnableClickRotate(AuctionDressUpModel)
				AuctionDressUpModelRotateLeftButton:Hide()
				AuctionDressUpModelRotateRightButton:Hide()
			end
		end)
		
		--交易物品快捷右键（拍卖行右键由 FancyAH 覆盖，此处不再重定义 UseContainerItem：
		--两处共用全局 FancyAH_UseContainerItem 且都重定义 UseContainerItem 会成环，导致背包右键 stack overflow）
		hooksecurefunc("UseContainerItem", function(bag,slot,onself)
			if TradeFrame then
				if TradeFrame:IsVisible() then
					PickupContainerItem(bag,slot)
					slot2 = TradeFrame_GetAvailableSlot()
					if slot2 then
						ClickTradeButton(slot2)
					end
					return
				end
			end
		end)
	end
end)

--法术书滚轮翻页
SpellBookFrame:EnableMouseWheel(true)
SpellBookFrame:SetScript("OnMouseWheel", function()
	if SpellBookFrame.bookType ~= BOOKTYPE_SPELL then
		return
	end
	
	local currentPage, maxPages = SpellBook_GetCurrentPage()
	if arg1 > 0 then
		if currentPage > 1 then
			PrevPageButton_OnClick()
		end
	else
		if currentPage < maxPages then
			NextPageButton_OnClick()
		end
	end
end)

--邮箱滚轮翻页
MailFrame:EnableMouseWheel(true)
MailFrame:SetScript("OnMouseWheel", function()
	if arg1 > 0 then
		InboxPrevPageButton:Click()
	else
		InboxNextPageButton:Click()
	end
end)

--商人页面滚轮翻页
MerchantFrame:EnableMouseWheel(true)
MerchantFrame:SetScript("OnMouseWheel", function()
	if arg1 > 0 then
		if MerchantPrevPageButton:IsShown() and MerchantPrevPageButton:IsEnabled() == 1 then
			MerchantPrevPageButton_OnClick()
		end
	else
		if MerchantNextPageButton:IsShown() and MerchantNextPageButton:IsEnabled() == 1 then
			MerchantNextPageButton_OnClick()
		end
	end
end)

--物品标签翻页
ItemTextFrame:EnableMouseWheel(true)
ItemTextFrame:SetScript("OnMouseWheel", function()
	if arg1 > 0 then
		if ItemTextPrevPageButton:IsShown() then
			ItemTextPrevPageButton:Click()
		end
	else
		if ItemTextNextPageButton:IsShown() then
			ItemTextNextPageButton:Click()
		end
	end
end)

--摧毁物品时自动填写"DELETE"
hooksecurefunc("UIParent_OnEvent", function(event)
	if (event == "DELETE_ITEM_CONFIRM") then
		StaticPopup1EditBox:SetText("DELETE")
	end
end)

--界面设置大小（Turtle 1.18 下 UIOptionsFrame 为 nil，判空跳过整段；1.12 下照常生效）
if UIOptionsFrame then
UIOptionsFrame:SetScript("OnShow", function()
	-- default events
	UIOptionsFrame_Load();
	MultiActionBar_Update();
	MultiActionBar_ShowAllGrids();
	Disable_BagButtons();
	UpdateMicroButtons();

	-- customize
	UIOptionsBlackground:Hide()
	UIOptionsFrame:SetAlpha(0.8)
	UIOptionsFrame:SetScale(0.9)
end)
end

--平滑条
local barstosmooth = {
	PlayerFrameHealthBar, PlayerFrameManaBar,
	TargetFrameHealthBar, TargetFrameManaBar,
	FocusFrameHealthBar, FocusFrameManaBar,
	MainMenuExpBar, ReputationWatchStatusBar,
	PartyMemberFrame1HealthBar, PartyMemberFrame1ManaBar,
	PartyMemberFrame2HealthBar, PartyMemberFrame2ManaBar,
	PartyMemberFrame3HealthBar, PartyMemberFrame3ManaBar,
	PartyMemberFrame4HealthBar, PartyMemberFrame4ManaBar,
}

for _, v in pairs (barstosmooth) do if v then SmoothBar(v) end end

--世界BUFF通知
local NoticeNPC = {
    {name = "玛丁雷少校", 		yell = "一起庆祝英雄的诞生", 		msg = "奥妮克希亚Buff将于 14 秒后释放。"},
    {name = "艾法希比元帅", 	yell = "为我们伟大的屠龙者欢呼吧", 	msg = "奈法利安Buff将于 14 秒后释放。"},
    {name = "伦萨克", 			yell = "奥妮克希亚已经被斩杀了", 	msg = "奥妮克希亚Buff将于 14 秒后释放。"},
    {name = "萨鲁法尔大王", 	yell = "为他的胜利而狂欢吧", 		msg = "奈法利安Buff将于 14 秒后释放。"},
	{name = "萨尔", 			yell = "雷德·黑手", 				msg = "雷德·黑手Buff将于 6 秒后释放。"},
}

local WorldBuffNoticeFrame = CreateFrame("Frame")
WorldBuffNoticeFrame:RegisterEvent("CHAT_MSG_MONSTER_YELL")
WorldBuffNoticeFrame:SetScript("OnEvent", function()
	if event == "CHAT_MSG_MONSTER_YELL" then
		for _, entry in ipairs(NoticeNPC) do
			if string.find(arg1, entry.yell) and arg2 == entry.name then
				SendChatMessage("[WorldBuffs] " .. entry.msg, "GUILD")
				break
			end
		end
	end
end)