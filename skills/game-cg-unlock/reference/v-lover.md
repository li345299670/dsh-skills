# V-LOVER! / Become a vtuber!（请成为最能干的VTuber吧）项目档案

- Steam AppID 3044740，`V-LOVER!`，安装目录 `G:\SteamLibrary\steamapps\common\Become a vtuber!`；exe `V-Lover.exe`
- app.info：`Hentopia` / `V-Lover`；Unity IL2CPP（`GameAssembly.dll`、`il2cpp_data\Metadata\global-metadata.dat`）；非 Naninovel（无 GlobalSave.nson）
- 存档：`%USERPROFILE%\AppData\LocalLow\Hentopia\V-Lover\Saves\save0.save` ...；全 CG 存档由 Thekuzuguy 公开包提供 `save0`–`save10`（2025-06-25 ~ 2025-07-09；save9 为 12/31 存档）
- **CG 解锁在 Unity PlayerPrefs 注册表**，不是 Saves：
  - `HKEY_CURRENT_USER\Software\Hentopia\V-Lover`
  - 键名格式 `<key>_h<hash>`；`Screenmanager*` 等也为 PlayerPrefs
  - 25 个 CG key：3 个角色各 8 个（`idol1/2/3` × 好感度H1-3、性慾值H1-3、生日H、节日H）+ `boss/犬山愛H`（开场）
  - 键名乱码源于游戏把 UTF-8 本地化文本按 Windows 代码页注册：CP936 下 `好感度H1` → `濂芥劅搴...`；CP950 下另一套；hash 后缀（`_h632515605` 等）在不同 locale 的 .reg 中相同
  - Unity PlayerPrefs hash 算法（ASCII 已验证）：`h = 5381; for c: h = (h*33) ^ ord(c)`；但本作非 ASCII 键的 hash 对不上此公式，因此**直接用同 locale 的 .reg，不自行重算**
  - 2DFan 36936（简中/CP936，25 个 CG 值 + `I2 Language`=简体中文 UTF-8 hex）；37050（繁中）有 34 个值但只有 25 个唯一 hash（含两套乱码变体）
  - 已导入 36936 精简版到注册表（25 个 CG 值 + I2 Language），校验 `reg query` 25 个 DWORD=1
- 游戏内“观看回忆”共 25 段 O 剧情（攻略：3 角色×8 + 开场 1）；`甜蜜日常` 不在 25 CG 内
- 安装：
  - `reg import V-Lover_全CG解锁.reg`
  - 把 `Saves\save*.save` 复制到 `%USERPROFILE%\AppData\LocalLow\Hentopia\V-Lover\Saves\`
  - 导出副本：`<workspace>\ws2\V-Lover_全解锁存档\`（reg + Saves + README）
- 版本：本机 manifest buildid 19562155；Saves 来源 2025-07-09。未启动验证
