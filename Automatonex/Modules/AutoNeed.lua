assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_AutoNeed = Automaton:NewModule("AutoNeed")
local self               = Automaton_AutoNeed
local needvaule          = { ["需求"] = 1, ["贪婪"] = 2, ["放弃"] = 0 }
local function set(field, value)
	self.db.char[field] = value
end
local function get(field)
	--Printd(self.db.char[field])
	return self.db.char[field]
end

Automaton_AutoNeed.modulename = "自动需求物品"
Automaton_AutoNeed.moduledesc = "队伍/团队拾取时自动需求指定物品"
Automaton_AutoNeed.options = {

	rolltype = {
		name = "类型",
		desc = "预置地图物品需求类型（需求/贪婪/放弃）",
		type = "text",
		order = 121,
		get = get,
		set = set,
		validate = { "需求", "贪婪", "放弃" },
		passValue = "rolltype",
	},

	other = {
		name = "其他",
		desc = "小型梦境碎片，梦幻龙鳞, 恶魔符文，奥术精华, 褪色的梦境碎，腐化之沙",
		type = "toggle",
		order = 120,
		get = function() return self.db.char.other end,
		set = function(v) self.db.char.other = v end,
	},
	["祖尔格拉布"] = {
		name = "祖尔格拉布",
		desc = "开启祖尔格拉布宝石和硬币的自动需求",
		type = "toggle",
		order = 120,
		get = function() return self.db.char["祖尔格拉布"] end,
		set = function(v) self.db.char["祖尔格拉布"] = v end,
	},
	["安其拉废墟"] = {
		name = "安其拉废墟",
		desc = "开启安其拉废墟甲虫/雕像（会自动识别当前职业）自动需求",
		type = "toggle",
		order = 120,
		get = function() return self.db.char["安其拉废墟"] end,
		set = function(v) self.db.char["安其拉废墟"] = v end,
	},
	["熔火之心"] = {
		name = "熔火之心",
		desc = "开启熔火之心自动需求",
		type = "toggle",
		order = 120,
		get = function() return self.db.char["熔火之心"] end,
		set = function(v) self.db.char["熔火之心"] = v end,
	},
	["纳克萨玛斯"] = {
		name = "纳克萨玛斯",
		desc = "开启纳克萨玛斯自动需求",
		type = "toggle",
		order = 120,
		get = function() return self.db.char["纳克萨玛斯"] end,
		set = function(v) self.db.char["纳克萨玛斯"] = v end,
	},
	autoneedsDB = {
		type = "group",
		name = "添加自定义",
		desc = "Items that should always be sold.",
		args = {
			list = {
				type = "execute",
				name = "查看自定义列表",
				desc = "打印全部自定义需求物品列表",
				func = function() self:PrintAll() end
			},
			add = {
				type = "text",
				name = "添加物品ID",
				desc = "添加想要自动需求的物品ID。输入完按回车确认",
				order = 1,
				--usage = L["<item name or link>"],
				get = false,
				set = function(v) self:AddItem(v) end,
			},
			remove = {
				type = "text",
				name = "移除物品ID",
				desc = "移除不需要自动需求的物品ID，输入完按回车确认",
				order = 2,
				--usage = L["<item name or link>"],
				get = false,
				set = function(v) self:DelItem(v) end,
			},
			purge = {
				type = "execute",
				name = "清除全部",
				desc = "一键清除所有自定义物品",
				func = function() Automaton_AutoNeed.db.char.autoneedsDB = {} end
			}
		},
	},
}

------------------------------
--      Initialization      --
------------------------------


local default = {
	other = {
	{ itemID = 61198, rolltype = 1 },
	{ itemID = 20381, rolltype = 1 },
	{ itemID = 12662, rolltype = 1 },
	{ itemID = 61673, rolltype = 1 }, --奥术精华
	{ itemID = 61197, rolltype = 1 },
	{ itemID = 50203, rolltype = 1 }, --腐化之沙
	{itemID = 7082, rolltype = 1},
	},
	--ZGLoot-data
	["祖尔格拉布"] = {
		{ itemID = 19708, rolltype = 1 },
		{ itemID = 19707, rolltype = 1 },
		{ itemID = 19709, rolltype = 1 },
		{ itemID = 19710, rolltype = 1 },
		{ itemID = 19711, rolltype = 1 },
		{ itemID = 19712, rolltype = 1 },
		{ itemID = 19713, rolltype = 1 },
		{ itemID = 19714, rolltype = 1 },
		{ itemID = 19715, rolltype = 1 },
		{ itemID = 19698, rolltype = 1 },
		{ itemID = 19699, rolltype = 1 },
		{ itemID = 19700, rolltype = 1 },
		{ itemID = 19701, rolltype = 1 },
		{ itemID = 19702, rolltype = 1 },
		{ itemID = 19703, rolltype = 1 },
		{ itemID = 19704, rolltype = 1 },
		{ itemID = 19705, rolltype = 1 },
		{ itemID = 19706, rolltype = 1 },
	},
	--ZGLoot-data
	["安其拉废墟"] = {
		{ itemID = 20858, rolltype = 1 },
		{ itemID = 20859, rolltype = 1 },
		{ itemID = 20860, rolltype = 1 },
		{ itemID = 20861, rolltype = 1 },
		{ itemID = 20862, rolltype = 1 },
		{ itemID = 20863, rolltype = 1 },
		{ itemID = 20864, rolltype = 1 },
		{ itemID = 20865, rolltype = 1 },
		{ itemID = 20866, rolltype = 1, class = { "HUNTER", "ROGUE", "MAGE" } },
		{ itemID = 20868, rolltype = 1, class = { "WARRIOR", "HUNTER", "PRIEST" } },
		{ itemID = 20869, rolltype = 1, class = { "PALADIN", "HUNTER", "SHAMAN", "WARLOCK" } },
		{ itemID = 20870, rolltype = 1, class = { "PRIEST", "WARLOCK", "DRUID" } },
		{ itemID = 20871, rolltype = 1, class = { "PALADIN", "PRIEST", "SHAMAN", "MAGE" } },
		{ itemID = 20872, rolltype = 1, class = { "PALADIN", "ROGUE", "SHAMAN", "DRUID" } },
		{ itemID = 20873, rolltype = 1, class = { "WARRIOR", "MAGE", "DRUID" } },
		{ itemID = 20867, rolltype = 1, class = { "WARRIOR", "ROGUE", "WARLOCK" } },
		{ itemID = 20879, rolltype = 1, class = { "PALADIN", "HUNTER", "PRIEST", "SHAMAN", "DRUID" } },
		{ itemID = 20877, rolltype = 1, class = { "PALADIN", "PRIEST", "SHAMAN", "MAGE", "WARLOCK" } },
		{ itemID = 20881, rolltype = 1, class = { "PALADIN", "HUNTER", "ROGUE", "SHAMAN", "DRUID" } },
		{ itemID = 20882, rolltype = 1, class = { "WARRIOR", "HUNTER", "ROGUE", "DRUID" } },
		{ itemID = 20878, rolltype = 1, class = { "PALADIN", "PRIEST", "SHAMAN", "WARLOCK", "DRUID" } },
		{ itemID = 20876, rolltype = 1, class = { "WARRIOR", "PRIEST", "MAGE", "WARLOCK" } },
		{ itemID = 20875, rolltype = 1, class = { "WARRIOR", "ROGUE", "MAGE", "WARLOCK" } },
		{ itemID = 20874, rolltype = 1, class = { "WARRIOR", "HUNTER", "ROGUE", "MAGE" } },
	},
	--ZGLoot-data
	["熔火之心"] = {
		{ itemID = 17011, rolltype = 1 },
		{ itemID = 17010, rolltype = 1 },
		{ itemID = 17203, rolltype = 1 },

	},
	["纳克萨玛斯"] = {
		{ itemID = 22376, rolltype = 1 },
		{ itemID = 22373, rolltype = 1 },
		{ itemID = 22374, rolltype = 1 },
		{ itemID = 22375, rolltype = 1 },
		{ itemID = 22682, rolltype = 1 },
	},
	-- ["黑色沼泽"] = {
	-- 	{ itemID = 50203, rolltype = 1 }, --腐化之沙
	-- 	{ itemID = 22373, rolltype = 1 },

	-- },
}

local _, enclass = UnitClass("player")
function Automaton_AutoNeed:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("AutoNeed")
	Automaton:RegisterDefaults("AutoNeed", "char", {
		disabled = false,
		autoneedsDB = {},
		rolltype = "需求",
		other = true,
		["祖尔格拉布"] = true,
		["安其拉废墟"] = true,
		["熔火之心"] = true,
		["纳克萨玛斯"] = true,
		
	})
	Automaton:SetDisabledAsDefault(self, "AutoNeed")

	self:RegisterOptions(self.options)
end

function Automaton_AutoNeed:OnEnable()
	self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "SetZoneChange")
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "SetZoneChange")
	self:RegisterEvent("START_LOOT_ROLL");
	self.zone = nil
end

function Automaton_AutoNeed:OnDisable()
	self:UnhookAll()
	self:UnregisterAllEvents()
end

function Automaton_AutoNeed:SetZoneChange()
	local zone = GetRealZoneText()
	self.zone = nil
	if default[zone] and self.db.char[zone] then
		self.zone = default[zone]
	end
end

local function IsMyClasss(class)
	if not class then return true end
	for _, v in pairs(class) do
		if v == enclass then
			return true
		end
	end
end
local function PrintLog(msg, itemid)
	local itemname = GetItemInfo(itemid)
	local name = ""
	if itemname then
		name = format("物品名称：[%s]", itemname)
	end
	self:print(msg .. " " .. name)
end

function Automaton_AutoNeed:PrintAll()
	for i, v in pairs(self.db.char.autoneedsDB) do
		PrintLog("序号：" .. i, v.itemID)
	end
end

function Automaton_AutoNeed:AddItem(itemid)
	local id = tonumber(itemid)
	if id then
		for i, k in pairs(self.db.char.autoneedsDB) do
			if k.itemID == id then
				PrintLog("已存在", id)
				return
			end
		end
		PrintLog("成功添加", id)
		table.insert(self.db.char.autoneedsDB, { itemID = id, rolltype = self.db.char.rolltype })
	end
end

function Automaton_AutoNeed:DelItem(itemid)
	local id = tonumber(itemid)
	if id then
		local index
		for i, k in pairs(self.db.char.autoneedsDB) do
			if k.itemID == id then
				index = i
				break
			end
		end
		if index then
			table.remove(self.db.char.autoneedsDB, index)
			PrintLog("成功删除", id)
		end
	end
end

function Automaton_AutoNeed:CheckItem(itemid)
	--大副本根据地图加载
	if self.zone then
		for i, v in pairs(self.zone) do
			if v.itemID == itemid and IsMyClasss(v.class) then
				return needvaule[self.db.char.rolltype]
			end
		end
	end
	--是否启用其他
	if self.db.char.other then
		for i, v in pairs(default.other) do
			if v.itemID == itemid then
				return needvaule[self.db.char.rolltype]
			end
		end
	end
	--默认自定义
	for i, v in pairs(self.db.char.autoneedsDB) do
		if v.itemID == itemid then
			return needvaule[self.db.char.rolltype]
		end
	end
end


function Automaton_AutoNeed:GetItmeLinkInfo(link)
    local itemID
    if type(link) == "string" then
        _,_, itemID = string.find(link, "item:(%d-):")
    end
    if itemID then
        -- 提取颜色代码（从物品链接中获取品质信息）
        local _, _, hexColor = string.find(link, "|cff(%x%x%x%x%x%x)")
        return hexColor, itemID
    end
    return nil, nil
end

function Automaton_AutoNeed:START_LOOT_ROLL(id)
	local link = GetLootRollItemLink(id)
	local hex, itemID = self:GetItmeLinkInfo(link)
	local rolltype = self:CheckItem(tonumber(itemID))
	if rolltype then
		RollOnLoot(id, rolltype)
	end
end


------------------------------
--      Event Handlers      --
------------------------------
