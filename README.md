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

## 插件修复记录

2026-11-28 起按审计逐项修稳定性问题（数据丢失、报错、功能失效、DLL 回退缺失），已推送的批次见提交历史。修复原则：稳定性优先；DLL 功能只在更有效时用，且保留原版回退；不改动原版 API 调用为 DLL 专属调用；不删回退分支。
