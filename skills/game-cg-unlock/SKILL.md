---
name: game-cg-unlock
description: "解锁单机游戏的 CG / 画廊 / 回想 / 图库并导出全解锁存档：覆盖 Unity（存档/option 的 boolFlags、场景资源反查 flag、IL 扫解锁判定）、RPG Maker VX Ace（rgss3a 脚本提取、rvdata2 存档/GlobalSave 开关）、RPG Maker MV/NW.js（.rpgsave LZString 编码、www/save 目录、全回想存档）与 Utage ADV 引擎（system 存档解密、GallerySaveData 场景/CG 标签）；交付时把持久化文件+进度存档打包成可直接复制的全解锁存档。触发词：解锁全CG、解锁游戏CG、全CG存档、画廊解锁、回想解锁、CG unlock、save editor。适用于本地单机游戏；不涉及联机、内购或绕过付费。含通用判定步骤、验证方法与项目档案（reference/）。"
---

# 解锁游戏 CG（通用）

**分类**：游戏工具 / 本地存档与持久化数据修改。**不适用**：在线游戏、内购/付费内容绕过、需要服务器校验的实时服务游戏。仅处理用户本机已安装的单机游戏。

## 1. 判定 / 验证

先确定解锁状态存在哪里，再动手：

```powershell
# 1) Unity 常见持久化目录（公司名/产品名可在 app.info 或 exe 属性里找）
Get-ChildItem "$env:USERPROFILE\AppData\LocalLow" -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 10

# 2) 常见解锁字段
Select-String -Path "$env:USERPROFILE\AppData\LocalLow\<Company>\<Product>\*" -Pattern 'unlock|boolFlags|gallery|collection|isPlayscriptFinish' -ErrorAction SilentlyContinue
```

- Unity Mono：核心逻辑在 `*_Data\Managed\*.dll`（如 `MainAssemble.dll`），可用游戏自带的 `Unity.Burst.Cecil.dll` 在 PowerShell 里加载并扫 IL；不必先装 SDK / ilspycmd。
- 解锁判定通常是 `IsLock = !IsFlagOpen(flag)` 或 `if (flag) unlocked`；先在 IL 里搜 `IsLock`、`IsFlagOpen`、`SetFlag`、`UnlockGallery` 定位。
- flag 列表优先从场景/资源序列化数据里提取（例如 `level0` 中成对出现的 `(flag, galleryId)` 字符串），再与代码里的 `SetFlag` / `Unlock*` 字符串常量交叉验证，防止漏项。
- 修改后必须能回读校验：JSON 解析通过、目标字段数量正确。
- RPG Maker VX Ace：游戏根目录 `Game.rgss3a` 是 RGSSAD v3 归档（头 `52 47 53 53 41 44 00 03`）。读法：offset 8 读 u32 `rawkey`，`key = rawkey*9+3`；条目依次读 offset/size/filekey/namelen 并与 `key` 异或，文件名每字节与 `key` 小端字节循环异或；读到 offset==0 结束。文件数据用 filekey（u32 小端）循环异或，每 4 字节 `temp = temp*7+3`。
- 解出 `Data\Scripts.rvdata2` 后：它是 Ruby Marshal 数组，每项 `[magic, name, zlib压缩的 Ruby 源码]`，逐个 `zlib.decompress` 即可读源码。`.rvdata2` 存档本身是 Ruby Marshal 4.8（头 `04 08`）：`true='T'(0x54)`、`false='F'(0x46)`、`nil='0'(0x30)`、符号 `:name`、对象 `o:sym` + ivar 数 + `@ivar` 对。
- RPG Maker 画廊（BlackMage / MOG Picture Gallery）：`MOG_PICTURE_GALLERY::TEXT_AND_HINT[gallery][pic][6]` 是解锁开关号；打开画廊时 `black_auto_enable` 用 `$game_switches[pic[6]]` 刷新 `$game_system.gallery`。`GlobalSave.rvdata2` 的 `@switch[i]` 存全局开关（编号即索引），把这些索引的字节改成 0x54 即可跨存档解锁。
- Utage ADV 引擎（Unity 内嵌的视觉小说引擎）：系统存档在 `%USERPROFILE%\AppData\LocalLow\<Company>\<Product>\Utage\Save\system`。编码 = XOR + 自研 LZSS：`FileIOManager.cryptKey`（默认 `InputOriginalKey`，可在 level0 的 FileIOManager MonoBehaviour 里确认）做逐字节 XOR（字节为 0 或等于 key 字节时跳过），再解压（头 4 字节为输出长度；`b & 0x80` 为回溯：长度 `(b&0xf)+3`、偏移 `((b&0x70)<<4 | next)+1`；否则为字面量：`b+1` 字节）。解压后为 `Syst` + version + 条目列表（名字用 7-bit 长度前缀，随后 4 字节大小 + 数据）。画廊在名为 `AdvGallerySaveData` 的条目里：int 版本、int 场景标签数、字符串列表、int CG 标签数、字符串列表。`CheckSceneLabels/CheckCgLabel` 只做 `List.Contains`，所以把全部场景标签写进 `eventSceneLabels`（以及 `eventCGLabels`）即可解锁。场景标签可从 `sharedassets0.assets` 里的 `AdvImportBook` MonoBehaviour 原始数据中提取（格式为 `*Label` 的字符串），或从 `AdvChapterData` 的 `SceneGallery` 设置表提取（列 `ScenarioLabel`）。
- 重编码 Utage system 存档时可用“全字面量块”压缩（每块首字节 = 块长-1，后跟最多 128 字节原文）再套 XOR，仍可被游戏正常解压；写完用解码函数回环校验。
- RPG Maker MV（NW.js）：存档是 `LZString.compressToBase64(JsonEx.stringify(data))` 的 `*.rpgsave`；存档目录通常是游戏根下的 `save/` 或 `www/save/`（`StorageManager.localFileDirectoryPath()` = `process.mainModule` 所在目录 + `save/`，以实际存在 `config.rpgsave` 的目录为准）。MV 1.6 的 JsonEx 用 `{'@c':id,'@a':[...]}` 表示数组/对象引用，读 `_data['@a']`/`switches['@a']` 才是实际内容。许多 repack 自带 `全回想存档\<游戏名> save\` 文件夹（含 `file1/file2/global/config/common/achievements/AnotherNewGameMk2.rpgsave`），直接复制到存档目录即可得到有进度的全回想存档；`common.rpgsave`（UTA_CommonSave）保存全局场景开关。
- 补丁判断：先确认“需不需要打”再动手——把官方补丁安装器解包（Setup Factory 9 可用 `sfextract`），补丁内文件与游戏内文件逐个 SHA256 比对；全部一致 = 已打，不要重打。不要只看标题里的版本号（补丁版本和游戏显示版本可能不同）；Setup Factory 8 安装器的 `sfextract` 解析器可能出错。安装器在游戏运行中常会失败（例如退出码 5），打补丁前先确认游戏已关闭。
- RPG Maker MV 的回想房间：可由 `AnotherNewGame` 插件在标题菜单添加（名称如“回想房间/回想部屋”），显示开关在 `www\save\AnotherNewGame.rpgsave`（`{"visible":true,"enable":true,"newGameHidden":false}`）；回想条目的解锁条件写在目标地图事件页的 `conditions.switch1Valid/switch2Valid`，这些开关多由 `UTA_CommonSave` 存入 `common.rpgsave` 的 `gameSwitches`，读档/新游戏时自动应用。提取目标地图所有页条件用到的开关号并写入 common 即全回想。
- Electron 自制引擎（如 SPITE）：先解包 `resources\app.asar`（`npx @electron/asar extract`）看主进程 `dist-electron` 的存档服务；用户数据常在 `%APPDATA%\<公司>\<游戏>\saves` 或 `%APPDATA%\<游戏>`。画廊解锁常由渲染器的 profile/本地存储控制：搜 `gallery_unlocked_scenes`、`gallery_unlock_all_override`、`at0`、`unlock` 等符号，用 profile.cfg（JSON）写入全部场景 id；不要把“浏览器缓存目录”误当存档。
- Electron+Cocos2d-JS（如 Village Rhapsody）：游戏代码在 `resources\app\game\assets\main\index.*.js`，存档可能在游戏目录 `data\villagedb_<Steam账号ID>.qt`；文件名 ID 来自主进程 `greenworks.getUserId`，等于 SteamID64 - 76561197960265728（accountID），不是当前登录用户名。存 `AppData\Roaming\<electron userData>` 的 localStorage 镜像；删掉用户目录后游戏会回退读取 qt。装全 CG 存档时按本机 accountID 改名，JSON 内可查 `unlockCgList`。
- Unity IL2CPP 游戏：`GameAssembly.dll` + `il2cpp_data\Metadata\global-metadata.dat` 可用字符串检索发现存档/解锁文件名（如 `SaveData/sys/AllCgUnlocked.txx`、`CheckAllCgUnlocked`）；Addressables 的 `config_assets_*.bundle` 里常有 `GameVersionConfig` MonoBehaviour，可用 UnityPy 直接读出 `devLicense/cgUnlocked/cgUnlockedPath/isCreateCgUnlocked` 等字段，写对应标记文件即可全解锁。Naninovel 项目的 `GlobalSave.nson` 只是全局设置，不是画廊解锁数据。
- Unity PlayerPrefs 注册表：画廊解锁也可能在 `HKCU\Software\<Company>\<Product>`（不是 LocalLow）；值名 `<key>_h<hash>`，hash 为 djb2-xor（`h=5381; h=(h*33)^ord(c)`，ASCII 键已验证）。非 ASCII 键会因系统代码页变成乱码（CP936/CP950 各一套），同一逻辑键在不同 locale 的 .reg 里 hash 相同但前缀不同；**优先用同 locale 的现成 .reg**，不要拿别的代码页的 .reg 或按显示名硬改。V-Lover 的 25 个 CG 全在注册表，`Saves\save*.save` 只是进度。
- 存档来源下载：MEGA API 在本机代理下返回 -2 时，可用无头 Chrome + CDP 打开文件页，点 `.dl-header .actions button[data-simpletip="下载"]`，用 `Browser.setDownloadBehavior` 接收文件；Baidu 分享可用 `share/init`→`share/list` 列文件，但匿名 `api/sharedownload` 的 dlink 可能 `dstime=now-1h`/`expires=1h` 立即 403（31360/31362，需登录或换源），不要把“列出文件”当成下载成功。

## 2. 做法

1. **找持久化位置**：Unity 游戏优先看 `AppData\LocalLow\<Company>\<Product>\` 下的 `option.txt` / settings JSON；存档可能在 `Story\save_*.txt` 或 `saveData`。CG 解锁经常在“公共持久化数据”里，而不是存档位。
2. **定位判定逻辑**：反编译或 Cecil 扫 IL，找到 `IsLock` 实际读取的字段（如 `PublicPersistentData.IsFlagOpen`）。
3. **提取全部 flag**：从场景/资源字符串解出 `(flag, galleryId)` 列表，与代码常量合并去重。
4. **备份 + 写回**：备份原文件（如 `option.txt.bak-before-cg-unlock`），把全部 flag 写成 `true`；保留其它字段和格式。
5. **验证**：优先启动游戏进入画廊/回想界面确认（先征得用户同意，避免打扰其存档）；若用户拒绝启动，则明确标注为“静态验证”（IL 代码路径 + JSON 校验），不要声称已实机确认。
6. **存档补丁兜底**：若解锁信息在存档，把存档里对应 flag 字典（如 `isPlayscriptFinish` / `isPlayscriptPlayable`）全部置真；改前备份，改后解析校验。
7. **检查入口条件**：画廊/回想屋可能有独立的入口开关或剧情条件（例如 RPG Maker 的 CG ROOM 事件要求本地存档开关 84 = ON），不只核对 gallery 自身开关；把入口条件也在进度存档里满足。
8. **产出全解锁存档（必交付）**：解锁完成后，除改好游戏目录里的文件，还要导出一份全解锁存档包到工作区独立目录 `<Game>_全解锁存档\`，说明覆盖到游戏的哪个目录（如 `Diary\` 或 `AppData\LocalLow\<Company>\<Product>\`）。

## 3. 全解锁存档包（必交付）

解锁 CG 的交付物 = **游戏内已生效的解锁** + **一份可直接复制的存档包**。存档也是经验的一部分，不能只留下“改 flag 的方法”。

- 包含全部被修改/依赖的持久化文件：Unity 的 `option.txt`（boolFlags）；RPG Maker 的 `GlobalSave.rvdata2`（全局开关）+ 满足入口条件的 `SaveXX.rvdata2`；Utage 的 `Utage\Save\system`。
- **优先“有进度的新存档”**：不要直接把用户当前的低进度存档当全解锁存档。新建一个存档槽，放入一份有剧情进度的存档——优先从网上找现成的 100% 通关/全 CG 存档（savegame.info、SteamAQ、F95zone、作者发布包里的 `Diary Backup` 等），或新建一份有进度的存档；用户原存档保持不动。
- **版本兼容检查**：网上存档先解析出 `version` / `@version_id`、`Game_System` 的关键 ivar、开关/变量数组长度，与当前游戏对比；旧版本存档若缺少新版本 ivar（如 `@picture_screen_z`、`@fast_travel_index`、`@saved_song`）或数组长度不足，不要直接安装，先找同版本存档或官方 `Diary Backup`。
- 安装为**新的存档槽**（如 `Save05.rvdata2`），不覆盖用户已有槽位；在导出包里保留原目录结构并附来源/版本/加载后进入方式。
- 保留原目录结构（如包内 `Diary\GlobalSave.rvdata2`、`Diary\Save02.rvdata2`），或在说明里写明每个文件复制到哪。
- 修改前的原文件保留为 `*.bak-before-*` 备份，但不要把备份混进“全解锁存档”交付目录。
- 导出到工作区独立目录（例：`<workspace>\life1\FleetingIris_全解锁存档\`），并在回复里给出路径与加载后的进入方式（例如“读 Save02 → 自宅一楼时钟 → 回想屋”）。
- 打包前验证：读档后所有画廊开关为 true、入口开关/变量也满足；导出文件与原文件字节一致。
- 改版/打补丁后要重打包：新版本可能扩展开关范围、增加存档字段或改变入口条件。

## 4. 反例

- 只改 `Story/save_*.txt`，但画廊/回想读的是 `option.txt` 的公共 `boolFlags`：看起来存档满了，画廊仍锁。
- 只看 `IsLock` 一处就收工，漏掉 Gallery 与 Memory 两套上下文列表：部分页面仍锁。
- 没有备份就改持久化文件；或修改后不解析校验，JSON 坏了游戏直接当“无配置”重写。
- 一上来递归列整个游戏目录（数千个对话文件）把输出淹没；应直接限定到 `Data\Managed`、`level0`、`AppData\LocalLow\<Company>`。
- 未经用户同意直接启动游戏做“验证”。
- RPG Maker：只改 `SaveXX.rvdata2` 的 `$game_switches`，但画廊实际读的是 `Diary/GlobalSave.rvdata2` 并在读档时用全局开关覆盖本地开关——必须改 GlobalSave（或两边都改）。
- 改 `.rvdata2` 时用文本编辑器/JSON 方式重写，破坏 Ruby Marshal 结构；应原位改单字节布尔值或写符合格式的编码器。
- 改 Unity 游戏的加密 JSON 存档（如 AES）却不看真正存放画廊标签的 Utage `system` 文件，白忙一场；先用 IL 追 `CheckSceneLabels/CheckCgLabel` 的数据来源。
- 改完 Utage system 后只做文件长度检查，不做“解码→再解析→计数”回环校验，容易因压缩/7-bit 字符串长度写错导致游戏判定文件损坏而重置。
- 只把 flag 改在游戏目录里、不导出全解锁存档包：用户换机/重开档/还原游戏后就没有现成的全解锁存档可用。
- 把用户当前的低进度存档直接打包当“全解锁存档”，不提供有进度的新存档。
- 用网上的老版本存档不核对版本就安装：存档缺新版本 ivar/数组长度不足，读档即崩。
- 只改 GlobalSave 的画廊开关，却没检查进入画廊房间的本地开关（如 84）：画廊内容全解锁了但入口事件不出现。
- 全解锁存档包只塞 GlobalSave 不塞进度存档：换一个存档继续玩时入口条件（如 CG ROOM）可能不满足。

## 5. 维护协议

- 触发：解锁 CG 任务完成后、发现新的持久化/解锁机制、或旧结论被推翻。
- 规则：新增游戏事实写进 `reference/<game>.md`；共通的定位/验证判据回写本文件；遵守 skillcraft-from-retro 的命名与防增殖规范。
- 项目档案：`reference/ntroffice.md`（Unity/NtrOffice 37 个 flag，全解锁状态在 option.txt）；`reference/fleeting-iris.md`（RPG Maker VX Ace/Fleeting Iris 的 v2.01 补丁、258 个开关、入口开关 84 与导出存档路径）；`reference/incubus.md`（Utage/Incubus 的 system 存档格式与 175 个标签）；`reference/my-special-summer-vacation-2.md`（RPG Maker MV/NW.js：www/save 与全回想存档安装）；`reference/scars-of-summer.md`（RPG Maker MV 的 Scars of Summer / After：回想房间 AnotherNewGame、common 开关解锁、补丁版本核对）；`reference/spite.md`（Electron/SPITE：app.asar、profile.cfg 的 gallery_unlocked_scenes 与 32 个场景 id）；`reference/my-summer-vacation.md`（大叔的暑假：AnotherNewGame 多条目、Map16 全开放 NPC、273 开关存档）；`reference/electronic-store.md`（Unity IL2CPP：AllCgUnlocked.txx 标记 + 2DFan ES3 存档）；`reference/v-lover.md`（Unity PlayerPrefs：HKCU 注册表 25 个 CG 键 + Saves 进度）；`reference/cosplayer-wife.md`（Unity Mono/Naninovel：SaveDatas\\SystemData.dat + 7 个进度档）；`reference/village-rhapsody.md`（Electron+Cocos：data\\villagedb_<Steam accountID>.qt 与 unlockCgList）；`reference/workplace-rhapsody.md`（Workplace Rhapsody：h_storage 双 .qt 存档、Baidu 匿名下载 31360 失败记录）。

## 6. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-12-19 | 初版：由 NtrOffice 全 CG 解锁复盘抽象为通用类型技能 |
| 2026-12-19 | 补充 RPG Maker VX Ace 路径：RGSSAD v3 解包、Ruby Marshal 解析、BlackMage 画廊开关与 GlobalSave 解锁；新增 reference/fleeting-iris.md |
| 2026-12-19 | 补充 Utage ADV 引擎路径：system 存档 XOR+LZSS 解码、AdvGallerySaveData 标签列表、从 AdvImportBook/AdvChapterData 提取场景标签；新增 reference/incubus.md |
| 2026-12-19 | reference/fleeting-iris.md 更新：官方中文无码补丁 v2.01 安装、新版 258 个画廊开关（502–766）与 GlobalSave 数组扩展至 801 |
| 2026-12-19 | 新增“全解锁存档包（必交付）”规则：解锁 CG 同时导出持久化文件+进度存档并检查画廊入口条件；补充只改 flag 不导出存档、漏查入口开关等反例 |
| 2026-12-19 | 全解锁存档升级规则：优先新建有进度的存档/网上找现成 100% 存档，装到新存档槽，安装前必须核对版本与存档结构（缺 ivar/数组长度不足不可直用） |
| 2026-12-19 | 补充 RPG Maker MV/NW.js 路径：`.rpgsave` 的 LZString 编码与 `@a` 数组结构、`www/save` 目录、repack 自带 `全回想存档` 文件夹；新增 reference/my-special-summer-vacation-2.md |
| 2026-12-20 | 补充补丁核对方法与 Scars of Summer / After 档案：AnotherNewGame 回想房间 + UTA_CommonSave 共享开关解锁；Scars 补丁逐文件哈希一致无需重打，After 用户确认已打；新增 reference/scars-of-summer.md |
| 2026-12-20 | 标题规范化：补充连续章节号 1–6（全技能自检脚本通过，内容不变） |
| 2026-12-20 | 补充 Electron 自制引擎路径：app.asar 解包、profile.cfg 的 gallery_unlocked_scenes、localStorage gallery_unlock_all_override；新增 reference/spite.md |
| 2026-12-20 | 补充 My Summer Vacation（大叔的暑假）：AnotherNewGame 多条目 map16、Map16 全开放 NPC 的开关区间、原版全開放存档安装（273/273 开关）；新增 reference/my-summer-vacation.md |
| 2026-12-20 | 补充 Unity IL2CPP 路径：metadata 字符串找 AllCgUnlocked.txx、UnityPy 读 GameVersionConfig、写 cgUnlocked 标记；新增 reference/electronic-store.md |
| 2026-12-20 | 补充 Unity PlayerPrefs 注册表路径（HKCU、`_h` hash、locale 乱码）；V-Lover 25 个 CG 键 + Thekuzuguy Saves；新增 reference/v-lover.md |
| 2026-12-20 | NtrOffice 补齐进度存档：option.txt 合并 v260728 与旧版 flag 共 41 个全 true，并装入 2DFan 35842 的 5 个 Story 存档；更新 reference/ntroffice.md |
| 2026-12-20 | 新增 Cosplayer 妻（Unity Mono/Naninovel）：SaveDatas SystemData.dat + SaveData_1..7，2DFan 40272 动态剧情全存档；新增 reference/cosplayer-wife.md |
| 2026-12-20 | 新增 Village Rhapsody（Electron+Cocos）：data\\villagedb_<Steam accountID>.qt，unlockCgList 20 项，按本机 accountID 361267991 改名安装；新增 reference/village-rhapsody.md |
| 2026-12-22 | 复盘本轮 7 款游戏：补 Workplace Rhapsody 失败档案（h_storage 空、Baidu dlink 31360）；SDK 下载渠道补 MEGA 无头 Chrome/Baidu 分享限制；去重 RPG Maker MV 重复条；reference 增至 12 个 |
