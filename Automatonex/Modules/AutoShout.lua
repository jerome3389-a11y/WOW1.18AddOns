assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_AutoShout")
local timer = nil
local playerName = UnitName("player")  -- 获取当前角色名

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
	["AutoShout"] = "自动喊话",
	["Automatically send messages to specified channel at intervals"] = "按指定间隔自动向指定频道发送消息",
	["Message"] = "消息内容",
	["Set the message to be sent"] = "设置要发送的消息内容",
	["Interval"] = "间隔时间(秒)",
	["Set the interval between messages (in seconds)"] = "设置消息发送间隔时间(秒)",
	["In Combat"] = "战斗中启用",
	["Allow sending while in combat"] = "允许在战斗中继续发送消息",
	["Channel"] = "目标频道",
	["Select the channel to send messages"] = "选择发送消息的目标频道",
	["Yell"] = "喊话频道",
	["Say"] = "说",
	["Party"] = "队伍",
	["Guild"] = "公会",
	["World"] = "世界频道",
	["Container ID"] = "容器ID",
	["Set the container ID where the item is located (backpack is usually 0)"] = "设置物品所在的容器ID（默认背包为0）",
	["Item Slot"] = "物品槽位",
	["Set the slot number of the item (starts from 1)"] = "设置物品所在的槽位（从1开始）",
	["Item List"] = "物品列表",
	["Configure up to 5 items to include in messages"] = "配置最多5个要包含在消息中的物品",
} end)

L:RegisterTranslations("zhCN", function() return {
	["AutoShout"] = "自动喊话",
	["Automatically send messages to specified channel at intervals"] = "按指定间隔自动向指定频道发送消息",
	["Message"] = "消息内容",
	["Set the message to be sent"] = "设置要发送的消息内容，{item1}{item2}为物品链接格式",
	["Interval"] = "间隔时间(秒)",
	["Set the interval between messages (in seconds)"] = "设置消息发送间隔时间(秒)",
	["In Combat"] = "战斗中启用",
	["Allow sending while in combat"] = "允许在战斗中继续发送消息",
	["Channel"] = "目标频道",
	["Select the channel to send messages"] = "选择发送消息的目标频道",
	["Yell"] = "喊话频道",
	["Say"] = "说",
	["Party"] = "队伍",
	["Guild"] = "公会",
	["World"] = "世界频道",
	["Container ID"] = "容器ID",
	["Set the container ID where the item is located (backpack is usually 0)"] = "设置物品所在的容器ID（默认背包为0）",
	["Item Slot"] = "物品槽位",
	["Set the slot number of the item (starts from 1)"] = "设置物品所在的槽位（从1开始）",
	["Item List"] = "物品列表",
	["Configure up to 5 items to include in messages"] = "配置最多5个要包含在消息中的物品",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_AutoShout = Automaton:NewModule("AutoShout")
Automaton_AutoShout.modulename = L["AutoShout"]
Automaton_AutoShout.moduledesc = L["Automatically send messages to specified channel at intervals"]
Automaton_AutoShout.options = {
	message = {
		type = "text",
		name = L["Message"],
		desc = L["Set the message to be sent"],
		order = 1,
		get = function() 
			-- 优先获取角色专属配置，无则使用默认配置
			return Automaton_AutoShout.db.profile.messages[playerName] or 
			       Automaton_AutoShout.db.profile.messages.default 
		end,
		set = function(v) 
			Automaton_AutoShout.db.profile.messages[playerName] = v 
			Automaton_AutoShout:print("已设置喊话内容: " .. v, "自动喊话")
		end,
	},
	interval = {
		type = "range",
		name = L["Interval"],
		desc = L["Set the interval between messages (in seconds)"],
		order = 2,
		min = 60,
		max = 300,
		step = 5,
		get = function() 
			-- 优先获取角色专属配置，无则使用默认配置
			return Automaton_AutoShout.db.profile.intervals[playerName] or 
			       Automaton_AutoShout.db.profile.intervals.default 
		end,
		set = function(v) 
			Automaton_AutoShout.db.profile.intervals[playerName] = v 
			Automaton_AutoShout:RestartTimer()
		end,
	},
	channel = {
		type = "text",
		name = L["Channel"],
		desc = L["Select the channel to send messages"],
		order = 3,
		get = function() return Automaton_AutoShout.db.profile.channel end,
		set = function(v) Automaton_AutoShout.db.profile.channel = v end,
		validate = {
			["yell"] = L["Yell"],
			["say"] = L["Say"],
			["party"] = L["Party"],
			["guild"] = L["Guild"],
			["world"] = L["World"],
		},
	},
	inCombat = {
		type = "toggle",
		name = L["In Combat"],
		desc = L["Allow sending while in combat"],
		order = 4,
		get = function() return Automaton_AutoShout.db.profile.inCombat end,
		set = function(v) Automaton_AutoShout.db.profile.inCombat = v end,
	},
	items = {
		type = "group",
		name = L["Item List"],
		desc = L["Configure up to 5 items to include in messages"],
		order = 5,
		args = {}, -- 动态生成5个物品的配置项
	},
}

-- 动态生成5个物品的配置项
for i = 1, 5 do
	Automaton_AutoShout.options.items.args["item"..i] = {
		type = "group",
		name = "物品"..i,
		inline = true,
		args = {
			["container"..i] = {
				type = "range",
				name = L["Container ID"],
				desc = L["Set the container ID where the item is located (backpack is usually 0)"],
				min = 0,
				max = 10,
				step = 1,
				get = function() return Automaton_AutoShout.db.profile.items[i].container end,
				set = function(v) Automaton_AutoShout.db.profile.items[i].container = v end,
			},
			["slot"..i] = {
				type = "range",
				name = L["Item Slot"],
				desc = L["Set the slot number of the item (starts from 1)"],
				min = 1,
				max = 36,
				step = 1,
				get = function() return Automaton_AutoShout.db.profile.items[i].slot end,
				set = function(v) Automaton_AutoShout.db.profile.items[i].slot = v end,
			},
		},
	}
end

------------------------------
--      Initialization      --
------------------------------

function Automaton_AutoShout:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("AutoShout")
	Automaton:RegisterDefaults("AutoShout", "profile", {
		disabled = true,
		messages = {  -- 改为按角色存储消息
			default = "{item1}自动喊话测试，最爱插件包真好用",
		},
		intervals = {  -- 改为按角色存储间隔
			default = 60,
		},
		channel = "yell", 
		inCombat = false,
		items = {
			{container = 0, slot = 1},  -- 物品1默认位置
			{container = 0, slot = 2},  -- 物品2默认位置
			{container = 0, slot = 3},  -- 物品3默认位置
			{container = 0, slot = 4},  -- 物品4默认位置
			{container = 0, slot = 5},  -- 物品5默认位置
		},
	})
	Automaton:SetDisabledAsDefault(self, "AutoShout")

	-- 兼容旧配置
	if self.db.profile.container ~= nil and self.db.profile.slot ~= nil then
		self.db.profile.items[1].container = self.db.profile.container
		self.db.profile.items[1].slot = self.db.profile.slot
		self.db.profile.container = nil  -- 清除旧配置项
		self.db.profile.slot = nil
	end

	-- 初始化当前角色的配置（如果不存在）
	if not self.db.profile.messages[playerName] then
		self.db.profile.messages[playerName] = self.db.profile.messages.default
	end
	if not self.db.profile.intervals[playerName] then
		self.db.profile.intervals[playerName] = self.db.profile.intervals.default
	end

	self:RegisterOptions(self.options)
end

function Automaton_AutoShout:OnEnable()
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
	self:StartTimer()
end

function Automaton_AutoShout:OnDisable()
	self:UnregisterAllEvents()
	self:StopTimer()
end

------------------------------
--      Timer Functions      --
------------------------------

function Automaton_AutoShout:StartTimer()
	if not timer and not self.db.profile.disabled then
		-- 使用当前角色的间隔时间
		local interval = self.db.profile.intervals[playerName] or self.db.profile.intervals.default
		timer = self:ScheduleRepeatingEvent(self.DoShout, interval, self)
	end
end

function Automaton_AutoShout:StopTimer()
	if timer then
		self:CancelScheduledEvent(timer)
		timer = nil
	end
end

function Automaton_AutoShout:RestartTimer()
	self:StopTimer()
	self:StartTimer()
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_AutoShout:PLAYER_REGEN_ENABLED()
	if self.db.profile.enabled then
		self:StartTimer()
	end
end

function Automaton_AutoShout:PLAYER_REGEN_DISABLED()
	if not self.db.profile.inCombat then
		self:StopTimer()
	end
end

------------------------------
--      Channel Handling     --
------------------------------

local function GetWorldChannelID()
	for i = 1, 10 do
		local id, name = GetChannelName(i)
		if name and (name == "World" or name == "世界频道") then
			return id
		end
	end
	return nil
end

------------------------------
--      Core Function       --
------------------------------

function Automaton_AutoShout:DoShout()
	-- 获取当前角色的消息内容
	local message = self.db.profile.messages[playerName] or self.db.profile.messages.default
	if not message or message == "" then
		return
	end

	-- 检查战斗状态
	if UnitAffectingCombat("player") and not self.db.profile.inCombat then
		return
	end

	-- 替换5个物品占位符
	for i = 1, 5 do
		local item = self.db.profile.items[i]
		local itemLink = GetContainerItemLink(item.container, item.slot)
		if itemLink then
			message = string.gsub(message, "{item"..i.."}", itemLink)
		else
			message = string.gsub(message, "{item"..i.."}", "[物品"..i.."缺失]")  -- 物品不存在时显示占位文本
		end
	end

	-- 发送消息到指定频道
	local channel = self.db.profile.channel
	if channel == "yell" then
		SendChatMessage(message, "YELL")
	elseif channel == "say" then
		SendChatMessage(message, "SAY")
	elseif channel == "party" then
		SendChatMessage(message, "PARTY")
	elseif channel == "guild" then
		SendChatMessage(message, "GUILD")
	elseif channel == "world" then
		local worldChannelID = GetWorldChannelID()
		if worldChannelID then
			SendChatMessage(message, "CHANNEL", nil, worldChannelID)
		else
			self:print("无法找到世界频道，请手动加入后重试", "自动喊话")
		end
	end
end