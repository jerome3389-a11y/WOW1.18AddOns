assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_Invite")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function()
	return {

		["Invite"] = "组队密语邀请",
		["Accept from"] = "自定义邀请名单",
		["Accept invites from these people"] = "接受指定人的邀请",
		["Friends"] = "自动接受好友的邀请",
		["Allow invite requests from players on your friends list"] = "允许来自好友列表中玩家的邀请请求",
		["Guildmates"] = "自动接受工会的邀请",
		["Allow invite requests from guildmates"] = "允许公会成员的邀请请求",
		["Custom list"] = "自定义列表",
		["Specify a custom list to accept from"] = "指定要接受邀请的自定义列表",
		["List"] = "打印列表",
		["Print all names in the custom list."] = "打印自定义列表中的所有名称。",
		["Add Player"] = "添加玩家",
		["Add a player to the custom list."] = "添加玩家到自定义列表",
		["<player name>"] = "玩家名称",
		["Remove Player"] = "移除指定玩家",
		["Removes a player from the custom list."] = "从自定义列表中删除指定玩家。",
		["Purge"] = "重置列表",
		["Remove all names from the custom list."] = "从自定义列表中删除所有名称",
		["Everyone"] = "允许任何人邀请",
		["Allow invite requests from everyone"] = "允许所有人的组队邀请请求",

		["Options for sending out party invites."] = "自动邀请密语你关键字的玩家",
		["Invite text"] = "关键字",
		["The text users send to trigger an invite."] = "密语关键字",
		["keyword invite"] = "关键字邀请",
		["Ignore case"] = "模糊关键字",
		["Disable case sensitivity for the invite text"] = "模糊关键字的匹配(不论大小写等)",

		["Auto turn raid"] = "自动转为团队",
		["Turn Raid when your team more than 5 person"] = "当小队人数超过5人时自动转换为团队",
		["Can't invite"] = "不能邀请",
		[",you are not leader"] = "，你不是队长",
		["Automatically converted to Raid"] = "|cffff0000>>|r已自动转换到团队|cffff0000<<|r",
		[",Raid is full."] = "，团队已满",
		[",Party is full."] = "，小队已满",
	}
end)



----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_Invite = Automaton:NewModule("Invite")
Automaton_Invite.modulename = L["Invite"]
Automaton_Invite.moduledesc = L["Options for sending out party invites."]
Automaton_Invite.options = {
	keyword = {
		type = "text",
		name = L["Invite text"],
		desc = L["The text users send to trigger an invite."],
		order = 3,
		usage = L["keyword invite"],
		get = function() return Automaton_Invite.db.profile.inviteString end,
		set = function(v) Automaton_Invite.db.profile.inviteString = v end,
	},
	case = {
		type = "toggle",
		name = L["Ignore case"],
		desc = L["Disable case sensitivity for the invite text"],
		order = 2,
		get = function() return Automaton_Invite.db.profile.ignoreCase end,
		set = function(v) Automaton_Invite.db.profile.ignoreCase = v end,
	},
	isguild = {
		type = "toggle",
		name = "支持工会频道",
		desc = "工会频道关键字识别也会邀请进组",
		order = 2,
		get = function() return Automaton_Invite.db.profile.isguild end,
		set = function(v) Automaton_Invite.db.profile.isguild = v end,
	},
	accept = {
		type = "group",
		name = L["Accept from"],
		desc = L["Accept invites from these people"],
		order = 4,
		args  = {
			friends = {
				type = "toggle",
				name = L["Friends"],
				desc = L["Allow invite requests from players on your friends list"],
				order = 2,
				get = function() return Automaton_Invite.db.profile.friends end,
				set = function(v) Automaton_Invite.db.profile.friends = v end,
				disabled = function() if Automaton_Invite.db.profile.anyone then return true end end,
			},
			guild = {
				type = "toggle",
				name = L["Guildmates"],
				desc = L["Allow invite requests from guildmates"],
				order = 3,
				get = function() return Automaton_Invite.db.profile.guild end,
				set = function(v) Automaton_Invite.db.profile.guild = v end,
				disabled = function() if Automaton_Invite.db.profile.anyone then return true end end,
			},
			custom = {
				type = "group",
				name = L["Custom list"],
				desc = L["Specify a custom list to accept from"],
				order = 20,
				disabled = function() if Automaton_Invite.db.profile.anyone then return true end end,
				args = {
					list = {
						type = "execute",
						name = L["List"],
						desc = L["Print all names in the custom list."],
						func = function() Automaton_Invite:ListCustom() end
					},
					add = {
						type = "text",
						name = L["Add Player"],
						desc = L["Add a player to the custom list."],
						order = 1,
						usage = L["<player name>"],
						get = false,
						set = function(v) Automaton_Invite:AddCustomName(v) end,
					},
					remove = {
						type = "text",
						name = L["Remove Player"],
						desc = L["Removes a player from the custom list."],
						order = 2,
						usage = L["<player name>"],
						get = false,
						set = function(v) Automaton_Invite:RemoveCustomName(v) end,
					},
					purge = {
						type = "execute",
						name = L["Purge"],
						desc = L["Remove all names from the custom list."],
						func = function() Automaton_Invite:PurgeCustomList() end
					}
				}
			},
			anyone = {
				type = "toggle",
				name = L["Everyone"],
				desc = L["Allow invite requests from everyone"],
				order = 1,
				get = function() return Automaton_Invite.db.profile.anyone end,
				set = function(v)
					Automaton_Invite.db.profile.anyone = v
					Automaton_Invite.options.accept.args.friends.disabled = v
					Automaton_Invite.options.accept.args.guild.disabled = v
					Automaton_Invite.options.accept.args.custom.disabled = v
				end,
			}
		}
	}
}

------------------------------
--      Initialization      --
------------------------------

function Automaton_Invite:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("Invite")
	Automaton:RegisterDefaults("Invite", "profile", {
		disabled = true,
		inviteString = "invite",
		ignoreCase = true,
		friends = true,
		guild = true,
		isguild = false,
		custom = {}
	})
	Automaton:SetDisabledAsDefault(self, "Invite")

	self:RegisterOptions(self.options)
end

function Automaton_Invite:OnEnable()
	self:RegisterEvent("CHAT_MSG_WHISPER")
	self:RegisterEvent("CHAT_MSG_GUILD")
	
end

function Automaton_Invite:OnDisable()
	self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------

-- 关键字匹配模式只在关键字/大小写选项变时重建：原来每条密语/工会消息都 format 一次。
local cachedInviteKeyword, cachedInvitePattern, cachedInviteIgnoreCase
local function GetInvitePattern(keyword, ignoreCase)
    if keyword ~= cachedInviteKeyword or ignoreCase ~= cachedInviteIgnoreCase then
        cachedInviteKeyword, cachedInviteIgnoreCase = keyword, ignoreCase
        cachedInvitePattern = format("^%s$", ignoreCase and string.lower(keyword) or keyword)
    end
    return cachedInvitePattern
end

function Automaton_Invite:CHAT_MSG_WHISPER(text, from)
	local keyword, msg
	local player = from
	local keyword = Automaton_Invite.db.profile.inviteString
	local msg = text
	if Automaton_Invite.db.profile.ignoreCase then
		keyword = string.lower(keyword)
		msg = string.lower(msg)
	end
	if string.find(msg, GetInvitePattern(Automaton_Invite.db.profile.inviteString, Automaton_Invite.db.profile.ignoreCase)) then
		if not self.db.profile.anyone then
			local acceptFrom = {}
			if self.db.profile.guild then
				GuildRoster()
				for i = 1, GetNumGuildMembers() do
					local name = GetGuildRosterInfo(i)
					tinsert(acceptFrom, name)
				end
			end
			if self.db.profile.friends then
				for i = 1, GetNumFriends() do
					local name = GetFriendInfo(i)
					tinsert(acceptFrom, name)
				end
			end
			if not (table.getn (self.db.profile.custom )  == 0) then
				for k, v in pairs(self.db.profile.custom) do
					tinsert(acceptFrom, v)
				end
			end

			if foreachi(acceptFrom, function(i, v) if v == player then return true end end) then
				InviteByName(player)
			end
		else
			InviteByName(player)
		end
	end
end
function Automaton_Invite:CHAT_MSG_GUILD(text, from)
	if not self.db.profile.isguild then return end
	local keyword, msg
	local player = from
	local keyword = Automaton_Invite.db.profile.inviteString
	local msg = text
	if Automaton_Invite.db.profile.ignoreCase then
		keyword = string.lower(keyword)
		msg = string.lower(msg)
	end
	if string.find(msg, GetInvitePattern(Automaton_Invite.db.profile.inviteString, Automaton_Invite.db.profile.ignoreCase)) then
		if not self.db.profile.anyone then
			local acceptFrom = {}
			if self.db.profile.guild then
				GuildRoster()
				for i = 1, GetNumGuildMembers() do
					local name = GetGuildRosterInfo(i)
					tinsert(acceptFrom, name)
				end
			end
			if self.db.profile.friends then
				for i = 1, GetNumFriends() do
					local name = GetFriendInfo(i)
					tinsert(acceptFrom, name)
				end
			end
			if not (table.getn (self.db.profile.custom )  == 0) then
				for k, v in pairs(self.db.profile.custom) do
					tinsert(acceptFrom, v)
				end
			end

			if foreachi(acceptFrom, function(i, v) if v == player then return true end end) then
				InviteByName(player)
			end
		else
			InviteByName(player)
		end
	end
end

function Automaton_Invite:AddCustomName(name)
	tinsert(self.db.profile.custom, string.lower(name))
end

function Automaton_Invite:RemoveCustomName(name)
	for k, v in pairs(self.db.profile.custom) do
		if v == string.lower(name) then
			self.db.profile.custom[k] = nil
		end
	end
end

function Automaton_Invite:ListCustom()
	if table.getn (self.db.profile.custom ) == 0 then
		self:print("当前列表为空")
	else
		self:print("接受这些玩家的邀请:")
		for k, v in pairs(self.db.profile.custom) do
			self:print(v)
		end
	end
end

function Automaton_Invite:PurgeCustomList()
	self:print(table.getn (self.db.profile.custom )  .. " 项已清除")
	self.db.profile.custom = {}
end
