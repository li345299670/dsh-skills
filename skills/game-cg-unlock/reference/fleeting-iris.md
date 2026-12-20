# Fleeting Iris（RPG Maker VX Ace / RGSS3）项目档案

- 安装目录：`G:\SteamLibrary\steamapps\common\Fleeting Iris`
- 引擎：RPG Maker VX Ace（`Game.rgss3a`、`RGSS301.dll`、`Game.ini`）
- 存档目录：`Diary\`（`Save01.rvdata2`、`GlobalSave.rvdata2`、`Save Pictures\`）

## 官方中文无码补丁 v2.01（2026-12-19 已安装）

- 来源：`https://kaguragamespatch.com/KaguraGames/CN/patch/Fleeting%20Iris/Fleeting%20Iris%20CN%20Patch%20v2.01.zip`（说明页 `https://kagurafan.com/2023/05/05/一夏之花（包含最新dlc）/`，备用源 `kaguraserver.com` 同路径）
- 原始 zip 4,531,651,085 字节；内含 Setup Factory 分包安装器 `Fleeting Iris CN Patch v2.01.exe` / `.2` / `.3`（运行 exe 即可，要求管理员权限）
- 安装后：`Game.ini` 标题变为 `阿兰萨编年史：一夏之花+ V2.01`；`Game.rgss3a` 变为 205,619,672 字节（2023-05-02）；`Graphics` 约 4.06 GB / 19,807 文件，`Audio` 约 0.58 GB / 620 文件，游戏目录总计约 5.2 GB
- 补丁安装前整个游戏目录已备份到 `<workspace>\life1\backup\FleetingIris_pre_patch`（约 1.0 GB）；补丁 zip 与解包在工作区 `downloads\`、`patch_extracted\`

## 画廊解锁（v2.01 后）

- 画廊脚本：`Data\Scripts.rvdata2` 中编号 186 的 `BlackMage Gallery Add-On 1.6`（新版只剩这一份 BlackMage 画廊脚本）
- 画廊配置：`MOG_PICTURE_GALLERY::GALLERY_LIST`（22 个画廊）与 `TEXT_AND_HINT` 共 311 条目；`pic[6]` 为解锁开关号
- 解锁逻辑：`Scene_Picture_Gallery#setup` → `black_auto_enable` → `$game_system.gallery[name][i+1] = $game_switches[pic[6]]`
- 全局开关：新版 `SWITCHES_TO_SAVE = [272,482,483,501..800]`，存档 `GlobalSave.rvdata2` 的 `@var`、`@switch` 数组已扩展为 801 长
- 解锁开关：258 个，范围 502–766（缺 501,510,539,552,574,640,655,686）；另外 Office 第 8 项为空占位无开关，可忽略
- 修改方式：重建 Ruby Marshal 数据（`@var` 与 `@switch` 各 801 元素，开关索引置 true='T'），保留旧有 true 开关；备份 `Diary\GlobalSave.rvdata2.bak-before-patch-cg-unlock`
- 辅助脚本（工作区 `<workspace>\life1`）：`rgss3a_extract.py`、`extract_scripts.py`、`rvdata_dump.py`、`parse_gallery.py`、`analyze_patch186.py`、`patch_globalsave_v2.py`、`parallel_download.py`

## 旧版本（补丁前）

- 生效脚本为 `192 BlackMage Gallery Add-On 1.5`；23 个画廊、215 张图；183 个开关（502–689）
- 旧 `SWITCHES_TO_SAVE = [482,483,501..720]`，@switch 数组长 721
- 补丁前修改备份：`Diary\GlobalSave.rvdata2.bak-before-cg-unlock`

## 画廊入口与全解锁存档

- 画廊房间为 Map405「菖蒲的内心世界」；入口在 Map064「自宅一楼」事件 43「CG ROOM」（楼下墙上的时钟），第 0 页条件为 **本地存档开关 84 = ON**，然后传送到 Map405 (15,20)
- Map405 的 22 个分类事件（Robert/Family/…/End/Roam）第 0 页用 `sArray` 的任一开关为 ON 来设置自开关 A 并打开对应 gallery；`TRUE ENDING/ENDINGS/FREE ROAM` 会自动把 208/209/253 开关置 ON
- 二周目在自宅浴室与「神乐巫女」对话也可直接解锁全部 CG
- 全解锁存档组成：`GlobalSave.rvdata2`（`@switch` 801 长，260 个 true，含全部 258 个新版画廊开关）+ `Save01.rvdata2`/`Save02.rvdata2`（开关 84 = true）
- 存档备份：`GlobalSave.rvdata2.bak-before-cg-unlock`、`GlobalSave.rvdata2.bak-before-patch-cg-unlock`、`Save01/Save02.rvdata2.bak-before-cg-room`
- 导出副本：`<workspace>\life1\FleetingIris_全解锁存档\`（GlobalSave + Save01 + Save02）

## 网上进度存档调研（2026-12-19）

- `savegame.info` / SteamAQ 的 100% 存档包（MediaFire 镜像，5 MB，已下载到 `downloads\FleetingIris_save_steamaq.rar` 并解包到 `downloads\steamaq_save\`）：内含 10 个 2020 年存档（Clarke/Hospital/Kinky Kittens/Melvin 等路线，3 小时+进度），但存档版本是 **v0.97.2**。
- 兼容性检查：老存档的 `Game_System` 缺少新版 ivar `@picture_screen_z`、`@fast_travel_index`、`@saved_song`；开关数组长 701（新版 801）、变量数组长 702；`@gallery` 缺 `End` 键。直接用于 v2.01 有崩溃风险，**未安装**。
- 需要的是同版本的 `Diary Backup` 存档（v1.08+ 完整发布包自带）；中文 v2.02 完整包（如百度/UC 网盘 4.5GB）也自带全 CG 存档，但未单独下载。PixelDrain 有 `Fleeting_Iris_v1.18.7z`（3.33GB，2024-04-19），可能含 Diary Backup，下载速度约 2 MB/s，未完成下载。
- 当前游戏内 Save01–04 是用户自己的低进度存档（2–6 分钟），没有安装网上旧存档。

## 验证

- 补丁安装后：文件大小/标题/版本已核对；GlobalSave 回读解析确认 801 长、260 个 true（含全部 258 个新版画廊开关，最大索引 766）
- 未启动游戏做实机 UI 验证
