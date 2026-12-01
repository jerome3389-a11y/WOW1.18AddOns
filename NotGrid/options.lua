local L = AceLibrary("AceLocale-2.2"):new("NotGrid")

local DefaultOptions = {
	["version"] = 1.129, -- will be the commit number from now on.
	["versionchecking"] = true,	-- 版本检查

	["unitwidth"] = 45,			-- 框架宽度
	["unitheight"] = 30,		-- 框架高度
	["unitborder"] = 2,		-- 框架边框
    ["space_left_and_right"] = 2,     -- 左右间距
    ["space_top_and_bottom"] = 2,     -- 上下间距
	["unitbgcolor"] = {0,0,0,0.4},		-- 背景颜色
	["unitbordercolor"] = {0,0,0,0.8},	-- 框架边框背景颜色
	["unithealthorientation"] = 2,		-- 血条方向
	["unithealthbartexture"] = 3,		-- 纹理
	["unithealthbarcolor"] = {39/255,186/255,42/255,1},
	["unithealthbarbgcolor"] = {0,0,0,0.1},
	["unithealthbarbgtexture"] = "Interface\\Buttons\\WHITE8X8",
	["unitfont"] = STANDARD_TEXT_FONT,
	["unitnamehealthtextcolor"] = {1,1,1,1},
	["unitnamehealthtextsize"] = 13.5, 	-- 姓名尺寸
	["unithealcommbarcolor"] = {32/255,112/255,11/255,1},	-- 血量预估条颜色
	["unithealcommtextcolor"] = {39/255,186/255,42/255,1},	-- 血量预估文本颜色
	["unithealcommtextsize"] = 10,	-- 血量预估文本大小
	["unithealcommtextoffx"] = 0,	-- 血量预估文本x偏移量
	["unithealcommtextoffy"] = -10,	-- 血量预估文本y偏移量
	["unittrackingiconsize"] = 6,	-- 图标尺寸
	["unittrackingiconborder"] = 1,	-- 图标边框?
	["unittrackingiconbordercolor"] = {0,0,0,1},	-- 图标颜色?

	["showpowerbar"] = true, 		-- 显示能量/怒气/蓝条
	["powersize"] = 5, 				-- 能量/怒气/蓝条尺寸, 如果玩家选择将其设置为“垂直”，则为宽度；如果玩家选择“水平”，则将为高度
	["powerposition"] = 2, 			-- 1=top,2=bottom,3=left,4=right 能量/怒气/蓝条位置
	["colorpowerbarbgbytype"] = false,		-- 能量/怒气/蓝条背景
	["unitpowerbarbgcolor"] = {0,0,0,0.1},	-- 背景颜色

	["trackingicon1"] = {"回春术","愈合","恢复",}, -- 将auraname/spelltype作为关键字可能会更好，但这会带来其他需要解决的问题
	["trackingicon1invert"] = false,
	["trackingicon1color"] = {0.37,0.83,0.38},
	["trackingicon2"] = {"",},
	["trackingicon2invert"] = false,
	["trackingicon2color"] = {0.20,0.60,1.00},
	["trackingicon3"] = {"魔法",},
	["trackingicon3invert"] = false,
	["trackingicon3color"] = {0.20,0.60,1.00},
	["trackingicon4"] = {"中毒",},
	["trackingicon4invert"] = false,
	["trackingicon4color"] = {0.00,0.60,0},
	["trackingicon5"] = {"诅咒",},
	["trackingicon5invert"] = false,
	["trackingicon5color"] = {0.60,0.00,1.00},
	["trackingicon6"] = {"疾病",},
	["trackingicon6invert"] = false,
	["trackingicon6color"] = {0.60,0.40,0},
	["trackingicon7"] = {"致死打击","重伤","暗影迷雾","死木诅咒","血性狂暴","致伤毒药","虚弱妖术",},
	["trackingicon7invert"] = false,
	["trackingicon7color"] = {0.80,0,0},
	["trackingicon8"] = {"",},
	["trackingicon8invert"] = false,
	["trackingicon8color"] = {0.20,0.60,1.00},

	["trackaggro"] = true,	-- 仇恨报警
	["aggrowarningcolor"] = {150/255,10/255,10/255,0.8},	-- 仇恨报警颜色
	["trackmana"] = true,	-- 低蓝量报警
	["manawarningcolor"] = {42/255,69/255,117/255,0.8},	-- 低蓝量报警颜色

	["tracktarget"] = true,			-- 高亮目标
	["targetcolor"] = {1,1,1,0.8},	-- 高亮颜色

	["containerpoint"] = "TOPLEFT",	-- 锚点位置
	["containeroffx"] = 40,	-- x偏移量
	["containeroffy"] = -400,	-- y偏移量

	["unitnamehealthoffx"] = 0,	-- 名字x偏移量
	["unitnamehealthoffy"] = -9,	-- 名字y偏移量


	["healththreshhold"] = 1,	-- 血量阈值
	["manathreshhold"] = 20,	-- 低蓝量报警阈值
	["namelength"] = 6,			-- 名字长度

	["ooralpha"] = 0.5,			-- 超出距离透明度

	["useproximity"] = true,
	["proximityrate"] = 1,		-- 刷新率
	["proximityleeway"] = 4,	-- 同步刷新速度

	["colorunitnamehealthbyclass"] = true,	-- 姓名颜色
	["colorunithealthbarbyclass"] = true,	-- 血条颜色
	["colorunithealthbarbgbyclass"] = true,-- 血条背景颜色
	["usetbcshamancolor"] = true,			-- TBC萨满颜色
	["usepetcolor"] = true,					-- 自定义宠物颜色
	["petcolor"] = {1,0.74,0},				-- 宠物颜色


	["smartcenter"] = false,		-- 智能中心
	["showhealcommtext"] = true,	-- 显示治疗预估文本
	["showhealcommbar"] = true,		-- 显示治疗预估条
	["usemapdistances"] = true,		-- 使用地图刷新率

	["ShowPartyIndex"] = true,		-- 显示小队编号
	["showwhilesolo"] = false,		-- 单人时显示框架
	["showinparty"] = true,			-- 队伍中显示框架
	["showpartyinraid"] = false,	-- 在团队中显示小队
	["showpets"] = false,			-- 显示宠物
    ["showblizzframesInParty"] = false, -- 显示暴雪小队框架（在队伍中）
	["showblizzframesInRaid"] = false,	-- 显示暴雪小队框架（在团队中）

	["growthdirection"] = 1, 	-- 1: Group Left to Right, 2: Group Right to Left, 3: Group Top to Bottom, 4: Group Bottom to Top, 5: Unit Top to Bottom.. etc
								-- 生长方向

	["cliquehook"] = false, 	-- keep default false to avoid confusion from new users
								-- 可以使用Clique组合键

	["configmode"] = false,		-- 配置模式
	["disablemouseoverincombat"] = false,	-- 战斗中不显示鼠标提示

	["borderartwork"] = false,	-- 边框材质?

	["draggable"] = false,		-- 可拖动
	["showmenuhint"] = true,	-- 配置模式
}

-- 追踪图标默认值：必须是当前客户端语言里的法术名。GetAuraName 返回 SpellInfo
-- 的本地化名字，与 CheckAura 做字符串相等比较；中文默认值在英文客户端上永远匹配
-- 不上，图标 1（回春/愈合/恢复）与图标 7（致死打击等治疗减免效果）永不亮。图标
-- 3-6 不受影响：它们经 L["Magic"] 等本地化映射。只处理 enUS：其余语言须逐个核对
-- 法术名，不能照搬 Babble-Spell 翻译——“Veil of Shadow”在中文里对应三个不同技能
-- （暗影之雾/暗影迷雾/幽影之雾，见 !Libs/HealComm-1.0/HealComm-1.0.lua），Babble 给的
-- 是幽影之雾，而奈法利安的诅咒在游戏里叫暗影迷雾，照搬会弄坏中文默认。中文默认
-- 保持原样；“重伤”对应 Deep Wounds 与 Mortal Wound 两个英文名，“血性狂暴”对应
-- Blood Fury 与 Bloodrage，英文默认须把两者都列上才与中文默认等价。
if GetLocale() == "enUS" then
	DefaultOptions["trackingicon1"] = {"Rejuvenation", "Regrowth", "Renew",}
	DefaultOptions["trackingicon7"] = {"Mortal Strike", "Deep Wounds", "Mortal Wound", "Veil of Shadow", "Curse of the Deadwood", "Blood Fury", "Bloodrage", "Wound Poison", "Hex of Weakness",}
end

-- DefaultOptions must never be shared with the live options: ResetDefaultOptions
-- used to assign the very same table, so every later option change rewrote the
-- defaults and the next reset restored the changed values instead of the real
-- defaults. Copy every table value so the defaults stay pristine.
local function CopyTable(t)
	local copy = {}
	for k, v in t do
		if type(v) == "table" then
			copy[k] = CopyTable(v)
		else
			copy[k] = v
		end
	end
	return copy
end

function NotGrid:ResetDefaultOptions()
	NotGridOptions = CopyTable(DefaultOptions)
	ReloadUI()
end

function NotGrid:SetDefaultOptions() -- this will run on initialization and make sure everything is set. We can also use it if we wipe the NotGridOptions table and want to load it up with defaults
	for key,value in DefaultOptions do
		if not NotGridOptions[key] and not (not NotGridOptions[key] and type(NotGridOptions[key]) == "boolean") then -- if this wasn't set from the saved variable load
			if type(value) == "table" then
				NotGridOptions[key] = CopyTable(value)
			else
				NotGridOptions[key] = value
			end
		end
	end
	--if the current version is older than a commit that caused a config change, then set the affected configs back to default
	if NotGridOptions.version < 1.112 and type(NotGridOptions.trackingicon1) ~= "table" then -- means they're using old aura handling and we need strings to be tables
		for i=1,8 do
			NotGridOptions["trackingicon"..i] = CopyTable(DefaultOptions["trackingicon"..i])
		end
	end
	if NotGridOptions.version < 1.106 and NotGridOptions.containerpoint ~= "CENTER" then -- means they used the old drag positioning and it will be set relative to TOPLEFT
		NotGridOptions.containerpoint = DefaultOptions.containerpoint
		NotGridOptions.containeroffx = DefaultOptions.containeroffx
		NotGridOptions.containeroffy = DefaultOptions.containeroffy
	end
	if NotGridOptions.version < 1.104 and type(NotGridOptions.unithealthorientation) ~= "number" then -- means they used the old editbox config and it will be set as "VERTICAL"/"HORIZONTAL"
		NotGridOptions.unithealthorientation = DefaultOptions.unithealthorientation
	end
	NotGridOptions.version = DefaultOptions.version --update the version
end

--------------------
-- Slash Commands --
--------------------

SLASH_NOTGRID1 = "/notgrid"
SLASH_NOTGRID2 =  "/ng"
function SlashCmdList.NOTGRID(msg, editbox)
	if msg == "reset" then
		for key,value in DefaultOptions do
			if type(value) == "table" then
				NotGridOptions[key] = CopyTable(value)
			else
				NotGridOptions[key] = value
			end
		end
		ReloadUI() -- we have to reloadui to make the config menu update as well
	elseif msg == "grid" then
		NotGrid.o.unithealthbartexture = "Interface\\AddOns\\NotGrid\\media\\GridGradient"
		NotGrid.o.unithealthbarbgtexture = "Interface\\AddOns\\NotGrid\\media\\GridGradient"
		NotGrid.o.unithealthbarcolor = {0,0,0,0.65}
		NotGrid.o.unithealthbarbgcolor = {0,0,0,1}
		NotGrid.o.colorunithealthbarbyclass = false
		NotGrid.o.colorunithealthbarbgbyclass = true
		ReloadUI()
	else
		NotGridOptionsMenu:Show()
	end
end
