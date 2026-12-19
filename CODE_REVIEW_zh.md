# 文明 VI Mod 代码审查记录（持续审查）

**日期**：2026-12-19  
**仓库**：`panqian040312-droid/civ6-mod-review`  
**基线**：`main`，Git tree `b7f13734dd62dd4a3b3d38914070bb0678ded354`  
**方法**：远程静态阅读、补丁对照、日志交叉核对；未启动游戏或执行测试。

> **覆盖状态：未完成全仓逐行审查。** 仓库 `mods_src/` 有 92 个文件，约 3.36 MB。本报告记录已实际检查的文件和可追溯发现；没有检查过的文件绝不标记为“通过”。尤其不能据此断言已找到 32 次原生崩溃的根因。

## 1. 审查覆盖

| 范围 | 状态 | 备注 |
|---|---|---|
| `fixes/diffs/` 四份补丁 | 已检查全部差异 | 逐条核对变更 |
| `fixes/fixed/3516350860/Lua/Agronomist.lua` | 已检查关键逻辑与相关调用链 | **未完成每一行的完整语义验证** |
| `fixes/fixed/3516350860/Lua/Agronomist_Interface.lua` | 已检查事件桥、移动回调、地块恢复逻辑 | **未完成每一行的完整语义验证** |
| `mods_src/3516350860/AgriculturalDistrict.modinfo` | 已读取完整内容 | 发现重复文件注册和疑似属性错误 |
| `mods_src/3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO.modinfo` | 已读取完整内容 | 检查 FE/IG 文本注册 |
| `README.md`、`REPORT_zh.md` | 已读取 | 作为既有调查主张，不视为已独立验证 |
| `evidence/crash_dumps.csv`、`system.md`、`database_errors.txt`、`modding_log_excerpt.txt`、`installed_workshop_mods.md` | 已读取 | 日志为摘录/摘要而非完整 dump |
| 其余 `mods_src/` 文件 | **未逐行审查** | 不能评价为无问题 |

## 2. 问题清单

### CR-01 · 高 · 缺少事件桥时伟人坐标可能不存在

**位置**：`fixes/fixed/3516350860/Lua/Agronomist.lua:6-11,27-45,63-72`

修复将 `ExposedMembers.GameEvents` 缺失时回退为 `{}`，并在 `addGameEvent` 中静默跳过不存在的事件。第 36 行移动坐标事件注册可能跳过；第 43-45 行及第 69-72 行仍从玩家属性读取 `x/y` 并调用 `Map.GetPlot(X,Y)`。坐标可能为 nil 或旧值。

**建议**：优先使用激活伟人的 `unitId` 获取当前坐标；在调用 `Map.GetPlot` 前检查坐标有效性，检查地块及资源记录；对缺失事件桥明确报告而非静默吞掉。验证未移动直接激活、移动后激活、读档后激活。

**证据等级**：代码路径确认；实际触发和引擎影响未验证。

### CR-02 · 高 · 地块变更后恢复步骤可能被跳过

**位置**：`fixes/fixed/3516350860/Lua/Agronomist.lua:106-109,185-189`

`ResourceBuilder.SetResourceType` 和 `WorldBuilder.CityManager():SetPlotOwner(pPlot,false)` 在检查 `ExposedMembers.PlantationResource` 之前执行。桥缺失时 `ResetPlantationResourcePlot` / `ResetFarmResourcePlot` 被跳过，存在不完整地块状态风险。

**建议**：先验证完整恢复链可用，再修改资源与归属；失败时拒绝执行或提供可靠回滚。检查 `Agronomist_Interface.lua:25-73` 的地块购买、金币退款和归属恢复操作。

**证据等级**：顺序和跳过分支确认；实际游戏状态影响待测试。

### CR-03 · 中 · 高频单位移动事件缺少 nil 检查

**位置**：`fixes/fixed/3516350860/Lua/Agronomist_Interface.lua:13-22`

`Events.UnitMoved` 回调直接对 `Players[playerId]`、`FindID(unitId)`、`pUnit:GetGreatPerson()` 链式访问。应检查玩家、单位及相关对象是否有效，并确认普通单位下 `GetGreatPerson()` 的返回约定。

**证据等级**：缺少防护确认；实际触发条件待测试。

### CR-04 · 中 · AlcoholResources.sql 重复注册

**位置**：`mods_src/3516350860/AgriculturalDistrict.modinfo`

`Gameplay/AlcoholResources.sql` 同时列于 `UpdateDatabase` 和 `UpdateDatabase_Late`。这可能导致重复执行；是否报错或改变效果取决于 SQL 是否幂等。

**建议**：逐行审查该 SQL，再决定是否去重。

**证据等级**：重复注册确认；副作用未确认。

### CR-05 · 中 · LoadingOrder 属性疑似拼写错误

**位置**：`mods_src/3516350860/AgriculturalDistrict.modinfo` 的 `Database_Early`

该动作使用 `<LoadingOrder>100</LoadingOrder>`，其他动作使用 `<LoadOrder>`。需要依据 Civ6 modinfo 规范与 Modding.log 确认是否被忽略。

**证据等级**：文本不一致确认；语义待验证。

### CR-06 · 中 · 静默回退及事件桥初始化时序

**位置**：两份修复版 Agronomist Lua

`GameEvents = ExposedMembers.GameEvents or {}` 在脚本加载时取值；如果提供者随后才初始化，缓存可能仍指向空表；若始终缺失，相关 `.Add`/`.Call` 全部跳过。

**建议**：明确前置依赖；动态获取事件桥或严格验证依赖并停止受影响功能；至少增加限频告警。

**证据等级**：代码行为确认；实际时序待测试。

### CR-07 · 低/待测 · 本地化重复加载

**位置**：`mods_src/3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO.modinfo`

三份本地化文件同时列于 FE 和 InGame 更新动作，`FRONTEND_TEXT.xml` 还在顶层 `LocalizedText`。日志有 88 条 `UNIQUE constraint failed: LocalizedText.Language, LocalizedText.Tag`，但不能据此断言每条都是同一重复注册造成的。

**建议**：先在 FE/IG 分别验证语言条目，再调整注册，不要未经测试删除整个列表。

## 3. 既有补丁评价

| 补丁 | 评价 |
|---|---|
| `01_3429735059_FrontEndLoad.sql.patch` | Configuration 库无 `GlobalParameters` 的日志支持删除该写入；需确认 Gameplay 库中对应参数成功写入 |
| `02_3516350860_Beliefs.sql.patch` | 当前环境无 `BeliefsSortIndex`，注释语句有依据；HD 环境需单独验证 |
| `03_3516350860_Agronomist.lua.patch` | 消除部分 nil 中断，但存在 CR-01、CR-02、CR-06 |
| `04_3516350860_Agronomist_Interface.lua.patch` | 消除部分桥缺失报错，但存在 CR-03、CR-06 |

## 4. 崩溃证据的解释边界

`evidence/crash_dumps.csv` 包含 32 条转储摘要记录，其中有一条 `Failed to present in Civ6App::UpdateFrame`，大部分其余记录为 `EXCEPTION_ACCESS_VIOLATION`，反复读取 `0xFFFFFFFFFFFFFFFF`、`0xAC`、`0x30`、`0x0` 等地址。仅凭读取地址和摘要调用栈，**不能定位损坏对象，也不能证明 Lua 导致原生内存损坏**。

`evidence/system.md` 另有 `ntdll.dll / 0xc0000374` 堆损坏、`amdxc64.dll / 0xc0000409` 记录。DX11/DX12 都发生崩溃，单人模式也发生。AMD DLL 一次异常不能证明核显驱动是所有崩溃根因；无 WHEA 记录亦不能证明 EXPO 内存完全稳定。

## 5. 后续逐行审查验收要求

1. 对每个 `mods_src/` 文件记录路径、总行数、检查状态、发现及审查版本；对大型 Lua 追踪跨文件调用链。
2. 对 SQL 检查每条语句的表结构、幂等性、依赖、执行顺序及错误回滚。
3. 对 XML/modinfo 检查每个注册项的文件存在性、重复加载、Criteria、LoadOrder、联机声明。
4. 对 Lua 检查所有事件订阅/解绑、nil 路径、存档属性、玩家和单位生命周期、UI/Gameplay 边界。
5. 用固定存档对照测试，并分析完整 minidump 后才能评价原生崩溃根因。
6. 每完成一个文件，在本报告更新覆盖状态；未检查的文件保持“未审查”。

**当前状态**：阶段性代码审查记录，**不是** 92 文件逐行审查完成证明。仓库源码及修复文件未作任何更改。


## 8. 分 Mod 审查文档（合并索引，2026-12-19）

本总报告汇总两个已开展专项审查的 Mod；详细问题与证据见：

- [农庄区域与大农业家（3516350860）专项审查](reviews/3516350860_AgriculturalDistrict.md)：AG-01 至 AG-08，重点是先修改后验证、地块归属恢复、伟人坐标与事件桥依赖。
- [Modular Adjacency Bonuses · Core（3429735059）专项审查](reviews/3429735059_MAB_Core.md)：MAB-01 至 MAB-08，重点是二进制编码边界、缓存失效、属性残留、风暴事件及 UI 性能。

### 跨 Mod 复核结论

两个 Mod 都有依赖事件或状态刷新时序的逻辑；它们的错误路径可能造成 Lua 运行错误或游戏状态异常，但目前没有证据证明直接导致原生 `EXCEPTION_ACCESS_VIOLATION` 或堆损坏。MAB 的负数编码问题需确认是否存在实际负数数据；农庄的特殊改良设施先删除问题需确认设计意图。现有两份专项报告均为**明确限定覆盖范围的静态审查**，不是全部源码逐行检查完成证明。第三个 Mod（Better Report Screen）尚未形成专项审查。


## 9. 第三个 Mod：Better Report Screen (1312585482)

[Better Report Screen 专项代码审查](reviews/1312585482_BetterReportScreen.md) 已提交。记录 BRS-01 至 BRS-06，重点是 `RLLReports` 表的加载顺序依赖、动态 UI 事件 nil 风险、交易条目异常分支、无本地玩家场景以及 ReportScreen 替换冲突。

### 三个 Mod 汇总

| Mod | 专项报告 | 当前结论 |
|---|---|---|
| 农庄区域与大农业家 `3516350860` | [审查](reviews/3516350860_AgriculturalDistrict.md) | 先修改后验证、事件桥缺失、地块恢复不完整风险；优先验证 |
| Modular Adjacency Bonuses `3429735059` | [审查](reviews/3429735059_MAB_Core.md) | 加成编码边界、缓存/属性清理、UI 刷新风险；需数据与运行验证 |
| Better Report Screen `1312585482` | [审查](reviews/1312585482_BetterReportScreen.md) | 未发现既有日志中可归责的 SQL 加载错误；存在 UI 容错及兼容性风险 |

**合并结论**：三个专项报告均已建立，但各自都明确列出实际检查范围；尚未完成全部 92 个 `mods_src/` 文件的逐行语义审计。32 次原生崩溃的根因仍未证实，不应把任何一个静态风险直接认定为根因。


## 10. Better Report Screen 二次复审更新

第三个 Mod 的[专项报告](reviews/1312585482_BetterReportScreen.md) 已追加 BRS-07、BRS-08：

- **BRS-07（中高，条件性缺陷）**：`reportscreen.lua:619-626` 按 capability 可选添加 Gossip 标签，但 `671-681` 使用固定的标签编号打开后续页面；Gossip 缺失时可能错位甚至越界。
- **BRS-08（中）**：`reportscreen.lua:294-315` 在验证本地玩家有效性之前就执行 `m_tabs.SelectTab`，可能过早触发标签数据加载。
- **复核修正**：RLL 数据库动作默认顺序与 BRS 的 `LoadOrder=1` 可能是预期设计；没有日志证据支持将 BRS-01 直接判为现存加载错误。

第三个 Mod 现累计记录 **8 项问题/风险（BRS-01 至 BRS-08）**；三份专项报告合计 **24 项**，其中包含待验证风险，**不等于 24 个已确认 Bug**。全仓 92 文件逐行审查仍未完成。


## 11. 第三轮补充：BRS 观察者判断拼写缺陷

在 `mods_src/1312585482/BRSPage_Units.lua:29-35` 发现 `platerID == PlayerTypes.OBSERVER`，但局部变量实际为 `playerID`。这会导致观察者保护条件失效。详见 [BRS 专项报告 BRS-09](reviews/1312585482_BetterReportScreen.md)。

目前三份专项报告合计 **25 项发现/风险**，其中此项为可直接确认的拼写缺陷。其余条目仍应按各自证据等级区分。审查范围仍严格限定为三个已收录 Mod；全量逐行检查未完成。


## 12. 第四轮静态复审：BRS 单位升级事件

新增 [BRS-10](reviews/1312585482_BetterReportScreen.md)：`BRSPage_Units.lua:899–908` 的全局 `Events.UnitUpgraded` 回调在报告可见时无条件调用 `sort_units`，但排序上下文 `tUnitSort` 只在报告内升级按钮回调赋值，初始 `parent=nil`；`sort_units:390–405` 直接使用 `m_kUnitDataReport[group].units` 和 `parent.Descend`。外部升级路径可能触发 Lua nil 错误。应增加上下文检查和安全回退。

三份专项报告目前累计 **26 项问题/风险**（含条件性风险和待验证假设），不代表已确认 26 个 Bug。审查仍为静态检查，未运行游戏。


## 13. 最新第二轮修复提交专项静态复审

已对提交 `72704cc8b42aa3e5417cc27aceab44385e7de4b4` 的主要补丁及对应现行源码开展静态复审，详见 [第二轮修复静态审查报告](reviews/ROUND2_COMMIT_72704cc_STATIC_REVIEW_zh.md)。

新增复核重点：农庄 `addGameEvent` 虽在每次调用时重新取桥，但注册只在初始化阶段调用，**不能保证框架迟到后自动补注册**；伟人仍依赖历史坐标；地块恢复及金币操作仍缺乏原子性。BRS 的升级排序增加检查，但没有保证升级后旧 UI 实例与新分组一致。MAB 的 nil 防护没有处理二进制边界与缓存失效。

**审查状态**：本轮覆盖 GitHub 变更清单和重点补丁/调用链，未完成全部 34 个变更文件的逐行语义验证；仅静态审查，不作原生崩溃根因断言。


## 14. 与第三轮离线审查/测试的重复项合并（2026-12-19）

已把第二轮静态复审（`reviews/ROUND2_COMMIT_72704cc_STATIC_REVIEW_zh.md`，R2-01..R2-08）与第三轮离线审查/测试文档（`REPORT_zh.md` 第七/八节、本地 `测试/测试报告.md`）中**双方重合的问题**去重合并为一份结论：[合并结论](reviews/MERGED_ROUND2_3_CONSENSUS_zh.md)。

- 8 个重复编号归并为 7 个问题，双方结论**无矛盾**；
- R2-01（事件桥晚到补注册）已在第三轮提交 `7084771` 修复并经离线测试验证；
- R2-03/R2-07（资源/归属/金币操作原子性）与 R2-04（BRS 升级排序上下文）为部分修复，双方残留风险结论一致；
- 其余（历史坐标来源、MAB 编码/缓存、BRS 标签状态同步、RLL 缺事件降级）为一致的未解决/待实测项。
- 仅单方提出的内容未合并，仍保留在各原文。


## 14. Round 4 最新提交复审（2026-12-19）

[查看 Round 3/4 静态复审报告](reviews/ROUND4_COMMIT_442e5af_STATIC_REVIEW_zh.md)，基线 `442e5af`。**修正旧结论**：农庄已加入事件桥挂起/补注册和优先从 `unitId` 获取实时坐标；MAB 已修复计数不变但实际值改变时的缓存早退；BRS 已增加排序边界检查。仍需处理 MAB 负数/超限编码与旧属性、农庄地块/金币多步操作失败一致性、BRS 升级后 UI 旧实例显示。只做静态复核，未独立运行仓库声称的 44/44 测试。
