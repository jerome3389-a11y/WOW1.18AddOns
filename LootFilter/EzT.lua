local EzTFrame = CreateFrame("Frame")
EzTFrame:RegisterEvent("PLAYER_LOGIN")
EzTFrame:RegisterEvent("START_LOOT_ROLL")	
EzTFrame:RegisterEvent("CONFIRM_LOOT_ROLL")
EzTFrame:RegisterEvent("LOOT_BIND_CONFIRM") 
EzTFrame:RegisterEvent("LOOT_CLOSED");
EzTFrame:RegisterEvent("MAIL_CLOSED");
EzTFrame:RegisterEvent("TRADE_CLOSED");
EzTFrame:RegisterEvent("BANKFRAME_CLOSED");
EzTFrame:RegisterEvent("BAG_UPDATE");

EzTCONFIG = { -- 设定配置选项
	GreenRoll = nil,
	BlueRoll = nil,
	EpicRoll = nil,
	SDRoll = nil,
	QLRoll = nil,
	ZGRoll = nil,
	BURoll = nil,
	PIRoll = nil,
	SURoll = nil,
	BARoll = nil,
	CZRoll = nil,
	OpenClam = nil,
	Passpopup = nil,
}

--[[====================================================================================================]]--
local EzTUIObjects = {} -- 和读取配置有关
local EzTUIStrings = { -- 设定列表名称
	[0] = "放弃|CFF00CCCC[自动]",
	[1] = "需求|CFF00CCCC[自动]",
	[2] = "贪婪|CFF00CCCC[自动]",	
--[[====================================================================================================]]--
	[10] = "放弃|CFF00CCCC[自动]",
	[11] = "需求|CFF00CCCC[自动]",
	[12] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[20] = "放弃|CFF00CCCC[自动]",
	[21] = "需求|CFF00CCCC[自动]",
	[22] = "贪婪|CFF00CCCC[自动]",	
--[[====================================================================================================]]--
	[30] = "放弃|CFF00CCCC[自动]",
	[31] = "需求|CFF00CCCC[自动]",
	[32] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[50] = "放弃|CFF00CCCC[自动]",
	[51] = "需求|CFF00CCCC[自动]",
	[52] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[60] = "放弃|CFF00CCCC[自动]",
	[61] = "需求|CFF00CCCC[自动]",
	[62] = "贪婪|CFF00CCCC[自动]",
	
--[[====================================================================================================]]--
	[70] = "放弃|CFF00CCCC[自动]",
	[71] = "需求|CFF00CCCC[自动]",
	[72] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[80] = "放弃|CFF00CCCC[自动]",
	[81] = "需求|CFF00CCCC[自动]",
	[82] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[90] = "放弃|CFF00CCCC[自动]",
	[91] = "需求|CFF00CCCC[自动]",
	[92] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[100] = "放弃|CFF00CCCC[自动]",
	[101] = "需求|CFF00CCCC[自动]",
	[102] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[110] = "放弃|CFF00CCCC[自动]",
	[111] = "需求|CFF00CCCC[自动]",
	[112] = "贪婪|CFF00CCCC[自动]",
--[[====================================================================================================]]--
	[40] = "关闭|CFF00CCCC[手动]",
	[41] = "队伍/团队生效|CFF00CCCC[自动]",
	[42] = "队伍/团队不生效|CFF00CCCC[自动]",
-- --[[====================================================================================================]]--
	[45] = "开贝壳、手提箱",

}
--[[====================================================================================================]]--
function EzTGetOption(num) -- 读取列表设置
	local labelString = getglobal(this:GetName().."Text") -- 读取列表设置
	local label = EzTUIStrings[num] or ""
	EzTUIObjects[num] = this
	if num == 00 and EzTCONFIG.GreenRoll == 0 -- 如果选择1 配置也为"放弃"
	or num == 01 and EzTCONFIG.GreenRoll == 1
	or num == 02 and EzTCONFIG.GreenRoll == 2
	
	or num == 10 and EzTCONFIG.BlueRoll == 0	
	or num == 11 and EzTCONFIG.BlueRoll == 1	
	or num == 12 and EzTCONFIG.BlueRoll == 2
	
	or num == 50 and EzTCONFIG.EpicRoll == 0	
	or num == 51 and EzTCONFIG.EpicRoll == 1	
	or num == 52 and EzTCONFIG.EpicRoll == 2
	
	or num == 60 and EzTCONFIG.SDRoll == 0	
	or num == 61 and EzTCONFIG.SDRoll == 1	
	or num == 62 and EzTCONFIG.SDRoll == 2
	
	or num == 70 and EzTCONFIG.BURoll == 0	
	or num == 71 and EzTCONFIG.BURoll == 1	
	or num == 72 and EzTCONFIG.BURoll == 2
	
	or num == 80 and EzTCONFIG.PIRoll == 0	
	or num == 81 and EzTCONFIG.PIRoll == 1	
	or num == 82 and EzTCONFIG.PIRoll == 2	
	
	or num == 90 and EzTCONFIG.SURoll == 0	
	or num == 91 and EzTCONFIG.SURoll == 1	
	or num == 92 and EzTCONFIG.SURoll == 2
	
	or num == 100 and EzTCONFIG.BARoll == 0	
	or num == 101 and EzTCONFIG.BARoll == 1	
	or num == 102 and EzTCONFIG.BARoll == 2
	
	or num == 110 and EzTCONFIG.CZRoll == 0	
	or num == 111 and EzTCONFIG.CZRoll == 1	
	or num == 112 and EzTCONFIG.CZRoll == 2
	
	or num == 20 and EzTCONFIG.QLRoll == 0
	or num == 21 and EzTCONFIG.QLRoll == 1	
	or num == 22 and EzTCONFIG.QLRoll == 2
	
	or num == 30 and EzTCONFIG.ZGRoll == 0
	or num == 31 and EzTCONFIG.ZGRoll == 1	
	or num == 32 and EzTCONFIG.ZGRoll == 2
	
	or num == 40 and EzTCONFIG.Passpopup == 0
	or num == 41 and EzTCONFIG.Passpopup == 1
	or num == 42 and EzTCONFIG.Passpopup == 2
	
	or num == 45 and EzTCONFIG.OpenClam == 0 then
		this:SetChecked(true) -- 那么设置选项为已选
	else
		this:SetChecked(nil) -- 否则为空
	end
	labelString:SetText(label)
end

--[[====================================================================================================]]--

function EzTSetOption(num) -- 设置列表选项触发
	local checked = this:GetChecked() -- 定义选项
	if num == 00 then -- 如果选择1
		EzTCONFIG.GreenRoll = 0 -- 那么等于放弃
		if not checked then EzTCONFIG.GreenRoll = nil end -- 如果选项为空 那么等于手动
		EzTUIObjects[01]:SetChecked(nil) -- 需求为空
		EzTUIObjects[02]:SetChecked(nil) -- 贪婪为空
	elseif num == 01 then
		EzTCONFIG.GreenRoll = 1
		if not checked then EzTCONFIG.GreenRoll = nil end
		EzTUIObjects[00]:SetChecked(nil)
		EzTUIObjects[02]:SetChecked(nil)
	elseif num == 02 then
		EzTCONFIG.GreenRoll = 2
		if not checked then EzTCONFIG.GreenRoll = nil end
		EzTUIObjects[00]:SetChecked(nil)
		EzTUIObjects[01]:SetChecked(nil)
		
	elseif num == 10 then
		EzTCONFIG.BlueRoll = 0
		if not checked then EzTCONFIG.BlueRoll = nil end
		EzTUIObjects[11]:SetChecked(nil)
		EzTUIObjects[12]:SetChecked(nil)
	elseif num == 11 then
		EzTCONFIG.BlueRoll = 1
		if not checked then EzTCONFIG.BlueRoll = nil end
		EzTUIObjects[10]:SetChecked(nil)
		EzTUIObjects[12]:SetChecked(nil)
	elseif num == 12 then
		EzTCONFIG.BlueRoll = 2
		if not checked then EzTCONFIG.BlueRoll = nil end
		EzTUIObjects[10]:SetChecked(nil)
		EzTUIObjects[11]:SetChecked(nil)

	elseif num == 50 then
		EzTCONFIG.EpicRoll = 0
		if not checked then EzTCONFIG.EpicRoll = nil end
		EzTUIObjects[51]:SetChecked(nil)
		EzTUIObjects[52]:SetChecked(nil)
	elseif num == 51 then
		EzTCONFIG.EpicRoll = 1
		if not checked then EzTCONFIG.EpicRoll = nil end
		EzTUIObjects[50]:SetChecked(nil)
		EzTUIObjects[52]:SetChecked(nil)
	elseif num == 52 then
		EzTCONFIG.EpicRoll = 2
		if not checked then EzTCONFIG.EpicRoll = nil end
		EzTUIObjects[50]:SetChecked(nil)
		EzTUIObjects[51]:SetChecked(nil)

	elseif num == 60 then
		EzTCONFIG.SDRoll = 0
		if not checked then EzTCONFIG.SDRoll = nil end
		EzTUIObjects[61]:SetChecked(nil)
		EzTUIObjects[62]:SetChecked(nil)
	elseif num == 61 then
		EzTCONFIG.SDRoll = 1
		if not checked then EzTCONFIG.SDRoll = nil end
		EzTUIObjects[60]:SetChecked(nil)
		EzTUIObjects[62]:SetChecked(nil)
	elseif num == 62 then
		EzTCONFIG.SDRoll = 2
		if not checked then EzTCONFIG.SDRoll = nil end
		EzTUIObjects[60]:SetChecked(nil)
		EzTUIObjects[61]:SetChecked(nil)

	elseif num == 70 then
		EzTCONFIG.BURoll = 0
		if not checked then EzTCONFIG.BURoll = nil end
		EzTUIObjects[71]:SetChecked(nil)
		EzTUIObjects[72]:SetChecked(nil)
	elseif num == 71 then
		EzTCONFIG.BURoll = 1
		if not checked then EzTCONFIG.BURoll = nil end
		EzTUIObjects[70]:SetChecked(nil)
		EzTUIObjects[72]:SetChecked(nil)
	elseif num == 72 then
		EzTCONFIG.BURoll = 2
		if not checked then EzTCONFIG.BURoll = nil end
		EzTUIObjects[70]:SetChecked(nil)
		EzTUIObjects[71]:SetChecked(nil)

	elseif num == 80 then
		EzTCONFIG.PIRoll = 0
		if not checked then EzTCONFIG.PIRoll = nil end
		EzTUIObjects[81]:SetChecked(nil)
		EzTUIObjects[82]:SetChecked(nil)
	elseif num == 81 then
		EzTCONFIG.PIRoll = 1
		if not checked then EzTCONFIG.PIRoll = nil end
		EzTUIObjects[80]:SetChecked(nil)
		EzTUIObjects[82]:SetChecked(nil)
	elseif num == 82 then
		EzTCONFIG.PIRoll = 2
		if not checked then EzTCONFIG.PIRoll = nil end
		EzTUIObjects[80]:SetChecked(nil)
		EzTUIObjects[81]:SetChecked(nil)

	elseif num == 90 then
		EzTCONFIG.SURoll = 0
		if not checked then EzTCONFIG.SURoll = nil end
		EzTUIObjects[91]:SetChecked(nil)
		EzTUIObjects[92]:SetChecked(nil)
	elseif num == 91 then
		EzTCONFIG.SURoll = 1
		if not checked then EzTCONFIG.SURoll = nil end
		EzTUIObjects[90]:SetChecked(nil)
		EzTUIObjects[92]:SetChecked(nil)
	elseif num == 92 then
		EzTCONFIG.SURoll = 2
		if not checked then EzTCONFIG.SURoll = nil end
		EzTUIObjects[90]:SetChecked(nil)
		EzTUIObjects[91]:SetChecked(nil)

	elseif num == 100 then
		EzTCONFIG.BARoll = 0
		if not checked then EzTCONFIG.BARoll = nil end
		EzTUIObjects[101]:SetChecked(nil)
		EzTUIObjects[102]:SetChecked(nil)
	elseif num == 101 then
		EzTCONFIG.BARoll = 1
		if not checked then EzTCONFIG.BARoll = nil end
		EzTUIObjects[100]:SetChecked(nil)
		EzTUIObjects[102]:SetChecked(nil)
	elseif num == 102 then
		EzTCONFIG.BARoll = 2
		if not checked then EzTCONFIG.BARoll = nil end
		EzTUIObjects[100]:SetChecked(nil)
		EzTUIObjects[101]:SetChecked(nil)

	elseif num == 110 then
		EzTCONFIG.CZRoll = 0
		if not checked then EzTCONFIG.CZRoll = nil end
		EzTUIObjects[111]:SetChecked(nil)
		EzTUIObjects[112]:SetChecked(nil)
	elseif num == 111 then
		EzTCONFIG.CZRoll = 1
		if not checked then EzTCONFIG.CZRoll = nil end
		EzTUIObjects[110]:SetChecked(nil)
		EzTUIObjects[112]:SetChecked(nil)
	elseif num == 112 then
		EzTCONFIG.CZRoll = 2
		if not checked then EzTCONFIG.CZRoll = nil end
		EzTUIObjects[110]:SetChecked(nil)
		EzTUIObjects[111]:SetChecked(nil)

	elseif num == 20 then
		EzTCONFIG.QLRoll = 0
		if not checked then EzTCONFIG.QLRoll = nil end
		EzTUIObjects[21]:SetChecked(nil)
		EzTUIObjects[22]:SetChecked(nil)
	elseif num == 21 then
		EzTCONFIG.QLRoll= 1
		if not checked then EzTCONFIG.QLRoll = nil end
		EzTUIObjects[20]:SetChecked(nil)
		EzTUIObjects[22]:SetChecked(nil)
	elseif num == 22 then
		EzTCONFIG.QLRoll = 2
		if not checked then EzTCONFIG.QLRoll = nil end
		EzTUIObjects[20]:SetChecked(nil)
		EzTUIObjects[21]:SetChecked(nil)
		
	elseif num == 30 then
		EzTCONFIG.ZGRoll = 0
		if not checked then EzTCONFIG.ZGRoll = nil end
		EzTUIObjects[31]:SetChecked(nil)
		EzTUIObjects[32]:SetChecked(nil)
	elseif num == 31 then
		EzTCONFIG.ZGRoll= 1
		if not checked then EzTCONFIG.ZGRoll = nil end
		EzTUIObjects[30]:SetChecked(nil)
		EzTUIObjects[32]:SetChecked(nil)
	elseif num == 32 then
		EzTCONFIG.ZGRoll = 2
		if not checked then EzTCONFIG.ZGRoll = nil end
		EzTUIObjects[30]:SetChecked(nil)
		EzTUIObjects[31]:SetChecked(nil)
		
	elseif num == 40 then
		EzTCONFIG.Passpopup = 0
		if not checked then EzTCONFIG.Passpopup = nil end
		EzTUIObjects[41]:SetChecked(nil)
		EzTUIObjects[42]:SetChecked(nil)
	elseif num == 41 then
		EzTCONFIG.Passpopup= 1
		if not checked then EzTCONFIG.Passpopup = nil end
		EzTUIObjects[40]:SetChecked(nil)
		EzTUIObjects[42]:SetChecked(nil)
	elseif num == 42 then
		EzTCONFIG.Passpopup = 2
		if not checked then EzTCONFIG.Passpopup = nil end
		EzTUIObjects[40]:SetChecked(nil)
		EzTUIObjects[41]:SetChecked(nil)
		
		
	elseif num == 45 then
		EzTCONFIG.OpenClam = 0
		if not checked then EzTCONFIG.OpenClam = nil end

	end
end

local function GreenRoll(id, quality)
	if EzTCONFIG.GreenRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.GreenRoll)
	end
end

local function BlueRoll(id, quality)
	if EzTCONFIG.BlueRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.BlueRoll)
	end
end

local function EpicRoll(id, quality)
	if EzTCONFIG.EpicRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.EpicRoll)
	end
end

local function SDRoll(id, quality)
	if EzTCONFIG.SDRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.SDRoll)
	end
end


local function ZGRoll(id, quality)
	if EzTCONFIG.ZGRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.ZGRoll)
	end
end

local function QLRoll(id, quality)
	if EzTCONFIG.QLRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.QLRoll)
	end
end


local function BURoll(id, quality)
	if EzTCONFIG.BURoll ~= nil then
		RollOnLoot(id, EzTCONFIG.BURoll)
	end
end

local function PIRoll(id, quality)
	if EzTCONFIG.PIRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.PIRoll)
	end
end

local function SURoll(id, quality)
	if EzTCONFIG.SURoll ~= nil then
		RollOnLoot(id, EzTCONFIG.SURoll)
	end
end

local function BARoll(id, quality)
	if EzTCONFIG.BARoll ~= nil then
		RollOnLoot(id, EzTCONFIG.BARoll)
	end
end

local function CZRoll(id, quality)
	if EzTCONFIG.CZRoll ~= nil then
		RollOnLoot(id, EzTCONFIG.CZRoll)
	end
end


--自动开贝壳
local auto_clams  = {
	5523,  -- Small Barnacled Clam
	5524,  -- Thick-shelled Clam
	7973,  -- Big-mouth Clam
	15874,  -- Soft-shelled Clam
	9276,  -- Pirate's Footlocker (LibItem-enUS-1.0.lua:5330 核实，海盗的手提箱)
}

-- 拾取分类改按物品 ID（LibItem-enUS-1.0.lua 核实），ID 拿不到时才用名字子串回退（覆盖无链接的 Turtle 自定义物品）：
-- 中文子串只对中文客户端有效，且“硬币”会误伤其它硬币（如 50015 Bloody Coin）；ID 与语言无关
local EzT_ZGTokenIDs = {}
for _, tokenID in ipairs({ 19698, 19699, 19700, 19701, 19702, 19703, 19704, 19705, 19706, -- 祖格硬币 9 种
	19707, 19708, 19709, 19710, 19711, 19712, 19713, 19714, 19715 }) do -- 哈卡莱宝石 9 种
	EzT_ZGTokenIDs[tokenID] = true
end
local EzT_AQTokenIDs = {}
for _, tokenID in ipairs({ 20858, 20859, 20860, 20861, 20862, 20863, 20864, 20865, -- 安其拉甲虫 8 种
	20874, 20875, 20876, 20877, 20878, 20879, 20881, 20882 }) do -- 安其拉塑像 8 种（20880 是金币令牌，不是塑像）
	EzT_AQTokenIDs[tokenID] = true
end
local EzT_ResonatingCrystalIDs = { [21176] = true, [21218] = true, [21321] = true, [21323] = true, [21324] = true } -- 共鸣水晶 5 种
local EzT_ScrapIDs = { [22376] = "BU", [22373] = "PI", [22374] = "SU", [22375] = "BA" } -- 布/皮/锁/板甲碎片
local EzT_AtieshSplinterID = 22726 -- 埃提耶什的碎片

-- 取本次拾取物品的 ID：GetLootRollItemLink 在 1.12 已有（AtlasLoot/Core/Tooltip.lua:180 等在用），拿不到链接时返回 nil 走名字回退
local function EzTGetRollItemID(rollID)
	if GetLootRollItemLink then
		local link = GetLootRollItemLink(rollID)
		if link then
			local _, _, itemID = string.find(link, "item:(%d+)")
			if itemID then return tonumber(itemID) end
		end
	end
	return nil
end
	
function ForbiddenFrame()
	local auctionframe = false;
	if (AuctionFrame and AuctionFrame:IsVisible()) then
		auctionframe = true
	end
	if (LootFrame:IsVisible() or
	    TradeFrame:IsVisible() or
	    BankFrame:IsVisible() or
	    MailFrame:IsVisible() or
	    auctionframe or
	MerchantFrame:IsVisible()) then
	return true
else
	return false
	end
end

function ExtractLinkID(link)
	-- 不用 select()：Lua 5.0 原生没有 select，它是 !Libs 的垫片（!MyLib/api/luaAPI.lua:35），本插件不依赖 !Libs
	local _, _, id = string.find(link, "Hitem:(.+):%d+:%d+:%d+%\124")
	return tonumber(id)
end

function IsClam(link)
	-- Perf: plain find beats ExtractLinkID's pattern find with captures
	-- (5x per link, once per clam ID). "Hitem:<id>:" matches the id once
	-- per link; the trailing colon keeps 5523 from matching 55230.
	local index
	for index = 1, table.getn(auto_clams) do
		if string.find(link, "Hitem:"..auto_clams[index]..":", 1, true) then
			return true
		end
	end
	return false
end
		
function CanClam(bag, slot)
	EzTGTP_GameTooltip:SetBagItem(bag, slot)
	local text2 = EzTGTP_GameTooltipTextLeft2:GetText()
	if (text2 and text2 == ITEM_OPENABLE) then
		return true
	else
		return false
	end
end




local function EzTOnEvent()
	--创建选择框
	if event == "PLAYER_LOGIN" then
		EzTCreateCheckBoxGroup()
		EzTGTP_GameTooltip = CreateFrame("GameTooltip", "EzTGTP_GameTooltip", UIParent, "GameTooltipTemplate")
		EzTGTP_GameTooltip:SetOwner(EzTFrame, "ANCHOR_NONE")
	end

	--各装备的拾取
	if event == "START_LOOT_ROLL" then
		for i=1, NUM_GROUP_LOOT_FRAMES do
			local Frame
			if IsAddOnLoaded'SmallerRollFrames' then
				Frame = getglobal("SmallGroupLootFrame"..i)
			else
				Frame = getglobal("GroupLootFrame"..i)
			end
			if Frame and Frame:IsVisible() then
				local id = Frame.rollID
				local _, name, _, quality = GetLootRollItemInfo(id)
				name = name or ""
				-- 先按物品 ID 分类（与语言无关）；ID 已知时以 ID 表为准，名字子串不再参与（否则“硬币”仍会误伤 Bloody Coin 等已知 ID 的物品）；只有 ID 拿不到时才用名字子串回退
				-- 注意：不用 arg1（那是最新一次拾取的 rollID，多窗口同时开时会给旧窗口错投）；用本窗口的 Frame.rollID
				local itemID = EzTGetRollItemID(id)
				if (itemID and EzT_ZGTokenIDs[itemID]) or (not itemID and string.find(name ,"哈卡莱宝石")) or (not itemID and string.find(name ,"硬币")) then
					ZGRoll(id, quality)
				elseif (itemID and EzT_AQTokenIDs[itemID]) or (not itemID and string.find(name, "雕像")) or (not itemID and string.find(name, "甲虫"))  or (not itemID and string.find(name, "塑像")) then
					QLRoll(id, quality)
				elseif (itemID and EzT_ResonatingCrystalIDs[itemID]) or (not itemID and string.find(name, "共鸣水晶")) then
					SDRoll(id, quality)
					
				elseif (itemID and EzT_ScrapIDs[itemID] == "BU") or (not itemID and string.find(name, "布衣碎片")) then
					BURoll(id, quality)
					
				elseif (itemID and EzT_ScrapIDs[itemID] == "PI") or (not itemID and string.find(name, "皮甲碎片")) then
					PIRoll(id, quality)	
					
				elseif (itemID and EzT_ScrapIDs[itemID] == "SU") or (not itemID and string.find(name, "锁甲碎片")) then
					SURoll(id, quality)

				elseif (itemID and EzT_ScrapIDs[itemID] == "BA") or (not itemID and string.find(name, "板甲碎片")) then
					BARoll(id, quality)	
					
				elseif (itemID and itemID == EzT_AtieshSplinterID) or (not itemID and string.find(name, "埃提耶什的碎片")) then
					CZRoll(id, quality)
					
				elseif quality == 2 and EzTCONFIG.GreenRoll ~= nil then
					GreenRoll(id, quality)
				elseif quality == 3 and EzTCONFIG.BlueRoll ~= nil then
					BlueRoll(id, quality)
				elseif quality == 4 and EzTCONFIG.EpicRoll ~= nil then
					EpicRoll(id, quality)

				end
			end
		end
	end

	--忽略绑定确认（Passpopup == 0 为手动，不做任何事）
	if EzTCONFIG.Passpopup == 1 then
		if event == "CONFIRM_LOOT_ROLL" or event == "LOOT_BIND_CONFIRM" then
			QueueFunction(AutoConfirmLoot, arg1)
		end
	elseif EzTCONFIG.Passpopup == 2 then
		if GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0 then
			if event == "CONFIRM_LOOT_ROLL" or event == "LOOT_BIND_CONFIRM" then
				QueueFunction(AutoConfirmLoot, arg1)
			end
		end

	end
	
	--自动开贝壳
	if EzTCONFIG.OpenClam == 0 then
		if event == "LOOT_CLOSED" or event == "MAIL_CLOSED" or event == "TRADE_CLOSED" or event == "BANKFRAME_CLOSED" or event == "BAG_UPDATE" then
			if (not ForbiddenFrame()) then
				-- Perf: BAG_UPDATE carries the changed bag in arg1; scan
				-- only that bag instead of all five (the event fires in
				-- bursts while looting). Close events have no arg1 and
				-- keep the full scan, so a clam in any bag is still
				-- opened when loot/mail/trade/bank closes.
				local firstBag, lastBag = 0, 4
				if event == "BAG_UPDATE" and arg1 and arg1 >= 0 and arg1 <= 4 then
					firstBag, lastBag = arg1, arg1
				end
				local bag, slot
				for bag = firstBag, lastBag do
					for slot = 1, GetContainerNumSlots(bag) do
						local link = GetContainerItemLink(bag, slot)
						if (link and IsClam(link) and CanClam(bag, slot)) then
							UseContainerItem(bag, slot)
						end
					end
				end
			end
		end
	end	
	
end

function AutoConfirmLoot(arg1)
	for i = 1, STATICPOPUP_NUMDIALOGS do local f = getglobal("StaticPopup" .. i) 
		if f:IsShown() and 
		f.which ~= "CAMP" and 
		f.which ~= "ADD_FRIEND" and 
		f.which ~= "ADD_GUILDMEMBER" and 
		f.which ~= "ADD_RAIDMEMBER" and 
		f.which ~= "DELETE_ITEM" and 
		f.which ~= "DELETE_GOOD_ITEM" and 
		f.which ~= "REPLACE_ENCHANT" and 
		f.which ~= "GOSSIP_ENTER_CODE" and 
		f.which ~= "PARTY_INVITE" then
		getglobal("StaticPopup" .. i .. "Button1"):Click()
		end
	end
end


EzTFrame:SetScript("OnEvent", EzTOnEvent)
