# 农庄区域与大农业家 Mod 代码审查

审查日期：2026-12-19  
对象：`mods_src/3516350860/Lua/Agronomist.lua`（248 行）及关联 `Agronomist_Interface.lua`、`AgriculturalDistrict.modinfo`、四份补丁和日志。  
方法：静态代码审查；未运行游戏。**本报告不是农庄 Mod 全部 36 个文件的逐行审查证明。**

## 发现

| ID | 级别 | 行号（Agronomist.lua） | 问题 | 结论 |
|---|---|---|---|---|
| AG-01 | 高 | 89–103、168–182 | 删除特殊改良设施后才检查原地块资源及玩家记录 | 确认存在先修改后验证的代码路径；是否属于设计意图待游戏验证 |
| AG-02 | 高 | 106–110、185–189 | 资源/归属修改后才检查 UI 恢复桥是否存在 | 确认存在部分操作执行风险 |
| AG-03 | 高 | 27–45、66–72、145–151、232–239 | 伟人位置取自移动事件写入的玩家属性；桥缺失或未移动时坐标可能为空/过期 | 代码路径确认 |
| AG-04 | 中 | 46–47、72–73、151–152 | `pPlot`、`GameInfo.Resources[...]` 未检查有效性 | 代码确认 |
| AG-05 | 中 | 6–11、36、122、140、201、219、228 | `ExposedMembers.GameEvents or {}` 静默跳过事件注册 | 功能退化确认 |
| AG-06 | 中 | 90–95、169–174 | 玩家、改良设施记录、地块直接解引用 | 缺少防护确认 |
| AG-07 | 中 | 116–119、195–198 | 退款回调不验证玩家及金币参数 | 缺少防护确认 |
| AG-08 | 低 | 14–15、39、64、143、231 | 初始化时直接读取 `GameInfo` 条目 `.Index` | 数据缺失时可中断；前置数据是否实际缺失未证实 |

### AG-01 细节

`PlantationResourceAddedToMap` 在第 95 行先执行 `ImprovementBuilder.SetImprovementType(pPlot,-1,NO_PLAYER)`，随后第 96–103 行才检查已有资源和 `LUYU_RECORDED_RESOURCE`。`FarmResourceAddedToMap` 第 174–182 行相同。如果条件不满足，特殊改良设施已经删除。应先完成所有前置验证，再进行修改；需核实特殊改良设施本来是否就是临时标记。

### AG-02 细节

第 106–109 行和 185–188 行先 `ResourceBuilder.SetResourceType`、`SetPlotOwner(pPlot,false)`，再条件调用 `ExposedMembers.PlantationResource.Reset...Plot`。桥缺失时恢复不发生；表存在但函数缺失时也可能报错。应在修改前确认完整恢复路径可用，并验证失败时的回滚行为。

### AG-03 细节

移动坐标事件注册依赖 `ExposedMembers.GameEvents`，但马库斯、陆羽、陈振龙、巴斯德的激活处理都直接使用 `pPlayer:GetProperty(greatPersonIndividualId .. 'x/y')`。应优先由激活的 `unitId` 获取当前位置，并检查地块、资源、城市对象。

### 其他建议

- `Agronomist_Interface.lua:13–22` 的 `Events.UnitMoved` 回调应检查玩家、单位、伟人对象有效性。
- `AgriculturalDistrict.modinfo` 将 `Gameplay/AlcoholResources.sql` 注册两次；其 SQL 大量使用 `INSERT OR IGNORE/REPLACE` 和 `DROP TRIGGER IF EXISTS`，因此**重复注册不等于已证实的重复数据错误**。
- `Database_Early` 使用 `<LoadingOrder>100</LoadingOrder>`，与其他 `<LoadOrder>` 不一致；需核对 Civ6 规范。
- 农庄 `SupportsMultiplayer=0`，不能将单人表现外推为联机兼容。

## 与崩溃的关系

上述问题可解释 Lua 错误或游戏状态异常，但**不能据此证明导致 `EXCEPTION_ACCESS_VIOLATION` 或 `ntdll 0xc0000374`**。需要完整 dump 和对照测试。

## 验证清单

1. 有/无事件桥时分别测试伟人移动、直接激活、读档激活。
2. 测试特殊改良设施放置在有资源/无资源地块，核对设施是否消失。
3. 测试种植后地块归属、金币和资源状态；验证异常回滚。
4. 检查 `Lua.log` 和 `Database.log` 是否有新错误。

**状态：核心 Lua 文件静态审查已记录；未完成全 Mod 全文件逐行审查。**
