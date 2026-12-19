# 文明6 创意工坊上传说明（工坊上传版，第二轮修复后）

上传器：`D:\Steam\steamapps\common\Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`
（Steam 工具 **Sid Meier's Civilization VI Development Tools**，AppID 404350，已装好；也可以用 SDK 快捷方式）

本目录里备好**三个**可直接上传的包（均**保留原 Mod ID 与 version=1**，改显示名/描述并包含修复代码）：

| 上传目录（选含 .modinfo 的这一层） | 封面 | 建议 Title |
|---|---|---|
| `MAB_Core_Fixed\` | `cover_MAB_Core.png` | `[Future is Now] Modular Adjacency Bonuses · Core (Community Fix)` |
| `ManorDistrict_Fixed\` | `cover_ManorDistrict.png` | `Manor District and Great Agriculturalist (Community Fix)` |
| `BetterReportScreen_Fixed\` | `cover_BetterReportScreen.png` | `Better Report Screen (UI) (Community Fix)` |

> 标题若因 `·`、全角符号报错，把符号换成 `-` 或纯英文；描述已写在各 `.modinfo` 的 `<Description>` 里，上传器会自动带出。

## 上传步骤（三个 Mod 各做一次）

1. **Steam 在线并已登录**（上传器靠 Steam 账号识别作者）。
2. 运行上面的 `Firaxis.SteamWorkshop.exe`；或 SDK 快捷方式 → **Steam Workshop Uploader**。
3. 点 **Begin** → **Upload**。
4. 文件夹选择框选**含 `.modinfo` 的那一层**（例如 `...\文明六mod\工坊上传版\MAB_Core_Fixed`，不要选里面的 `UI`/`Gameplay` 或上一级 `工坊上传版`）。
5. Next 页面：核对 Title/Description；**Preview image** 选对应 `cover_*.png`（512×512）；**Visibility** 建议 **Friends Only**；**Tags** 从工具列表里勾相近的（如 `Gameplay`、`UI`）。
6. 点 **Upload** 创建新的工坊条目，记下链接 / Item ID；其余两个重复。
7. 以后改代码更新：Uploader 里选已有条目 → **Upload a new version**；只改工坊页文案去网页改。

## 为什么建议 Friends Only

- `3429735059` 原始 README **没写开源许可** → 公开二传需作者同意；`3516350860` 为 **MIT**（已保留 `LICENSE`）；`1312585482`（Infixo）未标注许可，注明原作者并仅小圈子用更稳妥。
- 上传包保留**原 Mod ID**：旧存档、联机大厅、本机本地修复版都被视为同一个 Mod，不用换存档。

## 上传之后怎么切

1. **你和好友都取消订阅原版工坊条目**：`3429735059`、`3516350860`、`1312585482`（原版与本机修复版同 ID 会抢文件；实测原版在场时游戏会走工坊旧文件）。
2. 好友订阅你新上传的三个条目（Friends Only 需互为 Steam 好友）。
3. 你若也要订阅自己上传的条目：先把 `Documents\My Games\Sid Meier's Civilization VI\Mods\` 里的 `3429735059`、`3516350860`、`1312585482` 三个**本地文件夹移走**（同 ID 不能两份）。不订阅的话，本地修复版与好友的工坊修复版 ID 相同，联机校验仍通过。
4. 两边「额外内容」启用列表完全一致，且这三个 Mod 各自只出现一次。

## 注意

- Steam 以后若对原版工坊条目重下/校验，可能把改名的 `*.modinfo.disabled` 恢复 → 到时候取消订阅原版即可。备份在 `文明六mod\备份\工坊原版modinfo\`。
- SDK 约 1GB，**不用装** 20GB 的 Development Assets。
