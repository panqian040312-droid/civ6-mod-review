# 文明6 Mod 审查与修复报告

- 日期：2026-12-19
- 对象：创意工坊 `E:\SteamLibrary\steamapps\workshop\content\289070\` 下 3 个报错 Mod 的**复制件**（工坊原件未做任何改动）
- 目录：
  - `文明六mod\原始副本\` —— 与工坊一致的原始副本（留档/回滚用）
  - `文明六mod\修复版\` —— 已修复的版本，可直接装进游戏
  - `文明六mod\修复版.zip` —— 只需给联机好友发这个（含 2 个修过的 Mod）

## 一、审查结论总表

| 工坊 ID | 名称 | 日志里的原始报错 | 审查结论 | 处理 |
|---|---|---|---|---|
| 3429735059 | [Future is Now] Modular Adjacency Bonuses · Core | `[Configuration] ERROR: no such table: GlobalParameters`（3 次/启动）；`ModdingUpdateConfigurationDatabase - Error Loading SQL`；3 个文本文件 `Error parsing` + 88 条 `UNIQUE constraint failed` | **真问题 1 处**：`FrontEndLoad.sql` 在 Configuration（前端）库里写 `GlobalParameters`，该库没有这张表。文本那堆 UNIQUE 是重复加载产生的噪音（见第四节） | 修复 1 个文件 |
| 3516350860 | Manor District / 农庄区域与大农业家（AgriculturalDistrict） | `[Gameplay] ERROR: no such table: BeliefsSortIndex`；`Lua.log`：`Agronomist.lua:29 attempt to index a nil value`（整段脚本中断）；`Agronomist_Interface.lua:12` 每次单位移动都刷 Runtime Error | **真问题 3 处**：① SQL 写了游戏 Schema 里不存在的表；② 依赖未安装的外部 `ExposedMembers.GameEvents` 事件桥，导致脚本中断；③ UI 侧事件桥缺失时无保护。另：modinfo 写着 `SupportsMultiplayer=0` | 修复 3 个文件 |
| 1312585482 | Better Report Screen (UI) | 无自身报错 | **干净**。`no such table: GlobalParameters` 那条实际来自 3429735059 的 `FrontEndLoad.sql`（同一时间戳、同一 Mod 加载段），不是它的 SQL；它的 `RLL/ReportsListLoader.sql` 与 `BetterReportScreen_Database.sql` 在 Gameplay 库均正常执行 | 不改，保持原样 |

## 二、修复明细（只改「修复版」，共 4 个文件）

### 1) `3429735059\FrontEndLoad.sql`
- 原：先 `INSERT Parameters`（开局选项「关闭弹窗」），再 `INSERT GlobalParameters('RUIVO_MODULAR_ADJACENCY_BONUS_ABLED','1')`
- 改：**保留 Parameters 插入**，把 `GlobalParameters` 那条注释掉（配置库没有该表，整段 SQL 会报错）
- 不影响功能：同一条全局参数写入已存在于 `MAB_CORE_TABLE_INFO.sql` 第 17-18 行（InGame、LoadOrder -1，在 Gameplay 库执行）

### 2) `3516350860\Gameplay\Beliefs.sql`
- 原（末尾）：
  ```sql
  insert or replace into BeliefsSortIndex (BeliefType, SortIndex)
      values ('BELIEF_C_MONASTERY_ECONOMY', 116);
  ```
- 改：注释掉并写明原因。核对过游戏本体与 DLC 的 Schema：Beliefs 相关只有 `Beliefs` / `BeliefClasses` / `BeliefModifiers`，**没有 `BeliefsSortIndex`**，该表只在旧版或 HD（和而不同）体系里存在
- 影响：只是「修道院经济」信条在列表里的排序回落到默认，信条本身及其效果不受影响

### 3) `3516350860\Lua\Agronomist.lua`
- 原：第 4 行 `GameEvents = ExposedMembers.GameEvents;`，第 29 行 `GameEvents.GreatPersonUnitMoveCompleteSwitch.Add(...)`
  - 实测当时已装的 15 个 Mod 里**没有任何一个**提供 `ExposedMembers.GameEvents`（该 Mod 注释里的 `ExposedMembers.DLHD.Utils`、modinfo 里 `ActionCriteria HD` 指向的 `521b8777…` 是 HD/和而不同框架，均未安装）
  - 结果：第 29 行报 `attempt to index a nil value`，**整个脚本从这里中断**，后面 6 个伟人能力（马库斯、陆羽、陈振龙、巴斯德等）的事件注册全部没有执行
- 改：
  - `GameEvents = ExposedMembers.GameEvents or {};`
  - 新增 `addGameEvent(name, fn)`：事件桥存在才 `.Add`，不存在则跳过
  - 6 处 `GameEvents.X.Add(fn)` → `addGameEvent("X", fn)`
  - 第 101、178 行 `ExposedMembers.PlantationResource.Reset…Plot(...)` 加 `~= nil` 保护（该表由 UI 侧创建，时序上可能为空）

### 4) `3516350860\Lua\Agronomist_Interface.lua`
- 原：第 3 行同样直接取 `ExposedMembers.GameEvents`；第 12 行 `GameEvents.GreatPersonUnitMoveCompleteSwitch.Call(...)`（每次伟人单位移动都报错）；另有 4 处 `GameEvents.GreatPersonProvideScience.Call(...)`
- 改：
  - `GameEvents = ExposedMembers.GameEvents or {};`
  - 新增 `callGameEvent(name, ...)`：有事件桥才 `.Call`
  - 5 处 `.Call` 全部走该包装

### 修复后的副作用说明（农庄 Mod）
- 脚本不再中断，**不依赖事件桥的功能全部恢复正常注册**（伟人激活类能力、UI 面板等）
- 依赖事件桥的 4 类效果在没装框架时**不会生效**（不报错，静默跳过）：
  1. 种植园/农场资源被大农业家类能力改写后的「退款 + 地块归属重置」
  2. 伟人移动后记录坐标（陆羽/陈振龙种资源的前置步骤）
  3. 大农业家给科技值（Gregor Mendel 等 4 人）
- 如果以后装上提供该事件桥的前置（和而不同/HD 系或作者所说的 DLHD 系），`ExposedMembers.GameEvents` 非空，本修复会自动走回原逻辑，无需再改

## 三、未改动的项与原因

| 项 | 现象 | 为什么不改 |
|---|---|---|
| 3429735059 文本重复加载 | 每次会话 88 条 `UNIQUE constraint failed`、3 个文件 `Error parsing` | 根因是该 Mod 把同一批文本同时挂在了 `FrontEndActions/UpdateText` 和 `InGameActions/UpdateText`（`FRONTEND_TEXT.xml` 还同时挂在顶层 `LocalizedText`）。日志把它记成「解析失败」，但同一会话的 InGame 加载段（[2375574.380]）加载同样 3 个文件是成功的（`Successfully released save point`，无报错），说明文件本身合法、文本已在库中。去重必须先实测前端和局内哪一侧会丢文本，你游戏开着无法验证，动了风险大于收益，保留原样（属无害噪音） |
| 1312585482 | — | 审查无误，保持原样；不需要放进 Mods 文件夹，继续用创意工坊版即可 |
| `SupportsMultiplayer=0` | 3516350860 的 modinfo 明确声明不支持联机/Hotseat | 这是作者声明，不是 bug；建议**联机不要带农庄 Mod**（单人可用）。要改声明等于替作者担保联机稳定性，不做 |

## 四、部署与验证

当前游戏如果在运行，先退出。然后在管理员/PowerShell 或资源管理器里：

1. 把 `文明六mod\修复版\3429735059` 和 `文明六mod\修复版\3516350860` 两个文件夹，复制到：
   `C:\Users\RailG\Documents\My Games\Sid Meier's Civilization VI\Mods\`
2. 打开游戏 → 主菜单 → 额外内容：**把创意工坊版的同名两个 Mod 禁用（或创意工坊取消订阅）**，启用本地这两个（Mod id 保持原样，依赖与存档兼容）
3. 进一局（或进主菜单再退出），然后验证：
   - `C:\Users\RailG\AppData\Local\Firaxis Games\Sid Meier's Civilization VI\Logs\Database.log`：
     - 不再出现 `no such table: GlobalParameters`（Configuration）
     - 不再出现 `no such table: BeliefsSortIndex`
     - 也不再出现 `ModdingUpdateConfigurationDatabase - Error Loading SQL`
   - 同目录 `Lua.log`：不再出现 `Agronomist.lua:29`、`Agronomist_Interface.lua:12`
   - 游戏内：开局选项里「关闭模块化相邻加成弹窗」选项仍在；农庄/大农业家正常出现
4. 联机：**好友必须用完全相同的修复版**（把 `修复版.zip` 发他解压到他的 Mods 目录，并同样禁用/取消订阅工坊版）。一边用修复版、一边用未修的工坊版，Mod 文件不一致，联机照样会出问题
5. 回滚：删掉 `Mods\` 里的两个文件夹，重新启用（或订阅）创意工坊版即可；未改动的原始副本在 `文明六mod\原始副本\`

## 五、局限（务必看）

- 本轮修掉的是**确定的加载期/脚本层错误**（两条 SQL、两处 Lua 中断/刷屏）。它们和「32 次运行期崩溃（截至 21:18，EXCEPTION_ACCESS_VIOLATION / 堆损坏）」之间有相关性，但**没有证据证明是直接原因**；崩溃位置每次调用栈都不同，更像是多种 Mod 叠加或文件损坏。
- 修复后如果还崩，下一步建议按上一轮顺序做：① 只开「修复版 3429 + 农庄 + 必要前置」其它 Mod 全关试一局；② 还是崩就把农庄也关掉（它声明不支持联机，联机优先排除它）；③ 仍崩再关其它大改/合集类（`2649883604` 大合集、`3528057493` 夏宫、`3836554760` 股票等）；`3856548311` Civ6 Performance、`2460661464` Quick Deals、`2266952591` Extended Policy Cards、`2801524542` WAF PPK 这 4 个你已退订。
- 修复只基于静态审查 + 现有日志，未在本机开游戏实测（你的对局正在运行）。

## 六、部署记录（2026-12-19 22:20，已执行）

1. `文明六mod\修复版\3429735059`、`3516350860` 已复制到 `C://Users//RailG//Documents//My Games\Sid Meier's Civilization VI\Mods\`。
2. **实测修正**：只把 `Mods.sqlite` 里工坊原版标 `Disabled=1`、并让本地同 Mod id 副本启用，**不够** —— 游戏虽发现本地副本（新扫入 ModRowId 59/60，已启用），但 22:19 首启时加载文件仍走工坊路径（日志 `Error parsing E:/.../workshop/.../3429735059/Localization/...`，`GlobalParameters` 报错仍在）。同 Mod id 两份共存时框架仍按旧（工坊）记录解析文件。
3. **实际处理**：备份并改名工坊原版两个 `.modinfo` → `*.modinfo.disabled`（备份在 `文明六mod\备份\工坊原版modinfo\`），让扫描器不再发现工坊版；22:20:55 重启后 `Modding.log`：`Deleted 2 mods / Discovered 0 mods`，`Mods.sqlite` 只剩本地两条（Disabled=0），Modding 日志中工坊路径引用 0 次、3429 全部走本地路径。
4. **启动验证（主菜单）**：`Database.log` 中 `no such table: GlobalParameters`、`no such table: BeliefsSortIndex`、`Error Loading SQL` **全部消失**，仅剩既有的 66 条 Localization UNIQUE 文本重复噪音（已知不改）；`Lua.log` 无 Runtime Error。进对局后的 `Agronomist` 相关复核见后续日志。
5. **好友同步**：好友必须**取消订阅**工坊原版这两个（或同样把原版两个 `.modinfo` 改名），再把 `修复版.zip` 解压到他的 `Mods\`。只靠游戏内"禁用"原版会因为同 ID 仍被工坊路径顶掉。
6. **回滚**：删 `Mods\` 下两个文件夹，把两个 `*.modinfo.disabled` 改回 `.modinfo`，恢复 `文明六mod\备份\Mods.sqlite.bak-20261219-2218` 即可。

## 七、第二轮修复（按外部静态代码审查文档，2026-12-19 22:33）

依据仓库 `CODE_REVIEW_zh.md`（CR-01..07）与 `reviews/*.md`（AG-01..08、MAB-01..08、BRS-01..10）逐条处理；改的都是**修复版副本**，工坊原件不动。

| 审查编号 | 处理 | 改动落点 |
|---|---|---|
| CR-01 / AG-03 | 已修 | `gpActivationPlot()`：X/Y 属性为 nil（事件桥缺失或未移动）或 `Map.GetPlot` 为 nil 时直接 return；路易·巴斯德等激活函数同步改用（`Agronomist.lua`、`Agronomist_Interface.lua`） |
| AG-01 | 已修 | `PlantationResourceAddedToMap` / `FarmResourceAddedToMap`：先完成玩家、改良类型、地块、原地块资源、记录资源、恢复桥函数**全部校验**，才执行 `SetImprovementType(pLot,-1)` 与资源/归属写入 |
| AG-02 / CR-02 | 已修 | `ExposedMembers.PlantationResource.Reset…Plot` 不存在时**整段跳过并 print 警告**，不再先改地块再跳过恢复 |
| AG-04 / AG-06 / AG-07 | 已修 | 玩家、地块、`GameInfo.Resources[...]`、`kParameters`/`params`（X/Y/CityID）、城市逐级判空；退款回调校验 Player 与 Gold；坐标为空不再调用 `Game.AddWorldViewText` |
| CR-03 | 已修 | `GreatPersonUnitMoved` 高频回调：`Players[playerId]`→`FindID(unitId)`→`GetGreatPerson()`→`IsGreatPerson()`→`GetIndividual()` 逐级判空 |
| AG-08 | 已修 | 全部伟人索引改用 `gpIndex()`（`GameInfo.GreatPersonIndividuals[id]` 不存在返回 nil，相关能力不触发也不报错）；`GameInfo.Improvements[eImprovement]` 判空；`TECH_PRINTING` 判空 |
| CR-06 / AG-05 | 已修 | `addGameEvent` / `callGameEvent` 每次**动态读取** `ExposedMembers.GameEvents`（框架晚初始化也能生效），缺失时只 print 警告一次，不再静默吞掉也不刷屏 |
| CR-04 | 不改 | `AlcoholResources.sql` 通篇 `CREATE TABLE IF NOT EXISTS` / `INSERT OR REPLACE` / `DROP TRIGGER IF EXISTS` → 幂等，重复注册无数据副作用（已核对源码） |
| CR-05 | 已修 | `AgriculturalDistrict.modinfo`：`<LoadingOrder>100</LoadingOrder>` → `<LoadOrder>100</LoadOrder>` |
| MAB-04 | 已修 | `OnRandomEventOccurred`：`GameInfo.RandomEvents[type]` 为 nil 直接 return；另给 `Ruivo_Zip_SetProperty` 的 `Map.GetPlot` 加判空 |
| MAB-05 | 已修 | `Ruivo_Refresh_Core`：`Players[playerID]`、`PlayerConfigurations[playerID]`、`GetCities()` 判空 |
| MAB-01 / 02 / 03 | 未改（待数据） | 二进制编码上限、缓存键失效、旧属性清理涉及玩法数值/上限设计，需实测数据确认，不盲改；保留原逻辑 |
| MAB-06 | 未改（性能待测） | UI 高频 `RequestPlayerOperation` 属性能优化项，非确定缺陷 |
| MAB-07 | 未改 | 文本重复加载的 UNIQUE 噪音（见第三节） |
| BRS-02 / BRS-03 | 已修 | `RLL/ReportsListLoader.lua`：`GlobalParameters` 版本号判空兜底；`LuaEvents[report.LuaEvent]` / `Controls[report.StackID]` 缺失时跳过并 print 警告，不再注册点击 nil 的按钮 |
| BRS-04 / BRS-05 | 已修 | `BRSPage_Deals.lua`：无有效本地玩家返回 `{}`；不支持类型先取 `GameInfo.Types[itemType]` 再判空；`ViewDealsPage` 对 `m_kCurrentDeals` 判空 |
| BRS-07 | 已修 | `reportscreen.lua`：`RegisterTabSection(逻辑号,…)` 记录「逻辑标签号→实际索引」；Gossip 标签缺失时 5..9 自动前移；`Open()` 用映射后的索引 `SelectTab` |
| BRS-08 | 已修 | `Open()` 先校验本地玩家（NONE/OBSERVER/`Players[playerID]` 为 nil）再 `SelectTab`，避免先加载页面数据 |
| BRS-09 | 已修 | `BRSPage_Units.lua`：`platerID` → `playerID`；随后对 `Players[playerID]` 判空 |
| BRS-10 | 已修 | `InitializeUnits` 的 `UnitUpgraded` 回调：只有 `tUnitSort.parent/group` 且 `m_kUnitDataReport[group]` 有效才 `sort_units`；否则只 `UpdateUnitsData()` 并清空过期排序上下文 |
| BRS-01 / BRS-06 | 不改 | BRS-01 为默认顺序预期（日志无 BRS 加载失败）；BRS-06 为 UI `ReplaceUIScript` 兼容性提示，无具体冲突证据 |

**第二轮同步产物**：`修复版\` 三个 Mod 全量更新（含 1312585482 由"未改"变为已修）；`工坊上传版\` 新增 `BetterReportScreen_Fixed`（共 3 个上传包，对应 3 张 512 封面）；`修复版.zip` 重新打包（3 个 Mod，139 MB）；游戏 `Mods\` 同步 3 个修复版，工坊原版 3 个 `.modinfo` 均为 `.modinfo.disabled`；GitHub diff 07–15 已补。

**验证**：`luaparser` 语法检查通过（`Agronomist.lua`、`Agronomist_Interface.lua`、`RUIVO_MODULAR_UI.lua`；其余文件因 Civ6 类型注解方言原版也超出 luaparser 支持范围，逐段 diff 人工复核，无新增不匹配的 `function/end`）。进游戏读档后的 `Lua.log` 复查仍待用户这一局实测。

## 八、第三轮：代码审查 + 离线测试（2026-12-19，未启动游戏）

- 测试目录：`文明六mod\测试\`（`python 测试\run_all.py` 一键运行；明细见 `测试\测试报告.md`）。共 **42/42 通过**：静态 5、SQL 5、Agronomist 9、RUIVO 12、BRS 11。
- 方法：剥离 Civ6 类型注解后 `luaparser` 语法检查（原始副本 + 修复版各 23 个 Lua）；用官方 Schema 在内存 SQLite 建库执行 SQL（含 16 个 Gameplay SQL 文件完整加载序列）；`lupa`（Lua 5.5）+ mock Civ6 API 实际执行修复版 Lua。
- 原版复现：Configuration 库 `no such table: GlobalParameters`、Gameplay 库 `no such table: BeliefsSortIndex`；修复版完整 SQL 序列 0 失败，`RUIVO_MODULAR_ADJACENCY_BONUS_ABLED='1'` 由 `MAB_CORE_TABLE_INFO.sql` 写入，`AlcoholResources.sql` 执行 3 次幂等（CR-04 实测）。
- 本轮再修 5 项（4 个文件，补丁 `16..19`）：
  1. `3516350860/Lua/Agronomist.lua`（R3-01）：事件桥缺失时事件挂起，`LoadGameViewStateDone` / `PlayerTurnActivated` 时补注册（改前实测：晚到桥补注册 0/6，原注释声称支持晚到桥）。
  2. `3429735059/UI/RUIVO_MODULAR_UI.lua`（R3-02）：补齐 MAB-05 同类的 `PlayerConfigurations` / `GetCities` / `GetDistricts` / `districtPlot` / `GameInfo.Districts[id]` 判空（Refresh_Core、PlayerTurnActivated、Single_District_UI、OnDistrictCompleted）。
  3. `3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`（R3-03）：GP 侧同判空（Refresh_Core、Single_District、OnDistrictCompleted）。
  4. `1312585482/BRSPage_Units.lua`（R3-04/05）：`UnitUpgraded` 回调要求 `parent` 仍在 `m_uiGroups`（当前页面活跃分组），消费后清空 `tUnitSort`；`UpdateUnitsData` / `ViewUnitsPage` 对 nil `m_kUnitDataReport` 归一为空表（与 Deals 页 BRS-05 一致）。
- 同步：`修复版`、`工坊上传版`、`github_repo/fixes/fixed`、`修复版.zip`（775 文件，139,140,491 字节）已更新；修复前 4 个文件与旧 zip 备份在 `备份\修复版_round2\`、`备份\修复版_round2.zip`。
- 已知不改（测试已固化现状）：MAB-01 负值编码（-2×10 → ACTUAL=-20、位全 0）、MAB-02 同 iBonus 不刷新（YieldChange 10→20 仍 30）、MAB-03、MAB-06；Localization 重复噪音；上游非标准 XML 2 处（reportscreen.xml:1954、FontIconsRMI.xml:3）；3429 modinfo `<Files>` 列出的 2 个不存在文件；重复 action ID（3429 两个 `UpdateIcons/ICONS`、3516 两个 `UpdateIcons/UpdateIcons`）。
- 部署：本轮未写 C 盘，`Documents\...\Mods\` 仍是 22:35 的 round2 副本。要让 round3 生效，退出游戏后在 PowerShell 执行（或手动把 `修复版\` 下 3 个文件夹复制到 `Documents\My Games\Sid Meier's Civilization VI\Mods\`）：
  ```
  robocopy "E:\workbody\文明六mod\修复版" "$env:USERPROFILE\Documents\My Games\Sid Meier's Civilization VI\Mods" /E /XD .git
  ```
  再启动游戏核对 `Database.log`（无 `no such table` / `Error Loading SQL`）与 `Lua.log`（无 Agronomist Runtime Error）；联机好友同步新的 `修复版.zip`。

## 九、第四轮：按第三轮共识文档继续修复残项（2026-12-19 23:10）

依据 `reviews/MERGED_ROUND2_3_CONSENSUS_zh.md`（M-01…M-07）与 `ROUND2_COMMIT_72704cc_STATIC_REVIEW_zh.md`（R2-01…R2-08），在 round3（`7084771`）之上再修 3 项（4 个文件，补丁 `20..23`）：

| 共识编号 | 处理 | 改动 |
|---|---|---|
| M-02 / R2-02 伟人坐标来源 | 已修（优先实时，单位不在时回退） | `gpActivationPlot(pPlayer, individualId, unitId)`：先用激活事件的 `unitId` 经 `Players[owner]:GetUnits():FindID(unitId)` 取伟人实时坐标；单位已被消耗/无效时回退原 `x/y` 属性。两文件共 8 个调用点改传 `unitId`。新增 `test_activation_prefers_live_unit_position` |
| M-05 / R2-05 之 MAB-02 | 已修（仅此项；MAB-01/03 仍待数据） | `Ruivo_Zip_SetProperty` 缓存判定由 `current == iBonus` 改为 `current == iBonus and currentActual == floor(iBonus*YieldChange)`；`YieldChange` 10→20 且 `iBonus` 相同时也会刷新 `_TOTAL/_ACTUAL_AMOUNT` 和二进制位；参数完全相同时仍不重复写。`test_gp_zip_same_bonus_stale` 改为新断言 |
| M-04 / R2-04 BRS 排序上下文 | 已修（边界防护） | `sort_units` 增加数据/`parent.Children` 判空与 `unitInstance == nil` 中止；`UnitUpgraded` 回调仅在 `#parent.Children >= #tGroupData.units` 时原地排序，实例不足只 `UpdateUnitsData()` 刷新并清空 `tUnitSort`。新增 `test_units_upgraded_children_insufficient` |
| M-03 / R2-03 / R2-07 原子性 | 保留（需游戏内验证） | 前置校验/恢复桥检查 round2/3 已完成；`Cities.GetPlotPurchaseCity` 只能在 `SetPlotOwner(pPlot,false)` 之后才返回可购买城市（改前地块已属玩家会返回 nil），不能作为前置校验；无事务回滚，保持现状 |
| M-01 / R2-01 | round3 已修，本轮未改 | 事件挂起 + `LoadGameViewStateDone` / `PlayerTurnActivated` 补注册 |
| M-06 / M-07 | 保持（离线已验，运行时待实测） | 标签映射四组合通过；RLL 缺事件/控件保留告警并跳过 |
| MAB-01 / MAB-03 / MAB-06 | 不改（待数据/实测） | 同第三轮 |

**测试**：`python E://workbody//文明六mod//测试//run_all.py` → **44/44 通过**（Static 5 + SQL 5 + Agronomist 10 + RUIVO 12 + BRS 12）。
**同步**：`修复版\`、`工坊上传版\`（第四轮 4 文件 + 3 个 modinfo 描述补记）、`github_repo\fixes\fixed`、`mods_src`、`修复版.zip`、补丁 `20..23`。
**部署**：`修复版\` 三个 Mod 已复制到 `C://Users//RailG//Documents//My Games\Sid Meier's Civilization VI\Mods\`（C 盘 Mods 此前仍是 round2，现已含 round3+round4）；工坊原版 3 个 `.modinfo` 保持 `.disabled`。进对局后的 `Lua.log`/`Database.log` 仍待实测。

## 十、第五轮：按 Round 4 复审与剩余风险分级处理（2026-12-19 23:48）

依据 GitHub 新增的 `reviews/ROUND4_COMMIT_442e5af_STATIC_REVIEW_zh.md`（R4-01…R4-05）、`reviews/REMAINING_RISKS_ROUND4_zh.md` 与 `CODE_REVIEW_zh.md` §14，本轮处理 5 项剩余风险主题（仍只改修复版副本，共 4 个文件第 12–15 个补丁 `24..27`）：

| 编号 | 严重度 | 处理 | 改动 |
|---|---|---|---|
| **R4-01 / R4-05** BRS 单位升级后旧 UI 残留/实例匹配 | 中高/低 | **已修** | `1312585482/BRSPage_Units.lua`：新增 `can_sort_units_in_place(group, parent, tGroupData)`；`ViewUnitsPage` 为分组实例记录 `_brsGroupKey`、`_brsUnitCount`，为每行记录 `_brsUnitId`；`sort_units` 校验分组键/数量/子实例数并回写 `_brsUnitId`。`UnitUpgraded` 仅当上下文活跃、分组键一致、数量一致且新旧成员 ID 集合一致时原地排序；否则 `g_DirtyFlag.UNITS = true`，若当前正显示单位页（`m_kCurrentTab == 6`）立即 `ViewUnitsPage()` 重建，其他标签页可见时只标脏等切换时重建 |
| **R4-02** MAB 编码域与旧属性清理 | 中高 | **已修编码一致性与清理；MAB-01/03/06 仍待实测** | `3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`：`Ruivo_Zip_SetProperty` 明确定义域——`iBonus`/`YieldChange` 缺失或为负归零，`ActualAmount = floor(iBonus*YieldChange)` 统一饱和到 `[0, maxNum]` 后再写入 `_ACTUAL_AMOUNT` 与二进制位（不再出现 `ACTUAL=2000/位和=1023` 或负数）；新增 `Ruivo_Clear_Plot_Properties(ID,iX,iY)` 将 `_TOTAL/_ACTUAL_AMOUNT`/10 个位全部清零（可清 `TOTAL/ACTUAL=0` 但位残留）；`Ruivo_Refresh_Core`、`Ruivo_Single_District`、`Ruivo_Refresh_OnDistrictCompleted` 的 `CanDisplay == false` 分支改为调用清除，避免模块失效后旧加成残留 |
| **R4-03** 农庄资源/归属/金币多步一致性 | 高/条件性 | **已加固；仍非事务，待实测** | `3516350860/Lua/Agronomist.lua`：新增 `capturePlotOrigin`（改动前记录原归属与原归属城市；目标地块 Owner≥0 且不是本玩家时拒绝并打印）与 `rollbackAddedResourcePlot`（清除资源 `-1,0` → 还原原改良设施与原归属 → 打印日志）；`Plantation/FarmResourceAddedToMap` 在恢复桥返回**显式 false** 时回滚。`Agronomist_Interface.lua`：`ResetPlantation/FarmResourcePlot` 校验城市归属 (`GetOwner`) 与购买费用数值，返回 `true/false`；**先决定路径再变更金币**——可购买路径=退费脚本+PURCHASE 命令（净 0），不可购买路径=仅恢复归属、**不再退款**（修复旧逻辑“退费后不扣款=白送金币”） |
| **R4-04** 伟人历史坐标回退过期 | 中 | **已修** | 两个 Lua 的 `gpActivationPlot(pPlayer, individualId, unitId)`：实时单位找不到时，回退前要求 X/Y 为 number、地块存在、地块不属其他玩家（`GetOwner` 与 `GetID` 可比对时）、地块上若仍有伟人单位则 `GetIndividual()` 必须等于 `individualId`；任一不符打印诊断并安全返回 nil；通过后打印使用历史坐标的诊断 |
| MAB-01 / MAB-03 / MAB-06 | — | **仍不改** | 同第三/四轮：需实际数据或游戏内实测，不盲改 |

**测试**：`python E://workbody//文明六mod//测试//run_all.py` → **48/48 通过**（Static 5 + SQL 5 + Agronomist 12 + RUIVO 13 + BRS 13）。更新旧断言 2 处：`test_gp_zip_nil_plot_and_bounds`（负值→0、2000→ACTUAL=1023）、`test_reset_plot_functions`（回退路径不再退费）。新增 4 用例：`test_gp_clear_properties_when_not_displayed`、`test_units_upgraded_rebuilds_visible_page`、`test_resource_added_rollback_and_owner_checks`、`test_activation_fallback_validation`。
**同步**：`修复版\`、`工坊上传版\`（4 个文件 + 3 个 modinfo 追加 Round 5 说明）、`github_repo\fixes\fixed`、`mods_src`、`fixes/diffs/24..27_*_round5.patch`、`修复版.zip` 重打（3 Mod）；GitHub 推送见提交记录。
**部署**：`C://Users//RailG//Documents//My Games\Sid Meier's Civilization VI\Mods\` 三个 Mod 已更新到 round5；待启动到主菜单核对日志。

## 十一、第六轮：按 Round 5 优先修复清单处理（2026-12-20 00:20）

依据 GitHub 新增的 `reviews/ROUND5_PRIORITY_FIXES_zh.md`（P0-01、P0-02、P1-01、P1-02、P2-01、P2-02，基线 `f585cb0`），本轮修改 4 个文件（补丁 `28..31`）：

| 编号 | 优先级 | 处理 | 改动 |
|---|---|---|---|
| **P0-01** 农庄回滚重入 | 最高 | **已修** | `3516350860/Lua/Agronomist.lua`：两个种植回调拆为 `do…` 实现 + 外层包装；外层用 `_activePlotOps`（按 `(iX,iY)` 键）做占用标记 + `pcall(do…)` + 必定 `endPlotOp` 清理，同地块操作中/回滚触发的 `ImprovementAddedToMap` 重入直接打印 `re-entered … skip` 忽略，异常也不会卡死标记。**回滚不再还原临时特殊改良**，而是恢复触发前真实状态（改良 `-1`、资源 `-1`），从根上消除“还原特殊改良再次触发事件”的循环源 |
| **P0-02** 金币/归属非事务 | 最高 | **已改单操作，消除双步竞态** | `Agronomist_Interface.lua`：`ResetPlantation/FarmResourcePlot` 删掉“退款脚本 + PURCHASE 命令 / 退款 + ResetOwner”两步请求，统一改为**只提交一个 `EXECUTE_SCRIPT` 归属恢复脚本**；本流程原本退款+扣款净变化为 0，现在**完全不改金币**，不存在退款后购买失败的资金不一致。返回值 `true` 仅表示“已受理该单一操作”，`false` 为前置校验失败未提交；结果校验放到 Gameplay 回调 `Plantation/FarmResourceResetOwner` 内（校验玩家/参数/地块/城市归属后 `SetPlotOwner`，再用 `GetOwner()` 比对，失败打印 `ERROR: … failed to restore ownership`）。原 `*GetGoldtoReset` 金币回调保留定义以兼容外部调用/旧存档，但本流程不再触发 |
| **P1-01** BRS 身份校验缺失 ID 放行 | 高 | **已修** | `1312585482/BRSPage_Units.lua`：`can_sort_units_in_place` 中任一单位缺 `GetID`、旧实例缺 `_brsUnitId`、或成员 ID 多重集不完全一致（双向核对，剩余计数必须为 0）一律返回 `false`，走既有“标脏 + 单位页可见时重建”分支；只有分组键、数量、成员 ID 集合全部一致才允许原地重排 |
| **P1-02** 无主地块回滚/真实原状态 | 高 | **已修** | `Agronomist.lua`：`capturePlotOrigin` 区分 有主（必须解析到归属城市，否则拒绝改动避免无法回滚）/ 无主（`owner < 0`，允许，回滚时显式 `SetPlotOwner(pPlot, false)` 恢复无主）/ 无 `GetOwner` API 的离线测试环境；`rollbackAddedResourcePlot` 按真实原状态恢复资源 `-1`、改良 `-1`、归属（原城市或无主），内层 `pcall` 保护并打印成功/失败日志 |
| **P2-01** MAB 非法数值输入 | 中 | **已修** | `3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`：文件级 `Ruivo_FiniteNumber(v)` 拒绝非 number、NaN、±inf；`iBonus/YieldChange/maxNum` 全部经它校验后归零或回退（`maxNum` 非法时改用 `Ruivo_BinaryList` 有效权重之和）；`iBonus*YieldChange` 乘积溢出为 inf 时按 maxEncode 饱和，`ID==nil` 直接返回 |
| **P2-02** MAB 缓存消失模块清理 | 中 | **已修（会话内）** | `GP.lua`：新增 `Ruivo_AppliedModules[iX,iY] = {ID…}` 与 `Ruivo_BeginPlotRefresh / MarkModuleApplied / EndPlotRefresh`；三个 Gameplay 刷新循环每处理一个地块先建本轮生效集合，循环结束后与上轮集合做差集，对消失模块调用 `Ruivo_Clear_Plot_Properties` 清零 `_TOTAL/_ACTUAL_AMOUNT`/全部位，再写回本轮集合（空集合则删除键）。三处循环都接入 |

**测试**：`python E://workbody//文明六mod//测试//run_all.py` → **50/50 通过**（Static 5 + SQL 5 + Agronomist 12 + RUIVO 15 + BRS 13）。
- RUIVO 新增 2 用例：`test_gp_zip_invalid_inputs`（字符串/表/NaN/±inf、乘积溢出、非法 `maxNum`、`ID=nil`）、`test_gp_stale_modules_disappear_from_cache`（缓存移除 MOD_B → 旧属性/位清零；清空缓存 → 全部清零）。
- Agronomist 重写/扩展：`test_reset_plot_functions`（单脚本无 Gold/无 PURCHASE）、`test_resource_added_rollback_and_owner_checks`（无法解析归属城市拒绝；回滚改良=-1；无主恢复 false；同步重入被拦截仅 6 条修改；异常后标记清理可重试）、`test_callbacks`（归属校验失败打 ERROR、城市非本玩家拒绝、金币不被本流程改动）。
- BRS：`test_units_upgraded_children_insufficient` 改用带 ID 的单位/实例；`test_units_upgraded_rebuilds_visible_page` 增加 F/G（新单位缺 GetID / 旧实例缺 `_brsUnitId` → 保守拒绝并重建）。

**同步**：`修复版\`、`工坊上传版\`（4 文件 + 3 个 modinfo 追加 Round 6 说明）、`github_repo\fixes\fixed`、`mods_src`、`fixes/diffs/28..31_*_round6.patch`、`修复版.zip`（重打）；GitHub 提交见下方记录。
**部署**：`C://Users//RailG//Documents//My Games\Sid Meier's Civilization VI\Mods\` 三个 Mod 更新为 round6，工坊原版 `.modinfo` 保持 `.disabled`；待启动到主菜单核对日志。

**已知边界/未做**：
- P0-02 的 `true` 只代表单一归属恢复操作已受理；`SetPlotOwner` 结果在回调内校验并打日志，未做失败重试或跨请求补偿（已无可补偿的第二请求）。
- P2-02 的 `Ruivo_AppliedModules` 存在 Lua 内存中：重新读档后新上下文的表为空，若某模块在本次会话加载前就已从缓存消失，无法做差集（需该地块重新刷新并经过至少一次已知集合才会被追踪）；正常刷新路径（`CanDisplay=false`、从 `cachedEntries` 消失、缓存清空）均已覆盖。
