# NtrOffice（Unity Mono）项目档案

- 安装目录：`F:\SteamLibrary\steamapps\common\NtrOffice64Bit`
- 解锁状态文件：`%USERPROFILE%\AppData\LocalLow\Orz\NtrOffice\option.txt` 的 `boolFlags`
- 核心程序集：`NtrOffice_Data\Managed\MainAssemble.dll`
- 判定：`GalleryWindowSystem.IsLock` / `MemoryWindowSystem.IsLock` 都调用 `PublicPersistentData.IsFlagOpen(context.flag)`
- 场景数据：`NtrOffice_Data\level0` 内含 Gallery 窗口 21 个条目、Memory 窗口 37 个 `(flag, galleryId)` 配对
- 存档：`Story\save_-01.txt`（自动存档）与 `save_00.txt`，与 CG 解锁无关

## 37 个解锁 flag（全部置 true 即解锁全部画廊/回想）

```
Senpai_1, Doctor_1, Doctor_2, LabTraining, StoreHouseBlowjob, N04_A,
Gallery_Dream, Midpoint1, ToiletRape, Meeting01, Meeting02, B01-A,
B01-1, B01-2, B02_A, B02_AlleyVideo, B03_AA, B03_Train01, B03_Train02,
B03_Train03, B04-A, B04-B, B04-C, T01-A, T01-B, T02A, T02B, T03A, T03B,
T04A, T04B, T04C, T04D, T04E, T04F, L04A, L04B
```

- 备份文件：`%USERPROFILE%\AppData\LocalLow\Orz\NtrOffice\option.txt.bak-before-cg-unlock`
- 未做实机 UI 验证（用户拒绝启动），结论基于 IL 代码路径与 `level0` 序列化数据。

## 全解锁存档包

- 组成：只需修改后的 `option.txt`（37 个 `boolFlags` = true，含音量/语言等设置）；画廊/回想的解锁状态不依赖 `Story\save_*.txt`，所以无需改进度存档。
- 导出副本：`<workspace>\life1\NtrOffice_全解锁存档\option.txt`；使用时复制回 `%USERPROFILE%\AppData\LocalLow\Orz\NtrOffice\option.txt`。
- 验证：导出时 `boolFlags` 中 true 数量 37。
