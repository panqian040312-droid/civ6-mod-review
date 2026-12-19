# Civ6 Mod Review — 文明6 崩溃排查：Mod 审查、日志证据与修复尝试

> 非官方排查资料，供外部代码审查（ChatGPT 等）使用。仓库中的 Mod 源码版权归原作者所有（见文末 Credits）；本仓库只包含文本源码、补丁与日志证据，**不包含**数百 MB 的二进制美术资源（`.blp` / `.dds` / `Platforms/` 等）。

- 游戏：Sid Meier's Civilization VI（Steam，1.0.12.74 / 1331792，Win64）
- 日期：2026-12-19
- 现象：12-17 起 **3 天内崩溃 32 次**（DX12 与 DX11 均崩，单人与联机均崩，见 `evidence/crash_dumps.csv`），多为 `EXCEPTION_ACCESS_VIOLATION`，另有 ntdll 堆损坏（0xc0000374）与一次 AMD 着色器编译 DLL（`amdxc64.dll`）崩溃
- 背景：2026-12-16 21:46 一次性订阅了 14 个 Steam 创意工坊 Mod；约 4 小时后（12-17 02:01）出现第一次崩溃。当天 15:02 又新订阅了 `3856548311 Civ6 Performance`，随后崩溃明显变密

## 1. 排查结论速览

| Workshop ID | Mod | 日志原文报错 | 结论 | 本仓库处理 |
|---|---|---|---|---|
| `3429735059` | [Future is Now] Modular Adjacency Bonuses · Core | `[Configuration] ERROR: no such table: GlobalParameters` ×3/启动；`ModdingUpdateConfigurationDatabase - Error Loading SQL`；3 个文本文件 `Error parsing` + 88 条 `UNIQUE constraint failed` | **真问题 1 处**：`FrontEndLoad.sql` 在前端 Configuration 库写入 `GlobalParameters`（该库无此表）。文本 UNIQUE 是重复加载产生的噪音 | 修复 1 文件（其余未动，见 §3） |
| `3516350860` | Manor District and Great Agriculturalist（农庄区域与大农业家） | `[Gameplay] ERROR: no such table: BeliefsSortIndex`；`Agronomist.lua:29 attempt to index a nil value`（整段脚本中断）；`Agronomist_Interface.lua:12` 每次单位移动刷 Runtime Error | **真问题 3 处**：① SQL 写入不存在的表；② 依赖未安装的外部 `ExposedMembers.GameEvents` 事件桥，脚本在第 29 行中断，后续 6 个伟人能力全未注册；③ UI 侧事件桥缺失时无保护。另外 modinfo 声明 `SupportsMultiplayer=0` | 修复 3 文件 |
| `1312585482` | Better Report Screen (UI) | 无自身报错 | **干净**。`no such table: GlobalParameters` 实际来自 `3429735059` 的 `FrontEndLoad.sql`（同时间戳、同 Mod 加载段），不是它的 SQL；它自己的两个 SQL 在 Gameplay 库执行成功 | 不改，仅收作对照 |

原始报错证据见 `evidence/`：
- `database_errors.txt`：`Database.log` 中全部去重错误（3 类）
- `lua_errors.txt`：`Lua.log` 中去重 Runtime Error（3 类）
- `modding_log_excerpt.txt`：关键上下文（含"同一批文本在 InGame pass 加载成功、在 FE pass 报 UNIQUE"的对照）
- `crash_dumps.csv` / `system.md` / `installed_workshop_mods.md`

## 2. 修复内容（4 个文件，均只改「修复版」）

| # | 文件 | 改动 | 补丁 |
|---|---|---|---|
| 1 | `3429735059/FrontEndLoad.sql` | 保留 `Parameters` 插入；注释掉 `INSERT ... INTO GlobalParameters ('RUIVO_MODULAR_ADJACENCY_BONUS_ABLED','1')`。该参数已在 `MAB_CORE_TABLE_INFO.sql:17-18`（InGame、LoadOrder -1、Gameplay 库）写入，不丢功能 | `fixes/diffs/01_…patch` |
| 2 | `3516350860/Gameplay/Beliefs.sql` | 注释掉 `insert or replace into BeliefsSortIndex (BeliefType, SortIndex) values ('BELIEF_C_MONASTERY_ECONOMY', 116);`。本机游戏本体 + DLC Schema 里只有 `Beliefs` / `BeliefClasses` / `BeliefModifiers`，**无 `BeliefsSortIndex`** | `fixes/diffs/02_…patch` |
| 3 | `3516350860/Lua/Agronomist.lua` | `GameEvents = ExposedMembers.GameEvents or {}`；新增 `addGameEvent(name, fn)`（事件桥存在才 `.Add`），6 处 `.Add` 改走包装；2 处 `ExposedMembers.PlantationResource.Reset…Plot(...)` 加 `~= nil` 保护 | `fixes/diffs/03_…patch` |
| 4 | `3516350860/Lua/Agronomist_Interface.lua` | `GameEvents = ExposedMembers.GameEvents or {}`；新增 `callGameEvent(name, ...)`（存在才 `.Call`），5 处 `.Call` 改走包装 | `fixes/diffs/04_…patch` |

修复后的副作用：`3516350860` 的脚本不再中断、不依赖事件桥的能力恢复正常注册；但依赖 `ExposedMembers.GameEvents` 的 4 类效果（种植园/农场资源退款与归属重置、伟人移动坐标记录、大农业家给科技）在未安装提供该事件桥的前置时会被静默跳过。若日后安装提供者（modinfo 中 `ActionCriteria HD` 指向未安装的 `521b8777-0977-4859-a5ee-3e411a732e5c`；注释里提到 `ExposedMembers.DLHD.Utils`），`GameEvents` 非空则自动恢复原逻辑。

## 3. 尚未改动 / 存疑的点（想请审查者重点看）

1. **3429735059 的文本重复加载**：同一批 3 个文本文件同时挂在 `FrontEndActions/UpdateText` 和 `InGameActions/UpdateText`（`FRONTEND_TEXT.xml` 还同时挂在顶层 `<LocalizedText>`）。FE pass 里 `Error parsing` + 首个 row 即 `UNIQUE constraint failed`，但同一会话 InGame pass（`[2375574.380]`）加载同样 3 个文件**无报错成功**。去重方可消音，但不确定会不会让前端或局内某一侧丢文本，**暂未改动**，请评估：是删除 FE 列表里的 3 个文件更安全，还是删除 IG 列表里的、或改用 `<LocalizedText>` 顶层？
2. **崩溃根因**：32 次运行期崩溃的调用栈第三层每次不同，更像内存/数据被写坏后的随机崩溃，而不是某一处固定崩溃点。目前的证据链只到"时间上与订阅 Mod 相关 + 日志里有真实 Mod 缺陷"，**无法证明**这两条 SQL / Lua 修复能根治闪退。请帮忙从 Mod 组合冲突（尤其 MAB Core、AgriculturalDistrict、`2649883604` 大合集、`3528057493` Summer Palace、`3836554760` Bupiao）或系统层（RTX 5070 Ti + 9800X3D 核显 AMD 驱动并存、EXPO 6000）的角度评估可能原因。
3. **`BeliefsSortIndex` 表**：本机全盘搜不到该表，判断它属于 HD（和而不同）等大改体系；单独注释掉是否是最小正确修复？是否应在 HD 环境下恢复？
4. **Lua 空表回退**是否可接受（吞掉事件桥缺失、脚本继续执行），还是应显式报错/声明前置依赖？
5. `3516350860` 的 `SupportsMultiplayer=0`：是否意味着联机下绝对不应启用它？（用户的崩溃在单人与联机中均出现过。）

## 4. 仓库结构

```
README.md
REPORT_zh.md                  # 完整中文审查与修复报告（含部署/回滚/验证步骤）
evidence/
  crash_dumps.csv             # 32 份崩溃转储 header 摘要（时间/exe/异常）
  system.md                   # 机器、驱动、防火墙、事件日志、调用栈形态
  database_errors.txt         # Database.log 去重报错 + 上下文
  lua_errors.txt              # Lua.log 去重 Runtime Error
  modding_log_excerpt.txt     # Modding.log 关键片段（FE vs InGame 文本加载对照等）
  installed_workshop_mods.md  # 工坊 Mod 清单（当前 11；此前 15，含被移除的 4 个）
fixes/
  original/<mod_id>/<relpath> # 修改前的 4 个文件
  fixed/<mod_id>/<relpath>    # 修改后的 4 个文件
  diffs/*.patch               # 4 个 unified diff
mods_src/                     # 三个 Mod 的文本源码（lua/sql/xml/modinfo/md/…，不含二进制资产与 .git）
  3429735059/
  3516350860/
  1312585482/
workshop/                     # 创意工坊上传包（2026-12-19 备好）
  modinfo/<Mod>/<file>.modinfo  # 上传版 modinfo：保留原 Mod ID/version，仅改显示名/描述
  covers/*.png                # 512×512 工坊封面
  WORKSHOP_UPLOAD_zh.md       # 上传步骤、可见度建议、上传后切换
reviews/*.md                  # 外部代码审查（ChatGPT 等）
CODE_REVIEW_zh.md             # 代码审查汇总
```

> `mods_src/` 是从用户 `Mods` 复制件的工坊原样版本（`3429735059` 的 `.git` 历史显示其工作区曾包含作者未提交改动，例如 zh_Hant_HK 文本里新增了"区域详情左弹窗"词条；文本编码本身是正确的 UTF-8，并非乱码）。

## 4.1 部署记录与工坊上传（2026-12-19 22:20–22:25）

- **本机已部署修复版**：`修复版\3429735059`、`修复版\3516350860` → `Documents\My Games\Sid Meier's Civilization VI\Mods\`。
- **实测坑**：只在 `Mods.sqlite` 把工坊原版标 `Disabled=1` 无效（本地副本已启用，但同 Mod ID 下游戏仍从工坊路径加载文件）→ 必须让工坊原版不被扫描（本次把两个原版 `.modinfo` 改名 `*.modinfo.disabled`，并备份到 `文明六mod\备份\工坊原版modinfo\`）。
- **主菜单验证**：`Database.log` 不再有 `no such table: GlobalParameters` / `no such table: BeliefsSortIndex` / `Error Loading SQL`（仅剩既有的 Localization UNIQUE 噪音）；`Lua.log` 无 Runtime Error；`Mods.sqlite` 中 3429/3516 仅本地副本（原工坊行已被 `Deleted 2 mods` 清掉）。
- **上传器**：Steam 工具 `Sid Meier's Civilization VI Development Tools`（AppID 404350）已安装到 `D://Steam//steamapps//common//Sid Meier's Civilization VI SDK\`；上传器为 `ModUploader\Firaxis.SteamWorkshop.exe`（另在 `ModUploader` 同级有 `ModBuddy`、`FireTuner`）。
- **上传包**：见 `workshop/`。两个包保留**原 Mod ID 与 version=1**（旧存档 / 联机大厅 / 本机本地修复版被视为同一 Mod），只改 `<Name>/<Description>/<Teaser>` 纯文本；`3516350860` 保留 MIT `LICENSE`。由于 `3429735059` 无明确许可、`3516350860` 为 MIT，建议可见度设 **Friends Only**。
- **上传后切换**：两边都取消订阅原版两个工坊条目；本机若也订阅自己上传的两个条目，须先移走本地 `Mods\3429735059`、`Mods\3516350860`（同 ID 不能双份）。
- 完整部署记录见 `REPORT_zh.md` §六；上传步骤见 `workshop/WORKSHOP_UPLOAD_zh.md`。


## 4.2 第二轮修复（按外部静态代码审查，2026-12-19 22:33）

对外部审查 `CODE_REVIEW_zh.md` + `reviews/` 的处理结果概要（完整表见 `REPORT_zh.md` 第七节）：

- **已修**：CR-01/AG-03 坐标判空；AG-01 先校验后改地块；AG-02/CR-02 恢复桥缺失整段跳过；AG-04/06/07 玩家/地块/资源/参数判空；CR-03 `UnitMoved` 回调判空；AG-08 `gpIndex()`；CR-06/AG-05 事件桥动态获取+单次告警；CR-05 `LoadingOrder`→`LoadOrder`；MAB-04 随机事件 nil 判空 + 设置属性时地块判空；MAB-05 玩家/配置判空；BRS-02/03/04/05/07/08/09/10 全部修复（标签逻辑号映射、先校验玩家再 SelectTab、`platerID` 拼写、`UnitUpgraded` 排序上下文、Deals 空表/类型兜底、RLL 判空）。
- **不改**：CR-04（AlcoholResources.sql 幂等）、MAB-01/02/03（数值上限/缓存设计，待实测）、MAB-06（性能项）、MAB-07（文本噪音）、BRS-01/06（顺序预期/兼容性提示）。
- 同步：`fixes/diffs/07..15_*.patch`、`fixes/fixed/` 与 `mods_src/` 更新、`workshop/` 增加 `BetterReportScreen_Fixed` 与第三张封面。

## 4.3 第三轮：离线代码审查与测试（2026-12-19，未启动游戏）

按本地 `测试\`（不随仓库分发）对修复版做静态检查 + SQLite 真实 Schema 执行 + Lua mock 沙箱执行，42/42 通过；明细见 `REPORT_zh.md` §八。本轮再修 5 项（补丁 `16..19`，4 个文件）：

- `Agronomist.lua`：事件桥缺失时把注册挂起，`LoadGameViewStateDone` / `PlayerTurnActivated` 时补注册（原来注释声称支持晚到桥，实测补注册 0/6）。
- `UI/RUIVO_MODULAR_UI.lua`、`NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`：补齐 `PlayerConfigurations` / `GetCities` / `GetDistricts` / `districtPlot` / `GameInfo.Districts[id]` 判空（MAB-05 同类遗漏点）。
- `BRSPage_Units.lua`：`UnitUpgraded` 回调要求 `parent` 仍在 `m_uiGroups` 且消费后清空 `tUnitSort`；`UpdateUnitsData` / `ViewUnitsPage` 对 nil `m_kUnitDataReport` 归一为空表（BRS-11）。
- SQL 实测：原版 `FrontEndLoad.sql` 复现 `no such table: GlobalParameters`、`Beliefs.sql` 复现 `no such table: BeliefsSortIndex`；修复版 16 个 Gameplay SQL 文件完整序列 0 失败，`AlcoholResources.sql` 重复执行幂等，`RUIVO_MODULAR_ADJACENCY_BONUS_ABLED='1'` 由 MAB Core 的 InGame SQL 写入。
- 仍未改：MAB-01/02/03、MAB-06、本地化 UNIQUE 噪音、上游非标准 XML 2 处、3429 modinfo 两个不存在的 `<Files>` 条目、重复 action ID。


## 4.4 第四轮：按第三轮共识文档继续修复（2026-12-19 23:10）

- **M-02/R2-02**（已修）：`gpActivationPlot(..., unitId)` 优先用激活事件 `unitId` 取伟人单位实时坐标，单位已被消耗/无效时回退属性 `x/y`（两文件 8 个调用点）。
- **MAB-02**（已修）：`Ruivo_Zip_SetProperty` 缓存判定改为同时比较 `iBonus` 与 `floor(iBonus*YieldChange)`，`YieldChange` 变化会刷新 `_ACTUAL_AMOUNT` 与二进制位；完全相同时仍命中缓存。
- **M-04/R2-04**（已修边界）：`sort_units` 判空 + `unitInstance == nil` 中止；`UnitUpgraded` 要求 `#parent.Children >= #units` 才原地排序，否则只刷新数据并清空上下文。
- **保留**：M-03/R2-07 原子性（`GetPlotPurchaseCity` 在改地块前不可用；无事务回滚，需实测）；MAB-01/03/06；M-06/M-07 运行时验证。
- 离线测试现为 **44/44 通过**（新增 `test_activation_prefers_live_unit_position`、`test_units_upgraded_children_insufficient`，MAB-02 用例改为新断言）；补丁 `20..23`；已同步 `修复版/工坊上传版/fixes/fixed/mods_src/修复版.zip`，并部署到 C 盘游戏 `Mods\`。


## 4.5 第五轮：按 Round 4 复审处理剩余风险（2026-12-19 23:48）

依据 `reviews/ROUND4_COMMIT_442e5af_STATIC_REVIEW_zh.md` / `REMAINING_RISKS_ROUND4_zh.md`：

- **R4-01 / R4-05（已修）**：`BRSPage_Units.lua` 记录分组键/实例数/单位 ID；`UnitUpgraded` 只在分组键、数量、成员 ID 全匹配时原地重排，否则标脏并在单位页可见时立即重建（其他标签页可见只标脏）。
- **R4-02（编码与清理已修；MAB-01/03/06 仍待实测）**：`Ruivo_Zip_SetProperty` 对计数/倍率归零负值并把 `_ACTUAL_AMOUNT` 与二进制位统一饱和到 `[0, maxNum]`；新增 `Ruivo_Clear_Plot_Properties`，刷新循环在 `CanDisplay == false` 时清除该模块旧属性与全部位。
- **R4-03（已加固，仍非事务待实测）**：种植资源前记录原归属/城市并拒绝他人地块；恢复桥显式返回 `false` 时回滚资源/改良/归属；`Reset*Plot` 校验城市归属与费用、返回布尔、先选路径再动金币（不可购买路径不再退款，金币只变一次）。
- **R4-04（已修）**：历史坐标回退校验数值、地块归属与地块上伟人身份，不通过则打印诊断并放弃。
- 测试 **48/48 通过**（新增 4 用例，改 2 处旧断言）；补丁 `24..27`；同步 `修复版/工坊上传版/fixes/fixed/mods_src/修复版.zip` 并部署到 C 盘 `Mods\`。完整说明见 `REPORT_zh.md` §十。


## 4.6 第六轮：按 Round 5 优先修复清单（2026-12-20 00:20）

依据 `reviews/ROUND5_PRIORITY_FIXES_zh.md`：

- **P0-01（已修）**：`Agronomist.lua` 种植回调按地块加 `_activePlotOps` 重入标记 + `pcall` 保证清理；回滚恢复真实触发前状态（资源 -1、改良 -1、原归属/原无主），不再还原会再次触发 `ImprovementAddedToMap` 的特殊改良。
- **P0-02（已改为单操作）**：`Agronomist_Interface.lua` 的 `Reset*Plot` 删除退款+PURCHASE 两步请求，只提交一个归属恢复 `EXECUTE_SCRIPT`，全程不改金币；结果在 `*ResetOwner` 内 `SetPlotOwner` 后校验并打日志。
- **P1-01（已修）**：`BRSPage_Units.lua` `can_sort_units_in_place` 在任一单位/实例缺 ID 或成员 ID 不一致时返回 `false`，走标脏+重建；不再放行。
- **P1-02（已修）**：`capturePlotOrigin` 有主必须解析到归属城市否则拒绝；无主回滚显式 `SetPlotOwner(false)`。
- **P2-01/P2-02（已修）**：`GP.lua` 数值统一过 `Ruivo_FiniteNumber`（非 number/NaN/±inf），非法 `maxNum` 回退权重和；`Ruivo_AppliedModules` 差集清理从缓存消失模块的旧属性与位。
- 测试 **50/50 通过**；补丁 `28..31`；同步 `修复版/工坊上传版/fixes/fixed/mods_src/修复版.zip` 并部署到 C 盘 `Mods\`。完整说明见 `REPORT_zh.md` §十一。

## 5. 运行环境

见 `evidence/system.md`。要点：Win11 26300，9800X3D，2×16G DDR5-6000 EXPO，RTX 5070 Ti（驱动 32.0.16.2147）+ AMD 核显驱动（32.0.21042.62，`amdxc64.dll` 崩溃来源）并存，Windows 防火墙三档全关，火绒运行中，无 WHEA / 无蓝屏 / 无 NVIDIA 掉驱动。

## 6. Credits / Licensing

- `3429735059` Modular Adjacency Bonuses — by MALIANG_RUIVO (authors: Maliang_Ruivo 等)
- `3516350860` Manor District and Great Agriculturalist — by C, Phantagonist, IthildinX, Leugi, Wei, Ophidy；仓库内保留其 `LICENSE`（MIT，Copyright (c) 2025 C）
- `1312585482` Better Report Screen — by Infixo

以上 Mod 均来自 Steam 创意工坊公开页面，本仓库仅归档其文本源码用于排错与审查；若原作者要求可随时删除。本仓库中的分析文字、补丁与日志证据可自由使用。
