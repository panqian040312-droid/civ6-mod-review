# Round 5 静态复审：优先修复问题清单

**审查基线**：`f585cb049d833257e405629f8b1e78debf4f27ff`  
**日期**：2026-12-19  
**范围**：仅三个 Mod：农庄与大农业家（3516350860）、MAB Core（3429735059）、Better Report Screen（1312585482）。  
**方式**：静态阅读 Round 5 的四份补丁及相关调用链；**未运行游戏、未独立执行提交说明中的 48/48 测试**。本文件是修复优先级清单，不是全仓逐行审查通过证明。

> **优先结论**：首先处理农庄回滚与金币/归属的多步操作；其次修复 BRS 身份检查无法完成时错误放行；最后完善 MAB 特殊数值与旧属性清理边界。以下“严重程度”代表潜在影响，不表示已在游戏中复现。

## 重点问题总览

| ID | 优先级 | Mod | 问题 | 证据等级 |
|---|---|---|---|---|
| P0-01 | **最高** | 农庄 | 回滚时恢复特殊改良设施，可能重新触发种植事件并重入 | 条件性风险；未证实 Civ6 事件一定重触发 |
| P0-02 | **最高** | 农庄 | 退款与购买是两次请求，返回 `true` 不代表操作已完成，可能出现金币/归属不一致 | 调用顺序确认；失败场景待验证 |
| P1-01 | **高** | BRS | 单位 ID 缺失时 `can_sort_units_in_place` 返回 `true`，绕过严格身份校验 | **明确的代码逻辑缺口** |
| P1-02 | **高** | 农庄 | 回滚只在 `origOwnerCity ~= nil` 时恢复归属，原无主状态未明确处理 | 代码路径确认；实际结果待验证 |
| P2-01 | 中 | MAB | 编码输入只处理 nil/负数，未验证类型、NaN/无穷值 | 条件性边界风险 |
| P2-02 | 中 | MAB | 清理旧 Property 主要覆盖已遍历且 `CanDisplay=false` 的模块，缓存中消失的模块未见完整清理路径 | 代码范围确认；是否实际出现待验证 |

## P0-01：农庄回滚重入风险

**文件**：`mods_src/3516350860/Lua/Agronomist.lua`  
**关联补丁**：`fixes/diffs/24_3516350860_Agronomist.lua_round5.patch`

`rollbackAddedResourcePlot(pPlot,origImprovement,...)` 先清除资源，再执行：

```lua
ImprovementBuilder.SetImprovementType(pPlot, origImprovement, impOwner)
```

调用者传入的 `origImprovement` 是事件参数 `eImprovement`，即触发本次种植的特殊改良设施。如果该 API 触发 `Events.ImprovementAddedToMap`，回滚会再次进入 `PlantationResourceAddedToMap` 或 `FarmResourceAddedToMap`，可能循环。

**建议修复**：在两种种植事件回调开头增加按地块索引或 `(x,y)` 记录的回滚/处理标记；使用 `pcall` 或明确的失败恢复机制确保标记清理；验证是否应该恢复临时特殊改良设施而非原先地块状态。**不要仅靠“测试里没有重入”判定安全**，需要核对真实 Civ6 事件语义。

**静态验收**：回滚路径不能再次进入相同地块的种植状态变更；重复事件不产生额外资源或金币变动。

## P0-02：农庄金币与归属不是事务

**文件**：`mods_src/3516350860/Lua/Agronomist_Interface.lua`  
**关联补丁**：`fixes/diffs/25_3516350860_Agronomist_Interface.lua_round5.patch`

`ResetPlantationResourcePlot` / `ResetFarmResourcePlot` 的可购买路径先：

```lua
UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {...})
CityManager.RequestCommand(pCity, CityCommandTypes.PURCHASE, tParameters)
return true
```

`true` 仅说明代码走到提交请求处；没有等待或检查两个请求的最终成功状态。退款成功但购买失败时可能导致资金不一致。无法购买的分支也只发出恢复归属请求，尚未确认成功。

**建议修复**：区分 `accepted`、`completed`、`failed` 状态；尽可能在同一权威 Gameplay 操作中完成归属和金币变更，或引入可确认结果的状态机与补偿操作。切勿把两个异步请求的“已发送”当成原子成功。

**静态验收**：每个失败分支都有明确的资金和归属一致性处理；同一地块不会重复退款。

## P1-01：BRS 身份检查失败时错误放行

**文件**：`mods_src/1312585482/BRSPage_Units.lua`  
**关联补丁**：`fixes/diffs/27_1312585482_BRSPage_Units.lua_round5.patch`

`can_sort_units_in_place` 中：

```lua
if unit == nil or unit.GetID == nil then return true end
-- ...
if id == nil then return true end
```

在无法验证新旧单位身份时返回 `true`，允许原地排序。应改为 **`false` 并进入已有的整页重建分支**，以保证数据正确性。

**静态验收**：任一成员缺失 ID 或成员集合不匹配时都拒绝原地排序；只有分组、数量和成员集合全部一致时才返回 `true`。

## P1-02：农庄无主地块回滚未覆盖

**文件**：`mods_src/3516350860/Lua/Agronomist.lua`

回滚函数只在 `origOwnerCity ~= nil` 时调用 `SetPlotOwner`，没有明确恢复“原来无主”的地块。另需检查 `origImprovement` 实际是否为操作前改良设施，而不是仅仅为事件参数。

**建议修复**：保存操作前真实的资源、改良设施、归属与城市；按实际原始状态恢复，而不是假定总有城市或原资源为空。

## P2-01：MAB 非法数值输入

**文件**：`mods_src/3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`  
**关联补丁**：`fixes/diffs/26_3429735059_NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua_round5.patch`

当前对 `iBonus`、`YieldChange` 做 nil/负数归零，并把实际值截断到 `[0,maxNum]`，这是有效改善。但若输入不是数字，或为 NaN/无穷值，比较和 `math.floor` 可能异常或产生不可编码结果。

**建议修复**：先检查 `type(value)=='number'` 和有限性；检查 `maxNum` 与 `Ruivo_BinaryList` 的一致性。若负收益在设计中合法，应重新定义编码而不是一律归零。

## P2-02：MAB 缓存删除后的属性清理

**文件**：`mods_src/3429735059/NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`

新增 `Ruivo_Clear_Plot_Properties` 并在 `CanDisplay=false` 时调用，已改善旧属性残留。但如果某模块不再出现在 `cachedEntries`，循环无法触达该模块的旧属性。

**建议修复**：维护每地块此前生效的模块 ID 集合，与本次计算结果做差集并清理；或证明缓存项不会在存档生命周期中消失。注意避免每回合全图无条件清零带来的性能开销。

## 修复顺序与发布门槛

1. **先 P0**：农庄回滚重入、退款/购买完成状态及无主地块恢复。
2. **再 P1**：BRS 身份校验失败应保守重建 UI。
3. **最后 P2**：MAB 特殊输入及模块消失时的旧属性清理。

**发布前至少应做到**：静态检查覆盖上述分支；保留对应回归测试；在游戏内分别验证种植失败/回滚、资金与归属、单位升级后页面刷新及 MAB 加成变化。仓库提交中声称的 `48/48` 离线测试不替代游戏内验证。

**归因边界**：上述问题均未被证实直接造成 Windows `EXCEPTION_ACCESS_VIOLATION` 或 `0xc0000374`。本报告只提出静态审查可支持的风险与优先级。
