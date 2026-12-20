---
name: vam-resource-download
description: "从 F95zone 作者合集更新 Virt-A-Mate（VaM）资源时使用：按 Chrome VAM 收藏夹与 .fav 收藏作者交集筛选，扫描 AddonPackage2 对比版本，解析并下载 MediaFire/PixelDrain 链接，校验 VAR、按 YYYYMMDD 日期归档，再用 VaM 管理器和 VAMBOX 刷新。含 F95zone /dl 等待规则、hCaptcha 跳过、MediaFire 分页和文件名解析坑。"
---

# VaM 收藏作者资源下载

**分类**：游戏资源维护 / 资源库更新。  
**不适用**：开发 VaM 插件或资源库管理器（走 `mod-manager-dev`）、无明确范围的网页抓取、资源版权分发。

## 判定 / 完成标准

用户要求“更新 VaM 资源/合集”“从 F95zone 下载收藏作者更新”“把新资源放进包中”时使用。

完成必须同时满足：

1. 只处理游戏内收藏过的作者；
2. 与本地 `AddonPackage2` 按作者和最高版本比较，不重复下载；
3. 总下载大小不超过用户预算（本次默认上限 100GB）；
4. 下载的 VAR 通过大小和 ZIP 结构校验；
5. 新资源按下载当日日期放入 `AddonPackage2\YYYYMMDD\`；
6. 刷新 VaM 管理器和 VAMBOX，记录刷新后的包数；
7. 删除暂存下载、测试压缩包等临时文件。

## 环境与路径

- 游戏根目录：`E:\GAME\vrgms\virt-a-mate`
- 真库：`E:\GAME\vrgms\virt-a-mate\AddonPackage2`
- 游戏链接视图：`E:\GAME\vrgms\virt-a-mate\AddonPackages\link-packages`（vambox 管理，不能当独立库统计）
- 游戏内收藏：`AddonPackagesFilePrefs\<包名>\...\*.fav`
- VaM 管理器：`%USERPROFILE%\AppData\Local\Programs\VAMLibrary\vam-library.exe`
- VAMBOX：`E:\GAME\vrgms\vambox\vambox-win32-x64\vambox.exe`
- Chrome 收藏夹：`%LOCALAPPDATA%\Google\Chrome\User Data\Default\Bookmarks`（文件夹实际名常为 `VAM`）

## 标准流程

1. **确定作者范围**
   - 解析 Chrome Bookmarks 中 `VAM` 文件夹的 F95zone 合集帖。
   - 扫描 `.fav` 得到真正收藏作者。
   - 取交集；排除轻微字符串误报（`mai` vs `VAMMAI`、`feel` vs `Feelin' Click`、`awakening` vs `Lending Wife`）。
2. **建立本地版本索引**
   - 递归扫描 `AddonPackage2` 的 `.var`。
   - 文件名模式：`^(.*)\.(\d+)\.var$`；按 `creator.package` 小写分组，保留最高版本号。
   - 非标准/零字节 VAR 要捕获异常，不能中断整个扫描。
3. **解析 F95zone 作者帖**
   - 用用户已登录的 Chrome 会话，在页面上下文 `fetch(url, {credentials:'include'})`，不要用未登录的裸请求。
   - 第一帖内重点解析：
     - `Collection Update YYYY-MM-DD` 更新组里的 `.var` 文件；
     - `Included Models/Assets` 的 `名称 - Creator.Package.Ver.var`；
     - 条目链接行 `名称: MIXDROP - PIXELDRAIN - ...`。
   - **逐行解析，不要把 innerText 压成一行再正则**。文件名可能含空格、`&`、撇号；否则 `C&G-STUDIO...`、`abc tits...` 会被截断。
   - 按 base 取帖内最高版本，再与本地比较。
4. **解析下载源**
   - F95zone `/dl/` 页：
     - 页面有 `data-code`、`data-wait`、`data-real`、`data-front`；
     - 取表单中的 `_xfToken`、`had_check`；
     - `w = atob(data-code 去掉开头 c).split('').reverse().join('')`；
     - 等待 `max(data-wait + 1, 2.8)` 秒后 POST 表单，少于 1 秒会返回 `The check wasn't passed`；
     - 遇到 hCaptcha 或其他过不了的验证，按用户要求跳过，不要反复尝试。
   - MediaFire 文件夹：
     - `https://www.mediafire.com/api/1.5/folder/get_content.php?r=0&content_type=files&folder_key=<key>&chunk=<n>&response_format=json`
     - **检查 `more_chunks` 并循环 chunk**；每页 100 个文件。
     - 文件页 `/file/<quickkey>/<filename>/file` 中提取 `https://download...mediafire.com/...` 直链。
     - 个别文件列表还能看到但文件页会 404，记录后跳过。
   - PixelDrain：
     - 信息：`https://pixeldrain.com/api/file/<id>/info`
     - 下载：`https://pixeldrain.com/api/file/<id>?download`
     - 如果源是 `.zip`，检查其中是否含目标 `.var`，解包后取需要的 VAR。
   - MEGA：
     - 文件夹 API 需要 `&n=<folderId>`；
     - 可列目录和解密文件名，但下载可能遇到 `509 Bandwidth Limit Exceeded`，作为备用源。
5. **筛选与下载**
   - 只下载本地缺失或本地版本更低的文件。
   - 优先级：收藏数高/用户点名的作者（如 VAMSOY）、更新日期新、单文件收益高。
   - 下载前再查目标是否存在；先写 `.part`，校验字节数后改名。
   - 总量统计必须在预算内；本次上限 100GB，实际 328 个文件约 10.43GB。
6. **校验**
   - 目标字节数与源站完全一致。
   - 用 `zipfile.ZipFile` 打开每个 VAR，确认非空且结构有效。
   - 与 `AddonPackage2` 现有文件名无冲突。
   - 本次 328 个全部通过校验。
7. **按日期归档**
   - **必须放入 `AddonPackage2\YYYYMMDD\`**，不要散在库根目录。
   - 沿用既有 `20260909`、`20260208` 这种目录命名。
   - 本次：`E:\GAME\vrgms\virt-a-mate\AddonPackage2\20261220`。
   - 不要覆盖已有同名文件。
8. **刷新两个管理器**
   - VaM 管理器：打开 → 仪表盘 → 扫描；本例从 9,154 更新到 9,482。扫描后查看“最近添加的包”确认。
   - VAMBOX：启动/打开后会自动扫描，底部先显示扫描进度，结束后显示 Database 计数；本例为 9,489。VAMBOX 可能以管理员身份运行，普通 UI 自动化点不进去，先依赖并确认它的自动扫描完成。
   - 不要手动改 `link-packages`；如 VAMBOX 日志出现 `create-symlink EPERM`，说明重建链接权限不足，优先让其自动扫描或按管理员方式处理。
   - 不要修改用户收藏标记，除非用户明确要求。
9. **清理**
   - 删除暂存目录、测试下载、解包测试目录、浏览器临时 JSON、临时截图。
   - 保留最终 VAR、报告、清单。

## 坑与反例

- 用粗正则从压缩后的整段文字抓 `.var`，会把带空格、`&`、撇号的作者名截断。
- 只看第一页 MediaFire 文件夹，会漏掉 100 个之后的文件。
- 把 `.fav` 交集只按字符串包含来判断，会混入无关作者。
- 把 `AddonPackages\link-packages` 当独立库扫描，会重复计数。
- 下载后只用“文件存在”判断成功，不校验字节数和 ZIP 结构，会留下 HTML 错误页或截断文件。
- 新文件直接扔在库根目录，破坏用户按日归档的习惯。
- 在 VAMBOX 是管理员实例时强行用普通权限自动化点击，会被 Windows 拒绝。
- 为了过 hCaptcha 反复重试，浪费时间且可能触发更严格限制；按用户指示跳过。

## 维护协议

- 触发：F95zone 帖子结构、MediaFire/PixelDrain 接口、VaM 管理器/VAMBOX 刷新方式发生变化。
- 规则：通用判据写本 SKILL.md；本机路径或一次性数字写项目报告，不写死进正文长期依赖。
- 更新后记录变更日期与原因。

## 变更记录

| 日期 | 变更 |
|---|---|
| 2026-12-20 | 新建：从 20261220 VaM 收藏作者更新任务总结出作者交集、版本比较、F95zone 解析、MediaFire/PixelDrain 下载、校验、日期归档、VaM 管理器/VAMBOX 刷新流程 |
