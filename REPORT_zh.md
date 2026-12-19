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
  - 实测 15 个已装 Mod 里**没有任何一个**提供 `ExposedMembers.GameEvents`（该 Mod 注释里的 `ExposedMembers.DLHD.Utils`、modinfo 里 `ActionCriteria HD` 指向的 `521b8777…` 是 HD/和而不同框架，均未安装）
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

- 本轮修掉的是**确定的加载期/脚本层错误**（两条 SQL、两处 Lua 中断/刷屏）。它们和「30 次运行期崩溃（EXCEPTION_ACCESS_VIOLATION / 堆损坏）」之间有相关性，但**没有证据证明是直接原因**；崩溃位置每次调用栈都不同，更像是多种 Mod 叠加或文件损坏。
- 修复后如果还崩，下一步建议按上一轮顺序做：① 只开「修复版 3429 + 农庄 + 必要前置」其它 Mod 全关试一局；② 还是崩就把农庄也关掉（它声明不支持联机，联机优先排除它）；③ 仍崩再关 3856548311（Civ6 Performance）等，并做 Steam 完整性校验。
- 修复只基于静态审查 + 现有日志，未在本机开游戏实测（你的对局正在运行）。
