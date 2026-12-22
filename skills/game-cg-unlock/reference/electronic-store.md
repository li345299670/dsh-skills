# Sex, Secrets & Used Tech / ElectronicStore（Unity IL2CPP + Naninovel）项目档案

- Steam AppID：3576350，名称 `Sex, Secrets & Used Tech`（中文 修干嘛？二手3C店的暗营业）；安装目录 `G:\SteamLibrary\steamapps\common\ElectronicStore`
- 引擎：Unity 2022 + IL2CPP（`GameAssembly.dll`、`il2cpp_data\Metadata\global-metadata.dat`）+ Naninovel（`Elringus.Naninovel.Runtime`）+ Addressables
- 存档/配置根：
  - 游戏自定义：`ElectronicsThriftStore_Data\StreamingAssets\SaveData\`（2DFan 评论确认；`SaveData/PlayerSetting.ILoveJoloo`、`SaveData/SystemSetting.ILoveJoloo`、`SaveData/sys/...`）
  - Naninovel：`%USERPROFILE%\AppData\LocalLow\78Games\ElectronicsThriftStore\Saves\GlobalSave.nson`、`Settings.json`（当前仅 43 字节 GlobalSave；与 SteamAQ v4 相同）
- 关键发现（IL2CPP metadata 字符串 + Addressables `config_assets_all_*.bundle` 的 `GameVersionConfig` MonoBehaviour，用 UnityPy 读出）：
  - `gameVersion = "1.14a"`，`saveLocation = 0`
  - `devLicense = "TestLicense!@#$!@#$"`，`devLicensePath = "SaveData/sys/TestLicense.txx"`，`isCreateDevLicense = 1`
  - `cgUnlocked = "AllCgUnlocked!@#$!@#$"`，`cgUnlockedPath = "SaveData/sys/AllCgUnlocked.txx"`，`isCreateCgUnlocked = 1`
  - 即游戏自带“全CG已解锁”标记文件；把该文件写到 `StreamingAssets\SaveData\sys\AllCgUnlocked.txx`（内容精确为 `AllCgUnlocked!@#$!@#$`）即可；TestLicense 同理
  - 元数据中的相关方法：`CheckAllCgUnlocked`、`CheckTestLicense`、`GetSaveBasePath`、`ComputeAllCgBreakdown`、`UnlockedCg` 等
- 全CG存档：
  - 2DFan「修幹嘛？二手3C店的全CG存档」（21.50KB，2026-06-25）：`SaveData\PlayerSetting.ILoveJoloo0,1,2,3,999`、`SystemSetting.ILoveJoloo`（ES3 ZIP/AES-256 加密）
  - 已安装到游戏 `StreamingAssets\SaveData\`，并补 `sys\AllCgUnlocked.txx` / `sys\TestLicense.txx`；复制前原 SaveData 只有 steam_autocloud.vdf
  - 注意：2DFan 存档来自 2026-06-25；本机构建 2026-08-26（1.14a），若读档异常保留文件再排查；未启动验证
  - 导出副本：`<workspace>\ws2\ElectronicStore_全解锁存档\ElectronicsThriftStore_Data\StreamingAssets\SaveData\`
- 另：SteamAQ 的 31KB 包 `1.rar/2.7z/3.7z/4.rar` 是不同版本的存档；v4 只有 `Saves\GlobalSave.nson` + `Settings.json`，与当前本机空存档相同，不含玩家进度；v2 有 PlayerSetting 0-4/999
- 未启动游戏验证（用户要求本轮不启动）
