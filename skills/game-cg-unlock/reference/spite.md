# SPITE: Taking the Boss's Wife, Sister and Mother（Electron 游戏）项目档案

- 安装目录：`G:\SteamLibrary\steamapps\common\SPITE`；Steam AppID 4242290；版本 1.7.0
- 引擎：Electron（`spite.exe`）+ React/PixiVN；主进程代码在 `resources\app.asar`（可用 `npx @electron/asar extract` 解包到工作区）
- 主进程未混淆，渲染器 `dist\assets\*.js` 用字符串数组混淆；可从 `main.cjs`、`save-service.cjs`、`profile-config-service.cjs`、`index-*.js` 读逻辑
- 存档目录：`%APPDATA%\Diamond Visual\SPITE\saves`（注意：不是 `%APPDATA%\SPITE`；后者是旧版 Chromium 用户数据目录）
- 文件格式：
  - `save_N.dsav`：`@msgpack/msgpack` 编码的 `{saveData, gameVersion, date, name, image}`；`saveData` 是整个游戏状态的快照，目前本机无任何 `.dsav`（游戏尚未运行过）
  - `profile.cfg`：JSON，持久化全解锁/设置；主进程 `readProfileConfig`/`writeProfileConfig` 直接读写
  - 旧版 Chromium `Local Storage` 里有 `gallery_unlock_all_override=true` 可让所有画廊场景解锁（`wq()` 判断），但持久化推荐用 profile.cfg
- **画廊解锁机制**（`main-B1Yd29u-.js` 中 `at0(id)`）：
  - `at0(id)` 返回 true 当 `localStorage["gallery_unlock_all_override"] === "true"`，否则检查 profile 的 `gallery_unlocked_scenes` 数组是否包含该场景 id
  - 场景 id 来自 7 个角色 `gallery.scenes`（共 **32** 个）：`jinny_paizuri, jinny_sumata, jinny_doggystyle, sia_footjob, sia_paizuri, sia_missionary, sia_doggystyle, sia_girltop, sia_julienne_3p_blowjob, julienne_masturbate, julienne_handjob, julienne_girltop, julienne_missionary, julienne_doggystyle_normal, helena_footjob, helena_blowjob, helena_paizuri, helena_missionary, helena_doggystyle, helena_handjob, cherin_blowjob, cherin_paizuri, cherin_girltop, bonnie_sumata, bonnie_ekiben, bonnie_doggystyle, bonnie_blowjob, apus_paizuri, apus_blowjob, apus_footjob, apus_girltop, apus_doggystyle`
  - 改法：写 `profile.cfg` = `{"version":1,"settings.language":"zh-CN","gallery_unlocked_scenes":[...32 ids...]}`；主进程加载时会 `U()` 归一化，保留该数组
  - 验证：JSON 回读 32 个 id 唯一；代码路径 `at0(id)->wC()->Wj("gallery_unlocked_scenes")->profile` 确认
- 已导出副本：`<workspace>\ws2\SPITE_全解锁存档\Diamond Visual\SPITE\saves\profile.cfg`
- 加载：把 `Diamond Visual\SPITE\saves\profile.cfg` 放到 `%APPDATA%\` 下对应目录；启动游戏后主菜单 Gallery 的 32 个场景均解锁
- 未找到可用的带进度 `.dsav` 线上存档：2DFan 的 468KB 全CG存档实际是旧版 Chromium `SPITE\Local Storage`（`%APPDATA%\SPITE`）配置，没有画廊数组/剧情存档，且评论说不生效，未使用
- 游戏自带作弊菜单（Ctrl+F9 或连点顶部时间 3 次）与自由模式；不需要用于画廊解锁
- 未启动游戏实机验证（静态验证）
