# 文明6 创意工坊上传说明（2026-12-20，对应 Round 6 修复）

上传器：`D://Steam//steamapps//common//Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`
（已在 Steam 工具里装好 **Sid Meier's Civilization VI Development Tools**，AppID 404350；不用装 20GB 的 Development Assets）

## 一、三个可直接上传的包（都保留原 Mod ID 与 version=1，只改显示信息，内含最新修复代码）

| # | 上传文件夹（选到这一层，含 .modinfo） | 大小 | 封面对应 | 建议 Title |
|---|---|---|---|---|
| 1 | `E://workbody//文明六mod//工坊上传版//MAB_Core_Fixed` | 11.8 MB | `cover_MAB_Core.png` | `[Future is Now] Modular Adjacency Bonuses - Core (Community Fix)` |
| 2 | `E://workbody//文明六mod//工坊上传版//ManorDistrict_Fixed` | 301 MB | `cover_ManorDistrict.png` | `Manor District and Great Agriculturalist (Community Fix)` |
| 3 | `E://workbody//文明六mod//工坊上传版//BetterReportScreen_Fixed` | 0.7 MB | `cover_BetterReportScreen.png` | `Better Report Screen (UI) (Community Fix)` |

- 三个包的 `<Name>/<Teaser>/<Description>/<Authors>` 已改成可读英文（Manor 不再显示 `Loc_…` 本地化键名），上传器会自动带出 Title / Description。
- `ManorDistrict_Fixed` 里的原作者 `LICENSE`（MIT）保留；`MAB_Core_Fixed` 原作者未声明许可，按非商用社区补丁处理。
- 封面图都是 512×512 PNG，位于 `E://workbody//文明六mod//工坊上传版//` 根目录。

## 二、上传步骤（三个包各做一次，建议按上表顺序）

1. **打开 Steam 并确认已登录**（上传器会识别当前 Steam 账号为作者；上传器窗口可提前打开）。
2. 运行 `D://Steam//steamapps//common//Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`（或 SDK 快捷方式 → **Steam Workshop Uploader**）。
3. 点 **Begin** → 点 **Upload**。
4. 在文件夹选择框里选中表里对应的**上传文件夹**（例如 `...\工坊上传版\MAB_Core_Fixed`，里面应能看到 `.modinfo`；**不要**选到 `工坊上传版` 上一层，也不要选进 `UI`、`Gameplay` 等子目录）。
5. Next 页面核对：
   - **Title**：与上表一致（如果带特殊符号导致报错，把 `·`/全角符号换成 `-` 或删掉）；
   - **Description**：已从 modinfo 读入，可直接用或微调；
   - **Preview image**：选对应的 `cover_*.png`（512×512 那个 PNG）；
   - **Visibility**：建议选 **Friends Only**（原版许可未完全明确，只给好友/自己联机用最稳；想公开再选 Public）；
   - **Tags**：选相近的，例如 MAB/Mano 选 `Gameplay` 相关，BRS 选 `User Interface` / `UI` 相关（没有完全匹配的就选最接近的）。
6. 点 **Upload** 开始上传：
   - `BetterReportScreen_Fixed` 最小最快；`MAB_Core_Fixed` 约 12 MB；`ManorDistrict_Fixed` 约 301 MB（含各平台美术资源，别删里面的 `Platforms/`，耐心等）。
   - 第一次会创建**新的工坊条目**，完成后记下它给的链接 / Item ID（浏览器里也能在您的创意工坊页看到）。
7. 重复 2–6，把另外两个包也传上去。

### 上传器常见状况
- **提示未登录 / 无法识别作者**：确认 Steam 客户端正在运行且已登录；稍等几秒重开上传器。
- **标题/描述报字符错误**：标题里去掉 `·`、中文标点，用纯英文和 `-` 重试（页面上的 Title 可以直接改）。
- **卡在 “commit changes” 或进度不动**：大包（Manor）上传慢，先等几分钟；仍不动去创意工坊页面刷新看条目是否已经出现；不行就关掉上传器重开。
- **以后更新代码**：打开上传器 → Begin → 选 **Upload a new version**（或先选中已有的工坊条目）→ 选同一个上传文件夹重新传；只改文字可去工坊网页编辑。

## 三、上传完之后怎么切换到工坊版

1. **你和好友都先取消订阅原版三个工坊条目**：`3429735059`、`3516350860`、`1312585482`。
   （原版与上传包**同 Mod ID**，不取消订阅会抢文件；之前实测只在游戏内“禁用”原版也不够，必须退订原版。）
2. 好友订阅你上传的三个新条目（Friends Only 需要互为 Steam 好友；也可以直接把条目链接发他）。
3. **你自己如果也订阅自己上传的三个条目**：先把
   `C://Users//RailG//Documents//My Games\Sid Meier's Civilization VI\Mods\`
   里的 `3429735059`、`3516350860`、`1312585482` 三个本地文件夹**移走/删掉**（同 ID 不能同时存在两份）；或者你干脆不订阅自己传的，继续用本地修复版也一样能联机（两边文件一致即可）。
4. 两边进游戏「额外内容」确认启用列表与加载顺序完全一致（这三个 Mod 各出现一次，其余工坊 Mod 两边一致）。
5. 若之前把原版工坊包的 `.modinfo` 改成了 `.modinfo.disabled`（在 `E://SteamLibrary//steamapps//workshop//content//289070//3429735059` 等目录）：退订原版条目后这些目录会由 Steam 清理；以后若需要回滚，原版备份在 `E://workbody//文明六mod//备份//工坊原版modinfo//`，本地修复版源码在 `E://workbody//文明六mod//修复版//`。

## 四、说明
- 上传包内容随 Round 6 修复同步（4 个文件：`Agronomist.lua`、`Agronomist_Interface.lua`、`NEW_ADJACENCY_BONUS_BY_RUIVO_GP.lua`、`BRSPage_Units.lua` 采用最新版）。
- `ManorDistrict_Fixed` 的 modinfo 仍保留 `SupportsMultiplayer=0` 声明（原作者设定），联机时若出现异常可单独先关掉它排查。

## 五、已上传的创意工坊条目（2026-12-20 00:48–00:53 完成）

| 工坊 PublishedFileID | 标题 | 上传包 | 可见性 / 标签 |
|---|---|---|---|
| `3859030145` | [Future is Now] Modular Adjacency Bonuses - Core (Community Fix) | `MAB_Core_Fixed` | Friends Only / Gameplay |
| `3859031673` | Manor District and Great Agriculturalist (Community Fix) | `ManorDistrict_Fixed` | Friends Only / Gameplay |
| `3859033806` | Better Report Screen (UI) (Community Fix) | `BetterReportScreen_Fixed` | Friends Only / UI |

条目链接格式：`https://steamcommunity.com/sharedfiles/filedetails/?id=<ID>`（Friends Only 需登录上传账号/好友关系才能查看）。

后续步骤：让好友先取消订阅原版 `3429735059`、`3516350860`、`1312585482`，再订阅上面三个新条目（Friends Only 需先互为 Steam 好友）；你自己继续用本地 `Mods\` 里的修复版即可，或退订原版后订阅自己上传的条目（订阅自己的之前记得先把本地同 ID 文件夹移走，避免同 ID 两份冲突）。
