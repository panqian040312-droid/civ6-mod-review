# 第二轮修复提交静态复审报告

- 审查对象：提交 `72704cc8b42aa3e5417cc27aceab44385e7de4b4`（相对 `792c0562479ea4049658482713904a39bd126ed8`）
- 日期：2026-12-19
- 范围：**仅**农庄区域与大农业家（3516350860）、MAB Core（3429735059）、Better Report Screen（1312585482）
- 方法：读取 GitHub compare（34 个变更文件）并复核主要 Lua diff、现行源码的关键调用链；仅静态分析，未启动游戏、未运行测试。
- **覆盖说明**：已检查变更清单和重点补丁，但未对 34 个变更文件及全部源码逐行完成语义验证。以下结论不能充当完整测试通过证明。

## 执行摘要

第二轮修复改进了部分空值检查、资源种植的前置验证、BRS 观察者拼写错误和可选标签映射。但仍有**未修复的原问题**及**修复后保留的危险调用路径**。优先关注农庄事件桥与资源归属操作、BRS 升级排序，以及 MAB 的加成编码。

| ID | 级别 | 状态 | 位置 | 结论 |
|---|---|---|---|---|
| R2-01 | 高 | 未修复 | `mods_src/3516350860/Lua/Agronomist.lua:1–68` | 事件桥仍只在脚本初始化/注册时获取；所谓“框架稍后初始化也能注册”不成立 |
| R2-02 | 高 | 未修复 | `mods_src/3516350860/Lua/Agronomist.lua` 的 `gpActivationPlot` | 仍依赖移动事件写入的历史坐标；现在 nil 时静默失效 |
| R2-03 | 高/条件性 | 部分修复 | `mods_src/3516350860/Lua/Agronomist.lua` 资源种植函数 | 只确认恢复函数存在，并不能保证恢复成功；修改资源/归属后仍无回滚 |
| R2-04 | 中高/条件性 | 部分修复 | `mods_src/1312585482/BRSPage_Units.lua:902–917` | 排序上下文检查仍不验证 `parent.Children` 与更新后的分组成员一致 |
| R2-05 | 中 | 未修复 | `mods_src/3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua:16–58` | 仅补 `pPlot` 判空；负值编码、超上限截断、缓存早退问题依旧 |
| R2-06 | 中/条件性 | 待验证 | `mods_src/1312585482/reportscreen.lua` 的 `RegisterTabSection` 与 `Open` | 逻辑索引映射解决可选 Gossip 错位；但旧 `m_kCurrentTab` 和实际选中索引的同步需要验证 |
| R2-07 | 中/条件性 | 未修复 | `mods_src/3516350860/Lua/Agronomist_Interface.lua` 的两个 Reset 函数 | 先发金币操作，再尝试购买/恢复；失败路径未保证状态一致 |
| R2-08 | 低/待验证 | 改善 | `mods_src/1312585482/RLL/ReportsListLoader.lua` | 动态事件与控件检查更安全；但跳过缺失事件会隐藏不完整功能，需保留告警 |

## 详细证据

### R2-01：所谓动态事件桥注册并非真正的延迟注册

`Agronomist.lua` 新增的 `addGameEvent` 每次被调用时重新读取 `ExposedMembers.GameEvents`，但它仅在文件加载过程中用于注册各回调（如 `GreatPersonUnitMoveCompleteSwitch`）。如果外部桥在这些调用**之后**才创建，没有重试、订阅初始化事件或后续再调用 `addGameEvent` 的机制。注释“框架晚于本脚本初始化时也能正常注册”因此缺少代码支持。建议明确框架依赖顺序，或设计幂等延迟注册/重试机制，并避免重复 `.Add`。

### R2-02：坐标依赖并未消除

`gpActivationPlot(pPlayer,individualId)` 仍读取 `individualId .. 'x/y'` 玩家属性；未使用激活事件已有的 `unitId` 查询当前单位位置。事件桥未注册、伟人从未移动、读档后坐标过期时，修复版可能直接 return，造成能力静默失效。建议从单位实时位置获取坐标并校验对象。

### R2-03 与 R2-07：资源修改、地块归属与退款不是原子操作

修复版在删除特殊改良设施前检查 `ExposedMembers.PlantationResource.Reset...Plot` 是否存在，这是改善。但之后依然连续执行 `ImprovementBuilder.SetImprovementType`、`ResourceBuilder.SetResourceType`、`WorldBuilder.CityManager():SetPlotOwner(...,false)`，随后跨上下文调用恢复函数。该函数只在找不到地块/城市时返回，没有返回成功状态；其内部还先请求金币变更，再发起购买或归属恢复。存在失败后部分状态已更改的条件性风险。建议改为可验证的事务式操作流程，至少先校验地块归属和城市、再修改，并对各步失败设置明确回滚/告警。

### R2-04：升级排序上下文检查仍不完整

BRS 新增检查 `tUnitSort.parent`、`group`、`m_kUnitDataReport[group]`，但 `sort_units` 使用 `parent.Children[i]`，没有确认当前组升级后成员数量与旧 UI 实例匹配。单位升级改变类别/分组或外部升级事件时，可能出现旧 UI 实例不足、对象过期或数据显示不一致。建议在升级事件中重建对应组 UI，或检查 Children 数量并回退到整页重绘。**这是条件性风险，未证明必然报错。**

### R2-05：MAB 核心数学问题仍在

`Ruivo_Zip_SetProperty` 的 `if current == iBonus then return end` 仍只比较计数，未比较 `YieldChange`。 `math.min(ActualAmount,maxNum)` 没有非负下限；二进制表仅包含 1–512，负数不能表示，超 1023 则压缩位与原始属性不同。此次提交只加了 `pPlot == nil` 防护。是否有负数实际输入需要数据检查，不能直接认定所有加成都错误。

### R2-06：BRS 标签映射改善但需检查状态一致性

新增 `RegisterTabSection(logicalIdx,...)` 记录逻辑编号与实际位置，`Open` 使用映射选标签。这修复了“Gossip 可选导致后续固定编号错位”的主路径。仍需静态追踪所有设置 `m_kCurrentTab` 的地方，以及 TabSupport 回调的实际编号语义，确认点击标签、关闭重开、存档重载后逻辑号和实际号不会混用。

### R2-08：动态事件缺失不再直接崩溃

RLL loader 新版检查 `LuaEvents[report.LuaEvent]` 和 `Controls[report.StackID]`，缺失时跳过并打印警告，方向合理。应确认所有正常注册报告均有对应事件，避免“无报错但按钮消失”的功能回归。

## 已确认改善

- BRS `platerID` 拼写已更正为 `playerID`。
- BRS `GetDataDeals` 无效本地玩家时返回空表；未知交易类型的日志路径添加安全后备。
- BRS 报告标签新增逻辑编号映射，降低 Gossip 可选引起的错位风险。
- 农庄两个种植流程在修改地块前增加了玩家、地块、资源记录和桥函数检查。
- MAB 的 `Ruivo_Zip_SetProperty` 增加地块 nil 防护。

## 建议修复优先级（仅供开发，不代表已执行）

1. **P0**：农庄事件桥的真正初始化/注册时序，及伟人坐标的实时获取。
2. **P0**：农庄种资源、地块归属、金币操作的失败处理与状态一致性。
3. **P1**：BRS 单位升级后的分组 UI 重建和标签状态同步。
4. **P1**：MAB 加成编码的取值域、缓存失效与属性清理。
5. **P2**：验证 RLL 报告事件注册与缺失时的用户可见降级。

## 归因边界

本次仅做静态审查，**未证实任何一项是 Windows 原生 `EXCEPTION_ACCESS_VIOLATION` 或 `0xc0000374` 的直接根因**。也不能把“增加 nil 检查”视为整个 Mod 已稳定。

## 审查来源

- `fixes/diffs/07_3516350860_Agronomist.lua_round2.patch`
- `fixes/diffs/08_3516350860_Agronomist_Interface.lua_round2.patch`
- `fixes/diffs/10_3429735059_NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua_round2.patch`
- `fixes/diffs/11_3429735059_RUIVO_MODULAR_UI.lua_round2.patch`
- `fixes/diffs/12_1312585482_BRSPage_Units.lua_round2.patch`
- `fixes/diffs/13_1312585482_reportscreen.lua_round2.patch`
- `fixes/diffs/14_1312585482_BRSPage_Deals.lua_round2.patch`
- `fixes/diffs/15_1312585482_ReportsListLoader.lua_round2.patch`
- 对应 `mods_src/` 现行源码和 `fixes/fixed/` 文件
