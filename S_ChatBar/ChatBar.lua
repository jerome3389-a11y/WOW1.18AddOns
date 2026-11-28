-- Chatbar主框体 --
local chatFrame = SELECTED_DOCK_FRAME
local editBox = chatFrame.editBox
COLORSCHEME_BORDER   = { 0.3,0.3,0.3,1 }

function Getchannel_name()
	local localtime, servertime = tonumber(date("%I", time())), tonumber(format("%02d", GetGameTime()))
	if abs(localtime - servertime) > 2 then
		channel_name = "World"
	else
		channel_name = "世界频道"
	end
	return channel_name
end

local chatbar = CreateFrame("Frame", "chatbar", UIParent)
chatbar:SetWidth(300) -- 主框体宽度
chatbar:SetHeight(20) -- 主框体高度
chatbar:SetPoint("TOPLEFT" ,ChatFrame1, "BOTTOMLEFT", 0, -8) -- 锚点
chatbar:RegisterEvent("PLAYER_LOGIN")
chatbar:SetScript("OnEvent", function()
	--加入世界频道
	JoinChannelByName(Getchannel_name(), nil, 1)
	--屏蔽频道进出提示
	ChatFrame_RemoveMessageGroup(ChatFrame1, "CHANNEL")
end)

-- "说(/s)" --
local ChannelSay = CreateFrame("Button", "ChannelSay", UIParent)
ChannelSay:SetWidth(20)  -- 按钮宽度
ChannelSay:SetHeight(20)  -- 按钮高度
ChannelSay:SetPoint("LEFT",chatbar,"LEFT",1,0)   -- 锚点
ChannelSay:RegisterForClicks("LeftButtonUp")
ChannelSay:SetScript("OnClick", function() ChannelSay_OnClick() end)
ChannelSay:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("说")
	GameTooltip:Show()
end)
ChannelSay:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelSay.t = ChannelSay:CreateTexture()
ChannelSay.t:SetAllPoints()
ChannelSayText = ChannelSay:CreateFontString("ChannelSayText", "OVERLAY")
ChannelSayText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE") -- 字体设置
ChannelSayText:SetJustifyH("CENTER")
ChannelSayText:SetWidth(25)
ChannelSayText:SetHeight(25)
ChannelSayText:SetText("说") -- 显示的文字
ChannelSayText:SetPoint("CENTER", 0, 1)
ChannelSayText:SetTextColor(1,1,1) -- 颜色

function ChannelSay_OnClick()
    ChatFrame_OpenChat("/s ", chatFrame)
end

-- "喊(/y)" --
local ChannelYell = CreateFrame("Button", "ChannelYell", UIParent)
ChannelYell:SetWidth(20) 
ChannelYell:SetHeight(20) 
ChannelYell:SetPoint("LEFT",ChannelSay,"RIGHT",1,0) 
ChannelYell:RegisterForClicks("LeftButtonUp")
ChannelYell:SetScript("OnClick", function() ChannelYell_OnClick() end)
ChannelYell:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("喊话")
	GameTooltip:Show()
end)
ChannelYell:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelYell.t = ChannelYell:CreateTexture()
ChannelYell.t:SetAllPoints()
ChannelYellText = ChannelYell:CreateFontString("ChannelYellText", "OVERLAY")
ChannelYellText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelYellText:SetJustifyH("CENTER")
ChannelYellText:SetWidth(25)
ChannelYellText:SetHeight(25)
ChannelYellText:SetText("喊")
ChannelYellText:SetPoint("CENTER", 0, 1)
ChannelYellText:SetTextColor(255/255, 64/255, 64/255)

function ChannelYell_OnClick()
    ChatFrame_OpenChat("/y ", chatFrame)
end

-- "悄悄话(/w)" --
local ChannelWhisper = CreateFrame("Button", "ChannelWhisper", UIParent)
ChannelWhisper:SetWidth(20) 
ChannelWhisper:SetHeight(20) 
ChannelWhisper:SetPoint("LEFT",ChannelYell,"RIGHT",1,0) 
ChannelWhisper:RegisterForClicks("LeftButtonUp")
ChannelWhisper:SetScript("OnClick", function() ChannelWhisper_OnClick() end)
ChannelWhisper:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("悄悄话")
	GameTooltip:Show()
end)
ChannelWhisper:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelWhisper.t = ChannelWhisper:CreateTexture()
ChannelWhisper.t:SetAllPoints()
ChannelWhisperText = ChannelWhisper:CreateFontString("ChannelWhisperText", "OVERLAY")
ChannelWhisperText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelWhisperText:SetJustifyH("CENTER")
ChannelWhisperText:SetWidth(25)
ChannelWhisperText:SetHeight(25)
ChannelWhisperText:SetText("密")
ChannelWhisperText:SetPoint("CENTER", 0, 1)
ChannelWhisperText:SetTextColor(240/255, 128/255, 128/255)

function ChannelWhisper_OnClick()
    ChatFrame_OpenChat("/w ", chatFrame)
end

-- "队伍(/p)" --
local ChannelParty = CreateFrame("Button", "ChannelParty", UIParent)
ChannelParty:SetWidth(20) 
ChannelParty:SetHeight(20) 
ChannelParty:SetPoint("LEFT",ChannelWhisper,"RIGHT",1,0) 
ChannelParty:RegisterForClicks("LeftButtonUp")
ChannelParty:SetScript("OnClick", function() ChannelParty_OnClick() end)
ChannelParty:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("队伍")
	GameTooltip:Show()
end)
ChannelParty:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelParty.t = ChannelParty:CreateTexture()
ChannelParty.t:SetAllPoints()
ChannelPartyText = ChannelParty:CreateFontString("ChannelPartyText", "OVERLAY")
ChannelPartyText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelPartyText:SetJustifyH("CENTER")
ChannelPartyText:SetWidth(25)
ChannelPartyText:SetHeight(25)
ChannelPartyText:SetText("队")
ChannelPartyText:SetPoint("CENTER", 0, 1)
ChannelPartyText:SetTextColor(170/255, 170/255, 255/255)

function ChannelParty_OnClick()
    ChatFrame_OpenChat("/p ", chatFrame)
end

-- "公会(/g)" --
local ChannelGuild = CreateFrame("Button", "ChannelGuild", UIParent)
ChannelGuild:SetWidth(20) 
ChannelGuild:SetHeight(20) 
ChannelGuild:SetPoint("LEFT",ChannelParty,"RIGHT",1,0) 
ChannelGuild:RegisterForClicks("LeftButtonUp")
ChannelGuild:SetScript("OnClick", function() ChannelGuild_OnClick() end)
ChannelGuild:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("公会")
	GameTooltip:Show()
end)
ChannelGuild:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelGuild.t = ChannelGuild:CreateTexture()
ChannelGuild.t:SetAllPoints()
ChannelGuildText = ChannelGuild:CreateFontString("ChannelGuildText", "OVERLAY")
ChannelGuildText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelGuildText:SetJustifyH("CENTER")
ChannelGuildText:SetWidth(25)
ChannelGuildText:SetHeight(25)
ChannelGuildText:SetText("会")
ChannelGuildText:SetPoint("CENTER", 0, 1)
ChannelGuildText:SetTextColor(64/255, 255/255, 64/255)

function ChannelGuild_OnClick()
    ChatFrame_OpenChat("/g ", chatFrame)
end

-- "官员(/o)" --
local ChannelOfficer = CreateFrame("Button", "ChannelOfficer", UIParent)
ChannelOfficer:SetWidth(20) 
ChannelOfficer:SetHeight(20) 
ChannelOfficer:SetPoint("LEFT",ChannelGuild,"RIGHT",1,0) 
ChannelOfficer:RegisterForClicks("LeftButtonUp")
ChannelOfficer:SetScript("OnClick", function() ChannelOfficer_OnClick() end)
ChannelOfficer:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("官员")
	GameTooltip:Show()
end)
ChannelOfficer:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelOfficer.t = ChannelOfficer:CreateTexture()
ChannelOfficer.t:SetAllPoints()
ChannelOfficerText = ChannelOfficer:CreateFontString("ChannelOfficerText", "OVERLAY")
ChannelOfficerText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelOfficerText:SetJustifyH("CENTER")
ChannelOfficerText:SetWidth(25)
ChannelOfficerText:SetHeight(25)
ChannelOfficerText:SetText("官")
ChannelOfficerText:SetPoint("CENTER", 0, 1)
ChannelOfficerText:SetTextColor(64/255, 255/255, 64/255)

function ChannelOfficer_OnClick()
    ChatFrame_OpenChat("/o ", chatFrame)
end

-- "团队(/raid)" --
local ChannelRaid = CreateFrame("Button", "ChannelRaid", UIParent)
ChannelRaid:SetWidth(20) 
ChannelRaid:SetHeight(20) 
ChannelRaid:SetPoint("LEFT",ChannelOfficer,"RIGHT",1,0) 
ChannelRaid:RegisterForClicks("LeftButtonUp")
ChannelRaid:SetScript("OnClick", function() ChannelRaid_OnClick() end)
ChannelRaid:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("团队")
	GameTooltip:Show()
end)
ChannelRaid:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelRaid.t = ChannelRaid:CreateTexture()
ChannelRaid.t:SetAllPoints()
ChannelRaidText = ChannelRaid:CreateFontString("ChannelRaidText", "OVERLAY")
ChannelRaidText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelRaidText:SetJustifyH("CENTER")
ChannelRaidText:SetWidth(25)
ChannelRaidText:SetHeight(25)
ChannelRaidText:SetText("团")
ChannelRaidText:SetPoint("CENTER", 0, 1)
ChannelRaidText:SetTextColor(255/255, 127/255, 0)

function ChannelRaid_OnClick()
    ChatFrame_OpenChat("/raid ", chatFrame)
end

-- "团队通知(/rw)" --
local ChannelRaidWarns = CreateFrame("Button", "ChannelRaidWarns", UIParent)
ChannelRaidWarns:SetWidth(20) 
ChannelRaidWarns:SetHeight(20) 
ChannelRaidWarns:SetPoint("LEFT",ChannelRaid,"RIGHT",1,0) 
ChannelRaidWarns:RegisterForClicks("LeftButtonUp")
ChannelRaidWarns:SetScript("OnClick", function() ChannelRaidWarns_OnClick() end)
ChannelRaidWarns:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("团队通知")
	GameTooltip:Show()
end)
ChannelRaidWarns:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelRaidWarns.t = ChannelRaidWarns:CreateTexture()
ChannelRaidWarns.t:SetAllPoints()
ChannelRaidWarnsText = ChannelRaidWarns:CreateFontString("ChannelRaidWarnsText", "OVERLAY")
ChannelRaidWarnsText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelRaidWarnsText:SetJustifyH("CENTER")
ChannelRaidWarnsText:SetWidth(25)
ChannelRaidWarnsText:SetHeight(25)
ChannelRaidWarnsText:SetText("告")
ChannelRaidWarnsText:SetPoint("CENTER", 0, 1)
ChannelRaidWarnsText:SetTextColor(1, .8, .6) 

function ChannelRaidWarns_OnClick()
    ChatFrame_OpenChat("/rw ", chatFrame)
end

-- "战场(/bg)" --
local battlefield = CreateFrame("Button", "battlefield", UIParent)
battlefield:SetWidth(20) 
battlefield:SetHeight(20) 
battlefield:SetPoint("LEFT",ChannelRaidWarns,"RIGHT",1,0) 
battlefield:RegisterForClicks("LeftButtonUp")
battlefield:SetScript("OnClick", function() battlefield_OnClick() end)
battlefield:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("战场频道")
	GameTooltip:Show()
end)
battlefield:SetScript("OnLeave", function() GameTooltip:Hide() end)
battlefield.t = battlefield:CreateTexture()
battlefield.t:SetAllPoints()
battlefieldText = battlefield:CreateFontString("battlefieldText", "OVERLAY")
battlefieldText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
battlefieldText:SetJustifyH("CENTER")
battlefieldText:SetWidth(25)
battlefieldText:SetHeight(25)
battlefieldText:SetText("战")
battlefieldText:SetPoint("CENTER", 0, 1)
battlefieldText:SetTextColor(255/255, 127/255, 0) 

function battlefield_OnClick()
    ChatFrame_OpenChat("/bg ", chatFrame)
end

-- "综合(/4)" --
local Channelzonghe = CreateFrame("Button", "Channelzonghe", UIParent)
Channelzonghe:SetWidth(20) 
Channelzonghe:SetHeight(20) 
Channelzonghe:SetPoint("LEFT",battlefield,"RIGHT",1,0) 
Channelzonghe:RegisterForClicks("LeftButtonUp")
Channelzonghe:SetScript("OnClick", function() Channelzonghe_OnClick() end)
Channelzonghe:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("综合")
	GameTooltip:Show()
end)
Channelzonghe:SetScript("OnLeave", function() GameTooltip:Hide() end)
Channelzonghe.t = Channelzonghe:CreateTexture()
Channelzonghe.t:SetAllPoints()
ChannelzongheText = Channelzonghe:CreateFontString("ChannelzongheText", "OVERLAY")
ChannelzongheText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelzongheText:SetJustifyH("CENTER")
ChannelzongheText:SetWidth(25)
ChannelzongheText:SetHeight(25)
ChannelzongheText:SetText("综")
ChannelzongheText:SetPoint("CENTER", 0, 1)
ChannelzongheText:SetTextColor(1, .6, .5) 

function Channelzonghe_OnClick()
    ChatFrame_OpenChat("/4 ", chatFrame)
end

-- "本地(/2)" --
local Channelbendi = CreateFrame("Button", "Channelbendi", UIParent)
Channelbendi:SetWidth(20) 
Channelbendi:SetHeight(20) 
Channelbendi:SetPoint("LEFT",Channelzonghe,"RIGHT",1,0) 
Channelbendi:RegisterForClicks("LeftButtonUp")
Channelbendi:SetScript("OnClick", function() Channelbendi_OnClick() end)
Channelbendi:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("中文频道")
	GameTooltip:Show()
end)
Channelbendi:SetScript("OnLeave", function() GameTooltip:Hide() end)
Channelbendi.t = Channelbendi:CreateTexture()
Channelbendi.t:SetAllPoints()
ChannelbendiText = Channelbendi:CreateFontString("ChannelbendiText", "OVERLAY")
ChannelbendiText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelbendiText:SetJustifyH("CENTER")
ChannelbendiText:SetWidth(25)
ChannelbendiText:SetHeight(25)
ChannelbendiText:SetText("中")
ChannelbendiText:SetPoint("CENTER", 0, 1)
ChannelbendiText:SetTextColor(1, .6, .6) 

function Channelbendi_OnClick()
    ChatFrame_OpenChat("/2 ", chatFrame)
end

-- "世界频道" --
local ChannelWorld = CreateFrame("Button", "ChannelWorld", UIParent)
ChannelWorld:SetWidth(20) 
ChannelWorld:SetHeight(20) 
ChannelWorld:SetPoint("LEFT",Channelbendi,"RIGHT",1,0) 
ChannelWorld:RegisterForClicks("LeftButtonUp")
ChannelWorld:SetScript("OnClick", function() ChannelWorld_OnClick() end)
ChannelWorld:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("世界频道")
	GameTooltip:Show()
end)
ChannelWorld:SetScript("OnLeave", function() GameTooltip:Hide() end)
ChannelWorld.t = ChannelWorld:CreateTexture()
ChannelWorld.t:SetAllPoints()
ChannelWorldText = ChannelWorld:CreateFontString("ChannelWorldText", "OVERLAY")
ChannelWorldText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
ChannelWorldText:SetJustifyH("CENTER")
ChannelWorldText:SetWidth(25)
ChannelWorldText:SetHeight(25)
ChannelWorldText:SetText("世")
ChannelWorldText:SetPoint("CENTER", 0, 1)
ChannelWorldText:SetTextColor(1, .8, .6) 

function ChannelWorld_OnClick()
	for k, v in pairs({GetChannelList()}) do
		if not string.find(v, Getchannel_name()) then
			JoinChannelByName(Getchannel_name(), nil, 1)
		else
			for i=0, 10 do
				local id, name = GetChannelName(i);
				if name == Getchannel_name() then
					ChatFrame_OpenChat("/"..id.." ", chatFrame)
				end
			end	
		end
	end
end

-- Roll --
local roll = CreateFrame("Button", "rollMacro", UIParent)
roll:SetWidth(20)
roll:SetHeight(20)
roll:SetPoint("LEFT",ChannelWorld,"RIGHT",2,0)
roll:RegisterForClicks("LeftButtonUp")
roll:SetScript("OnClick", function() ChannelRoll_OnClick() end)
roll:SetScript("OnEnter", function() 
	GameTooltip:SetOwner(this, "ANCHOR_TOP", 0, 6)
	GameTooltip:AddLine("Roll")
	GameTooltip:Show()
end)
roll:SetScript("OnLeave", function() GameTooltip:Hide() end)
roll.t = roll:CreateTexture()
roll.t:SetAllPoints()
roll.t:SetWidth(25)
roll.t:SetHeight(25)
roll.t:SetTexture("Interface\\Buttons\\UI-GroupLoot-Dice-Up")

function ChannelRoll_OnClick()
	DEFAULT_CHAT_FRAME.editBox:SetText("/roll")
	ChatEdit_SendText(DEFAULT_CHAT_FRAME.editBox,0)	
end