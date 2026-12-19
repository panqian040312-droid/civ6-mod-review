# Better Report Screen (UI) 专项代码审查

- 日期：2026-12-19
- Mod：`1312585482`（Infixo，BRS v7.0）
- 方法：GitHub 远程静态审查，未运行 Civ6
- 实际阅读：完整 `BetterReportScreen.modinfo`（152 行）、`BetterReportScreen_Database.sql`（26 行）、`RLL/ReportsListLoader.sql`（72 行）、`RLL/ReportsListLoader.lua`（34 行）、`BRSPage_Deals.lua`（161 行）；另检查 `reportscreen.lua`（689 行）、`BRSPage_Yields.lua`、`BRSPage_Resources.lua`、`BRSPage_Units.lua`、`RealModifierAnalysis.lua` 的关键逻辑和相关日志。
- **范围限制**：并未逐行完成 32 个文件的全部语义检查。没有证据证明本 Mod 导致原生崩溃。

## 发现与风险

| ID | 等级 | 位置 | 说明与证据状态 |
|---|---|---|---|
| BRS-01 | 中/待验证 | `BetterReportScreen_Database.sql:18-25` 与 `BetterReportScreen.modinfo:30-33,98-101` | BRS 数据库脚本更新 `RLLReports`，但创建该表的 RLL SQL 在另一个无显式 `LoadOrder` 的动作中。**存在加载顺序依赖**；当前日志显示两 SQL 加载无报错，不能判定已发生错误。 |
| BRS-02 | 中/待验证 | `RLL/ReportsListLoader.lua:30` | 直接调用 `LuaEvents[report.LuaEvent]()` 和 `Controls[report.StackID]`，依赖数据库注册的事件名与控件名都存在；其他 Mod 修改 `RLLReports` 时可能触发 nil 调用。 |
| BRS-03 | 低/待验证 | `RLL/ReportsListLoader.lua:1` | 直接拼接 `GlobalParameters.RLL_VERSION_MAJOR/MINOR`；RLL SQL 未加载成功时初始化可能报错。 |
| BRS-04 | 中/待验证 | `BRSPage_Deals.lua:73` | 未支持的交易条目直接读取 `GameInfo.Types[itemType].Type`；若索引不存在，警告日志本身也会触发 nil 索引。 |
| BRS-05 | 中/待验证 | `BRSPage_Deals.lua:97-112` | `GetDataDeals` 在本地玩家为 NONE/OBSERVER 时提前返回 nil；`UpdateDealsData` 将其写入 `m_kCurrentDeals`，`ViewDealsPage` 随后用 `spairs(m_kCurrentDeals,...)`。是否会在该玩家状态进入页面需测试。 |
| BRS-06 | 低/兼容性 | `BetterReportScreen.modinfo:75-89` | 通过 `ReplaceUIScript` 替换 `ReportScreen`，与其他同样替换该上下文的 UI Mod 可能冲突；没有证据显示当前启用的 Mod 已造成该冲突。 |

## 详细说明

### BRS-01：RLL 表创建与 BRS 写入顺序

`RLL/ReportsListLoader.sql:48-59` 创建 `RLLReports`，而 `BetterReportScreen_Database.sql:18-25` 更新并插入该表。前者在 `RLL_Database` 动作中没有显式 `LoadOrder`；后者在 `BRS_UpdateDatabase` 中为 `LoadOrder=1`。RLL SQL 的注释也提醒引用方的 LoadOrder 应大于 0。当前仓库日志没有记录 BRS SQL 失败，故应将此项列为**需要验证的顺序依赖**，不是确认的现存 Bug。建议核对完整 Modding.log 的动作执行顺序。

### BRS-02：动态 UI 事件

`RLL/ReportsListLoader.lua:30` 使用数据库记录动态索引 `LuaEvents[report.LuaEvent]` 和 `Controls[report.StackID]`。如果有其他 Mod 注册不存在的事件或错误 StackID，点击报告可能报错。建议调用前验证并记录报告类型，尤其是在多 Mod 组合下。

### BRS-03：初始化容错

`ReportsListLoader.lua:1` 对两个 `GlobalParameters` 版本号直接使用字符串连接。正常加载 `ReportsListLoader.sql:40-41` 时无问题；只有数据库加载失败/顺序异常才构成风险。

### BRS-04：交易条目警告分支

`BRSPage_Deals.lua:73`：`GameInfo.Types[itemType].Type` 缺少记录有效性检查。应在未识别交易类型时使用 `tostring(itemType)` 作为安全后备，避免错误处理路径再次报错。

### BRS-05：无有效本地玩家

`GetDataDeals` 第 13-17 行检查 NONE/OBSERVER 并直接返回；`ViewDealsPage` 第 108-112 行假定缓存是表。建议统一返回空表并保持页面可安全绘制。此问题是否在实际 UI 进入路径上可触发，需要游戏内验证。

### BRS-06：UI 替换冲突

`BetterReportScreen.modinfo` 在 XP1/XP2 条件下替换 ReportScreen。应检查其他 UI Mod 的 `ReplaceUIScript` 与 `LuaContext`，尤其报告页面插件。此类冲突一般优先表现为 UI 缺失或 Lua 错误，**不能直接等同于原生堆损坏**。

## 已排除的误判与限制

- `[Configuration] no such table: GlobalParameters` 的已知日志证据指向 MAB Core 的 `FrontEndLoad.sql`，不能算到 BRS 头上。
- BRS 自身的 `BetterReportScreen_Database.sql` 与 `RLL/ReportsListLoader.sql` 在既有日志中未显示明确加载错误。
- `RLLReports` 的 `CREATE TABLE IF NOT EXISTS` 与 `INSERT OR REPLACE` 本身不构成重复执行必然损坏。
- Civ6 Lua 支持类型注解，不能用普通 Lua 解释器将 `:number`、`:table` 判作语法错误。
- 本报告是**静态风险审查**，并非全部 32 文件逐行验证，也没有证明 BRS 是 32 次崩溃的原因。

## 后续验证

1. 检查完整 Modding.log 中 `RLL_Database` 与 `BRS_UpdateDatabase` 的真实执行顺序。
2. 以观察者/无本地玩家状态测试交易报告；检查 Lua.log。
3. 检查其他 UI Mod 是否也替换 `ReportScreen` 或 `ReportsList`。
4. 在 UI 报告打开/关闭与大量单位、城市、交易数据时采集性能与错误日志。

**结论：现有日志未证实 BRS 自身数据库加载错误；发现数项可防御性改进和兼容性风险，暂不应把它列为原生崩溃的主要嫌疑。**


## 二次复审补充（2026-12-19）

本次重新读取 `reportscreen.lua:285-345,610-689`、`BRSPage_Deals.lua:10-35,85-115`、`BetterReportScreen.modinfo:70-112` 并与初审交叉核对。

### BRS-07 · 中高 · 可选 Gossip 标签导致固定索引错位（新发现）

`reportscreen.lua:619-621` 仅在 `CAPABILITY_GOSSIP_REPORT` 存在时加入 Gossip 标签；但第 677-681 行仍固定用 `Open(5)`、`Open(6)`、`Open(7)`、`Open(8)`、`Open(9)` 打开 Deals、Units、Policies、Minors、Cities2。若 Gossip 未加入，后续标签顺序前移一位，报告列表按钮可能打开错误标签，末尾的 `Open(9)` 甚至可能越界。**条件性逻辑缺陷确认**；实际游戏是否提供 Gossip capability 需验证。建议使用构建标签时返回的实际索引，或根据 capability 计算偏移，而不是硬编码。

### BRS-08 · 中 · 无效本地玩家检查发生在标签选择之后（新发现）

`reportscreen.lua:294-315` 在 `Open` 中先 `m_tabs.SelectTab(m_kCurrentTab)`（305 行），之后才检查 `Game.GetLocalPlayer()` 是否为 NONE/OBSERVER（308-313 行）。选中标签可能立即调用数据获取逻辑，因此后面的检查无法保证安全。应在选中标签之前验证玩家，或使各标签数据函数统一安全返回空数据。

### BRS-01 证据等级修正

`BRS_UpdateDatabase` 的 `LoadOrder=1`，`RLL_Database` 未显式设置 LoadOrder；**默认顺序可能正是作者预期的 0 → 1**，而且现有日志没有 BRS 加载失败。因此此项不应描述为确认错误，维持“顺序依赖、待验证”。

### 二次复审结论

比起此前偏泛化的 UI 兼容性猜测，**BRS-07 的条件性标签索引错位具有更直接的源码证据**。这仍属于 UI 行为问题，不是原生崩溃归因证据。此次复审仍未覆盖 BRS 全部 32 个文件。


## 第三轮补充：明确拼写缺陷（2026-12-19）

### BRS-09 · 中 · `platerID` 拼写错误导致观察者保护失效

**位置**：`mods_src/1312585482/BRSPage_Units.lua:29-35`。

```lua
local playerID: number = Game.GetLocalPlayer();
if playerID == PlayerTypes.NONE or platerID == PlayerTypes.OBSERVER then
    UI.DataError("Unable to get valid playerID for report screen.");
    return;
end
local player:table = Players[playerID];
```

`platerID` 没有在该函数内定义，和 `playerID` 拼写不一致。普通 Lua 中读取未定义全局变量返回 nil，因此第二个条件恒为 false（除非外部意外设置同名全局）；当玩家是 OBSERVER 且不是 NONE 时，该防护不会生效，随后访问 `Players[playerID]` 存在异常风险。

**建议**：将 `platerID` 改为 `playerID`；增加观察者状态的 UI 回归测试。**这是确认的源码拼写缺陷**，但尚无证据证明它引起原生崩溃。


## 第四轮静态复审（2026-12-19）

### BRS-10 · 高 · UnitUpgraded 回调可能在没有排序上下文时解引用 nil

`BRSPage_Units.lua:24` 将 `tUnitSort` 初始化为 `{type="",group="",parent=nil}`；只有报告内升级按钮的回调（第 629–634 行）才填充三个字段。但 `InitializeUnits` 在第 899–908 行订阅**全局** `Events.UnitUpgraded`，只检查 `ContextPtr:IsHidden()`，随后无条件调用 `sort_units(tUnitSort.type,tUnitSort.group,tUnitSort.parent)`。

`sort_units` 第 390–405 行立即访问 `m_kUnitDataReport[group].units` 和 `parent.Descend`。因此只要报告 UI 可见时有单位通过**其他途径**升级（例如外部界面、事件脚本），而不是该报告里的升级按钮设置了 `tUnitSort`，就可能发生 nil 解引用。即使是该按钮触发，原单位升级后所在分组可能改变，旧 `group` 也可能不再有效。

**修复建议**：升级事件回调先检查 `tUnitSort.parent`、`tUnitSort.group`、`m_kUnitDataReport[tUnitSort.group]`，无上下文时仅刷新数据而不排序；优先在事件中基于实际升级单位重建分组，并考虑清空过期的排序上下文。

**证据等级**：跨函数代码路径确认；具体游戏内触发未测试。不是原生崩溃的直接证据。
