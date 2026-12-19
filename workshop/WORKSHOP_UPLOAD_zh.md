# 文明6 创意工坊上传说明（工坊上传版）

上传器已装好：`D:\Steam\steamapps\common\Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`
（Steam → 库 → 工具里是 **Sid Meier's Civilization VI Development Tools**，AppID 404350；桌面 SDK 快捷方式也行）

本目录里已备好两个可直接上传的包（均**保留原 Mod ID 与 version=1**，只改了显示名/说明，并在代码里打了修复补丁）：

| 上传目录（选这一层，里面有 .modinfo） | 封面图 | 建议 Title |
|---|---|---|
| `MAB_Core_Fixed\` | `cover_MAB_Core.png` | `[Future is Now] Modular Adjacency Bonuses · Core (Community Fix)` |
| `ManorDistrict_Fixed\` | `cover_ManorDistrict.png` | `Manor District and Great Agriculturalist (Community Fix)` |

> 标题若因为 `·`、全角符号报错，就删掉符号改成 `-` 或纯英文；描述已写在各自 `.modinfo` 的 `<Description>` 里（上传器会自动带出）。

## 上传步骤（两个 Mod 各做一次）

1. 确认 **Steam 在线并已登录**（上传器靠 Steam 账号识别作者）。
2. 运行 `D:\Steam\steamapps\common\Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`（我已帮你启动）；或桌面 SDK 快捷方式 → **Steam Workshop Uploader**。
3. 点 **Begin** → **Upload**。
4. 文件夹选择框里选**含 `.modinfo` 的那一层**：
   - 第一个：`C:\Users\RailG\WorkBuddy\2026-12-19-15-45-46\文明六mod\工坊上传版\MAB_Core_Fixed`
   - 第二个：`...\文明六mod\工坊上传版\ManorDistrict_Fixed`
   （不要选到里面的 `UI`、`Gameplay` 或上一级 `工坊上传版`）
5. Next 页面：确认 Title / Description；**Preview image** 选对应的 `cover_*.png`（512×512）；**Visibility** 建议选 **Friends Only**；**Tags** 从工具列表里勾相近的（比如 `Gameplay`、`UI`，游戏列表里有什么勾什么，别自造）。
6. 点 **Upload**。第一次会为每个 Mod 创建一个**新的工坊条目**，完成后记下条目链接 / Item ID。
7. 之后改代码更新：Uploader 里选已有条目 → **Upload a new version**；只改标题/文案直接去工坊网页改，不用重传。

## 为什么建议 Friends Only（而不是 Public）

- `3429735059` 的原始 README **没有写任何开源许可** → 公开转载/二传需原作者同意；`3516350860` 是 **MIT**（允许修改再分发，MIT 原文 `LICENSE` 已保留在包里，发布时注明原作者与改动）。
- 这两个上传包**沿用原 Mod ID**（`eaffc7c2-…`、`de7af20f-…`），好处是：旧存档、联机大厅校验、以及本机之前部署的本地修复版都被游戏视为**同一个 Mod**，你们不用换存档/重开档位。
- 若之后想改新 GUID 作为完全独立的公开分支：说要，我另出一版（代价：现有存档会提示缺少原 Mod，需要开新局）。

## 上传之后，你自己和好友怎么切过去

1. **你和好友都取消订阅工坊原版**这两个条目（3429735059、3516350860）——同名同 ID 的工坊原版还装着会抢文件，之前实测过。
2. 好友订阅你新上传的两个条目（Friends Only 需要你们 Steam 互为好友；或直接把新条目链接发他）。
3. 如果你也要订阅自己上传的两个条目：先把 `C:\Users\RailG\Documents\My Games\Sid Meier's Civilization VI\Mods\` 里的 `3429735059`、`3516350860` 两个**本地修复版文件夹移走/删掉**，否则同一台机器会有两份同 ID Mod。只想继续用本地修复版就不用订阅自己的条目（本地版 ID 与工坊修复版一致，和好友的联机校验是同一 Mod）。
4. 两边最终状态：**各自启用的 Mod 列表完全一致**，且列表里这两个只出现一次（来自工坊修复版或本地修复版都行，不能同时装两份）。

## 注意

- 若 Steam 以后对原版这两个工坊条目做重下/校验，可能把我们改名的 `*.modinfo.disabled` 恢复回来；到时候把原版两个取消订阅即可（原版文件备份在 `文明六mod\备份\工坊原版modinfo\`）。
- 已装 SDK 只占约 1GB（不含 Development Assets，那个 20GB 的上传用不到，不用装）。
