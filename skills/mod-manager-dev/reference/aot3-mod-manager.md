# AOT3 MOD 管理器（《进击的巨人3》/ Attack on Titan 3 - A.O.T. 3）

> 项目档案（事实记录，2026-12-20）。通用判据已写回 `mod-manager-dev/SKILL.md` §4、§7。

## 交付与位置

- 源码/工作目录：`<workspace>\ws2\aot3-mod-manager`（`app.py`、`aot3mm/{core,server,catalog}.py`、`web/`、`tests/selftest.py`、`tools/fetch_previews.py`、`mod_zips/`、`dist/AOT3ModManager.exe`、`README.md`）
- 安装：`%LOCALAPPDATA%\Programs\AOT3ModManager\AOT3ModManager.exe`（v1.2.0，PyInstaller `--onefile --windowed`，约 15.7 MB，含 WebView2 互操作 DLL + `web/previews`）；快捷方式：桌面 + 开始菜单「AOT3 MOD 管理器」；`启动AOT3MOD管理器.bat` 兜底用 `python app.py`
- 数据目录：`%LOCALAPPDATA%\AOT3ModManager`
  - `config.json`（game_dir）、`state.json`（`deployed`/`backups`/`created_dirs`/`filemods_managed`/`last_reconcile`）
  - `library\<mod_id>\mod.json + payload\`、`backups\`、`logs\manager.log`、`tmp_uploads\`
- 运行：`python app.py`（pywebview 窗口，失败回退默认浏览器）；`python app.py --no-window --port N`；`--readonly`；`--data-dir` / `--game-dir`；环境变量 `AOT3MM_GAME_DIR` / `AOT3MM_DATA` / `AOT3MM_READONLY`
- 技术栈：Python 3.13 纯标准库（`ThreadingHTTPServer`）+ 原生 HTML/CSS/JS 前端（无 npm/CDN）+ pywebview（edgechromium 窗口）+ PyInstaller onefile windowed
- 自测：`python tests\selftest.py` —— 在 `_selftest` 沙箱（假 AOT3.exe + data0.arc + appmanifest）用真实 13 个 ZIP 跑全流程，**125 项通过 / 0 失败**（截至 2026-12-20，v1.2.0）
- 重新打包：`python build_exe.py`（读 `web/`、`assets/`；hidden imports `aot3mm.*`、`webview`、`webview.platforms.edgechromium`、`clr`、`clr_loader`、`bottle`）

## 游戏与版本

- 《Attack on Titan 3 / A.O.T. 3》，KOEI TECMO，Steam **AppID 2916700**，2026-12-09 发售
- 本机目录：`D:\Program Files (x86)\Steam\steamapps\common\AOT3`；`appmanifest_2916700.acf` **buildid 26917873**；`AOT3.exe` PE `TimeDateStamp 0x6B06AA53` / `SizeOfImage 0x0435C000`（与 Outfit Framework 0.5.0 期望的构建一致）；版本 1.0.0.0
- 无 Steam 创意工坊。MOD 来源：Nexus Mods（`nexusmods.com/attackontitan3`，编号即 `mods/<id>`）、3DM 论坛、GitHub（作者源码）
- 已装 DLC：4766830（Character Customization: Wings of Freedom Hoodie）→ Combat Uniform 用 Deluxe 版
- 游戏进程 `AOT3.exe` 运行时管理器拒绝写入（`tasklist` 检查）

## 13 个内置推荐 MOD（catalog.py）与落位

落位依据 Mod Loader 自带文档 `plugins\AOT3 Mod Loader.md` 与各 mod README。

| key | Nexus | 版本 | 部署位置 | 依赖 | 备注 |
|---|---|---|---|---|---|
| `mod_loader` | 13 | 1.0.26 | zip 原样到根目录：`dinput8.dll` + `plugins\{aot3_hook,aot3_launcher}.dll` + `aot3mods\{mods,runtime,downloads}`（3249 文件） | — | 基座；卸载=删 `dinput8.dll`、`plugins\aot3_*.dll`、`aot3mods`；`--disable-modloader` 可临时跳过 |
| `no_intro` | 4 | latest | `scripts\AOT3-No-Intro.asi` + `.ini` | mod_loader | **跳过 zip 自带 `version.dll`**（ASI 双加载） |
| `stutter_reduction` | 17 | 1.0 | `plugins\dinput8.dll`（154,112 字节原版） | mod_loader | 必须交 Mod Loader 作 PatchProxy early 运行并调用其补丁入口；**不能放根目录**（会顶掉 Loader），也不能放 `plugins\dinput8\`（late，needs-early） |
| `titan_shift` | 24 | 1.1.4 | 可选 `.asi` 版：`plugins\TitanShift.asi` + `TitanShift\`（README、pace.bin） | mod_loader | 文件 tab 里有两个文件：主文件 standalone（dinput8.dll），**可选文件 188 才是 for Mod Loader - .asi**；F10 变身/F11 选形态；任务中生效 |
| `survey_squad` | 60 | 0.9.0 beta | `plugins\SurveySquad.dll` + `plugins\SurveySquad.ini` | mod_loader | 文件 tab 第一项是 standalone（dinput8.dll）；**`version_history=175` 才是 Mod Loader 版**；F8 菜单；面向 build 26917873 |
| `first_person` | 64 | 1.0 | 根目录 `AoT3FirstPerson.asi` + `.ini` | mod_loader | Ctrl+F9 开关/FOV；根目录 .asi 由 Mod Loader 加载 |
| `outfit_framework` | 80 | 0.5.0（Mod Loader 版） | 原样：`plugins\outfit_framework.dll` + `aot3mods\mods\outfit-framework\*` + `aot3mods\downloads\outfit-framework\*` | mod_loader | 首次启动(Steam)后由 helper 用约 55 秒构建 **33 个文件**到 `aot3mods\files\Outfit Framework A` 并把 `Outfit Framework A : 1` 追加进 `filemods.txt`；**重启一次**游戏才挂载；最多 4 个服装位；`aot3mods\mods\outfit-framework\outfit_framework_build.log` 看构建 |
| `outfit_pack_marleyan` | 80 可选 | 1.0.0 | `aot3mods\outfits\{marleyan-uniform,marleyan-formal-uniform}\*` | outfit_framework | 马莱军装/礼装 |
| `outfit_pack_paradis` | 80 可选 | 1.0.0 | `aot3mods\outfits\{formal-uniform,alliance-outfit,yeagerist-uniform}\*` | outfit_framework | 调查兵团礼装/联军/耶格尔派 |
| `combat_uniform` | 26 | 1.0 Deluxe ASI | `plugins\CombatUniformUnlock.asi` | mod_loader | Deluxe 版给带 Character Customization DLC 的玩家；**卸载前先在游戏里换回标准侦察兵团制服并保存** |
| `combat_cloak` | 69 | 1.1.2 | 根目录 `xinput1_4.dll`（独立版） | — | 注意：下载名 `10_..._ModLoader.zip` 内容其实是 standalone（xinput1_4.dll）；Mod Loader 版是 `plugins\cloak_toggle.dll`（F9 菜单需 Menu Creation，可选），热键 Ctrl+Shift+C |
| `anime_names` | 16 | latest | 文件 MOD：`aot3mods\files\Anime Names\asset\{archive\data4.arc,archive\z_AnimeNames.arc,fdata\release\enUS\0xd4e2f726.fdata,fdata\release\root.SLE_Texture.enUS.lang}` | mod_loader | `filemods.txt` 写 `Anime Names : 1` |
| `auto_just_dodge` | 51 | latest | `plugins\dinput8\Auto Just-Dodge\dinput8.dll` | mod_loader | 其他 mod 的 dinput8 代理，默认 late；F5 菜单；作者未充分验证 |

**未纳入**：VRAM Pool Fix（84，8G 显存用，作者要求不要与 Stutter 叠加，Nexus 文件被隔离→GitHub FalcoNefasto/aot3-vram-pool-fix）；Sawano OST 61（3.6GB）/ Anime OST 79（17.5GB）；AI Companions 15（要 Gemini key + Menu Creation 14，0.1.9）；Playable Eren 83 / Levi 72（独立 exe 安装器，直接改游戏资源、不走 Mod Loader）；Survey Squad standalone；3DM 的 18 款整合包仅作线索。

## 代码结构

- **catalog.py**：`CATALOG`（key/name/version/author/category/nexus_id/summary/notes/requires/priority/filemod/match_any/match_names/match_single/recipe/previews）+ `PREVIEWS` + `CATALOG_BY_KEY`
- **core.py** `Manager`
  - `import_zip(zip_path|data|filename)`：安全解压到 `library/<id>/payload`（拒 `..`/盘符，≤40000 文件/8GB）；`detect_catalog_entry` 按签名匹配，否则 `generic_catalog_entry`（plugins/aot3mods/scripts → as_is + requires mod_loader；全 asset/ → 文件 MOD；仅 dinput8.dll → `plugins\dinput8\<zip名>\dinput8.dll`；否则拒绝）；`build_files_from_recipe`（ops：`as_is{skip}` / `file{src,dst,optional}` / `prefix{src,dst,optional}`）；写 `mod.json` 含 `files:[{src,dst}]` 安装清单
  - `set_enabled`：启用时检查 requires 全启用；停用时检查没有已启用依赖方；通过则写 `enabled` + `reconcile()`
  - `set_priority(delta|priority)`：范围 -10000..10000；已启用则 reconcile
  - `reconcile()`：写权限/游戏运行检查 → 依赖复检 → 期望集（按 priority,id 升序，后者覆盖同目标）→ 删除不再需要（恢复 backups）→ 拷贝（源大小未变且同一 mod 相同时跳过）→ `_write_filemods()` → `_cleanup_created_dirs()` → 存 state。**只删除自己 deployed 的目标；只清理 created_dirs 里的空目录**；覆盖 stock 文件前先备份到 `backups\<sha1(key)>.bak`
  - `_write_filemods(mods)`：解析现有 `aot3mods\files\filemods.txt`，删除 `managed_now ∪ state.filemods_managed` 的行，保留其它行（如 `Outfit Framework A : 1`），在末尾按 (priority,id) 追加已启用文件 MOD 的 `Name : 1`；无条目时删文件并尝试删空目录
  - `restore_all()`（全部停用+回滚）、`enable_all()`（拓扑顺序逐项判定，skipped 列表，最后 reconcile）、`disable_all()`、`auto_sort()`（`_topo_order`：依赖优先 + 内置 priority/当前 priority/id；重排成 10,20,…）
  - `deep_verify()` 逐字节核对 deployed；`launch_game()`（Steam 运行中→`steam://rungameid/2916700`，否则 Popen exe）；`set_game_dir`；`open_target`
  - `_public_mod` 输出含 `previews`（来自 catalog.PREVIEWS 或 mod.json previews）/`status_kind`（enabled/disabled/drift/error）/`conflicts`/`missing_deps`/`dependents`/`targets_sample`
  - `state_snapshot`：game（dir/found/running/build）、mods 汇总、loader 状态、conflicts、issues（未找到/运行中/只读/依赖缺失/漂移/冲突）
- **server.py**：`GET /api/state|mods|catalog|log?since=|verify|health`；`POST /api/import`（JSON `{path}`/`{filename,data(base64)}`，或 `?filename=` + 原始二进制）、`/api/mod/dir`、`/api/mods/<id>/toggle`、`/api/mods/<id>/priority`、`/api/restore`、`/api/all/enable`、`/api/all/disable`、`/api/sort`、`/api/game/launch`、`/api/open`、`/api/verify`；`DELETE /api/mods/<id>`；静态 web + `/previews/*.jpg`。错误统一 `{ok:false,error}`（ModError→409）
- **前端 web/**：`index.html` / `style.css` / `app.js`
  - 视图：默认「列表」= 120×68 缩略图紧凑行（1264×805 视口可见 7 条；隐藏日志/高窗口更多）；「网格」= `repeat(auto-fill,minmax(225px,1fr))` 三列卡片（大缩略图）；切换按钮 `.seg-btn`（aria-label/aria-pressed，选中白底+阴影，按下 scale(.9)，WAAPI 淡入缩放 200ms），localStorage `aot3mm.view`
  - 预览图灯箱：`#lightbox`，FLIP 从缩略图放大（scale=thumbW/bigW + 中心位移，300ms cubic-bezier(.2,.8,.25,1)，关闭 240ms ease-in）、左右循环、页码 n/N、下载原图、SVG 图标按钮、Esc/←→、点遮罩关、焦点归还、body.lb-open 锁滚动
  - 日志可隐藏（`#btnLogMenu` / `#btnLogHide`，localStorage `aot3mm.logHidden`，`.layout.no-log` 单列）；批量按钮 `#btnEnableAll/#btnDisableAll/#btnAutoSort` 在统计条右侧，结果 toast（缺依赖弹窗）；`.mod-row` 三列 grid（缩略图/正文/右侧开关+操作），`[hidden]{display:none !important}` 置顶
- **预览图**：`web/previews/<key>_<n>.jpg` 共 32 张（960px 宽 JPEG，约 2.4MB，来自各 MOD 的 Nexus 图库静态 CDN：`https://staticdelivery.nexusmods.com/mods/11367/images/<modid>/<file>`）；`tools/fetch_previews.py` 存 URL 表可重抓（urllib + Pillow）；catalog `PREVIEWS` 分配：outfit_framework 用 Formal 图，marleyan 包用 3 张马莱图，paradis 包用 Alliance/Yeagerist 图

## 实测结果（2026-12-20，真实目录）

- 导入 13 个 MOD、全部启用：部署 **3295 个文件**；`deep_verify` 3295/3295 一致
- 启停 Stutter：off → `plugins\dinput8.dll` 消失且 Mod Loader 仍在；on → 恢复
- 经 Steam 启动 `steam://rungameid/2916700`：`aot3_modloader.log` → `plugins done: 10 loaded, 0 failed`，`aot3_modloader.status.json` phase `done`；`patch proxy: plugins\dinput8.dll (Stutter Reduction 1.0) gate said yes, patch applied to the game`（effect patched）；AOT3 Hook `build_match: true`、4/4 后台补丁；FirstPerson `first person hook ok`/`hide head hook ok`/`hide body hook ok`；TitanShift `game version is right`；CombatUnlock `ACTIVE: Combat Uniform ID 1 unlocked`；Cloak `patched: the combat cloak is HIDDEN`；Anime Names 挂载 `~ml_001_anime_names_data4.arc`(2 条目) + `~ml_002_anime_names_z_animenames.arc`(428 条目)；Outfit Framework 首启 `built 33 files into Outfit Framework A in 54.7 s`，`filemods.txt` 追加 `Outfit Framework A : 1`，二次启动 `Outfit Framework A — on` + `the game reads asset\fdata\release\0x05d9c4b3.fdata from Outfit Framework A`
- 直接 `Popen(AOT3.exe)` → 进程在 Mod Loader early 阶段后退出、无事件日志错误（Steam 转交）；改进 `launch_game` 走 steam 协议后正常
- v1.2.0 批量：一键禁用（13→0，files_deployed 0；托管文件全移除，`aot3mods\files\Outfit Framework A` 与 `filemods.txt` 中框架行保留）→ 一键启用（0→13，3295 文件，verify ok）→ 一键排序（优先级 10..130：mod_loader 10 / no_intro 20 / stutter 30 / titan_shift 40 / survey_squad 50 / first_person 60 / outfit_framework 70 / marleyan 80 / paradis 90 / combat_uniform 100 / combat_cloak 110 / anime_names 120 / auto_just_dodge 130）
- 打包 exe 以 `--no-window --port` 跑 HTTP 验证版本号、`/previews/*.jpg` 200、批量端点；GUI（WebView2）窗口标题「AOT3 MOD 管理器」；GUI 自己监听随机端口可 `GET /api/state` 验证（v1.2.0 实测 13 启用 / 3295 文件 / 无 issues）
- 桌面截图受 WCU 隐私幕布影响（`WCU_PRIVACY_CURTAIN_ACTIVE`）时，UI 视觉验证用 ego 浏览器开同端口页面或 exe `--no-window` 的 HTTP 校验

## 坑位清单

- Nexus 文件页无 `Manual download` 按钮时仍可下载：从 `version_history=<file_id>` 链接取 file_id，访问 `?tab=files&file_id=<id>` → Slow download（坐标，iframe 内）→ `Start download manually` → `browser_download`
- 10 号 zip 名含 ModLoader 但内容是 standalone；Survey Squad 文件 175=Mod Loader 版、180=standalone；TitanShift 188=Mod Loader .asi；Outfit Framework Mod Loader 版 file_id=390
- 文件 `hidden` 属性被 `.drop-overlay{display:flex}` 压过 → 样式顶部 `[hidden]{display:none !important}`
- `_write_filemods` 清空时注意删 `filemods.txt` 与空目录，否则"一键还原"留残；但不得删框架自己写的行
- ZIP/文件安全：`norm_rel` 拒 `..`/盘符；解压逐条校验 commonpath；`created_dirs` 只记本管理器创建的目录
- 重新打包后必须覆盖安装并比对 SHA-256；运行中的旧 exe 会锁文件，先 `Stop-Process`
- 自测默认 ZIP 目录：`mod_zips/`（工作区根目录已迁走，selftest 的 ZIP_DIR 已改为优先 `<ROOT>/mod_zips`）

## 收尾清理记录（2026-12-20，按用户要求“下载的文件记得删掉”）

- **删除**：`%USERPROFILE%\Downloads` 当日 Nexus 下载的 13 个 MOD ZIP（约 67 MB，含未用上的 Survey Squad standalone）；项目 `mod_zips\` 整个目录（14 个 ZIP：13 个在用 + 1 个未用 standalone，67.2 MB）；`%TEMP%\ego-browser-shot-*.png` 当日验证截图 11 张与临时脚本。
- **保留未动**：`%LOCALAPPDATA%\AOT3ModManager\library`（13 个 MOD payload）、`state.json`（备份数 0）、游戏目录现有部署（loader dll + hook + 其余已部署文件）、`web\previews` 32 张、源码、`dist\AOT3ModManager.exe`。
- **清理前后状态一致**（只读核对 `state.json`，不启动管理器）：`library_mods=13`、`enabled=2`、`deployed=3250`；游戏目录 `dinput8.dll`/`plugins\aot3_hook.dll` 仍在（用户此前自行停用了部分 MOD，清理不改状态）。
- **文档同步**：`README.md` 与 `%LOCALAPPDATA%\Programs\AOT3ModManager\README.md` 在“自测”前加说明——ZIP 原包已删，重跑 `tests\selftest.py` 需重新下载 13 个 ZIP 进 `mod_zips/`（或设 `AOT3MM_ZIP_DIR`）；目录结构行改为“125 项；需自备 mod_zips/ 下的 13 个 ZIP”。
- **验证**：Downloads 今日 zip=0、无 `.crdownload`、项目内 `.zip`=0、`mod_zips` 不存在、今日临时截图=0。
