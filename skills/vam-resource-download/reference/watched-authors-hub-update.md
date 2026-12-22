# 按关注作者定向更新 VaM 内容（watched_authors → Hub → 下载）

> 面向另一个 agent 的可执行交接文档。适用：从 VaM 管理器的关注作者出发，查询 Hub 未拥有/可更新资源并按作者更新本地 `AddonPackage2`。
> 配套代码：`<workspace>\life1\VaMManager`（Rust `src-tauri/src/commands/watched_authors.rs`、`hub.rs`；前端 `src/views/WatchedAuthorsView.vue`）。

## 1. 数据源与表状态

- 数据库：`%APPDATA%\com.vamlibrary.app\vamlibrary.db`
- 表：`watched_authors`（`name` 主键 `COLLATE NOCASE`）。**不要清空/重建表，只做加列/更新。**
- 当前字段：
  - `name TEXT PRIMARY KEY COLLATE NOCASE`
  - `enabled INTEGER NOT NULL DEFAULT 1`
  - `created_at TEXT NOT NULL DEFAULT (datetime('now'))`
  - `favorite_count INTEGER NOT NULL DEFAULT 0`（收藏包聚合数）
  - `user_id TEXT`（Hub 用户 ID）
  - `local_authors TEXT`（映射到该 Hub 用户的本地作者，` / ` 分隔）
  - `last_checked_at TEXT`、`last_status TEXT`（ok/error）、`last_error TEXT`
  - `resource_count INTEGER`、`unowned_count INTEGER`、`update_count INTEGER`
  - `sort_order INTEGER`（可空；拖动自定义排序写入 1..N；NULL 表示默认排序）
- 默认排序（`list_watched_authors`）：
  ```sql
  ORDER BY CASE WHEN sort_order IS NULL THEN 1 ELSE 0 END, sort_order ASC,
           favorite_count DESC, name COLLATE NOCASE ASC
  ```
- 2026-12-21 本机状态（已核对）：
  - 96 行，收藏数合计 529；`<workspace>\ws2\watched_authors_ranked.json` / `.csv`
  - 默认仅前 10 启用：VAMSOY(117)、sxs4(84)、C&G-STUDIO(51)、GiovniYA(34)、Zeeko(33)、LDR(24)、ispinox(15)、CuddleMocap(13)、trashinator(9)、jpxrz(7)
  - 其余 86 行为 enabled=0；25 位未匹配 Hub 的本地收藏作者**没有**写入
  - 备份：`vamlibrary.db.bak-watched-ranks-20261220-235740`、`vamlibrary.db.bak-watched-sort-20261221-000803`
- 多本地作者映射到同一 Hub 用户时（示例：COFFY+sxs4→sxs4、Frief+trashinator→trashinator），`favorite_count` 已聚合，不得逐本地名重复计数；`local_authors` 保留映射供搜索/展示。
- 修改前先只读清点（`count(*)`、`sum(enabled)`、`sum(favorite_count)`）并备份 DB；当前 UI 支持拖动排序、全选、取消全选、恢复默认（默认 = 清 sort_order + 仅前10 enabled）。

## 2. Hub API 精确流程

入口：`POST https://hub.virtamate.com/citizenx/api.php`
请求头：`User-Agent: Mozilla/5.0 ...`、`Content-Type: application/json`、`Cookie: vamhubconsent=yes`。

### 2.1 资源列表（按作者）

```json
{"source":"VaM","action":"getResources","latest_image":"Y","page":1,"username":"VAMSOY"}
```

- `username` 是**精确作者过滤**；`author` 被忽略、`search` 不按用户名命中。
- 可加 `category`: `Free` / `Paid`（服务端有效）、`type`: `Scenes` / `Looks` / `Clothing` 等；`search` 仅标题搜索。
- 返回 `pagination.{perpage,total_found,total_pages}`；默认 `perpage=24`。
- **必须按 `pagination.total_pages` 拉完所有页**。不要固定截前 8 页或 40 页。UI 显示时按 own `page_size` 做窗口换算，避免 96/页时只显示 2 页。
- 作者名可能含空格、`#`、大小写（如 `alexswed#2037`、`C&G-STUDIO`）；用 JSON body 传参，无需手工拼 query；数据库 NOCASE。
- 管理器后端：`fetch_hub_author_resources(author)`（默认不设页上限，分批并发 8 抓取全部页，按 `resource_id` 去重，返回 `resources` 与分页元数据）。

### 2.2 资源详情（必须用 resource_id）

```json
{"source":"VaM","action":"getResourceDetail","latest_image":"N","resource_id":"71396"}
```

- **响应是双层 JSON 编码（字符串中再包一个 JSON 对象）**：先 `json.loads(text)`；若结果是 `str`，再 `json.loads` 一次，才能拿到对象。
- 需要的字段：`title`、`type`、`category`（Free/Paid）、`image_url`、`version_string`、`hubFiles`（`filename`、`file_size`、`urlHosted`）、`resource_date`、`username`、`resource_id`。
- 不要用 `package_name=Creator.Name.latest` 猜详情（那用于另一条依赖补全流程；resource_id 才是本流程要求）。
- 管理器后端：`fetch_hub_resource_details(resource_ids)`（每批 40 个，内部并发 12，自动二次解析字符串；失败的回退到列表字段）。
- 前端读取时展示进度（作者/详情 x/y），避免长时间无反馈。

## 3. 本地版本比较与状态

- 真实库：`E:\GAME\vrgms\virt-a-mate\AddonPackage2`（或管理器 `InstallContext.realAddonDir`）；本地包列表也可从 vamlibrary.db 的 `packages` 取 `creator,name,version`。
- 从每个 `hubFiles[].filename` 解析：去掉 `.var`，按最后一个 `.` 切出版本号，基名为 `Creator.Name`：
  - 例：`PangolinBob.XHigh_Stiletto.2.var` → family=`pangolinbob.xhigh_stiletto`，version=2。
- 本地按 `(creator,name)` 小写聚合最高版本 `localMax`。
- 判定：
  - 无可用 hubFile / 无 urlHosted → `nosource`（无下载源）
  - category 为 Paid/Premium → `paid`（付费，永不下载）
  - localMax 不存在 → `unowned`（未拥有）
  - localMax < hubVersion → `update`（可更新，显示 `本地 vN → Hub vM`）
  - localMax >= hubVersion → `owned`（已拥有，一律跳过；同版本或本地更高都不下载）
- 只展示/下载 `unowned` + `update`；`paid`、`nosource` 不扣费、不伪造下载源。

## 4. 一键下载流程（不要自动启动，由用户点击触发）

1. 用户按类型筛选（全部/Scenes/Looks/Clothing/…）；`onlyFree` 可勾选仅免费（默认勾选）。
2. 计算候选 = 命中当前类型与仅免费、状态为 unowned/update、且有 `hubFiles` 的项；界面显示**候选数量 + 总大小**。
3. 点击“一键下载未拥有/可更新”后：
   - 再次按当前本地库最高版本复查候选，剔除已拥有/已更新的（提示跳过数量）；
   - `confirm` 显示数量与总大小；
   - 通过现有下载队列（`downloadStore.addItems`，字段：`id/url=urlHosted/filename/creator/name/version/total_bytes`）入队；下载管理器后台 worker 自动处理 Pending，提供进度/暂停/重试/取消；
   - 归档沿用下载器规则：`AddonPackage2\YYYYMMDD\`，不覆盖已有同名文件（下载完成校验 VAR/ZIP）。
4. 失败/无源/付费只展示，不入队；下载完成后可重扫管理器或运行管理器校验。
5. 注意：本功能的“一键下载”只在用户确认后入队；开发/测试阶段不要实际启动批量下载。

## 5. 管理器命令与前端（交接用）

- 后端（`commands/watched_authors.rs`）：
  - `list_watched_authors`（按 sort_order/收藏数/名称）
  - `add_watched_author(name)`（NOCASE，冲突只启用，不清 favorite_count）
  - `set_watched_author_enabled(name, enabled)`
  - `remove_watched_author(name)`
  - `update_watched_author_check(name, checked_at, status, error, resource_count, unowned_count, update_count)`
  - `reorder_watched_authors(names)`（写入 sort_order 1..N）
  - `set_all_watched_authors_enabled(enabled)`
  - `reset_watched_author_defaults()`（sort_order=NULL；仅 favorite_count 前 10 enabled=1）
- 后端（`commands/hub.rs`）：
  - `fetch_hub_author_resources(author, max_pages?)`（不传 max_pages=拉全页）
  - `fetch_hub_resource_details(resource_ids)`
- 前端 `src/views/WatchedAuthorsView.vue`：
  - 关注列表：搜索/勾选 enabled/删除/拖动排序/全选/取消全选/恢复默认；
  - 展示 favorite_count、last_checked_at/status、resource/unowned/update 数；
  - 读取：按启用作者拉全部资源 → 按 resource_id 批量详情 → 合并 → 分状态；
  - 下载：仅入队，不直接调用下载；跳转下载中心看进度。
- 当前默认启用前 10；定向更新只处理 `enabled=1` 作者。

## 6. 给执行 Agent 的最小操作清单

1. 读 `watched_authors`（仅 `enabled=1`，按默认排序），记录 96 行/收藏合计不变；不改表结构现有数据。
2. 对每个作者调 `getResources` 带 `username`，按 `total_pages` 拉全页。
3. 对全部 `resource_id` 调 `getResourceDetail`（处理字符串二次解析）。
4. 按 `hubFiles` 的 `.var` 基名/版本与本地 `AddonPackage2` 最高版本比较，输出状态与 `本地 vN → Hub vM`。
5. 只挑 `unowned/update` 且免费且有 `urlHosted` 的项；先报告候选数量、总大小，等待用户确认再入队下载。
6. 下载后按 `AddonPackage2\YYYYMMDD` 归档并扫描刷新；付费/无源不处理。

## 7. 反例与保护边界

- 不要只抓前 8 页或固定 40 页后本地分页；会截断资源/页数。
- 不要用 `author`/`search` 按作者过滤；不要用 `package_name` 猜 resource_id 详情。
- 不要把 `getResourceDetail` 的首层 JSON 字符串当对象（会全字段为空）。
- 不要将本地 `version >= hubVersion` 的资源列为可下载；不要把 paid/nosource 当未拥有下载。
- 不要 `DROP`/重建 `watched_authors`；不要在映射聚合时把 COFFY+sxs4、Frief+trashinator 重复计收藏。
- 不要在未确认前自动启动批量下载；本机按需启动/入库可能被 VaM/vambox 占用，下载前确认没有进行中的批量写入。
- 收藏数量来自 ranked 映射文件（708 个收藏包/96 个匹配 Hub 作者/25 个未匹配不得添加）；当前默认仅前 10 enabled，用户可通过 UI 或 `set_all...`/`reset...` 调整。
