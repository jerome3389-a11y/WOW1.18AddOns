local L = AceLibrary("AceLocale-2.2"):new("Automaton_Gossip")

L:RegisterTranslations("enUS", function() return {
	--------------
	-- Gossip Menu
	--------------

	["Gossip"] = "自动交接重复任务（跳过闲聊）", -- Need translation
	["Automatically complete quests and skip gossip text"] = "交还任务时自动跳过闲聊窗口，直接完成任务",
	["Enabled"] = "启用",
	["Suspend/resume this module"] = "暂停/恢复该模块",

	--------------
	-- Gossip Text
	--------------
	["<Touch the unstable rift crystal.>"] = true, -- MC entrance
	["<Place my hand on the orb.>"] = true, -- BWL entrance
	["Thank you, Stable Master. Please take the animal."] = true, -- AV quest
	["With pleasure. These things stink!"] = true, -- AV quest
	["Trick or Treat!"] = true,

	-------------
	-- Quest Text
	-------------
	-- Alterac Valley quests
	["Empty Stables"] = true,
	["Ram Hide Harnesses"] = true,
	["Alterac Ram Hide"] = true,
	["Ram Riding Harnesses"] = true,
	["Frostwolf Hide"] = true,
	["More Booty!"] = true,
	["More Armor Scraps"] = true,
	["Armor Scraps"] = true,
	["Coldtooth Supplies"] = true,
	["Irondeep Supplies"] = true,
	["Lokholar the Ice Lord"] = true,
	["Stormpike Soldier's Blood"] = true,
	["A Gallon of Blood"] = true,
	["Ivus the Forest Lord"] = true,
	["Storm Crystal"] = true,
	["Crystal Cluster"] = true,
	["Call of Air - Slidore's Fleet"] = true,
	["Call of Air - Vipore's Fleet"] = true,
	["Call of Air - Ichman's Fleet"] = true,
	["Frostwolf Soldier's Medal"] = true,
	["Frostwolf Lieutenant's Medal"] = true,
	["Frostwolf Commander's Medal"] = true,
	["Call of Air - Guse's Fleet"] = true,
	["Call of Air - Jeztor's Fleet"] = true,
	["Call of Air - Mulverick's Fleet"] = true,
	["Stormpike Soldier's Flesh"] = true,
	["Stormpike Lieutenant's Flesh"] = true,
	["Stormpike Commander's Flesh"] = true,

	--Mark of Honor quests
	["For Great Honor"] = true,
	["Concerted Efforts"] = true,
	["Conquering Arathi Basin"] = true,
	["Claiming Arathi Basin"] = true,
	["Invaders of Alterac Valley"] = true,
	["Remember Alterac Valley!"] = true,
	["Battle of Warsong Gulch"] = true,
	["Fight for Warsong Gulch"] = true,
	["Alterac Valley Mark of Honor"] = true,
	["Arathi Basin Mark of Honor"] = true,
	["Warsong Gulch Mark of Honor"] = true,

	-- Felwood salves
	["Salve via Gathering"] = true,
	["Fel Creep"] = true,
	["Salve via Mining"] = true,
	["Tainted Vitriol"] = true,
	["Salve via Skinning"] = true,
	["Patch of Tainted Skin"] = true,
	["Salve via Hunting"] = true,
	["Corrupted Soul Shard"] = true,
	["Salve via Disenchanting"] = true,
	["Lesser Nether Essence"] = true,

	-- Felwood plants
	["Corrupted Whipper Root"] = true,
	["Corrupted Songflower"] = true,
	["Corrupted Windblossom"] = true,
	["Corrupted Night Dragon"] = true,
	["Cenarion Plant Salve"] = true,

	-- Thorium Shells -> Thorium Arrows Quest
	["A Fair Trade"] = true,
	["Thorium Shells"] = true,

	-- Ravenholdt
	["Syndicate Emblems"] = true,
	["Syndicate Emblem"] = true,

	-- Cenarion
	["Encrypted Twilight Texts"] = true,
	["Encrypted Twilight Text"] = true,

	-- Argent Dawn
	["Minion's Scourgestones"] = true,
	["Minion's Scourgestone"] = true,
	["Invader's Scourgestones"] = true,
	["Invader's Scourgestone"] = true,
	["Corruptor's Scourgestones"] = true,
	["Corruptor's Scourgestone"] = true,
	["Bone Fragments"] = true,
	["Core of Elements"] = true,
	["Crypt Fiend Parts"] = true,
	["Dark Iron Scraps"] = true,
	["Savage Fronds"] = true,
	["Savage Frond"] = true,
        ["The Long Night Is Not Over"] = true,
        ["Argent Dawn Valor Token"] = true,
	
	-- Timbermaw
	["Feathers for Grazle"] = true,
	["Feathers for Nafien"] = true,
	["Beads for Salfa"] = true,
	["Deadwood Headdress Feather"] = true,
	["Winterfall Spirit Beads"] = true,

	-- Cauldron quests
	["Gahrron's Withering Cauldron"] = true,
	["Writhing Haunt Cauldron"] = true,
	["Felstone Field Cauldron"] = true,
	["Dalson's Tears Cauldron"] = true,
	["Arcane Quickener"] = true,
	["Ectoplasmic Resonator"] = true,
	["Somatic Intensifier"] = true,
	["Osseous Agitator"] = true,

	-- Gadgetzan
	["Water Pouch Bounty"] = true,
	["Wastewander Water Pouch"] = true,

	-- Thorium Brotherhood
	["Gaining Acceptance"] = true,
	["Dark Iron Residue"] = true,
	["Restoring Fiery Flux Supplies via Kingsblood"] = true,
	["Kingsblood"] = true,
	["Restoring Fiery Flux Supplies via Iron"] = true,
	["Iron Bar"] = true,
	["Restoring Fiery Flux Supplies via Heavy Leather"] = true,
	["Heavy Leather"] = true,
	["Incendosaur Scale"] = true,
	["Coal"] = true,
	["Favor Amongst the Brotherhood, Dark Iron Ore"] = true,
	["Dark Iron Ore"] = true,
	["Favor Amongst the Brotherhood, Blood of the Mountain"] = true,
	["Blood of the Mountain"] = true,
	["Favor Amongst the Brotherhood, Core Leather"] = true,
	["Core Leather"] = true,
	["Favor Amongst the Brotherhood, Fiery Core"] = true,
	["Fiery Core"] = true,
	["Favor Amongst the Brotherhood, Lava Core"] = true,
	["Lava Core"] = true,

	-- City faction
	["Additional Runecloth"] = true,
	["Additional Runecloth: Revantusk Tribe"] = true,
	["Additional Runecloth: Silvermoon Remnants"] = true,
	["Runecloth"] = true,

	-- Wildhammer faction
	["Troll Necklace Bounty"] = true,
	["Troll Tribal Necklace"] = true,

	-- E'ko quests
	["Chillwind E'ko Item"] = "Chillwind E'ko",
	["Chillwind E'ko Quest"] = "Chillwind E'ko",
	["Frostmaul E'ko Item"] = "Frostmaul E'ko",
	["Frostmaul E'ko Quest"] = "Frostmaul E'ko",
	["Frostsaber E'ko Item"] = "Frostsaber E'ko",
	["Frostsaber E'ko Quest"] = "Frostsaber E'ko",
	["Ice Thistle E'ko Item"] = "Ice Thistle E'ko",
	["Ice Thistle E'ko Quest"] = "Ice Thistle E'ko",
	["Shardtooth E'ko Item"] = "Shardtooth E'ko",
	["Shardtooth E'ko Quest"] = "Shardtooth E'ko",
	["Wildkin E'ko Item"] = "Wildkin E'ko",
	["Wildkin E'ko Quest"] = "Wildkin E'ko",
	["Winterfall E'ko"] = true,


	-- Blasted Lands quests
        ["One Draenei's Junk..."] = true,
        ["Imperfect Draenethyst Fragment"] = true,
        ["Salt of the Scorpok"] = true,
        ["Spirit of the Boar"] = true,
        ["Rage of Ages"] = true,
        ["Spiritual Domination"] = true,
        ["Infallible Mind"] = true,
        ["Scorpok Pincers"] = true,
        ["Vulture Gizzards"] =  true,
        ["Blasted Boar Lungs"] =  true,
        ["Basilisk Brain"] =  true,
        ["Snickerfang Jowls"] = true,


	-- Zul'Gurub quests
	["Zulian, Razzashi, and Hakkari Coins"] = true,
	["Zulian Coin"] = true,
	["Razzashi Coin"] = true,
	["Hakkari Coin"] = true,
	["Gurubashi, Vilebranch, and Witherbark Coins"] = true,
	["Gurubashi Coin"] = true,
	["Vilebranch Coin"] = true,
	["Witherbark Coin"] = true,
	["Sandfury, Skullsplitter, and Bloodscalp Coins"] = true,
	["Sandfury Coin"] = true,
	["Skullsplitter Coin"] = true,
	["Bloodscalp Coin"] = true,
	["Zanza\'s Potent Potables"] = true,
	["Zandalar Honor Token"] = true,
	
	-- AQ War Effort (Horde)
	["The Horde Needs More Runecloth Bandages!"] = true,
	["The Horde Needs More Mageweave Bandages!"] = true,
	["The Horde Needs More Wool Bandages!"] = true,
	["The Horde Needs More Rugged Leather!"] = true,
	["The Horde Needs More Thick Leather!"] = true,
	["The Horde Needs More Heavy Leather!"] = true,
	["The Horde Needs More Purple Lotus!"] = true,
	["The Horde Needs More Firebloom!"] = true,
	["The Horde Needs More Mithril Bars!"] = true,
	["The Horde Needs More Tin Bars!"] = true,
	["The Horde Needs More Copper Bars!"] = true,
	["The Horde Needs More Lean Wolf Steaks!"] = true,
	["The Horde Needs More Spotted Yellowtail!"] = true,
	["The Horde Needs More Baked Salmon!"] = true,
	
	-- AQ War Effort (Alliance)
	["The Alliance Needs More Linen Bandages!"] = true,
	["The Alliance Needs More Silk Bandages!"] = true,
	["The Alliance Needs More Runecloth Bandages!"] = true,
	["The Alliance Needs More Medium Leather!"] = true,
	["The Alliance Needs More Thick Leather!"] = true,
	["The Alliance Needs More Stranglekelp!"] = true,
	["The Alliance Needs More Purple Lotus!"] = true,
	["The Alliance Needs More Arthas' Tears!"] = true,
	["The Alliance Needs More Copper Bars!"] = true,
	["The Alliance Needs More Iron Bars!"] = true,
	["The Alliance Needs More Thorium Bars!"] = true,
	["The Alliance Needs More Rainbow Fin Albacore!"] = true,
	["The Alliance Needs More Roast Raptor!"] = true,
	["The Alliance Needs More Spotted Yellowtail!"] = true,

	-- AQ War Effort Items
	["Linen Bandage"] = true,
	["Wool Bandage"] = true,
	["Silk Bandage"] = true,
	["Mageweave Bandage"] = true,
	["Runecloth Bandage"] = true,
	["Light Leather"] = true,
	["Medium Leather"] = true,
	--["Heavy Leather"] = true,
	["Thick Leather"] = true,
	["Rugged Leather"] = true,
	["Purple Lotus"] = true,
	["Stranglekelp"] = true,
	["Arthas' Tears"] = true,
	["Firebloom"] = true,
	["Peacebloom"] = true,
	["Copper Bar"] = true,
	["Tin Bar"] = true,
	--["Iron Bar"] = true,
	["Mithril Bar"] = true,
	["Thorium Bar"] = true,
	["Lean Wolf Steak"] = true,
	["Spotted Yellowtail"] = true,
	["Baked Salmon"] = true,
	["Roast Raptor"] = true,
	["Rainbow Fin Albacore"] = true,

	["Shardtooth Meat"] = true,	--碎齿熊肉
	["Chillwind Meat"] = true, --冰风奇美拉肉

	-- Commendation Signets
	["One Commendation Signet"] = true,
	["Ten Commendation Signets"] = true,
	["Horde Commendation Signet"] = true,
	["Alliance Commendation Signet"] = true,
	--海加尔山日常任务
	["Corrupted Dream Shards"] = true,
	["Corrupted Dream Shard"] = true,
	["Nordanaar Herbal Tea"] = true,
	["Dreamtonic"] = true,
	["Small Dream Shard"] = true,
	["Brinthillien"] = true,
	["Shard De-Harmonization"] = true,
	["Hyjalroot"] = true,
        ["Stockpiling Hyjalroot"] = true,

	--泰拉比姆香蕉任务
	["The Tel\'Abim Banana Transmutation!"] = true,
        ["The Tel\'Abim Banana Transmutation"] = true,
	["Ripe Tel\'Abim Banana"] = true,
	["Dream Dust"] = true,

	--达拉然任务
	["Major Magical Fortifications!"] = true,
        ["Large Brilliant Shard"] = true,

	--瑟银弹任务
	["Arrows Are For Sissies"] = true,
        ["Thorium Shells"] = true,

	--时光任务
	["Corrupted Sand"] = true,
        ["Sand in Bulk"] = true,

	--冬幕节雪球
	["Winterveil Magic"] = true,
	["Snowball"] = true,
	["Frostsaber Provisions"] = true, --霜刃豹的食物
	
} end )
L:RegisterTranslations("zhCN", function() return {
	--------------
	-- Gossip Menu
	--------------
	["Gossip"] = "自动交接重复任务（跳过闲聊）", -- Need translation
	["Automatically complete quests and skip gossip text"] = "蓝色问号的可重复提交的任务，按住shift（奖励1）/ctrl（奖励2）后再与NPC对话，交还任务时自动跳过闲聊窗口，直接完成任务",
	["Enabled"] = "启用",
	["Suspend/resume this module"] = "暂停/恢复该模块",

	--------------
	-- Gossip Text
	--------------
	["<Touch the unstable rift crystal.>"] = "<Touch the unstable rift crystal.>", -- Need translation, MC entrance
	["<Place my hand on the orb.>"] = "<Place my hand on the orb.>", -- Need translation, BWL entrance
--	["Transport me to the Molten Core, Lothos."] = "Transport me to the Molten Core, Lothos.",
	["Thank you, Stable Master. Please take the animal."] = "Thank you, Stable Master. Please take the animal.", -- Need translation, AV quest
	["With pleasure. These things stink!"] = "With pleasure. These things stink!", -- Need translation, AV quest
	["Trick or Treat!"] = "不给糖就捣乱！",
	
	-------------
	-- Quest Text
	-------------	
	-- Alterac Valley quests
	["Empty Stables"] = "补充坐骑",
	["Ram Hide Harnesses"] = "羊皮坐具",
	["Alterac Ram Hide"] = "奥特兰克山羊皮",
	["Ram Riding Harnesses"] = "山羊坐具",
	["Frostwolf Hide"] = "霜狼毛皮",
	["More Booty!"] = "取之于敌",
	["More Armor Scraps"] = "护甲碎片",
	["Armor Scraps"] = "护甲碎片",
	["Coldtooth Supplies"] = "冷齿矿洞的补给",
	["Irondeep Supplies"] = "深铁矿洞的补给",
	["Lokholar the Ice Lord"] = "冰雪之王洛克霍拉",
	["Stormpike Soldier's Blood"] = "联盟士兵的血",
	["A Gallon of Blood"] = "联盟之血",
	["Ivus the Forest Lord"] = "森林之王伊弗斯",
	["Storm Crystal"] = "风暴水晶",
	["Crystal Cluster"] = "水晶簇",
	["Call of Air - Slidore's Fleet"] = "天空的召唤 - 斯里多尔的空军",
	["Call of Air - Vipore's Fleet"] = "天空的召唤 - 维波里的空军",
	["Call of Air - Ichman's Fleet"] = "天空的召唤 - 艾克曼的空军",
	["Frostwolf Soldier's Medal"] = "部落士兵的勋章",
	["Frostwolf Lieutenant's Medal"] = "部落士官的勋章",
	["Frostwolf Commander's Medal"] = "部落指挥官的勋章",
	["Call of Air - Guse's Fleet"] = "天空的召唤 - 古斯的部队",
	["Call of Air - Jeztor's Fleet"] = "天空的召唤 - 杰斯托的部队",
	["Call of Air - Mulverick's Fleet"] = "天空的召唤 - 穆维里克的部队",
	["Stormpike Soldier's Flesh"] = "联盟士兵的食物",
	["Stormpike Lieutenant's Flesh"] = "联盟士官的食物",
	["Stormpike Commander's Flesh"] = "联盟指挥官的食物",
	
	--Mark of Honor quests
--	["For Great Honor"] = "",
--	["Concerted Efforts"] = "",
--	["Conquering Arathi Basin"] = "",
--	["Claiming Arathi Basin"] = "",
--	["Invaders of Alterac Valley"] = "",
--	["Remember Alterac Valley!"] = "",
--	["Battle of Warsong Gulch"] = "",
--	["Fight for Warsong Gulch"] = "",
--	["Alterac Valley Mark of Honor"] = "",
--	["Arathi Basin Mark of Honor"] = "",
--	["Warsong Gulch Mark of Honor"] = "",

	-- Felwood salves
	["Salve via Gathering"] = "采集换药膏",
	["Fel Creep"] = "魔藤",
	["Salve via Mining"] = "采矿换药膏",
	["Tainted Vitriol"] = "被污染的硫酸盐",
	["Salve via Skinning"] = "剥皮换药膏",
	["Patch of Tainted Skin"] = "被污染的毛皮",
	["Salve via Hunting"] = "狩猎换药膏",
	["Corrupted Soul Shard"] = "被污染的灵魂碎片",
	["Salve via Disenchanting"] = "分解换药膏",
	["Lesser Nether Essence"] = "次级虚空精华",
	
	-- Felwood plants
	["Corrupted Whipper Root"] = "被腐化的鞭根草",
	["Corrupted Songflower"] = "被腐化的轻歌花",
	["Corrupted Windblossom"] = "被腐化的迎风花",
	["Corrupted Night Dragon"] = "被腐化的夜龙草",
	["Cenarion Plant Salve"] = "塞纳里奥植物药膏",
	
	-- Thorium Shells -> Thorium Arrows
	["A Fair Trade"] = "公平交易",
	["Thorium Shells"] = "瑟银弹",

	-- Ravenholdt
	["Syndicate Emblems"] = "辛迪加徽章",
	["Syndicate Emblem"] = "辛迪加徽章",

	-- Cenarion
	["Encrypted Twilight Texts"] = "暮光密文信",
	["Encrypted Twilight Text"] = "暮光密文信",
	
	-- Argent Dawn
	["Minion's Scourgestones"] = "爪牙的天灾石",
	["Minion's Scourgestone"] = "爪牙的天灾石",
	["Invader's Scourgestones"] = "侵略者的天灾石",
	["Invader's Scourgestone"] = "侵略者的天灾石",
	["Corruptor's Scourgestones"] = "堕落者的天灾石",
	["Corruptor's Scourgestone"] = "堕落者的天灾石",
	["Bone Fragments"] = "白骨碎片",
	["Crypt Fiend Parts"] = "地穴魔的碎片",
	["Core of Elements"] = "元素之核",
	["Dark Iron Scraps"] = "黑铁碎片",
        ["The Long Night Is Not Over"] = "长夜未尽",
        ["Argent Dawn Valor Token"] = "银色黎明勇气勋章",
--	["Savage Fronds"] = "",
--	["Savage Frond"] = "",

	-- Timbermaw
	["Feathers for Grazle"] = "给格拉兹的羽毛",
	["Feathers for Nafien"] = "给纳菲恩的羽毛",
	["Beads for Salfa"] = "给萨尔法的珠串",
	["Deadwood Headdress Feather"] = "死木头饰羽毛",
	["Winterfall Spirit Beads"] = "冬泉灵魂珠串",
	
	-- Cauldron quests
	["Gahrron's Withering Cauldron"] = "盖罗恩农场的瘟疫之锅",
	["Writhing Haunt Cauldron"] = "嚎哭鬼屋的瘟疫之锅",
	["Felstone Field Cauldron"] = "费尔斯通农场的瘟疫之锅",
	["Dalson's Tears Cauldron"] = "达尔松之泪的瘟疫之锅",
	["Arcane Quickener"] = "奥术催化剂",
	["Ectoplasmic Resonator"] = "外膜震荡体",
	["Somatic Intensifier"] = "细胞增强剂",
	["Osseous Agitator"] = "骨质分离素",
	
	-- Gadgetzan
	["Water Pouch Bounty"] = "收集水袋",
	["Wastewander Water Pouch"] = "废土水袋",
	
	-- Thorium Brotherhood
	["Gaining Acceptance"] = "获得信任",
	["Dark Iron Residue"] = "黑铁残油",
	["Restoring Fiery Flux Supplies via Kingsblood"] = "炽热助熔剂的补给：皇血草",
	["Kingsblood"] = "皇血草",
	["Restoring Fiery Flux Supplies via Iron"] = "炽热助熔剂的补给：铁锭",
	["Restoring Fiery Flux Supplies via Heavy Leather"] = "炽热助熔剂的补给：重皮",
	["Incendosaur Scale"] = "熏火龙的鳞片",
	["Coal"] = "煤块",
	["Favor Amongst the Brotherhood, Dark Iron Ore"] = "兄弟会的好感 - 黑铁矿石",
	["Dark Iron Ore"] = "黑铁矿石",
	["Favor Amongst the Brotherhood, Blood of the Mountain"] = "兄弟会的好感 - 山脉之血",
	["Blood of the Mountain"] = "山脉之血",
	["Favor Amongst the Brotherhood, Core Leather"] = "兄弟会的好感 - 熔火犬皮",
	["Core Leather"] = "熔火犬皮",
	["Favor Amongst the Brotherhood, Fiery Core"] = "兄弟会的好感 - 炽热之核",
	["Fiery Core"] = "炽热之核",
	["Favor Amongst the Brotherhood, Lava Core"] = "兄弟会的好感 - 熔岩之核",
	["Lava Core"] = "熔岩之核",
	
	-- City faction
	["Additional Runecloth"] = "更多的符文布",
	["Additional Runecloth: Revantusk Tribe"] = "额外符文布：恶齿部族",
	["Additional Runecloth: Silvermoon Remnants"] = "额外的符文布：银月城遗迹",

	--["Additional Runecloth"] = "捐献符文布",
	["Runecloth"] = "符文布",
	
	-- Wildhammer faction
	["Troll Necklace Bounty"] = "巨魔部族项链",
	["Troll Tribal Necklace"] = "巨魔部族项链",
	["Frostsaber Provisions"] = "霜刃豹的食物",
	
	-- E'ko quests
	["Chillwind E'ko Item"] = "冰风魂精",
	["Chillwind E'ko Quest"] = "冰风魂精",
	["Frostmaul E'ko Item"] = "霜槌魂精",
	["Frostmaul E'ko Quest"] = "霜槌魂精",
	["Frostsaber E'ko Item"] = "霜刃魂精",
	["Frostsaber E'ko Quest"] = "霜刃魂精",
	["Ice Thistle E'ko Item"] = "冰草魂精",
	["Ice Thistle E'ko Quest"] = "冰草魂精",
	["Shardtooth E'ko Item"] = "碎齿魂精",
	["Shardtooth E'ko Quest"] = "碎齿魂精",
	["Wildkin E'ko Item"] = "枭兽魂精",
	["Wildkin E'ko Quest"] = "枭兽魂精",
	["Winterfall E'ko"] = "寒水魂精",

	-- Blasted Lands quests
        ["One Draenei's Junk..."] = "德莱尼的垃圾…",
        ["Imperfect Draenethyst Fragment"] = "不完美的德莱尼水晶碎片",
        ["Salt of the Scorpok"] = "厚甲蝎盐",
        ["Spirit of the Boar"] = "野猪之魂",
        ["Rage of Ages"] = "远古之怒",
        ["Spiritual Domination"] = "精神矍铄",
        ["Infallible Mind"] = "清晰的思想",
        ["Scorpok Pincers"] = "厚甲蝎螯",
        ["Vulture Gizzards"] = "秃鹫的砂囊",
        ["Blasted Boar Lungs"] = "诅咒之地的野猪肺",
        ["Basilisk Brain"] = "石化蜥蜴的大脑",
        ["Snickerfang Jowls"] = "弯牙土狼的颚骨",

	
	-- Zul'Gurub quests
	["Zulian, Razzashi, and Hakkari Coins"] = "祖利安、拉扎什和哈卡莱硬币",
	["Zulian Coin"] = "祖利安硬币",
	["Razzashi Coin"] = "拉扎什硬币",
	["Hakkari Coin"] = "哈卡莱硬币",
	["Gurubashi, Vilebranch, and Witherbark Coins"] = "古拉巴什、邪枝和枯木硬币",
	["Gurubashi Coin"] = "古拉巴什硬币",
	["Vilebranch Coin"] = "邪枝硬币",
	["Witherbark Coin"] = "枯木硬币",
	["Sandfury, Skullsplitter, and Bloodscalp Coins"] = "沙怒、碎颅和血顶硬币",
	["Sandfury Coin"] = "沙怒硬币",
	["Skullsplitter Coin"] = "碎颅硬币",
	["Bloodscalp Coin"] = "血顶硬币",
	["Zanza\'s Potent Potables"] = "赞扎的饮料",
	["Zandalar Honor Token"] = "赞达拉荣誉勋章",
	
	-- AQ War Effort (Horde)
	["The Horde Needs More Runecloth Bandages!"] = "部落需要更多符文布绷带！",
	["The Horde Needs More Mageweave Bandages!"] = "部落需要更多魔纹绷带！",
	["The Horde Needs More Wool Bandages!"] = "部落需要更多绒线绷带！",
	["The Horde Needs More Rugged Leather!"] = "部落需要更多硬甲皮！",
	["The Horde Needs More Thick Leather!"] = "部落需要更多厚皮！",
	["The Horde Needs More Heavy Leather!"] = "部落需要更多重皮！",
	["The Horde Needs More Purple Lotus!"] = "部落需要更多紫莲花！",
	["The Horde Needs More Firebloom!"] = "部落需要更多火焰花！",
	["The Horde Needs More Mithril Bars!"] = "部落需要更多秘银锭！",
	["The Horde Needs More Tin Bars!"] = "部落需要更多锡锭！",
	["The Horde Needs More Copper Bars!"] = "部落需要更多铜锭！",
	["The Horde Needs More Lean Wolf Steaks!"] = "部落需要更多瘦狼排！",
	["The Horde Needs More Spotted Yellowtail!"] = "部落需要更多斑点黄尾鱼！",
	["The Horde Needs More Baked Salmon!"] = "部落需要更多烤鲑鱼！",
	
	-- AQ War Effort (Alliance)
	["The Alliance Needs More Linen Bandages!"] = "联盟需要更多亚麻绷带！",
	["The Alliance Needs More Silk Bandages!"] = "联盟需要更多丝质绷带！",
	["The Alliance Needs More Runecloth Bandages!"] = "联盟需要更多符文布绷带！",
	["The Alliance Needs More Medium Leather!"] = "联盟需要更多中皮！",
	["The Alliance Needs More Thick Leather!"] = "联盟需要更多厚皮！",
	["The Alliance Needs More Stranglekelp!"] = "联盟需要更多荆棘藻！",
	["The Alliance Needs More Purple Lotus!"] = "联盟需要更多紫莲花！",
	["The Alliance Needs More Arthas' Tears!"] = "联盟需要更多阿尔萨斯之泪！",
	["The Alliance Needs More Copper Bars!"] = "联盟需要更多铜锭！",
	["The Alliance Needs More Iron Bars!"] = "联盟需要更多铁锭！",
	["The Alliance Needs More Thorium Bars!"] = "联盟需要更多瑟银锭！",
	["The Alliance Needs More Rainbow Fin Albacore!"] = "联盟需要更多彩鳍鱼！",
	["The Alliance Needs More Roast Raptor!"] = "联盟需要更多烤迅猛龙肉！",
	["The Alliance Needs More Spotted Yellowtail!"] = "联盟需要更多斑点黄尾鱼！",
	
	-- AQ War Effort Items
	["Linen Bandage"] = "亚麻绷带",
	["Wool Bandage"] = "绒线绷带",
	["Silk Bandage"] = "丝质绷带",
	["Mageweave Bandage"] = "魔纹绷带",
	["Runecloth Bandage"] = "符文布绷带",
	["Light Leather"] = "轻皮",
	["Medium Leather"] = "中皮",
	["Heavy Leather"] = "重皮",
	["Thick Leather"] = "厚皮",
	["Rugged Leather"] = "硬甲皮",
	["Purple Lotus"] = "紫莲花",
	["Stranglekelp"] = "荆棘藻",
	["Arthas' Tears"] = "阿尔萨斯之泪",
	["Firebloom"] = "火焰花",
	["Peacebloom"] = "宁神花",
	["Copper Bar"] = "铜锭",
	["Tin Bar"] = "锡锭",
	["Iron Bar"] = "铁锭",
	["Mithril Bar"] = "秘银锭",
	["Thorium Bar"] = "瑟银锭",
	["Lean Wolf Steak"] = "瘦狼排",
	["Spotted Yellowtail"] = "斑点黄尾鱼",
	["Baked Salmon"] = "烤鲑鱼",
	["Roast Raptor"] = "烤迅猛龙肉",
	["Rainbow Fin Albacore"] = "彩鳍鱼",
	
	-- Commendation Signets
	["One Commendation Signet"] = "一枚荣誉徽章",
	["Ten Commendation Signets"] = "十枚荣誉徽章",
	["Horde Commendation Signet"] = "部落荣誉徽章",
	["Alliance Commendation Signet"] = "联盟荣誉徽章",

	--海加尔山日常任务
	["Corrupted Dream Shards"] = "腐化的梦境碎片",
	["Corrupted Dream Shard"] = "腐化梦境碎片",
	["Nordanaar Herbal Tea"] = "诺达纳尔草药茶",
	["Dreamtonic"] = "梦境酊剂",
	["Small Dream Shard"] = "小型梦境碎片",
	["Brinthillien"] = "明亮梦境碎片",
	["Shard De-Harmonization"] = "分片去协调",
	["Hyjalroot"] = "海加尔根",
        ["Stockpiling Hyjalroot"] = "储存海加尔根",

        --泰拉比姆香蕉任务
        ["The Tel\'Abim Banana Transmutation!"] = "泰拉比姆香蕉转化术！",
        ["The Tel\'Abim Banana Transmutation"] = "泰拉比姆香蕉转化术",
        ["Ripe Tel\'Abim Banana"] = "成熟的泰拉比姆香蕉",
        ["Dream Dust"] = "梦境之尘",

	--达拉然任务
	["Major Magical Fortifications!"] = "大型魔法防御工事",
        ["Large Brilliant Shard"] = "大块魔光碎片",

	--瑟银弹任务
	["Arrows Are For Sissies"] = "胆小鬼才用弓箭！",
        ["Thorium Shells"] = "瑟银弹",

	--时光任务
	["Corrupted Sand"] = "腐化之沙",
        ["Sand in Bulk"] = "成堆沙子",


	--冬幕节交雪球任务
	["Winterveil Magic"] = "冬幕节魔法",
	["Snowball"] = "雪球",
	["Chillwind Meat"] = "冰风奇美拉肉",
	["Shardtooth Meat"] = "碎齿熊肉",
} end )