# VaM 管理器 / vambox 1.2.2 功能对等替代（项目档案）

> 项目事实档案，配合 `mod-manager-dev` 正文的「链接型资源库接管」「新库根白名单」「只读迁移外部管理器数据」使用。数据来自 2026-12-19 至 2026-12-20 的真实开发/验证会话。

## 1. 项目与交付

- 目标：解析 vambox 1.2.2（`E:\GAME\vrgms\vambox\vambox-win32-x64`）全部功能与交互，独立实现功能对等、免费的 VaM 管理工具；不复制其代码/资源、不绕过授权。
- 底座：MIT 开源的 VAM Library 0.1.4（保留 LICENSE/版权声明），源码 `<workspace>\life1\VaMManager`，发布备份在同一目录 `releases\`。
- 安装：`%LOCALAPPDATA%\Programs\VAMLibrary\vam-library.exe`（最终 30,722,560 字节，窗口标题「VaM 管理器（VAM Library 内核）」）+ 同目录 `vambox_import.exe`（10,361,739 字节）；桌面/开始菜单快捷方式「VaM 管理器（免费）」。Tauri identifier 仍为 `com.vamlibrary.app`，用户数据 `%APPDATA%\com.vamlibrary.app`（SQLite `vamlibrary.db`、`settings.json`）。
- 另有自研 BepInEx 插件管理器：`%LOCALAPPDATA%\Programs\VaMPluginManager`，源码 `<workspace>\life1\VaMPluginManager`；不是 vambox 功能，二者当前仍为两个独立程序。

## 2. 真实库布局与基线数字

- 真实资源库是 `E:\GAME\vrgms\virt-a-mate\AddonPackage2`（9,154 个包 / 487.7 GB / 6,223 个场景）。
- vambox 通过 `AddonPackages\link-packages` 暴露活动链接（2,838 条）；它是生成的**链接视图**，不是真库。扫描时必须跳过 `link-packages`/`link-folders`，否则重复计数；接入真实库后 SQLite：`packages=9,115`、`physical_packages=9,169（ok 9,130 / failed 39）`、`contents=549,481`、link-packages 物理行 0。
- `AddonPackage2` 下存在失效符号链接：扫描逐项容忍，metadata/WalkDir 单条 error 只告警跳过；扫描不完整时不做缺失清理，并清除跳过路径的旧物理索引行。
- 问题数：缺依赖 3,289、损坏 39、重复 0（vam-library 基线，未伪造修复结果）。

## 3. vambox 本地数据迁移（只读）

- 数据源：`%APPDATA%\vambox\IndexedDB\file__0.indexeddb.leveldb` + `.blob`；Chromium/Electron 的 IndexedDB 不能用 classic-level 直接打开（comparator idb_cmp1 vs leveldb.BytewiseComparator）。
- 实际做法：把 leveldb 与同名 `.blob` 复制到 `%TEMP%\vam-manager-vambox-snapshot`，用 `ccl_chromium_reader` 的 `WrappedIndexDB` 解析；同一业务 id 多条历史按最高 `ldb_seq_no` 取最新；不写回 vambox、不输出 `userToken`。
- 解析结果：`DemandDatabase` 7 个唯一按需启动方案；`CollectionDatabase` 6 个合集（2 个动态规则）、0 条目、0 注解、0 标签；`CommonDatabase` 5 个常用文件夹、1 个游戏根；`PackageDatabase.addonLibraryTable` 用于匹配。
- 方案映射：`ALL` 9152、`soy` 538、`xinxiu` 124、`收藏-仅场景` 2370、`收藏-所有` 2838 匹配 + 85 未匹配 + 340 预设文件未迁移（当前 active `Q9wm83tdTTbYH9VxbI8iC`）、`GiovniYA` 177、`SneakyOne` 287；用户 7 个原方案与 active 保持。
- 动态合集映射：vambox `dynamicRuleTable.ruleJson` 中 `field=rating` → 本工具 `rated4`（4 星及以上；S/A 级精选），`field=metaCreatedWithin` → `recent30`（最近 30 天；「最近发布」实测自动 139 包）；其它动态规则只保留名字按手动空合集导入。
- 实现形态：`tools\vambox_import.py` 用 PyInstaller `--onefile` 打成侧车 `vambox_import.exe`，Tauri 命令 `read_vambox_data` 从主程序同目录隐藏调用并接收 JSON stdout（用户机器无需 Python）；PyInstaller 构建 `--hidden-import zstd --hidden-import Brotli --hidden-import ccl_simplesnappy` 和 `--paths`（`py_pi`、`py_ccl`）。

## 4. vambox 布局按需启动（真实 E2E）

- 新命令：`apply_vambox_plan(db, vam_root, package_ids, include_dependencies)`、`restore_vambox_links(vam_root)`、`get_vambox_link_state(vam_root)`，文件 `src-tauri/src/commands/vambox_plan.rs`。
- 状态文件：`VAMBoxLibrary\vam-manager-plan-state.json`（version、active、backupDir、activeDir、entries：[packageId, source, target, linkType]）。
- 应用：要求 `AddonPackages` + `AddonPackage2`；`VaM.exe`/`vambox.exe` 运行中拒绝；解析方案包（可选递归依赖 `collect_plan_package_ids`），任一包找不到则直接失败、不触碰现有链接；首次把 `AddonPackages\link-packages` 整体重命名为 `AddonPackages\_vambox_link-packages-backup-<epoch_ms>`；清空重建 `AddonPackages\_vam_manager_active`，每个包优先 `hard_link`，失败退回 symlink；再次应用只重建活动目录，保留首次备份；不自动启动 VaM（UI 提示点左下角「开始游戏」）。
- 还原：若 `link-packages` 已存在且备份仍在则拒绝覆盖不改；否则删除活动目录、把备份重命名回 `link-packages`、删除状态文件；路径必须位于 `AddonPackages` 内且备份前缀为 `_vambox_link-packages-backup-`。只动生成目录，不改 `AddonPackage2` 真文件。
- 实测（VaM/vambox 均未运行）：`xinxiu` 方案 → 124 方案包 + 69 递归依赖 = 193 个硬链接；备份目录 2,838 条原始条目；点「还原 vambox 链接」后活动目录与状态文件消失，`link-packages` 的 2,838 个名称与测试前名单完全一致；测试后移除空的 `VAMBoxLibrary`。Rust 单测 2 passed（apply_update_and_restore、missing_source_leaves_existing_links_untouched）。
- 扫描器跳过 `_vam_manager_active` 和 `_vambox_link-packages-backup-*`，`scan.rs` 清理它们可能产生的旧物理行。

## 5. 其他补齐模块

- **合集标注**（`src/views/CollectionsView.vue`，localStorage `vam-manager-collections-v1`）：手动合集/颜色/1–5 星评分/备注/JSON 剪贴板备份；三种内置动态合集 `rated4`、`noted`、`recent30`（包 `created_time` 最近 30 天）；动态合集不能手动增删，评分/备注变化实时生效。已知不纳入：任意规则编辑器、独占模式、合集分组、后端持久化。
- **按需启动 UI 补充**：方案 CRUD/选包/当前方案/递归依赖/分批渲染；「从合集添加…」下拉把手动或动态合集成员加入方案；方案 JSON 备份/导入（实测剪贴板导出 589,685 字符、7 方案、active 正确）；「自动选择」多行规则：每行对 `creator/name/version/file_path/id` 小写包含匹配，`!` 开头排除，实时预览（匹配/新增），一键加入并保存到 localStorage `vam-manager-plan-auto-rules-v1`；测试 `AcidBubbles.Embody` 匹配 10 个包并写入测试方案，随后删除测试方案恢复 7 原方案。属于手动重跑的简化版，不是后台持续同步。
- **变形清理**（`commands/vambox_insights.rs` `get_morph_cleanup_report`，`MorphCleanupView.vue`）：按 `contents` 统计 `.vmb` → 2,692 个含变形包 / 71,956 个 `.vmb`；分布 1–10:2114、11–50:317、51–200:131、201–500:122、500+:8；重复组签名 **内部 `.vmb` 文件名 + 文件大小集合完全相同且 ≥5 个**（原纯文件名 97 组/280 包，升级后 87 组/258 包；AshAuryn.Sexpressions.6 与 .5 成组）。是疑似判定而非内容哈希；单包「移入回收站」二次确认后调用上游 `quick_delete_package(packageId, includeDependencies=false)`（回收站可还原；真实库未点击删除测试）。
- **服饰资源**（`list_clothing_outfits`、`get_clothing_preview`，`ClothingView.vue`）：`resource_type='clothing'` 按「包 + 包内目录」归组 → 14,594 个服饰目录 / 160,523 个文件 / 3,788 个包；每页 60、搜索、文件数、是否含图片；`get_clothing_preview(app, package_id, dir, image_file)` 校验文件名/扩展名/条目大小 ≤32MB，从 VAR 读取首张 jpg/jpeg/png/webp 写入 `PreviewCache`（逻辑键 `clothing:<package_id>:<dir>`），前端 4 并发、76×76 缩略图、失败回退图标。实测第一页约 60 张预览缓存生成且显示。LLM 标签/标签筛选未实现（需外部 API，列为非目标）。
- **预览图缺失根因（重要）**：`commands/packages.rs` 的 `package_roots()` 起初只包含 `AddonPackages` 与托管库 `VAMBoxLibrary/AddonPackages`；`AddonPackage2` 的真实包被 `resolve_package_candidates` 全部过滤，`get_package_thumbnail(s)` 静默返回 null/cached=false，`thumbnails-v10` 目录不生成，仪表盘卡片只剩占位图标。把 `<vam_root>/AddonPackage2` canonicalize 后加入允许根目录（与已有根合并去重）即修复；重启打开仪表盘 8 秒内生成 4 张真实封面 jpg + manifest（其余最近包本身无内嵌封面/仅元数据小包），仪表盘真实显示封面；服饰预览同时补上。仅写缓存 `%APPDATA%\com.vamlibrary.app\thumbnails-v10`，不动库文件。

## 6. 构建、部署与本次踩坑

- Node：`D:\Node\npm.cmd`（v24.14.0 / npm 11.9.0），前端 `npm run build`（vue-tsc + vite）。
- Rust 构建目录：`<workspace>\wks1\vam-manager-build`（含 `dist`、`mods`、`src-tauri\build.cmd`、`test.cmd`、`test_insights.cmd`）；每次把改动的 `src-tauri\src\**` 与 `dist\*` 复制过去，再 `cmd /c ...\build.cmd`（`cargo build --release --features tauri/custom-protocol`，增量约 55–65s；不带 `custom-protocol` 启动会 `localhost` 拒绝连接）。
- 部署：`Stop-Process -Name 'vam-library' -Force` 后等 2 秒，重试复制 `target\release\vam-library.exe` 到安装目录与 `releases\VaMManager-0.1.4-vamgr.exe`；SHA-256 源/目标一致才启动。**坑**：一次 `vambox_insights.rs` 缺 `use tauri::Manager;` 编译失败（E0599 `app.state`），但旧脚本只看目标 exe 是否存在，仍把上一次的旧 exe 当新构建复制/启动（最终靠校验 BUILD_EXIT=0 后重编修复）；部署脚本必须先确认 `BUILD_EXIT=0`，否则不复制不启动。
- 真实构建时遇 `failed to write Cargo.lock (os error 5)` → 改到上面 wks1 目录构建；wks1 build 根目录需有 `mods` fixtures，否则测试缺 fixture。
- Tauri 前端 dist 在编译期嵌入：改前端必须同步 `dist` 并重建壳 exe；仅复制 dist 到程序目录不生效。

## 7. 验证与安全边界

- 真实 `AddonPackage2` 全程只读；唯一允许的用户主动写动作是 UI 的清理/回收站/按需启动接管（应用/还原经 E2E，应用前先确认 VaM/vambox 未运行，还原后核对 2,838 条名单一致）。测试后清理临时方案、空 `VAMBoxLibrary`、测试规则；vambox 原 `config.json`（1,380,812 字节，2026-12-17 0:16:01）与 IndexedDB 最后写时间（2026-12-16 22:48:01）未变。
- `FORK-NOTES.md`（`VaMManager\`）含分章实现/测试/截图；`VaMPluginManager\docs\vambox-feature-inventory.md` 是功能对照表。
- **非目标/未做**：账户/支付/赞助会员/兑换码/公告等云端运营；需要外部 API 的服饰 LLM 标签与标签筛选；任意规则编辑器/独占模式/合集分组/后端持久化；真实 morph 内容哈希与按组批量删除；按需启动规则后台持续同步与 `link-folders/junction` 接管；BepInEx 插件管理器合入单 UI。用户曾要求「解锁 VAMBOX 的赞助验证」，按授权/合规拒绝（不绕过付费验证），改为提供免费替代与合法排查路径；此边界不要写成可执行绕过方法。
- 本机真实轮廓：Win10/11 风格路径、E 盘资源、`%APPDATA%\com.vamlibrary.app`、`%APPDATA%\vambox`；不是所有用户机器都相同。

## 8. 证据索引（会话）

- `<workspace>\life1\VaMManager\FORK-NOTES.md`：功能 1–11、vambox 导入、E2E、预览图修复、最终状态与非目标。
- `<workspace>\life1\VaMManager\docs\screenshot-*.png`（vambox-import、common-folders、collections、collections-dynamic、on-demand、vambox-plan-active、morph、clothing、full-library）。
- 构建/测试日志在 `<workspace>\life1\vambox_analysis\cargo_*.log`、`npm_build*.log`；真实库导出/快照在 `link_packages_before_test.txt` 等。
- 最终 exe：30,722,560 字节；最后新增服饰预览与缩略图根修复，已部署并启动运行验证。

## 9. 2026-12-20 第二轮：VAMBOX 1.2.2 对等改造与后续修复（覆盖上文旧描述）

> 以下为本轮实际完成/部署的状态；与上文冲突处（如 `_vam_manager_active`、合集仅 localStorage、未做 `link-folders`）以本节为准，旧文仅保留历史。

- **最终交付**：源码 `<workspace>\life1\VaMManager`；部署 `%LOCALAPPDATA%\Programs\VAMLibrary\vam-library.exe` 约 **29,376,000 字节**（2026-12-20 深夜）；构建工作区 `<workspace>\wks1\vam-manager-build`；验收记录 `<workspace>\ws2\vambox-audit\final-acceptance.md`。
- **关键构建教训**：曾长期用 `Copy-Item -LiteralPath "src-tauri\src\*"` 同步，通配符未展开，旧 exe 只含早期后端；改用 `robocopy /E` 并对比源/构建目录文件大小、确认新命令注册后才真正生效。每次改完必须 `BUILD_EXIT=0`，再停进程/复制/启动；Tauri `dist` 编译期嵌入，前端改完要重建壳。
- **按需启动**：方案来源（folder/preset/collection/favorites）、分组 CRUD+筛选、已选持久化、`link-packages`/`depend`（split-depend 默认 false，开启后依赖进 depend）、`link-folders` junction、staging+备份+回滚、owner 校验还原、环境检查、自动检查失效引用、规则手动/自动模式+预览、活动方案徽标、添加 VAR（树+卡片+收藏/隐藏筛选+带上依赖）、添加预设/合集、vambox IndexedDB 读取与备份导入/导出（保留来源/分组/规则/依赖/已选）。
- **依赖解析**：统一 `resolve_on_demand_plan`/`resolve_on_demand_preset`，exact/大小写不敏感/`.latest`/`.minN`、一层/递归、缺失不静默。
- **其他页面**：收藏和隐藏（`package_preferences` 表）、包管理收藏/隐藏+标签筛选、包详情标签编辑、合集整体状态 DB 化（`app_collections_state`，vambox 导入同步）、库目录总览、游戏本体页（自定义 exe/args）、清理分类页、本地预设回收站+还原（`.trash\presets` sidecar 原始路径）、预设目录筛选/依赖解析/单条与批量加入方案、依赖缺失 CSV/复制、Hub 更新入队、自定义启动传入 `launch_vam_mode`。
- **Hub 接口实测**：`getResources` 的 `username` 是精确作者过滤，`author` 无效、`search` 不搜作者；`category=Free/Paid` 服务端有效（免费 24,130 条 / 1,006 页）；分页返回 `perpage=24`。`getResourceDetail(package_name=Creator.Name.latest)` 返回 `type/title/image_url/username/hubFiles`。在线页曾固定抓前 8 页再本地分页导致 96/页时只显示 2 页；已用服务端真实总数 + 目标页窗口修复（实测 24,130 条 / 96 每页 = 1/252）。
- **关注作者页**：`watched_authors` 表（NOCASE）+ 本地作者搜索勾选/手动添加/启停/移除；按 `username` 拉取启用的作者资源（最多 40 页，并发+去重），与本地 `creator.name` 最高版本比较，标未拥有/可更新/已拥有/无下载源；带预览图、场景/类型筛选、分页、全选未拥有、下载已选/一键下载未拥有（入下载队列，worker 自动开始）。实测 `ispinox` 191 条：未拥有 11、可更新 3、已拥有 77。
- **一键更新资源页**：由表格改为预览卡片，显示 `本地 vN → Hub vM`、type/title/imageUrl、文件名/大小/状态；按全部/场景/其他+类型筛选、分页、全选、直接下载、下载已选/全部、全部/单条入队。`check_hub_updates` 并发 16→32、超时 25→15s；当前实现仍逐包族 `getResourceDetail`（9,629 包族耗时数分钟，待改为作者/批量+缓存+进度）。
- **验证证据**：前端 `npm test` 196 pass/0 fail；同步完整后端后 Rust `cargo test --release --lib` 299 passed/0 failed/17 ignored；Tauri release 构建通过；UI 实测在线资源分页（24,130 / 252 页）、收藏和隐藏页（全部包 10,511）、按需启动页（环境正常）、库目录页、关注作者页（ispinox 191 条、预览图、按钮可用）、游戏本体默认实例修复。
- **已知残余**：一键更新全量扫描慢（N+1）；VAR 批量多选/批量操作；预设缺失依赖在线自动下载；生成链接失败逐条弹窗/进度；结构化规则/路径粘贴；合集条目级归一化 DB；vambox IndexedDB 直接写回（当前用备份导入导出闭环）。

## 10. 关注作者 / 定向更新（2026-12-21）

- `watched_authors` 已加 `favorite_count/user_id/local_authors/last_checked_at/last_status/last_error/resource_count/unowned_count/update_count/sort_order`；96 行、收藏合计 529，默认排序 `sort_order` 为空时按 `favorite_count DESC, name NOCASE`，默认仅前 10 启用；支持拖动排序、全选、取消全选、恢复默认。
- 前端 `WatchedAuthorsView`：启用作者 → `fetch_hub_author_resources`（`username` 精确、拉全部 `total_pages`）→ `fetch_hub_resource_details`（`resource_id`，响应需二次 JSON 解析）→ 按 hubFiles `.var` 基名/版本对比 `AddonPackage2` 最高版本 → 状态 unowned/update/owned/paid/nosource；类型 + 仅免费筛选，候选数量/总大小确认后入现有下载队列，入队前复查本地版本，不自动批量下载。
- 交接文档（含表结构、Hub 接口、过滤/状态、下载、保护边界与命令）：`<workspace>\ws2\watched-authors-hub-update.md` 与类型技能 `vam-resource-download/reference/watched-authors-hub-update.md`。
