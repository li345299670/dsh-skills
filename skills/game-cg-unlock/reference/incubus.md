# Incubus（Unity 2020.3 + Utage ADV 引擎）项目档案

- 安装目录：`G:\SteamLibrary\steamapps\common\Incubus`
- 引擎：Unity 2020.3.4f1 Mono；视觉小说部分使用 Utage ADV 引擎
- 主程序集：`Incubus_Data\Managed\Assembly-CSharp.dll`
- 游戏进度存档：`SaveDir\saveData06.json`（AES 加密：RijndaelManaged，Key = UTF8 `(H+MbQeThWmZq4t7`，Mode = ECB，Padding = PKCS7；解密后是嵌套 JSON 字符串，含 playContentData/playEventData 等，**不含 CG 画廊解锁**）
- 设置：`Incubus_Data\settings.es3`（Easy Save 3）
- 画廊解锁状态：`%USERPROFILE%\AppData\LocalLow\HimitsuCP\Incubus\Utage\Save\system`
  - Utage 编码：`Crypt.DecryptXor`（key = `FileIOManager.cryptKey`，level0 中值 `InputOriginalKey`）+ `Compression.Decompress`（自研 LZSS）
  - 解压后：`Syst` + version(4) + 条目数；每个条目 = 7-bit 长度前缀的名字 + int32 大小 + 原始数据
  - 条目列表：AdvReadHistorySaveData / AdvSelectedHistorySaveData / AdvConfig / **AdvGallerySaveData** / ParamManagerIoInerface
  - AdvGallerySaveData：int 版本(0) + int 场景标签数 + 字符串列表(eventSceneLabels) + int CG 标签数 + 字符串列表(eventCGLabels)
- 判定：`Incubus.IncubusGalleryItem.Init` → `AdvGallerySaveData.CheckSceneLabels(ScenarioLabel)`；UtageUguiCgGalleryItem 用 `CheckCgLabel`（`List.Contains`）
- 画廊设置来源：`sharedassets0.assets` 中 `AdvChapterData`(pathID 3712) 的 SceneGallery 设置表，列 ScenarioLabel；共 27 个标签（另一个 sheet `SceneGallery` 是分类本地化）
- 场景标签全集：`sharedassets0.assets` 中 `AdvImportBook`(pathID 3713) 原始数据里的 `*Label` 字符串，共 175 个（包含 27 个画廊标签）
- 修改方式：解码 system → 重建 AdvGallerySaveData（175 个场景标签写入 eventSceneLabels 与 eventCGLabels）→ 用全字面量块重新压缩（每块 ≤128 字节）→ XOR → 写回；备份 `system.bak-before-cg-unlock`；已用解码→解析回环验证（scene 175 / cg 175）
- 未启动游戏做实机 UI 验证（静态验证）
- 辅助脚本（工作区 `<workspace>\life1`）：`decode_utage_system.py`、`extract_labels.py`、`patch_utage_system.py`、`find_fileio_manager.py`、`find_scenarios_asset.py` 等

## 全解锁存档包

- 组成：`Utage\Save\system`（AdvGallerySaveData 的 eventSceneLabels/eventCGLabels 各 175 个标签）；游戏进度存档 `SaveDir\saveData06.json` 无需改动。
- 导出副本：`<workspace>\life1\Incubus_全解锁存档\Utage\Save\system`；使用时复制到 `%USERPROFILE%\AppData\LocalLow\HimitsuCP\Incubus\Utage\Save\system`（备份为 `system.bak-before-cg-unlock`）。
- 验证：回环解码确认 scene=175、cg=175。
