# WOW1.18AddOns
乌龟服 1.18 插件集合（WoW 1.12.1 客户端）。

## 注入的 DLL

客户端启动时注入以下 DLL（不在仓库内，需自行放入游戏目录并通过启动器加载）：

- **SuperWoWhook.dll**（SuperWoW，balakethelock）：最多的 Lua 接口（法术信息、光环法术 ID、GUID、施法事件等）。检测：`SpellInfo ~= nil`。乌龟捆绑 1.5.1，上游 2.2；2.0 后的新函数逐个判空，3.0 未发布不要用。
- **UnitXP_SP3.dll**（UnitXP SP3）：唯一能提供精确距离和视线（LOS）的来源，对敌方也有效。检测：必须用 `pcall(UnitXP, "inSight", "player", "player")`（原版 `UnitXP(unit)` 本来就存在，`UnitXP ~= nil` 什么也证明不了）。
- **nampower.dll**（Nampower）：修施法排队缺陷，排队自动生效。检测：`QueueSpellByName ~= nil`，版本 `GetNampowerVersion()`。乌龟捆绑 2.19.0；新版追加接口（GetSpellRec、GetItemStats、GetUnitData 等）需版本门控，不要在 2.19 上假设存在。
- **Interact.dll**：只有两个按键绑定（交互键），没有 Lua 接口。
- **VfPatcher.dll**：纯二进制补丁 + 其他 DLL 的加载器，没有 Lua 接口。

只有 SuperWoW、UnitXP、Nampower 向插件提供 Lua 接口。所有用到 DLL 功能的插件都保留原版回退：DLL 不在时功能降级，不报错、不破坏原版行为。

完整接口、检测、原版回退、版本门控见 DLL 特性研究：`~/workspace/research_notes/turtle-wow-dll-features-20261128-0829/report.md`（页面：DLL 特性一览）。

## 兼容写法（插件内统一用的门控模式）

```lua
local hasSuperWoW = SpellInfo ~= nil
local hasUnitXP  = pcall(UnitXP, "inSight", "player", "player")
local hasNampower = QueueSpellByName ~= nil
-- 再逐个函数判空：if UnitNameplate then ... end，if GetUnitData then ... end
-- 距离：UnitXP > SuperWoW UnitPosition（仅友好）> CheckInteractDistance
-- 视线：UnitXP > 施法失败报错后标记 8 秒
-- 法术信息：SuperWoW SpellInfo > Nampower GetSpellRec（需版本门控）> 法术书格子扫描
```

## 插件之间的调用关系

加载顺序由 `.toc` 的 `Dependencies` / `OptionalDeps` 保证，缺了声明会先加载后定义，启动就报错。`!Libs` 是所有库的集合（Ace2、Babble、Gratuity、Dewdrop、Tablet、SpecialEvents 等），名字带 `!` 所以最先加载；凡是用 `AceLibrary(...)` 的插件都必须直接或间接依赖它。

`IsBuffActive` 已合进 `!Libs`（`SpecialEvents-Aura-2.0`）：原来有两个实现，`!Libs` 里一个（每次调用都扫 tooltip，又慢又用模式匹配），独立插件一个（有 SuperWoW 时直接读法术 ID，零 tooltip）。2026-11-28 已把快的那个合进库，独立插件删了，`Automatonex` 的 `.toc` 改为依赖 `!Libs`。

## 插件修复记录

2026-11-28 起按审计逐项修稳定性问题（数据丢失、报错、功能失效、DLL 回退缺失），已推送的批次见提交历史（`git log --oneline`）。修复原则：稳定性优先；DLL 功能只在更有效时用，且保留原版回退；不改动原版 API 调用为 DLL 专属调用；不删回退分支。

## 插件处理规则

处理插件时一律按这些规则，不用再问。规则来自 roy 的指令和历次教训。

### 数据来源：DLL 优先，游戏优先，硬编码最后

- **DLL 优先**：已加载的 DLL（SuperWoW、UnitXP、Nampower）提供更快、更准的函数和数据，优先用；没有 DLL 时才用老办法（提示框扫描、聊天解析、硬编码）做回退。回退分支不许删。
- **游戏能给的就不硬编码**：数值、名字、文本一律从游戏读（API、事件、游戏自带的本地化名字和文本），不许写死。
- **自定义法术/增益不许一个一个预设**：乌龟自定义技能很多，逐个硬编码名字预设不过来。改用通用办法：按法术 ID 匹配（SuperWoW 的 `UnitBuff` 第 3 返回值、`UnitDebuff` 第 4 返回值就是法术 ID），或 DLL 读数。
- **DLL 按最新版来**：以最新版 DLL 的文档为准写调用，逐个函数判空（`if GetSpellIdForName and SpellInfo then`），老版本没有该函数时走回退，不报错。
- **人物数据不许进插件**：插件必须在运行时调用返回表的 DLL 函数，读实时表，用完立即取值；表是复用的、不许存快照、不许把他的人物数据烤进插件。只需要字段名（结构），不需要他的数据。

### 动手前：核对真源文件

- 动手前先把真源文件拿到手，逐行核对，确认无误再动。搜索结果、旧版本、别的分支的格式都不能当作当前版本的格式。
- 代码里的“不许”优先于一切“可以”：注释、驱动、DTS 里写着“不要这么做”，那就 veto，不管别的几处看起来多支持。
- 不用设备去发现源码已经写明的东西。设备上的数据只用来确认源码已定下的结论，不用来发现结论。
- 不知道就去问 Copilot（浏览器里登他的号问），不许猜。推断要标明是推断，不许把推断当事实说。

### 怎么改：兼容优先，稳定优先

- **兼容三件套**：DLL 快路必须判函数存在才走；原版读数留着做回退；硬编码留着做最后的回退。签名、返回约定、默认开关状态不许变。
- **稳定性优先，性能第二**。
- **死代码全删，不用问**：确认无用的死代码（死局部变量、死函数、死注释块、死分支）全部删掉，不用逐项请示。全局函数不许批量删（很多是 `/run` 命令、斜杠命令处理、暴雪 API 覆盖、XML 处理）。
- **重复的地方选最优的，多余的不要**：多个插件/模块/方法做同一件事，挑最好的一个留下来，其余的删掉。被代替的单体插件就能删。
- **一次只改一个变量**，除非他下令批量。一次改动涉及几处，要一次说清全部改动，不许一会这一会那。
- **一个毛病发现了，同类问题全扫一遍**，不用他再提醒。修整个类别，不只修单个实例。
- **合理的原来直接优化，不问；原来就不合理的，再跟他说**。本来就能显示、能用的功能，不许反问“怎么显示”。只有原来就不合理的，才向他汇报。

### 不许碰的

- 不许用上游版本覆盖任何 `.lua` 文件：他自己的改动（比如某个插件里的售价修复）会丢。
- `domspellfix` / `WhaleWow`：代码上不许碰。`Interact`：以后再说。
- 中文以外的语言文件：已停（2026-11-28 起），只做中文语言文件的补全和删除，不恢复其他语言。
- 不许把人物数据、密码、密钥写进任何文件。

### 通知

- 任务完成前不发任何信息，除非卡住（需要他决策或提供东西才能继续）或者完成。进度汇报、中间状态一律不发。


### 报错修复流程

- **先数全，再开工**：说“全部插件”之前，先枚举全部 `.toc` 目录，对照检查报告逐项核对，漏一个都不算“全部查过”；报告里只点名不算数，以目录清单为准。
- **先读报错，再动代码**：报错文本、数量、调用堆栈先看清。数量大的先修（每次悬停都报的比只报一次的急）；调用堆栈指出哪一行、哪条调用链，先顺着堆栈找。
- **找根因，分清新旧**：报错分三类——原来就有的缺陷、我们的改动引入的、我们的改动暴露出来的（改了加载顺序、改了调用路径，把原来睡着的缺陷叫醒了）。他的原始插件几乎无报错，默认先怀疑自己的改动，拿证据说话，不许凭感觉定性。
- **Lua 5.0 兼容必查**：游戏客户端是 Lua 5.0。每次改动都要查：不许十六进制字面量（`0x2` 这种，5.0 读成 `0` + `x2`，直接报语法错）；`bit.` 调用必须先确认客户端环境里有（1.12 客户端自带 `bit`，确认过的调用不用加守卫）；没确认来源的不许裸调；不许 Lua 5.1+ 语法（`//`、`goto`、`\z` 转义等）。**查法是 grep，不是跑测试**：Lua 5.4 能跑过的代码，5.0 未必认，测试通过不等于客户端能跑。
- **修完对照报错文本核对**：修复要能解释报错里的每一行（为什么是 nil、为什么类型对不上、为什么找不到），对不上的不算修好；修完按报错的触发路径再走一遍（悬停、进游戏、对话、接任务）。
- **一个毛病，同类全扫**：修完一个报错，同一类问题全仓库扫一遍（十六进制、`bit.`、StatCompare 调用、提示框钩子、邮件钩子、GetItemInfo 解包位置、Lua 5.1+ 写法），不用他再提醒。
- **推之前先过 Lua 5.0 的关**：推送前 grep 确认改动文件里没有十六进制字面量、没有未确认来源的 `bit.` 调用、没有 5.1+ 语法；luaparser 只当语法初筛，不当 5.0 的证明。推送用 push-wow.py，推完按树 API 核对。

## 插件进度总表（2026-11-28）

一插件一行：功能、修了什么、优化了什么、做到哪一步。`已完成` = 该插件已知的审计问题已修完（进游戏验证后才算最终确认）；`部分` = 还有已知未修项；`未动` = 没发现问题或还没排到。详细改动见提交历史（`git log --oneline`）。

| 插件 | 功能 | 修复内容 | 优化内容 | 状态 |
| --- | --- | --- | --- | --- |
| !Libs | 函数库，供其他插件调用：IsBuffActive(增益名，单位)、GetSpellInfo 等，内含 Ace2 等库。示例：IsBuffActive("假死", "player")。依赖：无；可选依赖：Warmup、BugGrabber。 | 删未用的 Babble-Zone-2.3（文件夹 + toc 行）；MyLib GetSpellInfo 改为有 SuperWoW 时委托它（!Libs 副本也补了委托）；Gratuity-2.0 加载包 pcall；IsBuffActive 快版合进 SpecialEvents-Aura-2.0，独立插件删了；wowAPI：CLASS_ICON_TCOORDS 缺键补、UpdateColors 不再每载重建、GetSpellInfo 缓存键、GetSpellName 空值；删死代码 UnitHasAura（无调用）；Dewdrop-2.0 与 Hewdrop-2.0 核对后都留（调用方不同，删任一个都断）；SpecialEvents-Mount-2.0 坐骑检测逻辑修好（内层循环原来不匹配就 break，只测 Mount_List 第一个条目，且每个槽位都覆盖之前结果，改成全表全槽扫描，任一增益贴图命中任一条目即判定上马）；IsBuffActive 逐槽提示框回退（法术 ID 解析不了的光环如风怒图腾，改提示框扫描补名字）；IsBuffActive 第 1 返回值改层数（applications，单层为 1；if 判断仍兼容）；层数比较报错：仓库内 6 处调用全是真值判断无比较，报错只能来自宏 `IsBuffActive(...) > N`（无增益返 nil），宏里比较前先 `(IsBuffActive(...) or 0)`；Waterfall 拖拽图标纹理改第 9 返回值| SpecialEvents-Mount-2.0 坐骑检测逻辑修好（内层循环原来不匹配就 break，只测 Mount_List 第一个条目，且每个槽位都覆盖之前结果，改成全表全槽扫描，任一增益贴图命中任一条目即判定上马）；SpecialEvents-Aura-2.0 玩家光环扫描改 spellID 快路径（UnitBuff/UnitDebuff 取法术 ID 再 SpellInfo 取名，无 spellID 的槽逐槽提示框回退，无 SuperWoW 时原回退分支保留） | 已完成 |
| Accountant | 记录金币收支明细：打怪、任务、卖东西的收入，修理、买东西的支出，组队分到的金币也记，点小地图图标查看账本，金币去向随时可查，帮你管住花销。依赖：无。 | QM_Print → ACC_Print；覆盖检查：Tab3 尺寸 off-by-one 修（各 tab 调自身）；NiceCash 金/银/铜改 GOLD/SILVER/COPPER 全局；多处全局改 local | — | 已完成 |
| AdvancedTradeSkillWindow2 | 强化专业制造窗口：配方排队批量制作，自动算材料缺口，列出背包、银行、小号与商人处的材料来源，缺的材料可生成购物清单并看拍卖价，支持自定义排序与搜索。依赖：无；可选依赖：AtlasLoot。 | 删 ATSW_TEST 死全局；GetAttributes 字体串判空、循环加界 | — | 已完成 |
| ArchiTotem | 萨满专用：把大地、火焰、水、空气四系图腾放到 4 个快捷条上，一键施放，各系图腾分开管理，换图腾不用翻法术书，可自定义位置、按键与显示方式，仅萨满可用。依赖：无。 | GetSpellId 判空；冷却显示空转已接 CooldownFrame_SetTimer、过期图腾改收集后删、空按钮施法加判空；覆盖检查：删死代码（空 /tooltip 命令、死局部、3 个空事件注册、加载时调试打印）；GetSpellId 改 plain-find（frFR 风怒图腾名含 `-`，pattern 匹配永远找不到） | GetSpellId 结果缓存（SPELLS_CHANGED 清空）+ 切换时重复查改为查一次；OnUpdate 从每个按钮移到 ArchiTotemFrame，只跑一份 | 已完成 |
| Atlas | 副本地图浏览器：查看各副本、团队副本的地图与首领位置，下拉菜单切换地图，支持乌龟服副本。依赖：无；可选依赖：Titan、myAddOns、EarthFeatureFrame。 | Atlas_Refresh 判空（未知区域）；覆盖检查：删死代码（zUI 层级注释块、PLAYER_LOGIN 空注册、死 CtrlToggle） | — | 已完成 |
| AtlasLoot | 查看副本、团队、阵营、PvP 与套装掉落：各首领可能掉落的物品、掉率与来源，制作与声望物品也收录，可搜索。依赖：无；可选依赖：Atlas、AtlasLoader、Ace2 等 9 个库。 | 物品贴图取 GetItemInfo 第 9 个返回值（2 处）；ContainerItem_OnClick 与 GetChatLink 加 GetItemInfo 判空（未缓存即点/聊天链接不再报错）；纹理改第 9 返回值（原第 10 是 TBC 才加的卖价，1.12 第 9 才是纹理，图标空白）| 删 Search 搜索法术/附魔分支里恒为真的 `if not spellName` 死条件 | 已完成 |
| AtlasQuest | 在 Atlas 地图上显示各副本任务：任务名、等级、接取位置与奖励，查副本任务不用翻网页。依赖：Atlas；可选依赖：AlphaMap、myAddOns、AtlasLoot。 | 阵营改游戏读数（UnitFactionGroup）；explode 未定义改本地 AQ_Split；AtlasMap 为空时 GetDungeonIndex 返回 -1；删 5258 行死文件 AtlasQuest_Items.lua（未加载、零引用）；未用的 itemLevel 变量改名 itemReqLevel（第 4 返回值是需求等级，无行为变化） | — | 已完成 |
| Attackbar | 近战攻击计时条：显示主手、副手下次挥击倒计时、武器速度与目标距离，双持两把武器各算各的，方便卡挥击节奏，盗贼、战士等近战职业都用得上。命令：/abar。依赖：!Libs。 | MISSES 只在近战未命中文本时调 Abar_selfhit（锚定“你没有击中”开头，区分自动射击）；打断/失败藏条改只在读瞄准射击时藏主手条（瞬发技能失败如 GCD/冷却未好时不再藏条）；tmrText 每帧 SetPoint 改开条时设一次；UseAction 钩子两分支合并（SpellInfo 要数字 ID，槽位给不出，无法真正调用）；OnUpdate 每帧 getglobal+字符串拼接改开条时缓存到条上，倒计时文本只在 0.1 秒值变化时 SetText，Show/Hide 只在状态变化时调；Abar_spellhit 匹配到战斗模板即停 | 瞄准射击耗时计算：buff/debuff 各自早停（列表结束或 4 个加速 buff 全找到 / 找到舌吻诅咒即停），原来每发扫 32+32 次；命中判断改事件本身（SELF_HITS 只在命中时触发，不再匹配文本）；语言诅咒拼错修好（0.5×分支恢复）；Abar_GetAimedCastTime 的 buff/debuff 改法术 ID 匹配（SuperWoW UnitBuff 第 3 返回值/UnitDebuff 第 4 返回值），内怒仍贴图匹配（三个候选 ID 冲突，不猜），无 SuperWoW 时贴图回退；性能：每帧两次 getglobal + 字符串拼接改开条时缓存；倒计时文本只在 0.1 秒值变化时格式化；Abar_spellhit 14 个模板匹配后早停| 已完成 |
| AuldLangSyne | 好友备忘录：记录好友、公会成员与黑名单玩家，显示上次相见是几天前，好友上下线都会记录时间，可查看好友、公会与黑名单列表，鼠标悬停可看备注。依赖：!Libs。 | 好友查询回退、空名字中断、向下删好友；ShowIgnore/ShowGuild 循环修了；覆盖检查：length 全局改 local | — | 已完成 |
| Automatonex | 自动操作工具箱：自动修理、自动释放灵魂、自动接受复活与组队邀请、自动交接任务、自动喊话组人、自动复活队友等，可在设置里开关。依赖：无；可选依赖：!Libs、Ace2、pfQuest、SuperIgnore 等。 | TurnOnAutoloot 逻辑反了；KneelToQueen/AlertCombat 改用全局 IsBuffActive（UnitBuff 在 1.12 只返回贴图）；toc 补 OptionalDeps；Gossip.lua:173 faction 未定义改 UnitFactionGroup("player")；Superwow.lua Clickthrough/SetAutoloot/SpellInfo/SetMouseoverUnit 逐个加判空；Unlock.lua GetSpellInfo 返回值按实际修（删图标比对，只留名字匹配）；AutoOpenBag.lua:68 确认非死代码，加判空；S_AlreadyKnown 守卫 hooksecurefunc、拍卖/商人分支重构（一次求值，颜色重置）；Tooltip.lua 两处 select() 改解包；Wuss 语言表修（中文写进 enUS 值，改 enUS=true+新增 zhCN 表）；AutoOpenBag 恢复 CRLF；ProcDoc 修复 Lua 5.0 报错：`#` 长度运算符是 5.1 才有的，1.12 客户端不认，`names[#names + 1]` 改 `table.insert`| ProcDoc：法术→动作槽缓存（每检 1 次 GetActionTexture 校验，槽位变了才重扫 120 槽）；Tooltip：物品数量按链接缓存，BAG_UPDATE 清空（原来每次提示都全扫背包）；KneelToQueen 减益得失改 PLAYER_AURAS_CHANGED + IsBuffActive，聊天作回退；Dismount 形态检测改 GetShapeshiftFormInfo 读当前形态图标（删硬编码图标表，覆盖枭兽/生命之树；坐骑检测仍用提示框速度词，无 IsMounted API）；QuestAnnouncer 删硬编码“已杀死”分支，两个游戏全局格式串依次试；ProcDoc：贴图改 DLL 读数（GetSpellIdForName→SpellInfo 取图标，硬编码贴图作回退）；施法成功改 Babble 本地化名比对；KeepOnline：取消小退改 CancelLogout；物品数量改 GetItemCount（Purchases、Tooltip、AtlasLoot、PallyPower、HunterBar、Automatonex Gossip）；性能：ProcDoc 贴图与法术书下标缓存 + 计时器 0.1 秒节流；Superwow 只在 Shift 变化时调 SetAutoloot；ClearCache gcinfo 1 秒节流；ZoneInfo 输入不变早退；Range 节流修好；PicoPoisons 附魔缓存；WorldBuffs 倒计时前缀缓存；Dismount string.lower 提出循环；SpellBookTag SetOwner 移出循环；KneelToQueen/DrunkTracker/1invall/Unshapeshift 改 plain-find；Boomtime 文本不变跳过；Follow/Invite 关键字模式缓存；Gossip 每格只取一次链接；RandomMount 用 table.getn；CancelBuff 单次 32 槽反向扫；ExpShow 只在经验条时重算；QuestAnnouncer 无斜杠早退；S_AlreadyKnown 一次提示框取两标志；Unlock 缓存开锁槽位| 已完成 |
| BaudErrorFrame | 改进的报错框：拦截插件报错弹窗并集中显示，带提示音，提示音可在设置里开关，可逐条查看、清空与复制错误信息，不再被原版弹窗打断，方便定位问题。依赖：无。 | 删死全局 BaudErrorFrameScrollValue；覆盖检查：详情框标题 QUEST_DESCRIPTION 改“错误详情”；提示音开关加上（斜杠 /error sound + 窗口内提示音复选框，存 SavedVariables 默认开；原 EnableSound 硬编码 true 且 toc 无 SavedVariables，开关存不住） | — | 已完成 |
| BetterCharacterStats | 角色面板属性增强：显示基础、近战、远程、法术、防御等更多属性统计，各系法术加成与抗性也看得到，下拉菜单切换分类，数值一目了然，替代原版简陋的属性面板。依赖：无。 | 德鲁伊形态改游戏读数（GetShapeshiftForm），贴图作回退 | 提示框 TextLeft 行框体缓存（17 处 getglobal 改查表）；性能：17 处提示框行查找改共享缓存| 已完成 |
| BigWigs | 团队副本 BOSS 技能预警：首领技能计时条、警报与喊话，覆盖熔火之心、黑翼之巢等团队本，计时条样式可调。依赖：无；可选依赖：!Libs、Ace2、FuBar 等 19 个库。 | KaraFrame.xml 错引 SaySapped.lua → KaraSay.lua；MageTools args.texture；ChessFight 只认 SUPERWOW_VERSION；Core.lua:800 enabletrigger 无界增长改拼新表；raidZones 补 Karazhan/Black Morass/Blackrock Spire/Dire Maul/Onyxia's Lair；4 处 `not type(x) == "string"` 死守卫改 `type(x) ~= "string"`；Bars.lua 恢复 CRLF（早前编辑剥掉，全文件 1317 行 diff），只留 c7 修复| MageTools 灼烧/点燃层数改法术名识别（SpellInfo + Babble-Spell 本地化名），贴图作回退；FRBuffMacro 改 spellID 扫描；KaraSay 减益名改 spellID→SpellInfo，提示框作回退；Thaddius 正负电荷改法术名识别（SpellInfo + Babble-Spell），贴图作回退；Sentinels 哨兵技能改全槽扫描（法术名+贴图一次建表，不再只看 1 号槽）；CommonAuras 自身增益改 PLAYER_AURAS_CHANGED + 法术名（6 个已核实，隐形/无敌药水/烟雾弹 3 个 Babble-Spell 没有，仍走聊天） | 部分：153 个 enUS 语言文件待中文收尾 |
| BuffTool | 战斗增益触发监视：特效触发（如风怒、饰品）时显示大图标与倒计时，主要支持萨满、术士、牧师，饰品触发也支持，法师等职业支持还在完善中，图标醒目。依赖：无。 | `ture` → `true`；RefreshTimeBySpell 循环修了；Surge_Casted_Token“你得奥术涌动”→“你的奥术涌动”（roy 定，英文版是“Your Arcane Surge”）；覆盖检查：zhCN Berserking 死条目改“狂暴”；6 处字面 string.find 改 plain-find；DebugAllBuffTexture 表改 texture[1]；HandleAuraByName 空 texture 守卫；删重复 L[resisted]；toc 补 Title-zhCN/Notes-zhCN | 层数改游戏读数（UnitBuff 第 2 返回值），文本解析作回退 | 已完成 |
| Buffalo | 自定义增益/减益显示：增益、减益与武器附魔分开排布，增益与减益按类型分组显示，可调位置、大小、持续时间与过滤规则，替代原版头像旁的图标。依赖：!Libs。 | BuffaloOptions 三个分类的“Verbose Timers”开关全写错键（buff），减益段改 debuff、武器段改 weapon；24–31 号按钮重复核对后不成立（ButtonIterator 各产出一次，CreateBuffButtons 只跑一次） | 驱散类型边框只对减益按钮查（原来每个按钮都查一次 GetPlayerBuffDispelType）；Ctrl+点击加 DebuffFilter 改读 GetPlayerBuffName(button.buffIndex)，不再读提示框 TextLeft1（2026-11-29 目录选优）；BuffButton_OnUpdate 计时器重置（untilCancelled/BuffFrameUpdateTime 分支原来每帧重设 N/A 文本），Duration 文本框缓存到按钮上 | 已完成 |
| BuyEmAll | 商人处批量购买：点 Max 买到上限、点 Stack 买满一整组，不用反复点击，买满一组不用数着点，买材料、箭矢、子弹时省事，商人处买东西必备。依赖：!Libs。 | GetItemInfo 解包错位（2 处）；FreeBagSpace 解包错位修（原按 TBC 顺序右移一位，特殊包判定全失效，空槽分支对字符串做算术，商人处买可堆叠物品即报错）| — | 已完成 |
| ChatMOD | 聊天增强：时间戳、频道名缩写与隐藏、彩色名字、点击名字邀请、链接、自己名字高亮、鼠标滚轮翻页、编辑框快捷键等，聊天更顺手，记录也更清晰。依赖：无。 | 默认存储删作者自带人物数据（改空表）；删死代码 SCCN_HC_CHARACTER、ClassNumToRGB、ChanRewrite、SCCN_ILINK、SCCN_INIT_CHANNEL_LOCAL | 每条聊天只取一次 UnitName("player")（原来逐词调）；Hardcore 12 条模式串先 plain-find 过滤；SCCN_ChatFrame_OnUpdate 按钮引用缓存（原来每帧拼串 + getglobal）；昵称颜色只查一次 | 已完成 |
| ChatMats | Alt+左键点专业制造或附魔图标，把该配方所需材料清单发到当前聊天框，支持制造与附魔两个窗口，材料数量也一并列出，问材料、报清单不用手打，组队做东西更方便。依赖：无。 | GetCraftProduct 4 个变量加 local；FormatReagent 两分支 link/reagCount 判空；SendChatMsg 产品加 `or ""`；DoOnClickTrade Shift 插入与 Ctrl 试穿加 link 判空；覆盖检查：删死 ADDON_LOADED 分支与死 .setn 赋值 | — | 已完成 |
| DebuffTimers | 目标减益计时：在目标头像旁显示你上的减益剩余时间，支持破甲、点燃、毒药等持续伤害与控制效果，时间到自动消失。依赖：无；可选依赖：DPSMate、pfUI 等 7 个插件。 | DR 免疫走不到：StartDR 上限 3 改 4（factor[4]=0 免疫才到得了）；GetTalentInfo(2,10) 读两次改读一次共用；覆盖检查（2026-11-30）：无新增问题 | pending 队列空时跳过每帧遍历；UpdateDebuffs 每 0.1 秒只扫一次目标减益（16 次 tooltip），原来每个计时器扫 16 次；减益名改 DLL 读数（UnitDebuff spellID→SpellInfo），提示框作回退；施法失败改 plain-find 游戏给的法术名（旧 %a 模式中文永远匹配不上） | 已完成（非目标单位处理按原版功能不在范围） |
| EkBomb | 炸弹类减益大字警报：中炸弹、活体炸弹等时弹出醒目窗口与倒计时，各炸弹提示可在设置里开关。供其他插件调用：EkBomb_Show("大字", "小字", 秒数)。依赖：无。 | toc 只声明 EkBomb_Status，代码里 9 个保存变量全没进声明，9 个全补进 SavedVariables（禁用炸弹重进又启用就是这个原因）；覆盖检查（2026-11-30）：无新增问题 | 闪烁关掉时停掉闪烁计时器（原来 SetOpacity 每帧跑）；炸弹匹配改减益名识别（UnitDebuff spellID→SpellInfo），文本作回退 | 已完成 |
| EquipCompare | 装备比较：鼠标悬停物品时，并排显示与已装备同部位物品的属性对比，买装备、选奖励前先看。命令：/eqc。依赖：无；可选依赖：Cosmos、LootLink 等 6 个库。 | Khaos 同步未定义 EquipCompare_ShiftupMode 改 EquipCompare_Shiftup | — | 已完成 |
| FancyAH | 拍卖行卖东西时，右键点击背包物品直接放入出售栏，不用拖动；只在拍卖行出售界面生效，平时右键用法不变，适合经常摆拍卖的玩家。依赖：无。 | 覆盖检查（2026-11-30）：无新增问题 | — | 已完成（无违规） |
| FocusFrame | 在屏幕上显示一个可移动的焦点头像框，Ctrl+Alt+左键点单位设为焦点，点空白处清除；命令 /focus、/tarfocus、/clearfocus、/fcast。依赖（可选）：MobHealth3。 | MobHealth 判错对象（改 MobHealth3）、同名宠物标志、团队标记空值、单键清理失效、GUID 不再截断、血量空值、下拉框空名、重置保留配置、/fmcast 要求空格+非空；SpellCore 过期条目倒序删、减益边框空值回退；toc 补 OptionalDeps: MobHealth3；SpellCore：双重加载守卫改真名、引导 DoT 捕获组改对、checkforCastTimeModBuffs 只真匹配才 return、combatlogParser 加 Focus 判空、fchannelpDot 确认在用（留注释）；SlashCommands 保存旧脚本链式调用、FocusUnitName 为 nil 调 ClearFocus()；EnemyFrames getPrioBuff 判空、Round 恢复四舍五入实现、ENEMYFRAMESPLAYERDATA 判空；ClickCast GetMouseFocus 判空、LUFMO 判空、回退原 FocusFrame_OnClick；ClassPortraits coords 判空；Loader 删永远为真 assert、遍历删字段改先收集 | 施法条 OnUpdate 每帧是设计（要平滑动画）；核心 OnUpdate 已 0.3 秒节流、SpellCore 已 0.39 秒、EnemyFrames 已 0.1 秒；增益名改 spellID→SpellInfo（提示框作回退），FITEM 找物品改 GetItemInfo（未缓存时提示框作回退）；SetFocusAuras 的 spellID 改由循环直接传（SyncBuff 不再每条光环重调 UnitBuff/UnitDebuff） | 已完成 |
| FocusFrame_TargetCastbar | 在目标和焦点头像旁加一条施法条，显示正在读的法术和进度；按住 Shift+左键拖动位置；隐藏用 /run TargetCastbarShow=false。依赖：FocusFrame。 | UnitIsDead("target")、arg5 判空、FocusCastBar 按名扫 GUID；SuperWoW SpellInfo 守卫；版本检查 GetAddOnMetadata/tonumber 判空；assert 改优雅 return；分支检测改 SpellInfo ~= nil（不用 SetAutoloot 代理）；删 SetAlpha 空操作；Frames.lua FocusFrame 为 nil 不建条、FocusFrameDB 判空；覆盖检查（2026-11-30）：无新增问题 | 施法条法术名/图标缓存到施法条目（原来每帧调 SpellInfo）；施法者名事件到达时取好（原来每帧 UnitName(guid) 扫表）；性能：每帧 SpellInfo 和 UnitName 全表扫描改缓存| 已完成 |
| GFW_AdSpace | 鼠标悬停物品时，在提示里显示配方出处、商人售价和声望物品信息，帮你避开拍卖行高价配方；命令 /adspace、/ads。依赖（可选）：ItemsMatrix、AllInOneInventory、MyInventory、LootLink。 | 缺 `..` 拼接（2 处，语法错但实际是运行时“调用字符串”错）；FAS_Tooltip_Hook 单商家分支 vendorName 为 nil 改 vendors[1]；FAS_CheckMerchant string.find 加 link 判空；GFWUtils.lua 未用的 iLevel 变量改名 iReqLevel（第 4 返回值是需求等级，无行为变化）；覆盖检查：note 空判空；rep 空判空 + ItemLink 回退；rewardInfo.type == ENSCRIBE（原比较恒假）；删孤儿 UpdateUI.xml | — | 已完成 |
| GFW_HuntersHelper | 猎人专用：在野兽提示里显示它会什么技能、去哪学，方便抓宝宝学宠物技能；命令 /huntershelper、/hh。依赖：无。 | FHH_AbilityInfo 两种表示统一成 map（字符串平表会清掉已学宠物技能，table.getn 对 map 返回 0）；两处空检查改 GFWTable.Count；rankNum 遮蔽核对后不成立（Lua 5.0 循环变量作用域只在循环内）；GFWUtils.lua 未用的 iLevel 变量改名 iReqLevel（第 4 返回值是需求等级，无行为变化）；覆盖检查：critter 未定义改 creepName；FHH_Find 补 cmd 参数；SpellIDforIcon 空图标守卫；删孤儿 UpdateUI.xml | — | 已完成 |
| GTCT | 宏用判定函数：目标正在施法且在射程内、无遮挡时返回 true，否则返回 nil；示例 /script if GTCT(5) then CastSpellByName("盾击") end。依赖：无。 | — | 施法检测改 SuperWoW UNIT_CASTEVENT（GUID+持续时间），聊天解析与 UnitCastingInfo 作回退 | 已完成 |
| HunterBar_FeedButton | 猎人宠物喂食按钮：一键喂选定的食物，宠物快乐度低时自动喂食；命令 /feedpetbutton、/fpb。依赖（可选）：Khaos。 | FeedPetButton_Food 5 处空值判空（点击、拖放、清空、按键、执行；其余函数本就有守卫）；覆盖检查：GetCVar RealmName 改 realmName；ZubanLib 删 9 个死函数 | CountByName：目标名只解析一次（原来每格都解析）；删死代码 ZubanLib.Action.FindSlotByName（无调用，扫 120 槽还污染 GameTooltip） | 已完成 |
| Interact | 把正式服的交互键带到旧世：在按键设置里绑定后，一键与最近的 NPC、物体互动；宏里可调 Interact(true) 自动拾取，需配合 Interact.dll 使用。依赖：无。 | 覆盖检查：toc 补 Title-zhCN/Notes-zhCN（DLL 配套插件，仅检查） | — | 暂缓（roy 定：之后再说；InteractNearest 未证实） |
| LockPort | 术士召唤助手：队友在队伍、团队频道或密语里发关键字即可申请召唤，术士在列表里点一下就能拉人；命令 /lockport，改关键字用 /lockport key 关键字。依赖：!Libs。 | toc 补 Dependencies:!Libs（加载时就要 AceLibrary）；`select(4,FindItem(SoulShard))` 改 FindItemInfo（!Libs 全局，第 5 返回值是总数）+ count or 0；UnitID 两处泄漏并入 local；补本地 Mstrsplit（FindItem 与 Mstrsplit 全仓库无定义）；覆盖检查：Classtoen 补英文键；key 默认值循环不再重置自定义 key；聊天 key 改 plain 前缀比较；key setter 空串 bug；双提示音；folg 空判空；Evil Twin 检查移位；碎片计数；BrowseDB 空洞；RightButton 空频道守卫 | — | 已完成 |
| LootFilter | 自动拾取过滤：自动开蚌壳、自动确认拾取绑定、按黑名单自动销毁垃圾；宏里调 LoTF() 立即清理一次背包；命令 /lf。依赖：无；可选：Informant、LootLink、SellValue、PackRat。 | EzT 物品 ID 表按数据库核对并修 Roll 相关 bug（arg1→Frame.rollID 等）；删死注释分支 | 性能：BAG_UPDATE 只扫变化的包（关闭事件仍全扫），IsClam 改 plain find（不用 ExtractLinkID 模式解析） | 已完成 |
| MCP | 登录人物后在游戏内管理插件：启用、停用、搜索、重载，不用退到选人界面；命令 /mcp，/mcp reload 重载界面。依赖：无。 | toc 删重复的 MCP.lua 行；覆盖检查：暴雪插件不再重复列出 | — | 已完成 |
| Mendeleev | 物品提示里显示出处和用途：哪里掉、哪个专业用、能做哪个配方，学会配方后才显示具体用途；提供 Mendeleev:FindItemID("瑟银锭") 查物品链接。依赖（可选）：!!!Libs、Ace2、Babble-2.2、PeriodicTable、KC_Items、!Libs。 | GetItemInfo 解包 + GetInboxItemLink；删 deDE/koKR/zhTW 语言文件（有 GetLocale 守卫）；性能：SetInboxItem 不再经 FindItemID 扫 1–50000 号物品，直接返回邮件链接（FindItemID 保留，供 /run 按名查链接） | 性能：邮件钩子改直接取收件箱链接（原来每次悬停扫 1–50000 次 GetItemInfo 且永远匹配不上）；物品等级显示改读 LibItemLevel-1.0 真实物品等级（原来错读 GetItemInfo 第 4 返回值需求等级；表里没有的物品不显示） | 已完成 |
| MikScrollingBattleText | 战斗信息滚动显示：在人物周围滚动显示伤害、治疗、增益等数字和事件；其他插件可调 MikSBT.DisplayMessage("提示", 3) 发通知。依赖：无。 | ResetProfile 查过无问题（调用都走 MikSBT.ResetProfile）；RegisterTrigger 搜索模式循环加 TriggerEvents 判空（与触发器设置界面同类 bug，nil 会报错） | 自定义技能图标改 DLL 读数（GetSpellIdForName→SpellInfo），原静态表/Buff 扫描/Babble-Spell 作回退；FindBuff 改 DLL 读数（UnitBuff spellID→SpellInfo），提示框扫描作回退；性能：AddAnimation 图标链 FindBuff/FindItemIcon/BS:GetSpellIcon 各只调一次（原 2–3 次） | 已完成 |
| MikScrollingBattleTextOptions | MikScrollingBattleText 的设置界面，按需加载：调滚动位置、字体、显示内容和触发条件；主插件加载后才能打开。依赖：MikScrollingBattleText。 | 覆盖检查：6 处 scrollArea/totalItems 裸全局改 local；触发器设置：TriggerEvents 判空（新建触发器切搜索模式会报错）、删死表达式与过期 TODO、注释与代码矛盾处修正 | — | 已完成（无违规） |
| MinimapButtonBag-TurtleWoW | 把小地图周围一圈插件按钮收进一个可移动的菜单按钮里，点一下展开，不用时收起来；可设置排除某些按钮；命令 /mbb。依赖：无。 | 按钮宽取 osize[2]（原取高度，方形恢复错）；删死循环变量、死 MBB 条件、重复 directions/offsets 表、死 locals | — | 已完成 |
| MissingTradeSkillsList | 显示本专业还缺哪些配方和技能，以及在哪学、哪买、哪个怪掉、什么声望换；多个角色的数据分开记录查看；命令 /mtsl。依赖（可选）：TomTom。 | 搜索文本改 plain-find（防注入）；GetCraftItemLink 空值判空；GetItemLink 改直接重试 GetItemInfo（删无界递归）；删死方法与 if false 的提示钩子 | 提示增强重写启用：配方悬停显示同服角色学会/未学会状态（物品→技能按 MTSL 数据反查，绕过 1.12 无物品子类型数值的问题） | 已完成 |
| MobInfo2 | 怪物数据库：鼠标悬停显示血量、法力、掉落、出现地点、抗性和免疫，目标框里也显示血量；提供 MI2_GetMobData("拉格纳罗斯", 60) 查怪物数据；命令 /mi2。依赖（可选）：myAddOns、MobHealth、MobHealth2、Informant、Auctioneer、RDbItems、pfUI、KC_Items、LootLink、ItemSync、Khaos。 | 回退颜色 `c=1.0` → `g=1.0`；删 MI2_Events.lua 死注释行；位置记录缺大陆字段（`c` 为 nil）导致提示框 `c*100+z` 报错：解码校验补 `c`、写入口不再写不完整位置（毒记录来源在代码之外，解码层中和） | — | 已完成 |
| MobInfo2_Browser | 浏览和搜索 MobInfo2 记录的怪物数据库：按名字、掉落、地点查怪；命令 /mi2b。依赖：MobInfo2；可选：MetaMap。 | 无数据时早返回；搜索改 plain-find；cp 赋值修；地图图标 info 补；MI2B_Data 判空；删死代码；覆盖检查：删死文件 MI2Browser_localization.lua；删过期 OptionalDeps: MetaMap；复选框 OnShow 的 `OptionsFrame_EnableCheckBox` 是 TBC 才有的全局，1.12 没有，改 `this:Enable()` | — | 已完成 |
| ModernMapMarkers | 世界地图上标出副本、团本、世界首领、飞艇、船和地铁的位置和信息，点击副本图标可链接掉落插件；命令 /mmm 打开设置。依赖（可选）：Atlas、AtlasQuest。 | 删死全局 kZoneNames/ekZoneNames、print(string) 改 print(msg)、Atlas 调试块删、CreateToggleCheckbox 重复定义删 | — | 已完成 |
| MovableFrames | 让默认界面窗口可以拖动：人物、背包、技能书、天赋、任务日志、邮箱、银行、商人等，拖到顺手的位置，位置会自动保存；命令 /mf。依赖：无。 | CharacterFrame 位置恢复修（保存了但从不恢复）；删死注释与死分支；DelayedInitialization 跑完自停；ADDON_LOADED 触发一次 DelayedInitialization（按需加载的界面首次打开才出现，定时器停后永远拖不动）| — | 已完成 |
| NotGrid | 团队/小队血条框架：40 人团队、4 人小队与宠物框，血量/能量条、治疗预估、8 个增益/减益追踪图标、低蓝与仇恨报警、距离淡出、团队标记与队长标志；命令 /notgrid、/ng、/ngcast。依赖：!Libs；可选依赖：Clique、LazySpell。 | 萨满颜色开关写错键（默认 `usetbcshamancolor`，代码与菜单用 `useshamancolor`），统一成 `usetbcshamancolor`；toc：Interface 11200→11800，补 Dependencies: !Libs、OptionalDeps: Clique, LazySpell；覆盖检查：toc Notes 改标准中文（101 字）；zhCN 战斗事件 %a 改 (.-)（5.0 %a 只认 ASCII，中文名永远匹配不到）；leaderName 改 local；删死注释代码；smartcenter 恢复（上游实现，本地 7z 丢了整段）；追踪图标英文默认加上（中文名在 enUS 客户端永远匹配不上）；队长追踪两处修（系统消息尾部。导致名字匹配不上、改 leaderUnit 后不刷新图标） | 增益/减益名改 spellID→SpellInfo（提示框作回退）；距离改 UnitXP 精确距离（原 CheckInteractDistance/40 码法术/地图距离作回退） | 已完成 |
| OmniCC | 动作条、背包里的技能和物品图标上直接显示冷却剩余秒数，不用等提示，扫一眼就知道哪个好了；命令 /omnicc 打开设置。依赖：无。 | LoadVariables 有守卫（不是明确 bug）；三处 `"!OmniCC"` 改 `"OmniCC"`（ADDON_LOADED 的 arg1 永远是文件夹名 OmniCC，原写法使全新安装时 LoadVariables 永不执行）；覆盖检查：删死文件 basic.lua | — | 已完成 |
| OneBag | 把身上所有背包整合到一个窗口显示，支持按分类整理背包；OneBank、OneRing、OneView 共用它的 OneCore 框架和界面规则。依赖：!Libs；可选依赖：LootFilter、MrPlow | SortBags：select(3, GetNetStats()) 改解包；MoveWithDelay/SortWithDelay 改 do-block 局部；TooltipInfo 的 mount 补 local 并进返回值；ItemSubTypeKey 错把 itemClass 当查找值改 itemSubClass；ItemInvTypeKey 补 itemClass；Item() 的 GetItemInfo 加 quality=nil 守卫；OneCore SetBorderColor 改 for k=0,5（灰色物品边框恢复） | 性能：SortBags 的 MoveWithDelay/SortWithDelay 移出每帧 OnUpdate（每帧重复建闭包），sources 长度按次缓存不再每 tick 全表遍历；ItemTypeKey/ItemSubTypeKey/ItemInvTypeKey 加缓存（原来每次重建拍卖分类表并重扫，InvType 还重复算前两个键）；TooltipInfo 的充能模式只算一次、提示框行对象缓存；Initialize 前插改追加+一次反转（O(n²)→O(n)，顺序不变）；BAG_UPDATE_COOLDOWN 改轻量 UpdateBagCooldown（只刷 ContainerFrame_Update，不重算边框与全包统计）；打开时 UpdateBag 跳过中间的 DoSlotCounts（最后统一算一次）；SetBorderColor 的 GetNormalTexture 只取一次 | 已完成 |
| OneBank | 把银行背包整合到一个窗口显示，按需加载，打开银行自动弹出，关银行自动收起；与 OneBag 共用同一套界面和整理规则，银行里的包也能整理。依赖：OneBag、!Libs | — | 性能：共用 OneCore 的 BAG_UPDATE_COOLDOWN 轻量刷新与打开时去重统计；无银行独有性能问题；0.25 秒 ticker 只读 7 个包格数，已是变化才重算 | 已完成（无违规） |
| OneRing | 把钥匙链整合到一个窗口显示，钥匙不再散落在小格子里；按钥匙链按钮开关，取代默认的小窗口，与 OneBag 共用同一套界面。依赖：OneBag、!Libs | — | 性能：共用 OneCore 的 BAG_UPDATE_COOLDOWN 轻量刷新；无钥匙链独有性能问题（仅 -2 号一个包） | 已完成（无违规） |
| OneView | 不用进游戏也能看离线银行和其他角色的背包，可切换角色查看物品和数量，银行和背包的格子占用一目了然，跨角色找东西不用逐个登录。依赖：OneBag、!Libs | toc 删不存在的 OneStorage.lua、OneButton.lua（OneStorage-2.0 由 !Libs 提供）；LinkItem 的 GetItemInfo 加判空（离线查看未缓存物品不再报错） | 性能：FillBags 每格的 IconTexture/Count 只 getglobal 一次（原来每格 4 次）；SetBorderColor 的 GetNormalTexture 只取一次；无逐帧/逐事件重扫，FillBags 只在切换角色时跑，离线数据是已存字符串解析 + 缓存的 GetItemInfo；未用的 itemLevel 变量改名 itemReqLevel（2 处，第 4 返回值是需求等级，无行为变化） | 已完成 |
| PallyPower-TurtleWoW | 圣骑祝福助手：按职业给团队成员分配祝福，表格里点一下就能改；支持五分钟祝福和单体祝福，祝福状态一目了然，避免重复刷和漏刷，分配方案按角色保存。命令：/pp。依赖：无 | 保留（v1.072，旧版 1.067 已删） | 祝福重刷计时改 GetSpellDuration 读所施祝福的实际持续时间（2 倍余量），无此函数时回退到原 10/30 分钟硬编码 | 已完成 |
| PartyBuffs | 在队友和宠物头像上显示增益、减益和血量百分比，最多显示 14 个增益和 6 个减益，治疗驱散一眼看清；用 /pb 调整显示。依赖：无 | 覆盖检查：string.match（!Libs 垫片，Lua 5.0 没有）改 string.find（toc 无 !Libs 依赖） | — | 已完成（无违规） |
| PlayerLinkEnhance | 增强右键菜单：好友、队伍、玩家菜单按场景显示对应选项，可密语、邀请、观察、交易、跟随、决斗、获取名字、公会邀请、一键解散和批量提升助理；自己右键还有转为团队等选项。依赖：无 | 邀请循环改向下遍历；覆盖检查：hooksecurefunc（!Libs 垫片）加守卫 + toc 补 OptionalDeps: !Libs | — | 已完成 |
| RaidProgress | 检查所有角色的副本进度、每周任务和副本重置时间，表格界面一眼看清谁打了哪个本；聊天栏输入 /rp 打开，也可点小地图按钮。依赖：!Libs | RealTableGridUI GetUnitName → UnitName、删 SetFocus；重置提示格式、ScheduleEvent 改函数形式；内嵌 Libs/ 整个目录删了（31 个文件：toc 未列的是死代码，toc 列的 Ace2/FuBarPlugin-2.0 与 !Libs 字节相同，toc 改 OptionalDeps: !Libs）；mod 改 local + 除零守卫、删加载时读 SavedVariables、时长调用改全局 FormatTimeLeft、questInfo.questName → name、FormatWeeklyQuestResetTime 传 questID；Config 删 SERVER_TIMEZONE_OFFSET/WEEKLY_QUEST_GROUP、任务名统一“武装的召唤”、修 typo；Display 删无调用的 FormatCharacterProgress、FormatTimeLeft 指时长版；InlineResetTime nil 守卫、重置日当天未到小时不再 +7；ResetCalculator 删 Mon=1 换算；WeeklyQuest RaidProgressDB 判空、扫描前后存/恢复选择；RealTableGridUI 删重复 /rp 注册、OnEvent 改 1.12 形式、RaidInfoFrame 链式调用、回退提示改按周期计算、可见性统一一个标志；QuickSymbolFix /sreload → /reload、符号存入 SavedVariables 并在加载时恢复；SimpleCompat SimpleSplit 判空、删加载时 SimpleTest()；print 警告改名键访问（原数字下标永远打印 ?）；覆盖检查：删死文件 VERSION_INFO.lua；删死局部 tableRows | — | 已完成 |
| RangeController | 调整战斗记录的收集范围，电脑配置低可调低以减少占用，范围调大能收全战斗数据；范围太小会影响 DPS 统计插件的精度。输入 /FW 打开设置。依赖：无 | 删死注册三行：RegisterEvent("PLAYER_LOGIN") + SetScript("OnEvent")，RC.OnEvent 全文件无定义（Init 已在文件末尾直接调用）；覆盖检查：9 个 /console SET 聊天框 hack 改直接 SetCVar | — | 已完成 |
| Rares | 扫描并提示附近的稀有精英怪，带雷达、音效和地图标记，发现后在地图上记下位置，路过稀有不再错过。命令：/rares。可选依赖：FuBar | `alive` → `rare:IsAlive()`；覆盖检查：rare 全局改 local | — | 已完成 |
| S_ActionCount | 动作条上的法术图标右下角会显示施法所需材料的剩余数量，所有需要材料的法术都显示，数量不足时变色提醒，缺材料一眼看清，省得打开背包数。依赖：!Libs | 删遮蔽的 `event` 参数 | — | 已完成 |
| S_CastBar | 简单施法条：鼠标可拖动，位置跟随玩家和目标头像，显示法术图标、读条进度和网络延迟，带边框装饰，施法快慢一眼看清。依赖：!Libs；可选依赖：Clique | OnUpdate 改走 CastingBarFrameStatusBar（原来对普通 Frame 调状态条方法，每帧报错）；渐变 r/g/b 改局部；`spellname` 拼错、`spellBookFrame` 大小写、频道跳数用 arg2、InCasting_SpellName 判空；Lua 5.0 无 select()，加 `third()` 垫片替了 5 处；string.byte(GetBarText) 加空值回退；删死代码 S_CastBar_SpellName 与 Gratuity 提示扫描、CastSpellByName 钩子同分支合并 ；Clique 支持修好（按 1.12 Clique 源码 db.char 结构：点击集名→绑定数组，只取与当前施法同名的绑定，LEVEL 改 RANK，全部判空）；SetPoint/ClearAllPoints 覆盖删了，改包一层外框（S_CastBarWrapper 定位置+拖动，施法条挂外框中央，默认位置不变）；物品图标回退改第 9 返回值（1.12 GetItemInfo 只有 9 个返回，第 10 是 TBC 才加的，原 tenth() 恒取 nil，炉石图标回退是死代码）；炉石图标仍无：GetItemInfo 按名查冷缓存返回 nil 且施法内无重试，查不到时扫背包取格子贴图（背包数据本地，不依赖物品查询）| 动作图标改游戏读数（GetSpellInfo 取贴图），DefaultIcons 表作回退；引导跳数表外法术改 DBC 算（GetSpellDuration/跳间隔），表里 4 条核实值优先；性能：交易技能图标按数量缓存（不再每次施法全扫），读条倒计时文字不变不重设，Clique 已先判鼠标焦点再扫绑定、无需再改 | 已完成 |
| S_ChatBar | 在聊天框下方显示说、喊、密语、队伍等频道按钮，点一下切换频道，不用敲斜杠命令；自动加入世界频道并屏蔽频道进出提示。依赖：无 | 去 UTF-8 BOM、删死代码、时钟 12 小时改 24 小时、世界频道重复加入重写；登录自动加世界频道前先 GetChannelName 查是否已加入；覆盖检查：删死全局 COLORSCHEME_BORDER；channel_name 改 local | — | 已完成 |
| S_EasyWeaponBuff | 按住 Ctrl 点背包里的毒药、磨刀石、平衡石、巫师之油、法力之油和钓鱼物品，快速给武器上 Buff，全职业都能用；左键主手，右键副手。依赖：无 | DressUpFrameCloseButton 改两框都存在才 Click()；两处 EquipCursorItem(slot) 改无参 EquipCursorItem()；覆盖检查：GetItemID/hooksecurefunc（仅 !Libs 有）改文件内实现 + 守卫，toc 保持无依赖 | — | 已完成 |
| S_Fish | 钓鱼助手：装备鱼竿后右键快速抛竿，抛竿后双击右键快速收竿，全程不用点技能栏，自动找到钓鱼技能，钓鱼时自动把音乐关小。依赖：无 | IsFishingPole 数字 ID 解析、缺音量默认值、OldKeyBinding 拼错；覆盖检查：string.match（!Libs 垫片）改 string.find | 钓鱼技能改名字匹配（GetSpellName 扫法术书），贴图匹配作回退 | 已完成 |
| S_ItemTip | 鼠标移到物品上显示物品评分和拥有数量，评分按稀有度和物品等级算；查看别人装备时也能算出对方装备评分，在背包、银行和拍卖行里都生效。依赖：!Libs；可选依赖：StatCompare | 装备评分改以 LibItemLevel-1.0 为主来源（GetItemInfo 第 4 返回值是需求等级不是物品等级，原说法是错的）；两处（提示框评分、查看他人装备）都改 | — | 已完成（ItemCount 名从 GetContainerItemLink 取，GetItemInfo 未缓存会空，不换；GameTooltip.itemLink 评分已在用） |
| S_MiniMap | 方形小地图增强：固定在右上角，缩放、透明度和边框都能调，带追踪图标和队友喊话提示，圆角改方形更省地方，地图更贴合界面。依赖：!Libs | pftrackingUI 的 tracking = CreateFrame(...) 加 local（帧名 "pfUITracking" 不受影响） | 性能：RefreshSpells 只在法术书/形态变化时重建；SetShow 改事件驱动 | 已完成（猎豹形态检测改 GetShapeshiftFormInfo，不再扫 32 个 buff；追踪法术图标表保留，法术书里找追踪法术只能靠图标，激活要法术索引） |
| S_WorldMap | 世界地图增强：Shift+滚轮调透明度，Ctrl+滚轮调大小，可以最小化成小窗口，带副本入口按钮、任务地点和地图标记。依赖：!Libs | 鼠标滚轮 alpha/scale 加 local（原全局泄漏）；playerModel 判空；blips 未定义 bu 改 icon；删重复 areaname 键与死 locals；pfQuest 按钮判空 | 性能：ZoneInfo 缓存键不变跳过；blips 0.25 秒节流、坐标 0.1 秒节流+文本不变跳过、ZoneInfo 0.2 秒节流 | 已完成 |
| ShaguDPS | 统计团队成员造成的伤害、治疗等副本数据，按职业和技能排名显示；窗口可拖动，滚轮可缩放，副本复盘看谁划水。命令：/shagudps。依赖：无 | 按钮重名（ShaguDPSMode/ShaguDPSAnnounce）、有效治疗分支、刷新模板回退、设置页 1–4 夹取、斜杠命令判空；删死 local spairs；single_spell 兜底 return false；barTooltipShow 判空；parser：置位后第一次 AddData 无条件清段、AddData 校验类型、callbacks 赋值移到前面（上次中断留下的重复副本已删）；parser-vanilla：sanitize/captures/cfind 改 local、SPELLLOGCRITOTHEROTHER 返回 d.school、cfind 锚定、匹配循环 pairs → ipairs；settings 删死 playerClasses、加载时校验 bars/width/height | 性能：数据驱动刷新 0.5 秒节流 | 已完成 |
| SimpleWhisper | 密语助手：/w 或 /whisper 快速密语，密语记录盒子按联系人分类保存并显示未读数，支持多联系人切换查看历史密语记录，/swreset 重置盒子位置。依赖：无。 | 删死文件 SimpleWhisper111.lua（635 行，未加载、零引用）与 SimpleWhisper.xml（不在 toc 里）；删死代码 selectedSender、btn.lastClickTime、showInBox 形参、死注释行；ShowInviteMenu 移出循环；string.match（!Libs 垫片，Lua 5.0 没有）改 string.find（toc 无依赖） | — | 已完成 |
| StatCompare | 显示角色装备提供的各属性加成，可与他人对比属性；左键小地图图标开配置，右键开装备集，命令 /statc。依赖：无（可选 BetterCharacterStats、S_ItemTip）。 | :990/:997 空槽位 GetInventoryItemLink 返回 nil 时 SetText(nil) 报错，改先取 link 再判空 | 暴击率改游戏读数（GetCritChance），提示框解析作回退；德鲁伊形态改游戏读数（GetShapeshiftForm），贴图作回退；StatScanner 基础属性改 GetItemStats（nampower）读 DBC，提示框行去重（APIAdded），附魔/随机后缀物品走提示框，套装加成不跳过 | 已完成 |
| SuperAPI | SuperWoWhook.dll 的配套插件：提供法术链接、物品提示与动作条点击等函数，示例：SuperAPI.GetSpellLink(133)，需配合 SuperWoWhook.dll 使用。依赖：无。 | 7 处钩子原函数保存改 `X = X or 原函数`（重复启用不再递归）；法术书 Shift 点 bookId、GetSpellLink 判空、SetItemButtonCount 缺数显示 `*`；SetItemRef 按注释反转（gsub enchant: → spell:）+ link 判空；SetItemButtonCount 判空 GetName()、3 处 getglobal 合并为一个 countFrame local；CombatText 玩家分支返回带名字字符串、else 分支 UnitName 判空；删死 OnEvent handler + SUPERAPI_ContainerItemsTable；Clickthrough get/set 判空；FoV 的 get 返回 tonumber(GetCVar("FoV"))；DB 改名 SuperAPIOptionsDB；覆盖检查：toc 补 Title-zhCN/Notes-zhCN（DLL 配套插件，仅检查） | — | 已完成（OnDisable 按既定决定不加） |
| TankBuddyEnh | 坦克助手：嘲讽、惩戒痛击被抵抗时向队伍发消息，破斧、盾墙、生命宝石、群嘲开启后也发消息，可自动移除指定增益（常开或仅限防御姿态/熊形态），命令 /tb。依赖：!Libs。 | TB_EnableCheckButton、TBRecovery 拼错；覆盖检查：删多余 OptionalDeps: !Libs；englishClass 改 local；防御增益重复播报加 gained/lost 跟踪；TB_PlayerBuff 空输入守卫 + plain-find；TB_Announce 空目标守卫；frFR 抵抗行 5 处 `(.)+)` 改 `(.+)`（多余右括号导致永不匹配）、TB_PLTine 拼错改 TB_PLTLine（法语变形龟抵抗从不检测）；enUS/zhCN 抵抗行核对无误，zhTW/deDE/frFR 句式未核实 | 防御增益（盾墙/破釜沉舟/生命赐福）改 PLAYER_AURAS_CHANGED + spellID 识别，聊天作回退 | 已完成 |
| TargetBuffs | 在目标框体下方扩展显示目标全部光环，最多 24 个增益与 24 个减益，每行 6 个共 4 行；命令 /tb 开关，/tb number 1-24 设置显示数量。依赖：无。 | 自带计时引擎，不再依赖 DebuffTimers（不再读其 timers 表、不再调 UnitDebuffText）；减益名改法术 ID 读数，提示框扫描作回退；原生减益槽位隐藏（/tb off 时恢复） | 增益与减益都显示倒计时（持续时间：nampower GetSpellDuration 优先，移植的 128 条持续时间表作回退）；玩家目标递减（DR）1.0/0.5/0.25/0，15 秒重置；目标切换清空跟踪 | 已完成（roy 的测试插件，目标是替代 DebuffTimers；他测试后再定是否替换） |
| TargetDistance | 显示目标精确距离，基于 UnitXP_SP3.dll 的 UnitXP 距离函数，还可显示宠物、鼠标悬停目标距离与是否在目标身后，命令 /tdis 打开设置。依赖：无。 | PLAYER_ENTERING_WORLD 重构；/tdis 显示开关反了、setProp 调 `f(value)`、DW.lua GetTalentInfo(tab, i)；ACTIONBAR_SLOT_CHANGED / CHARACTER_POINTS_CHANGED 加 DWClassic 守卫；“only in group”声音门限 `> 2` → `> 0`；meleeDistance/behind 为 nil 只显示距离数字、不进盲区/打脸分支；猎人判断统一双语检查；DW.lua talentInfo 为 nil 返回 baseRange、class 检查移到索引前、Tauren 修正后 min/max 夹到 ≥0、范围内收窄、updateDistanceTextColor r/g/b 初始化；config.lua 拖动用 GetPoint 原值、radio 列号改 math.mod(i-1, cols)、createConfigSlider 加 setVal 并注册、createConfigColor 缺省 {1,1,1}、cancelFunc hook 改传表；覆盖检查：2 处 string.match（!Libs 垫片）改 string.find | UnitXP 精确距离路径 OnUpdate 改 0.1 秒节流（原来每帧） | 已完成 |
| TurtleMail | 邮箱增强：记录收发邮件日志，收件人自动补全，命令 /tm log 开关日志，/tm clear sent 清空已发记录，/tm clear names 清空自动补全。依赖：无（可选 pfUI）。 | 日志过滤下拉键错修（COD/Other/AH 子项键与 populate 读取一致）；补中文显示串；string.match（!Libs 垫片，Lua 5.0 没有）改 string.find（toc 无 !Libs 依赖） | — | 已完成 |
| UnitXP_SP3_Addon | UnitXP_SP3.dll 的设置菜单：控制距离、视线、镜头与姓名板等功能；DLL 提供 UnitXP() 函数，示例：UnitXP("distanceBetween","player","target")。依赖：无。 | 存档键 `targetRangeConeFactor` → `targetingRangeConeFactor`、debugText 转字符串、coffTimestamp 判空；UnitName 判空；combat-text pcall 失败回退原函数；6 个镜头助手 `or 0`；notify 状态移出循环、签名缓存只在集合变化时重注册；3 处 `pcall(...) == true` 改取第二返回值；PEW 的 FPScap 失败提示加 skipUpdateMessage 守卫；登录时 lastRecordedPartyMembers 初始化；覆盖检查：toc 补 Title-zhCN/Notes-zhCN，删无意义 OptionalDeps: none（DLL 配套插件，仅检查） | — | 已完成 |
| XGuild | 公会、查询与好友列表增强：成员名字与会阶按职业颜色显示，职业名支持中文显示，各列表着色可单独开关，公会成员状态一目了然，会阶颜色同样按职业区分，找人组队更方便。依赖：无。 | 删 4 处死 locals | — | 已完成 |
| XLoot | 拾取窗口重制，替代原版拾取框：拾取框跟随鼠标位置，Shift 点击物品可发送链接到频道，支持换皮肤、调整布局与每行显示方式，拾取时不用再满屏找框。依赖：!Libs。 | 金钱槽判空；PositionAtCursor 的 x,y 加 local；SetSlotInfo 加 itemType=nil 守卫；LinkLoot 的 quality/link 判空（金钱条目两者均为 nil）；Update 的 msg 拼串加 `(item or "")`；XLootUtilities tokenizestring 内 sgsub 加 local、tsetn 加前向声明；覆盖检查（2026-11-30）：无新增问题（:125 是 TBC 分支，1.12 走直通） | — | 已完成 |
| aux-addon | 拍卖行替代插件：快速比价、批量上架、历史价格、搜索过滤与分解价值显示，支持扫描全服价格、按价格排序，命令 /aux 打开。依赖：无（可选 ShaguTweaks）。 | 颜色透明度 `a*255`（2 处）、停止扫描判空、空查询；历史页数、手续费、卖店价空值、搜索校验、信息判空、拍卖记录单价按整组算错、保证金改 0.05（阵营费率，原 0.25 是中立费率）；tooltip 收件箱死代码改 info.item(id)、market_value/value 双判空、SetItemRef 钩子统一到 shortcut.lua 一处（扩展逻辑并过去，没丢功能）；shortcut.lua SetItemRef 唯一钩子、UseContainerItem 回退原函数；post.lua item_info 为 nil 回 stop()；tabs/post/frame 起拍/一口价先校验再写；tabs/search/auctions/bids GetSelection 先存再判空；tabs/search/saved u(d) → u()、parse 结果判空；gui/auction_listing 单价除错堆叠数；gui/listing 去掉 break、数据不够隐藏余行；gui/item_listing mouseover 拼错、品质颜色回退白、行数懒创建；gui/core 高亮纹理 SetBlendMode、状态条到 1 摘 OnUpdate；ChatThrottleLib SendAddonMessage 透传第 4 参数 target；package.lua 模块守卫改自有标记；T.lua auto_release 空表守卫 | 事件监听 O(n²) 改单遍扫描；控制层 UPDATE() 单次遍历；最大充能改 GetItemStats.spellCharges 读 DBC，硬编码表作回退；性能：空闲时 early return；分解计算（提示框分解分布/价值、上架自动定价、分解价值过滤）改用真实物品等级（LibItemLevel-1.0，表里没有的回退需求等级）；level 字段本身仍是需求等级（显示/过滤/排序不变）；分解档位 >60 兜底；toc 加 OptionalDeps: !Libs | 已完成 |
| diminfo | 屏幕底部信息条：显示金币、耐久、背包、好友、时间、帧数、团队技能冷却等多个模块，鼠标悬停可查看 UnitXP 与 Nampower 加载状态。依赖：!Libs（可选 Accountant、Atlas）。 | — | 团本重置时间改游戏读数（GetSavedInstanceInfo 的 reset），未锁定副本仍用推算周期；性能：背包按变化的包缓存；坐标 0.2 秒节流 + 文本不变跳过；时间 1 秒检查 + 文本不变跳过| 已完成 |
| nampowersettings | nampower.dll 法术队列的设置界面：开关排队施法、调整队列与图标，DLL 提供 QueueSpellByName() 排队施法，示例：QueueSpellByName("火球术")。依赖：无。 | 助手判空 `if not Nampower or not Nampower:HasMinimumVersion`（3 处）；施法选项按角色保存/应用补循环；10 个范围值转数字；队列图标默认位置 0,0 → 500,500（可见处）；spellQueueEvent 处理 ON_SWING_QUEUED/POPPED；删重复 "update available"；NP_PreventRightClickTargetChange 包进 HasMinimumVersion(2,8,6)；队列图标 SetClampedToScreen；DB 改名 NampowerOptionsDB；helper.lua PrintTable 类型+防循环、Log* 调用前判空、PrintSpellMods 改 `ret and ret > 0`；覆盖检查：toc 补 Title-zhCN/Notes-zhCN（DLL 配套插件，仅检查） | 法术修正表提到文件作用域（原来每次重建；13/25/26 号缺名，标 UNKNOWN 未证实） | 已完成 |
| oGlow | 角色界面装备按品质发光：史诗紫、精良蓝等边框颜色一目了然，一眼分清装备好坏，品质颜色与游戏内一致，查看、交易与商人界面同样按品质高亮，装上即生效。依赖：!Libs。 | merchant.lua 三处 select(3, GetItemInfo…/GetItemInfoByName…) 改解包；trade.lua 两处同款 select() 改解包、删死代码 `oGlow.updateTrade = update`（update 未定义）；char.lua index 全局泄漏改 local；toc 删多余 OptionalDeps: !Libs（已有 Dependencies: !Libs） | 性能：inspect 的 OnUpdate 加载后自删；商人回购信息提出循环 | 已完成 |
| pfQuest | 任务助手：地图与小地图显示任务目标、NPC 与物品位置，带任务追踪器与路线规划，命令 /pfquest 打开设置，/db 查询数据库。依赖：无（可选 pfUI）。 | 路线排序判空、任务钩子总调原函数、GetPlayerFacing 判空；任务 ID 改 DLL 直读（GetQuestIDForLogIndex/GetQuestID/GetQuestLinkForLogIndex，逐个判空），过期“未知”缓存重验；语言检测改 GetItemInfo(6948) 读炉石名，不再用提示框| 性能：GetQuestIDs 标题+等级快速缓存；GetIDByName 循环内 strlower 外提；GetMapIDByName 惰性反向表；minimap_indoor 跳过每 0.05 秒 SetZoom 探针翻转；UpdateNodes 复用坐标缓存；DrawLine 游标代替每点全表扫空槽 | 已完成（自定义任务：任务 ID 改 DLL 直读 GetQuestIDForLogIndex/GetQuestID/GetQuestLinkForLogIndex，逐个判空，旧 GetQuestLink 是死代码；过期“未知”缓存重验，标题现可查到时不再永久判未知；Lua 实测：2423 个自定义任务标题全可查，目标怪/物品名查 864/865、1849/1850；601 个无 obj 任务仍只靠任务日志名查，无名怪/新内容不在范围；自适应实况数据（livedata.lua）已于 2026-12-01 按 roy 要求回退删除，恢复原版 pfQuest（任务 ID 的 DLL 直读与缓存重验保留） |
| pfQuest-turtle | pfQuest 的乌龟服任务数据库：补全乌龟服新增任务、NPC 与物品位置数据并汉化，含乌龟服专属任务，地图显示任务目标，需配合 pfQuest 使用。依赖：pfQuest。 | 任务历史退出时只在条数 > 0 才保存（原来清掉）；覆盖判空；覆盖检查（2026-11-30）：无新增问题（仅数据，不动内容） | — | 已完成 |
| zBarEx | zBar 扩展：把原版主动作条纳入 zBar 控制，与其他动作条统一排列、隐藏与透明度设置，让原版动作条也能用 zBar 布局，无需再单独调整原版动作条。依赖：zBar。 | 删死代码（zEnableDebug、AllIcons、注释块）；Bars[15] 加判空 | — | 已完成 |
| zTip | 鼠标提示增强：悬停目标显示各项基本信息，新增目标抗性与专业技能提示，让提示信息更完整，可自定义提示框位置与显示样式，支持玩家与 NPC。依赖：无。 | strfind 判空、ManaBarColor 回退、TinyTip_SetUnit 总调原函数、删有问题的 GetDifficultyColor 覆盖、语言 else 修了；去 AceHook 依赖改原生方法替换（无 !Libs 时尾部 AceLibrary 调用报错中断，EventFrame/SetUnit 钩子/ManaBar 全建不起来，提示框不生效）；OnUpdate 与职业图标加 ManaBar/z_ClassIcon 判空 | 性能：每显缓存单位查询（UnitName 6→1 等）；OnUpdate 的 Show/Hide 加 IsShown 守卫；空格查找改 plain-find | 已完成 |
| zbar | 炽火动作条：自定义 5 条动作条的数量、横竖排列、透明度与快捷键绑定，带快速绑定功能，布局自由，命令 /zbar 打开设置。依赖：无。 | 新装首次加载 `Bars[12]` 空索引崩溃（只有 1/2/3/4/9 号条）；9 处判空；删死代码（`key == 15` 分支、重复赋值的 ZBAR_IS_WARRIOR）；设置面板复选框 `and` 改 `or`（原来永远为假）；`value` 改局部；zBarOption：删隐藏复选框死掉的 GetID()==15 分支、zBarOption_OpenForBar 加守卫、删滑块初始化死掉的 index==14 分支、重置位置按钮分支改无条件隐藏、删 11/13/14/15 号条整段禁用分支、zBarRadioButton_OnClick 加 ZBARS 守卫；QuickBind.lua 通读：FindInTable/SplitString/GetButtonNameAndNumber/ResetBindingForButton/AddKeyToBinding 各加判空；登录主条错页：登录流程没有任何一步重应用页码，CURRENT_ACTIONBAR_PAGE 停在 2（主2 的技能），PLAYER_ENTERING_WORLD 里接管完成后定为 1 并调 ChangeActionBarPage() 强制重绘一次（页码变 2 的赋值者未在 1.12 证据里找到，最可能在 Turtle 客户端侧） | 性能：QuickBind 匹配改 plain-find | 已完成 |
| zorlen | 宏函数库：提供 200 多个 Zorlen_ 函数供宏调用，缩短宏长度，支持乌龟服自定义法术；示例：Zorlen_IsBuffActive("奥术智慧")。依赖：无（可选 myAddOns）。 | Hunter OnEvent else 分支查过是故意的；加载顺序核对正确：EN 最先建表，CN 第 5 位守卫通过时覆盖，TW/RU 在 zhCN 客户端提前 return；中文完整度：EN 712 键、CN 705 键，缺 7 个均为 Turtle 自定义技能名（CostTable、CrusaderStrike、HolyMight、HolyStrike、KillCommand、Redoubt、Zeal）；Zorlen.lua:4867 需求等级改第 4 返回值（原第 5 是物品类型字符串，比较即报类型错）；Zorlen_GetDebuffStack 层数无值时返 nil 改返 0（与注释承诺及 Zorlen_GetBuffCount 一致）| 层数改游戏读数（UnitBuff 第 2 返回值），与 GetDebuffStack 同款；增益/减益名改游戏读数（GetPlayerBuffName / spellID→SpellInfo），提示框作回退；法力值改 GetSpellRec.manaCost，施法时间改 GetSpellRecField("castTime") 毫秒（瞬发/引导为 0 时走提示框回退） | 已完成（CN 缺 7 个键需进游戏确认翻译是否该补） |

### 全局项（不属于单个插件）

| 项目 | 内容 | 状态 |
| --- | --- | --- |
| TOC 统一 | 86 个 toc 按同一字段顺序重写；Interface 统一 11800；修 18 处引用不存在文件的 toc 行；删死嵌套 `RaidProgress/Libs/IsBuffActive/` | 已完成 |
| 删除 | 旧 PallyPower、测试用的 isbuff、非插件的 Turtle_General/Turtle_GroupUI（各只有 257 字节 binary.pub） | 已完成 |
| 语法检查 | 938 个 lua 文件 0 真错误（74 个是 luaparser 误报：BOM、Lua 5.0 宽松转义、`local goto`）；113 个 xml 0 错 | 已完成 |
| DLL 研究 | SuperWoW / UnitXP / Nampower 接口、检测、原版回退、版本门控；Interact 只有按键绑定、VfPatcher 只有二进制补丁 | 已完成（页面：DLL 特性一览） |
| 只留中文 | 删 4 个确认无用的非中文语言文件；AceLocale 插件的 enUS 是基础表，中文补全前不能删 | 停（roy 定 2026-11-28：中文先停） |
| 性能优化 | 12 批：TargetDistance、aux、nampowersettings、Attackbar、Buffalo、EkBomb、DebuffTimers、HunterBar、Automatonex、ArchiTotem、ChatMOD、FocusFrame、FocusFrame_TargetCastbar、BetterCharacterStats（见上表） | 部分：见各插件“部分”项；FocusFrame 几处已节流，施法条每帧是设计 |
