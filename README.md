# WOW1.18AddOns
乌龟服 1.18 插件集合（WoW 1.12.1 客户端）。

## 注入的 DLL

客户端启动时注入以下 DLL（不在仓库内，需自行放入游戏目录并通过启动器加载）：

- domspellfix.dll
- Interact.dll
- nampower.dll
- SuperWoWhook.dll
- UnitXP_SP3.dll
- VfPatcher.dll
- WhaleWow.dll

只有 SuperWoW、UnitXP SP3、Nampower 向插件提供 Lua 接口；其余四个没有 Lua 接口（见下）。

所有用到 DLL 功能的插件都保留原版回退：DLL 不在时功能降级，不报错、不破坏原版行为。

## SuperWoWhook.dll（SuperWoW，balakethelock）

1.12.1 客户端扩展，提供最多的 Lua 接口。闭源。

检测：`SpellInfo ~= nil`；版本用 `SUPERWOW_VERSION` / `SUPERWOW_STRING`（1.2 起）。

### 新增函数

| 函数 | 作用 | 原版回退 |
|---|---|---|
| `SpellInfo(spellId)` | 按法术 ID 查名称、等级、图标、施法距离。原版只能按法术书格子查 | 法术书格子扫描 |
| `UnitExists(unit)` 第 2 返回值 | 返回单位 GUID。原版只返回布尔值 | 只用名字区分（重名会混淆） |
| `UnitBuff(unit, i)` / `UnitDebuff(unit, i)` 额外返回值 | 返回光环法术 ID。原版只给贴图路径 | 贴图路径匹配 |
| `SetMouseoverUnit(unitId)` / `SetMouseoverUnit()` | 让单位框体上的悬停也能用 `mouseover` 施法。原版只有 3D 世界悬停才行 | 切换目标再施法 |
| `CastSpellByName(name, unit)` | 直接对指定单位施法，不用切换目标；`"CLICK"` 可跳过读条圈直接在鼠标处施法 | `CastSpellByName(name, onSelf)` |
| `UnitPosition(unitId)` | 友好单位的绝对坐标（可算距离）。仅友好单位 | `CheckInteractDistance` 粗略距离 |
| `GetPlayerBuffID(buffIndex)` | 自己增益的光环 ID | 无 |
| `SetAutoloot(0/1)` | 开关自动拾取。原版只能按住 Shift | 按住 Shift |
| `Clickthrough(0/1)` | 点穿无拾取的尸体，拾取下面的东西 | 无 |
| `TrackUnit(unitId)` / `UntrackUnit(unitId)` | 在小地图上标记友好单位 | 无 |
| `UnitNameplate(unit)` | 取单位的姓名板框体 | 无 |
| `CanLootUnit(unit)` | 判断单位是否有拾取物 | 必须打开拾取窗口才知道 |
| `CursorPosition()` / `GetWorldLocMapPosition` / `GetMapPositionWorldLoc` / `GetMapBoundaries` | 鼠标处世界坐标、世界坐标与地图坐标互转、地图边界 | 无 |
| `IsSwimming()` / `IsMounted()` / `isIndoors()` / `GetSpeed()` | 玩家状态与速度 | 无直接查询 |
| `ImportFile` / `ExportFile` | 读写 `imports` 目录下的文本文件 | 无文件读写 |

### 新增事件

- `UNIT_CASTEVENT`：`arg1 施法者 GUID，arg2 目标 GUID，arg3 START/CAST/FAIL/CHANNEL/MAINHAND/OFFHAND，arg4 法术 ID，arg5 施法时长`。任意单位的施法/挥击信息，是姓名板施法条和敌方施法追踪的基础。原版只有自己和目标的 `SPELLCAST_START`。
- `RAW_COMBATLOG`：带 GUID 的原始战斗日志。
- `CREATE_CHATBUBBLE`：聊天泡泡创建。

### 版本注意

- 乌龟服启动器示例捆绑的是 **1.5.1**，上游已到 **2.2**（2.0 加了 `UnitNameplate`、`CanLootUnit`、`CursorPosition`、地图坐标函数；2.1 加了武器附魔 ID、邮件链接；2.2 把任务函数改名为 `GetQuestIDForLogIndex` 等）。2.0 之后的新函数必须逐个判空（`if UnitNameplate then`），不能直接假设存在。
- **3.0 未发布**，不要用它列出的函数（`FocusUnit`、`IsKeyDown` 等）。
- 另有 CVar：`FoV`、`NameplateRange`、`ChatBubbleRange` 等。

## UnitXP_SP3.dll（UnitXP SP3，allfoxwy / konaka）

唯一能提供精确距离和视线（LOS）的来源，而且对敌方单位也有效。

检测：**必须用 `pcall(UnitXP, "inSight", "player", "player")`**。原版 `UnitXP(unit)` 本来就存在（返回经验值），所以 `UnitXP ~= nil` 什么也证明不了；SP3 是在同一个全局名上按首参数分发。

### 接口（全部走一个分发函数）

| 调用 | 返回 | 作用 |
|---|---|---|
| `UnitXP("distanceBetween", u1, u2 [, meterType])` | 距离（码），失败为 nil | 任意两单位的精确距离。`meterType`：`"ranged"`（默认）、`"meleeAutoAttack"`（忽略高度）、`"AoE"`、`"chains"`、`"Gaussian"` |
| `UnitXP("inSight", u1, u2)` | true / false / nil | 两单位之间是否有视线（地形遮挡检测）。原版没有 LOS 接口 |
| `UnitXP("relativeDirection", u1, u2)` | 弧度 / nil | u1 到 u2 的角度方向 |
| `UnitXP("behind", u1, u2)` | true / false / nil | u1 是否在 u2 背后（背刺类判定） |
| `UnitXP("version", "coffTimeDateStamp")` | 数字时间戳 / -1 | 版本探测 |

原版回退：`CheckInteractDistance` 距离分档（约 28 码是实际可用的上限）、`IsActionInRange`（仅目标）、LOS 用“施法失败后收到无视线报错再标记 8 秒”的办法。

## nampower.dll（Nampower，namreeb → pepopo978 → avitasia）

修 1.12 施法排队缺陷：原版要等服务器确认上一个法术完成才能放下一个，高延迟下损失约 10–20% 输出。排队本身自动生效，不用插件写代码。

检测：`QueueSpellByName ~= nil`；版本用 `GetNampowerVersion()`（返回 major, minor, patch）。

### 核心接口（pepo v2，乌龟服捆绑 2.19.0 即有）

| 函数 | 作用 |
|---|---|
| `QueueSpellByName(spellName)` | 强制把法术排进队列，空闲时立即施放 |
| `CastSpellByNameNoQueue(spellName)` | 强制该次施法不排队 |
| `QueueScript(script [, priority])` | 按施法队列时序排一段 Lua（如排队治疗前先装备圣契） |
| `IsSpellInRange(spellName\|spellId [, target])` | 按法术名或 ID 查距离，目标可以是任意单位。原版 `IsActionInRange` 只能查动作条格子 |
| `IsSpellUsable(spellName\|spellId)` | 按名或 ID 查法术是否可用 |
| `GetCurrentCastingInfo()` | 自己当前的施法/引导/自动射击状态，带真实法术 ID。原版事件只有名字和时间 |
| `GetSpellIdForName(spellName)` / `GetSpellNameAndRankForId(id)` / `GetSpellSlotTypeIdForName(spellName)` | 法术名、ID、法术书格子三者互查 |
| `GetNampowerVersion()` | 版本号，用于门控新接口 |
| `ChannelStopCastingNextTick()` | 下一跳结束引导（不浪费一跳） |

事件：`SPELL_QUEUE_EVENT`、`SPELL_CAST_EVENT`、`SPELL_DAMAGE_EVENT_SELF` / `SPELL_DAMAGE_EVENT_OTHER`。

### avitasia 新版追加接口（v4.6.2 调试日志可见，需版本门控，不要在 2.19 上假设存在）

`GetUnitData` / `GetUnitField`（单位原始字段，含血量、法力、等级、光环、抗性等）、`GetSpellRec` / `GetSpellRecField`、`GetItemStats` / `GetItemStatsField`、`GetSpellModifiers`、冷却与背包接口（`GetSpellIdCooldown`、`GetTrinkets`、`GetEquippedItems` 等）、`GetCastInfo`、`GetPlayerAuraDuration`、`CancelPlayerAuraSpellId`、`PlayerIsMoving` / `PlayerIsRooted`、`GetUnitGUID`、`SetMouseoverUnit`、`GetQuestLogQuestIds` 等。另有一批事件（`SPELL_START_SELF/OTHER`、`BUFF_ADDED/REMOVED`、`UNIT_DIED`、`KEY_DOWN/UP` 等），由 CVar 开关。

注意：排队与部分施法管理插件冲突，文档注明 Quickheal / Healbot / Quiver 与排队配合不好。

## Interact.dll（lookino / Interact）

把正式服的交互键带回 1.12。**没有 Lua 接口**，只有两个按键绑定：`Interact` 和 `Interact（auto-loot）`。插件里不要调任何与它相关的函数（`InteractNearest` 这个全局名在任何公开文档里都不存在）。

## VfPatcher.dll（VanillaFixes，hannesmann）

纯二进制补丁：修卡顿和动画延迟，启动时改高精度计时器，到登录界面就已卸载。也是其他 DLL 的加载器（通过 `dlls.txt`）。**没有 Lua 接口**，无法从 Lua 检测。

## domspellfix.dll / WhaleWow.dll

**未识别**。2026-11-28 多次检索未找到任何公开来源（仓库、wiki、论坛、启动器清单均无）。没有已知的 Lua 接口。不要对它俩写代码；当作无 Lua 接口的二进制补丁处理，插件按原版行为运行。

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

插件不是各自独立的：有的插件调用别的插件提供的函数，有的插件是另一个插件的扩展。加载顺序由 `.toc` 的 `Dependencies` / `OptionalDeps` 保证，缺了声明会先加载后定义，启动就报错。

### 库：!Libs

`!Libs` 是所有库的集合（Ace2、Babble、Gratuity、Dewdrop、Tablet、SpecialEvents 等），名字带 `!` 所以最先加载。凡是用 `AceLibrary(...)` 的插件都必须直接或间接依赖它：

- 直接依赖：`Attackbar`、`AuldLangSyne`、`Buffalo`、`BuyEmAll`、`diminfo`、`LootFilter`、`OneBag`、`S_ActionCount`、`S_AlreadyKnown`、`S_AutoDruidShape`、`S_CastBar`、`S_EasyWeaponBuff`、`S_ItemTip`、`S_MiniMap`、`S_WorldMap`、`TankBuddyEnh`、`XLoot`、`oGlow`、`LockPort`（2026-11-28 补上，之前没声明）
- 间接依赖：`OneBank`、`OneRing`、`OneView` 依赖 `OneBag`，`OneBag` 依赖 `!Libs`，所以能用

`IsBuffActive` 也合进 `!Libs` 了（见下）。

### IsBuffActive：已合进 !Libs，独立插件已删

`IsBuffActive(buffName, unit)` 判断某个增益/减益是否在身上，支持 `"player"`、`"target"`、`"mainhand"`、`"offhand"`，支持法术名（子串匹配）和法术 ID。调用方：`Automatonex`（假死检测、跪拜女王任务）。

原来有两个实现，名字撞了：`!Libs` 的 `SpecialEvents-Aura-2.0` 里一个（每次调用都扫一遍 tooltip，又慢又用模式匹配），独立 `IsBuffActive` 插件一个（有 SuperWoW 时直接读法术 ID，零 tooltip）。2026-11-28 已把快的那个合进 `!Libs/SpecialEvents-Aura-2.0.lua`，独立插件删了。`Automatonex` 的 `.toc` 改为依赖 `!Libs`。`UnitHasAura` 那个旧的 tooltip 版还在库里，但没人调了。

### 同系列插件

| 调用方 | 被调用方 | 关系 |
|---|---|---|
| `OneBank`、`OneRing`、`OneView` | `OneBag` | 依赖，必须先加载 `OneBag` |
| `FocusFrame_TargetCastbar` | `FocusFrame` | 必须依赖（`RequiredDeps`），目标施法条挂在焦点框上 |
| `AtlasQuest` | `Atlas` | 必须依赖 |
| `pfQuest-turtle` | `pfQuest` | 必须依赖，任务数据都从 `pfQuest` 来 |
| `MobInfo2_Browser` | `MobInfo2` | 必须依赖 |
| `MikScrollingBattleTextOptions` | `MikScrollingBattleText` | 必须依赖，设置面板 |
| `zBarEx` | `zBar` | 必须依赖（`RequiredDeps`） |
| `ModernMapMarkers` | `Atlas`、`AtlasQuest` | 可选，地图标记联动 |

### 跨插件调用（可选依赖，代码里有判空）

- `Automatonex` → `pfQuest`：任务挂钩模块读 `pfQuest_history`，没有 `pfQuest` 时跳过。
- `Automatonex` → `IsBuffActive`：上面已合进 `!Libs`，不再单独依赖。
- `FocusFrame` → `MobHealth3`：可选依赖（2026-11-28 补上）。`MobHealth3` 不在仓库里，装了才生效，没装也不报错。
- `aux-addon` → `ShaguTweaks`：可选依赖，读 `ShaguTweaks.SellValueDB` 做拍卖行售价参考，没装就跳过。
- `diminfo` → 三个 DLL：状态栏显示 SuperWoW / UnitXP / Nampower 是否加载（`SUPERWOW_STRING`、`pcall(UnitXP, "nop", "nop")`、`GetNampowerVersion`），都是判空后显示，不依赖。
- `BigWigs` → `MikScrollingBattleText`：可选，战斗信息输出。
- `AtlasLoot` → `EquipCompare` 等：可选，装备对比。

### 调用 DLL 的插件

DLL 不是插件，`.toc` 里不用声明，但调用前要判空（见“兼容写法”）：

- 调 `UnitXP`（精确距离/视线）：`TargetDistance`、`MobInfo2`、`Automatonex`（经验条）、`GTCT`、`pfQuest`
- 调 Nampower：`nampowersettings`（设置面板）、`diminfo`（只显示加载状态）
- 调 SuperWoW：`Automatonex`（自动拾取等）、`FocusFrame_TargetCastbar`（目标施法条）、`SuperAPI`（给其他插件用的钩子层，本身不直接调别的插件）
- `SuperAPI` 不被任何插件直接调用：它靠钩子改原版函数，其他插件间接受益。

## 插件修复记录

2026-11-28 起按审计逐项修稳定性问题（数据丢失、报错、功能失效、DLL 回退缺失），已推送的批次见提交历史。修复原则：稳定性优先；DLL 功能只在更有效时用，且保留原版回退；不改动原版 API 调用为 DLL 专属调用；不删回退分支。

2026-11-28 后续：补了 3 个缺失的加载顺序声明（`Automatonex`→`IsBuffActive`、`LockPort`→`!Libs`、`FocusFrame`→`MobHealth3`）；`IsBuffActive` 快的 SuperWoW 版合进 `!Libs`，独立插件删了；只留中文，删了已确认无用的非中文语言文件（`Mendeleev` 的 deDE/koKR/zhTW、`zbar` 的 en，都有 `GetLocale` 守卫，中文文件保留）；`zbar` 重点修了一轮：新装首次加载时 `Bars[12]` 空索引报错（这个条不存在）、一批缺判空的函数、死代码、设置面板里永远为假的复选框判断。

## 插件进度总表（2026-11-28）

一插件一行：修了什么、优化了什么、做到哪一步。`已完成` = 该插件已知的审计问题已修完（进游戏验证后才算最终确认）；`部分` = 还有已知未修项；`未动` = 没发现问题或还没排到。详细改动见提交历史（`git log --oneline`）。

| 插件 | 修复内容 | 优化内容 | 状态 |
| --- | --- | --- | --- |
| !Libs | 删未用的 Babble-Zone-2.3（文件夹 + toc 行）；MyLib GetSpellInfo 改为有 SuperWoW 时委托它（!Libs 副本也补了委托）；Gratuity-2.0 加载包 pcall；IsBuffActive 快版合进 SpecialEvents-Aura-2.0，独立插件删了；wowAPI：CLASS_ICON_TCOORDS 缺键补、UpdateColors 不再每载重建、GetSpellInfo 缓存键、GetSpellName 空值；删死代码 UnitHasAura（无调用）；Dewdrop-2.0 与 Hewdrop-2.0 核对后都留（调用方不同，删任一个都断） | — | 已完成 |
| Accountant | QM_Print → ACC_Print | — | 已完成 |
| AdvancedTradeSkillWindow2 | — | — | 未动 |
| ArchiTotem | GetSpellId 判空；冷却显示空转已接 CooldownFrame_SetTimer、过期图腾改收集后删、空按钮施法加判空 | GetSpellId 结果缓存（SPELLS_CHANGED 清空）+ 切换时重复查改为查一次；OnUpdate 从每个按钮移到 ArchiTotemFrame，只跑一份 | 已完成 |
| Atlas | Atlas_Refresh 判空（未知区域） | — | 已完成 |
| AtlasLoot | 物品贴图取 GetItemInfo 第 10 个返回值（2 处）；ContainerItem_OnClick 与 GetChatLink 加 GetItemInfo 判空（未缓存即点/聊天链接不再报错） | — | 已完成 |
| AtlasQuest | — | — | 未动（enUS 为基础语言表，中文未补全前不删） |
| Attackbar | MISSES 只在近战未命中文本时调 Abar_selfhit（锚定“你没有击中”开头，区分自动射击）；打断/失败补 Abar_Oh:Hide()；tmrText 每帧 SetPoint 改开条时设一次；UseAction 钩子两分支合并（SpellInfo 要数字 ID，槽位给不出，无法真正调用） | 瞄准射击耗时计算：buff/debuff 各自早停（列表结束或 4 个加速 buff 全找到 / 找到舌吻诅咒即停），原来每发扫 32+32 次 | 部分：abar_csbn 每发扫 120 动作槽、Abar_GetAimedCastTime 未动（需进游戏验证） |
| AuldLangSyne | 好友查询回退、空名字中断、向下删好友；ShowIgnore/ShowGuild 循环修了 | — | 已完成 |
| Automatonex | TurnOnAutoloot 逻辑反了；KneelToQueen/AlertCombat 改用全局 IsBuffActive（UnitBuff 在 1.12 只返回贴图）；toc 补 OptionalDeps；Gossip.lua:173 faction 未定义改 UnitFactionGroup("player")；Superwow.lua Clickthrough/SetAutoloot/SpellInfo/SetMouseoverUnit 逐个加判空；Unlock.lua GetSpellInfo 返回值按实际修（删图标比对，只留名字匹配）；AutoOpenBag.lua:68 确认非死代码，加判空；S_AlreadyKnown 守卫 hooksecurefunc、拍卖/商人分支重构（一次求值，颜色重置）；Tooltip.lua 两处 select() 改解包 | ProcDoc：法术→动作槽缓存（每检 1 次 GetActionTexture 校验，槽位变了才重扫 120 槽）；Tooltip：物品数量按链接缓存，BAG_UPDATE 清空（原来每次提示都全扫背包） | 已完成 |
| BaudErrorFrame | — | — | 未动 |
| BetterCharacterStats | — | — | 未动（审计有余项） |
| BigWigs | KaraFrame.xml 错引 SaySapped.lua → KaraSay.lua；MageTools args.texture；ChessFight 只认 SUPERWOW_VERSION；Core.lua:800 enabletrigger 无界增长改拼新表；raidZones 补 Karazhan/Black Morass/Blackrock Spire/Dire Maul/Onyxia's Lair；4 处 `not type(x) == "string"` 死守卫改 `type(x) ~= "string"` | — | 部分：Bars.lua:698 颜色参数（CandyBar 库不在仓库，需进游戏验证）、153 个 enUS 语言文件待中文收尾 |
| BuffTool | `ture` → `true`；RefreshTimeBySpell 循环修了 | — | 部分：中文 token“你得奥术涌动”对不对需进游戏验证 |
| Buffalo | BuffaloOptions 三个分类的“Verbose Timers”开关全写错键（buff），减益段改 debuff、武器段改 weapon；24–31 号按钮重复核对后不成立（ButtonIterator 各产出一次，CreateBuffButtons 只跑一次） | 驱散类型边框只对减益按钮查（原来每个按钮都查一次 GetPlayerBuffDispelType） | 已完成 |
| BuyEmAll | GetItemInfo 解包错位（2 处） | — | 已完成 |
| ChatMOD | — | — | 未动（审计有余项） |
| ChatMats | GetCraftProduct 4 个变量加 local；FormatReagent 两分支 link/reagCount 判空；SendChatMsg 产品加 `or ""`；DoOnClickTrade Shift 插入与 Ctrl 试穿加 link 判空 | — | 已完成 |
| DebuffTimers | DR 免疫走不到：StartDR 上限 3 改 4（factor[4]=0 免疫才到得了）；GetTalentInfo(2,10) 读两次改读一次共用 | pending 队列空时跳过每帧遍历；UpdateDebuffs 每 0.1 秒只扫一次目标减益（16 次 tooltip），原来每个计时器扫 16 次 | 部分：施法失败匹配中文名永远对不上（仓库无其他插件匹配该提示，需进游戏确认实际文本） |
| EkBomb | toc 只声明 EkBomb_Status，代码里 9 个保存变量全没进声明，9 个全补进 SavedVariables（禁用炸弹重进又启用就是这个原因） | 闪烁关掉时停掉闪烁计时器（原来 SetOpacity 每帧跑） | 已完成 |
| EquipCompare | — | — | 未动（审计有余项） |
| FancyAH | — | — | 未动 |
| FocusFrame | MobHealth 判错对象（改 MobHealth3）、同名宠物标志、团队标记空值、单键清理失效、GUID 不再截断、血量空值、下拉框空名、重置保留配置、/fmcast 要求空格+非空；SpellCore 过期条目倒序删、减益边框空值回退；toc 补 OptionalDeps: MobHealth3；SpellCore：双重加载守卫改真名、引导 DoT 捕获组改对、checkforCastTimeModBuffs 只真匹配才 return、combatlogParser 加 Focus 判空、fchannelpDot 确认在用（留注释）；SlashCommands 保存旧脚本链式调用、FocusUnitName 为 nil 调 ClearFocus()；EnemyFrames getPrioBuff 判空、Round 恢复四舍五入实现、ENEMYFRAMESPLAYERDATA 判空；ClickCast GetMouseFocus 判空、LUFMO 判空、回退原 FocusFrame_OnClick；ClassPortraits coords 判空；Loader 删永远为真 assert、遍历删字段改先收集 | 施法条 OnUpdate 每帧是设计（要平滑动画）；核心 OnUpdate 已 0.3 秒节流、SpellCore 已 0.39 秒、EnemyFrames 已 0.1 秒 | 已完成 |
| FocusFrame_TargetCastbar | UnitIsDead("target")、arg5 判空、FocusCastBar 按名扫 GUID；SuperWoW SpellInfo 守卫；版本检查 GetAddOnMetadata/tonumber 判空；assert 改优雅 return；分支检测改 SpellInfo ~= nil（不用 SetAutoloot 代理）；删 SetAlpha 空操作；Frames.lua FocusFrame 为 nil 不建条、FocusFrameDB 判空 | — | 已完成 |
| GFW_AdSpace | 缺 `..` 拼接（2 处，语法错但实际是运行时“调用字符串”错）；FAS_Tooltip_Hook 单商家分支 vendorName 为 nil 改 vendors[1]；FAS_CheckMerchant string.find 加 link 判空 | — | 已完成 |
| GFW_HuntersHelper | FHH_AbilityInfo 两种表示统一成 map（字符串平表会清掉已学宠物技能，table.getn 对 map 返回 0）；两处空检查改 GFWTable.Count；rankNum 遮蔽核对后不成立（Lua 5.0 循环变量作用域只在循环内） | — | 已完成 |
| GTCT | — | — | 未动（用 UnitXP 距离，已有回退） |
| HunterBar_FeedButton | FeedPetButton_Food 5 处空值判空（点击、拖放、清空、按键、执行；其余函数本就有守卫） | CountByName：目标名只解析一次（原来每格都解析）；删死代码 ZubanLib.Action.FindSlotByName（无调用，扫 120 槽还污染 GameTooltip） | 已完成 |
| Interact | — | — | 暂缓（roy 定：之后再说；InteractNearest 未证实） |
| LockPort | toc 补 Dependencies:!Libs（加载时就要 AceLibrary）；`select(4,FindItem(SoulShard))` 改 FindItemInfo（!Libs 全局，第 5 返回值是总数）+ count or 0；UnitID 两处泄漏并入 local；补本地 Mstrsplit（FindItem 与 Mstrsplit 全仓库无定义） | — | 已完成 |
| LootFilter | — | — | 未动 |
| MCP | toc 删重复的 MCP.lua 行 | — | 已完成 |
| Mendeleev | GetItemInfo 解包 + GetInboxItemLink；删 deDE/koKR/zhTW 语言文件（有 GetLocale 守卫） | — | 已完成 |
| MikScrollingBattleText | ResetProfile 查过无问题（调用都走 MikSBT.ResetProfile） | — | 部分：MSBT 余项未修 |
| MikScrollingBattleTextOptions | — | — | 未动 |
| MinimapButtonBag-TurtleWoW | — | — | 未动 |
| MissingTradeSkillsList | — | — | 未动 |
| MobInfo2 | 回退颜色 `c=1.0` → `g=1.0` | — | 部分：余项未修 |
| MobInfo2_Browser | — | — | 未动（依赖 MobInfo2） |
| ModernMapMarkers | — | — | 未动 |
| MovableFrames | — | — | 未动 |
| NotGrid | — | — | 空目录，无 toc，加载不了 |
| OmniCC | LoadVariables 有守卫（不是明确 bug）；三处 `"!OmniCC"` 改 `"OmniCC"`（ADDON_LOADED 的 arg1 永远是文件夹名 OmniCC，原写法使全新安装时 LoadVariables 永不执行） | — | 已完成 |
| OneBag | SortBags：select(3, GetNetStats()) 改解包；MoveWithDelay/SortWithDelay 改 do-block 局部；TooltipInfo 的 mount 补 local 并进返回值；ItemSubTypeKey 错把 itemClass 当查找值改 itemSubClass；ItemInvTypeKey 补 itemClass；Item() 的 GetItemInfo 加 quality=nil 守卫；OneCore SetBorderColor 改 for k=0,5（灰色物品边框恢复） | — | 已完成 |
| OneBank | — | — | 未动（依赖 OneBag） |
| OneRing | — | — | 未动（依赖 OneBag） |
| OneView | toc 删不存在的 OneStorage.lua、OneButton.lua（OneStorage-2.0 由 !Libs 提供）；LinkItem 的 GetItemInfo 加判空（离线查看未缓存物品不再报错） | — | 已完成 |
| PallyPower-TurtleWoW | 保留（v1.072，旧版 1.067 已删） | — | 已完成 |
| PartyBuffs | — | — | 未动 |
| PlayerLinkEnhance | 邀请循环改向下遍历 | — | 已完成 |
| RaidProgress | RealTableGridUI GetUnitName → UnitName、删 SetFocus；重置提示格式、ScheduleEvent 改函数形式；内嵌 Libs/ 整个目录删了（31 个文件：toc 未列的是死代码，toc 列的 Ace2/FuBarPlugin-2.0 与 !Libs 字节相同，toc 改 OptionalDeps: !Libs）；mod 改 local + 除零守卫、删加载时读 SavedVariables、时长调用改全局 FormatTimeLeft、questInfo.questName → name、FormatWeeklyQuestResetTime 传 questID；Config 删 SERVER_TIMEZONE_OFFSET/WEEKLY_QUEST_GROUP、任务名统一“武装的召唤”、修 typo；Display 删无调用的 FormatCharacterProgress、FormatTimeLeft 指时长版；InlineResetTime nil 守卫、重置日当天未到小时不再 +7；ResetCalculator 删 Mon=1 换算；WeeklyQuest RaidProgressDB 判空、扫描前后存/恢复选择；RealTableGridUI 删重复 /rp 注册、OnEvent 改 1.12 形式、RaidInfoFrame 链式调用、回退提示改按周期计算、可见性统一一个标志；QuickSymbolFix /sreload → /reload、符号存入 SavedVariables 并在加载时恢复；SimpleCompat SimpleSplit 判空、删加载时 SimpleTest()；print 警告改名键访问（原数字下标永远打印 ?） | — | 已完成 |
| RangeController | 删死注册三行：RegisterEvent("PLAYER_LOGIN") + SetScript("OnEvent")，RC.OnEvent 全文件无定义（Init 已在文件末尾直接调用） | — | 已完成 |
| Rares | `alive` → `rare:IsAlive()` | — | 已完成 |
| S_ActionCount | 删遮蔽的 `event` 参数 | — | 已完成 |
| S_AlreadyKnown | OnEnable 开头加守卫 `if not hooksecurefunc then return end`；拍卖行分支加 else 白色重置；商人分支重构为一次求值（原来 GetMerchantItemLink 调 3 次、tooltip 扫描最多 2 次），已知染绿、任务物品染黄、两者皆否时顶点色全重置；文件里没有 select() 调用（审计计数错） | — | 已完成 |
| S_AutoDruidShape | 首行 select(2, UnitClass) 与 select(3, GetShapeshiftFormInfo) 改解包；mysplit 加 local | — | 已完成 |
| S_CastBar | OnUpdate 改走 CastingBarFrameStatusBar（原来对普通 Frame 调状态条方法，每帧报错）；渐变 r/g/b 改局部；`spellname` 拼错、`spellBookFrame` 大小写、频道跳数用 arg2、InCasting_SpellName 判空；Lua 5.0 无 select()，加 `third()` 垫片替了 5 处；string.byte(GetBarText) 加空值回退 | — | 未修：Clique 支持（表迭代错，需 Clique 数据结构）、SetPoint/ClearAllPoints 覆盖（需包一层框架重构）；roy 实测用着没问题 |
| S_ChatBar | 去 UTF-8 BOM、删死代码、时钟 12 小时改 24 小时、世界频道重复加入重写；登录自动加世界频道前先 GetChannelName 查是否已加入 | — | 已完成 |
| S_EasyWeaponBuff | DressUpFrameCloseButton 改两框都存在才 Click()；两处 EquipCursorItem(slot) 改无参 EquipCursorItem() | — | 已完成 |
| S_Fish | IsFishingPole 数字 ID 解析、缺音量默认值、OldKeyBinding 拼错 | — | 已完成 |
| S_ItemTip | — | — | 未动 |
| S_MiniMap | pftrackingUI 的 tracking = CreateFrame(...) 加 local（帧名 "pfUITracking" 不受影响） | — | 已完成 |
| S_WorldMap | — | — | 未动 |
| ShaguDPS | 按钮重名（ShaguDPSMode/ShaguDPSAnnounce）、有效治疗分支、刷新模板回退、设置页 1–4 夹取、斜杠命令判空；删死 local spairs；single_spell 兜底 return false；barTooltipShow 判空；parser：置位后第一次 AddData 无条件清段、AddData 校验类型、callbacks 赋值移到前面（上次中断留下的重复副本已删）；parser-vanilla：sanitize/captures/cfind 改 local、SPELLLOGCRITOTHEROTHER 返回 d.school、cfind 锚定、匹配循环 pairs → ipairs；settings 删死 playerClasses、加载时校验 bars/width/height | — | 已完成 |
| SimpleWhisper | — | — | 未动（审计有余项） |
| StatCompare | :990/:997 空槽位 GetInventoryItemLink 返回 nil 时 SetText(nil) 报错，改先取 link 再判空 | — | 已完成 |
| SuperAPI | 7 处钩子原函数保存改 `X = X or 原函数`（重复启用不再递归）；法术书 Shift 点 bookId、GetSpellLink 判空、SetItemButtonCount 缺数显示 `*`；SetItemRef 按注释反转（gsub enchant: → spell:）+ link 判空；SetItemButtonCount 判空 GetName()、3 处 getglobal 合并为一个 countFrame local；CombatText 玩家分支返回带名字字符串、else 分支 UnitName 判空；删死 OnEvent handler + SUPERAPI_ContainerItemsTable；Clickthrough get/set 判空；FoV 的 get 返回 tonumber(GetCVar("FoV"))；DB 改名 SuperAPIOptionsDB | — | 已完成（OnDisable 按既定决定不加） |
| TankBuddyEnh | TB_EnableCheckButton、TBRecovery 拼错 | — | 已完成 |
| TargetBuffs | — | — | 未动 |
| TargetDistance | PLAYER_ENTERING_WORLD 重构；/tdis 显示开关反了、setProp 调 `f(value)`、DW.lua GetTalentInfo(tab, i)；ACTIONBAR_SLOT_CHANGED / CHARACTER_POINTS_CHANGED 加 DWClassic 守卫；“only in group”声音门限 `> 2` → `> 0`；meleeDistance/behind 为 nil 只显示距离数字、不进盲区/打脸分支；猎人判断统一双语检查；DW.lua talentInfo 为 nil 返回 baseRange、class 检查移到索引前、Tauren 修正后 min/max 夹到 ≥0、范围内收窄、updateDistanceTextColor r/g/b 初始化；config.lua 拖动用 GetPoint 原值、radio 列号改 math.mod(i-1, cols)、createConfigSlider 加 setVal 并注册、createConfigColor 缺省 {1,1,1}、cancelFunc hook 改传表 | UnitXP 精确距离路径 OnUpdate 改 0.1 秒节流（原来每帧） | 已完成 |
| TurtleMail | — | — | 未动 |
| UnitXP_SP3_Addon | 存档键 `targetRangeConeFactor` → `targetingRangeConeFactor`、debugText 转字符串、coffTimestamp 判空；UnitName 判空；combat-text pcall 失败回退原函数；6 个镜头助手 `or 0`；notify 状态移出循环、签名缓存只在集合变化时重注册；3 处 `pcall(...) == true` 改取第二返回值；PEW 的 FPScap 失败提示加 skipUpdateMessage 守卫；登录时 lastRecordedPartyMembers 初始化 | — | 已完成 |
| XGuild | — | — | 未动 |
| XLoot | 金钱槽判空；PositionAtCursor 的 x,y 加 local；SetSlotInfo 加 itemType=nil 守卫；LinkLoot 的 quality/link 判空（金钱条目两者均为 nil）；Update 的 msg 拼串加 `(item or "")`；XLootUtilities tokenizestring 内 sgsub 加 local、tsetn 加前向声明 | — | 已完成 |
| aux-addon | 颜色透明度 `a*255`（2 处）、停止扫描判空、空查询；历史页数、手续费、卖店价空值、搜索校验、信息判空、拍卖记录单价按整组算错、保证金死分支改常量 `.25`；tooltip 收件箱死代码改 info.item(id)、market_value/value 双判空、SetItemRef 钩子统一到 shortcut.lua 一处（扩展逻辑并过去，没丢功能）；shortcut.lua SetItemRef 唯一钩子、UseContainerItem 回退原函数；post.lua item_info 为 nil 回 stop()；tabs/post/frame 起拍/一口价先校验再写；tabs/search/auctions/bids GetSelection 先存再判空；tabs/search/saved u(d) → u()、parse 结果判空；gui/auction_listing 单价除错堆叠数；gui/listing 去掉 break、数据不够隐藏余行；gui/item_listing mouseover 拼错、品质颜色回退白、行数懒创建；gui/core 高亮纹理 SetBlendMode、状态条到 1 摘 OnUpdate；ChatThrottleLib SendAddonMessage 透传第 4 参数 target；package.lua 模块守卫改自有标记；T.lua auto_release 空表守卫 | 事件监听 O(n²) 改单遍扫描；控制层 UPDATE() 单次遍历 | 部分：cache.lua 登录扫描是故意的建库过程（有节流，必要成本）；scan.lua wait_for_list_results 每更新调一次，不是每帧成本；保证金正确判定方法未知（中立 AH 检测） |
| diminfo | — | — | 未动（DLL 状态显示已有判空） |
| nampowersettings | 助手判空 `if not Nampower or not Nampower:HasMinimumVersion`（3 处）；施法选项按角色保存/应用补循环；10 个范围值转数字；队列图标默认位置 0,0 → 500,500（可见处）；spellQueueEvent 处理 ON_SWING_QUEUED/POPPED；删重复 "update available"；NP_PreventRightClickTargetChange 包进 HasMinimumVersion(2,8,6)；队列图标 SetClampedToScreen；DB 改名 NampowerOptionsDB；helper.lua PrintTable 类型+防循环、Log* 调用前判空、PrintSpellMods 改 `ret and ret > 0` | 法术修正表提到文件作用域（原来每次重建；13/25/26 号缺名，标 UNKNOWN 未证实） | 已完成 |
| oGlow | merchant.lua 三处 select(3, GetItemInfo…/GetItemInfoByName…) 改解包；trade.lua 两处同款 select() 改解包、删死代码 `oGlow.updateTrade = update`（update 未定义）；char.lua index 全局泄漏改 local | — | 已完成 |
| pfQuest | 路线排序判空、任务钩子总调原函数、GetPlayerFacing 判空 | — | 部分：路线箭头 OnUpdate 的全局变量故意不动（两个 OnUpdate 共用 `target`） |
| pfQuest-turtle | 任务历史退出时只在条数 > 0 才保存（原来清掉）；覆盖判空 | — | 已完成 |
| zBarEx | — | — | 未动（审计有余项；依赖 zbar） |
| zTip | strfind 判空、ManaBarColor 回退、TinyTip_SetUnit 总调原函数、删有问题的 GetDifficultyColor 覆盖、语言 else 修了 | — | 已完成 |
| zbar | 新装首次加载 `Bars[12]` 空索引崩溃（只有 1/2/3/4/9 号条）；9 处判空；删死代码（`key == 15` 分支、重复赋值的 ZBAR_IS_WARRIOR）；设置面板复选框 `and` 改 `or`（原来永远为假）；`value` 改局部；zBarOption：删隐藏复选框死掉的 GetID()==15 分支、zBarOption_OpenForBar 加守卫、删滑块初始化死掉的 index==14 分支、重置位置按钮分支改无条件隐藏、删 11/13/14/15 号条整段禁用分支、zBarRadioButton_OnClick 加 ZBARS 守卫；QuickBind.lua 通读：FindInTable/SplitString/GetButtonNameAndNumber/ResetBindingForButton/AddKeyToBinding 各加判空 | — | 已完成 |
| zorlen | Hunter OnEvent else 分支查过是故意的；加载顺序核对正确：EN 最先建表，CN 第 5 位守卫通过时覆盖，TW/RU 在 zhCN 客户端提前 return；中文完整度：EN 712 键、CN 705 键，缺 7 个均为 Turtle 自定义技能名（CostTable、CrusaderStrike、HolyMight、HolyStrike、KillCommand、Redoubt、Zeal） | — | 已完成（CN 缺 7 个键需进游戏确认翻译是否该补） |
| domspellfix | — | — | 不动（roy 定；DLL 未识别，无 Lua 接口） |
| WhaleWow | — | — | 不动（roy 定；DLL 未识别，无 Lua 接口） |

### 全局项（不属于单个插件）

| 项目 | 内容 | 状态 |
| --- | --- | --- |
| TOC 统一 | 86 个 toc 按同一字段顺序重写；Interface 统一 11800；修 18 处引用不存在文件的 toc 行；删死嵌套 `RaidProgress/Libs/IsBuffActive/` | 已完成 |
| 删除 | 旧 PallyPower、测试用的 isbuff、非插件的 Turtle_General/Turtle_GroupUI（各只有 257 字节 binary.pub） | 已完成 |
| 语法检查 | 938 个 lua 文件 0 真错误（74 个是 luaparser 误报：BOM、Lua 5.0 宽松转义、`local goto`）；113 个 xml 0 错 | 已完成 |
| DLL 研究 | SuperWoW / UnitXP / Nampower 接口、检测、原版回退、版本门控；Interact 只有按键绑定、VfPatcher 只有二进制补丁；domspellfix / WhaleWow 未识别 | 已完成（页面：DLL 特性一览） |
| 只留中文 | 删 4 个确认无用的非中文语言文件；AceLocale 插件的 enUS 是基础表，中文补全前不能删 | 停（roy 定 2026-11-28：中文先停） |
| 性能优化 | 11 批：TargetDistance、aux、nampowersettings、Attackbar、Buffalo、EkBomb、DebuffTimers、HunterBar、Automatonex、ArchiTotem（见上表） | 部分：见各插件“部分”项；FocusFrame 几处已节流，施法条每帧是设计 |
