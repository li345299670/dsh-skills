---
name: desktop-app-dev
description: "Windows 桌面工具开发与分发（Tauri / Electron / Godot / pywebview / PyInstaller）的类型级经验：技术选型复盘、打包与体积、Tauri 2 release 构建与前端嵌入、PyInstaller 侧车、构建失败门禁与部署校验、exe 被拦或启动即退、托盘不显示、单实例与开机自启、DPI 与点击穿透、全屏/超宽布局、安装卸载脚本与部署路径、收尾清理中间文件（下载原包/沙箱/截图，区分运行必需物）。要新建/维护一个桌面工具、打包发版，或遇到「点了没反应」「托盘没图标」「装不上」「被杀软拦」「打包太大」「改完前端不生效」「启动 localhost 拒绝连接」这类症状时使用（游戏 MOD / 资源改写见 `mod-manager-dev`）；具体项目档案在 reference/。含维护协议与变更记录。"
---

# 桌面应用开发与分发（类型技能）

**分类**：软件开发 / 桌面应用。**不适用**：纯 Web 前端、移动端、纯 API/服务端；以及只问某个框架 API 怎么用（直接查官方文档，不必进本技能）。

**为什么存在这个技能**：以前按项目建技能（ac8、小蓝、Defilade 各一个），名字里带项目名，只有"提到那个项目"才会被路由；换个同类新项目就调不到。本技能用**症状 + 技术栈**做触发词，项目细节沉到 `reference/`。

## 0. 先分诊：症状 → 该看哪一节

| 症状 | 先看 |
|---|---|
| 双击没反应 / 启动即退 / 被杀软拦 / SmartScreen | §3，再 `windows-desktop-app-permissions` |
| 托盘没图标、开机不自启、多开、坐标点偏 | §3 |
| 打包产物巨大、构建慢、依赖缺失 | §2 |
| 改完前端不生效 / 启动 localhost 拒绝连接 / 构建失败却部署了旧 exe | §2（Tauri 2 发布构建）、§6（部署门禁） |
| 界面贴不底、全屏/超宽错位、切换主题有脏状态 | §4 |
| 要改游戏资源 / 做 MOD / PCK 打不开 | `mod-manager-dev` |
| 装到哪、怎么卸载、升级怎么平滑 | §6 |

## 1. 技术选型（先定壳，再写业务）

| 壳 | 适合 | 代价 |
|---|---|---|
| 纯 Win32 / .NET | 极小体积、纯系统集成 | UI 全靠手写 |
| Tauri（Rust + WebView2） | 体积小、系统集成好、要托盘/单实例/热更 | Rust 侧要会写，WebView2 依赖系统 |
| Electron | 生态最全、纯前端栈 | 体积大（100MB+）、内存高 |
| pywebview / Python 壳 | 快速验证、算法复用 | 打包链脆弱（PyInstaller 坑多）、分发体验差 |
| Godot 自定义导出 | 游戏本体工具链 | 与游戏版本强绑定 |

判据：**分发体积 ≤ 10MB 且要托盘/单实例 → Tauri**；只要能跑、迭代快 → pywebview 起步，但**别指望它顶着长期分发**（实测一个项目从 pywebview 迁到 Tauri 才解决签名/体积/系统集成三件事）。

## 2. 打包与体积

```bash
du -sm <dist>/* | sort -rn | head    # 先看谁最胖
```

- 膨胀源排序：未裁剪的运行时 > 前端 node_modules > 资源图片 > 调试符号；
- PyInstaller：`--onedir` 比 `--onefile` 启动快、便于热替换；`--onefile` 每次解压到临时目录，杀软误报率高；
- Tauri：`bundle.targets` 只开 ns 用不到的；Rust release 开 `lto=true, strip=true`；
- 目标基线：桌面工具安装包 ≤ 15MB、冷启动 ≤ 1.5s（超过就要查是否整包塞了 WebView 资源）。
- **Tauri 2 手工 `cargo build --release`**：必须带 `--features tauri/custom-protocol`（或在 `tauri.conf` 的 features 声明）；否则 `tauri-build` 不会设 `dev=false`/嵌入 `frontendDist`，启动会显示 `localhost` 拒绝连接。只改前端后，dist 在编译期嵌入 exe，必须同步 `dist` 并重建壳；把 dist 复制到安装目录对已编译 exe 无效。
- **Python 解析侧车**：用 PyInstaller `--onefile` 打包成独立 exe 放主程序同目录，Rust 命令隐藏调用并读 JSON stdout（例如 ccl_chromium_reader 解析 IndexedDB 的 helper；构建加 `--paths`、`--collect-submodules`、native hidden imports）；不要假设用户机器有 Python。
- **构建/部署门禁**：先检查构建日志/退出码（如 `BUILD_EXIT=0`）再复制目标 exe；构建失败时 `target\release` 可能还躺着上一次的旧 exe，脚本若只看“文件存在”就会静默部署旧版本。

## 3. 启动与系统集成（症状 → 判据）

1. **点了没反应 / 立刻退出**：先别改代码——查文件完整性级别与安全软件（见 `windows-desktop-app-permissions`），再看事件日志里的 `0xc0000135`（缺运行库）。
2. **托盘不显示**：`Shell_NotifyIcon` 返回 FALSE 时读 `GetLastError`；消息循环没跑起来、图标句柄被回收、低完整性进程都是常见原因。
3. **多开**：命名互斥量（`CreateMutex` + `ERROR_ALREADY_EXISTS`），别用窗口标题判重。
4. **坐标点偏**：DPI 感知级别不匹配；优先用 UIA/Accessibility 元素而不是截图估坐标。
5. **点击穿透**：透明覆盖层窗口要设 `WS_EX_TRANSPARENT | WS_EX_LAYERED`，并且**只对需要穿透的区域**生效。

## 4. 界面与布局

- 全屏/超宽：用 flex/grid + 视口单位，避免写死 px；底部状态栏用 `position: sticky/fixed` + 安全区 padding；
- **假脏状态**：切主题/切设置时先重置状态再渲染，否则会残留上一次的样式（典型：主题变量没刷新、滚动位置没重置）；
- 动画：CSS 优先；需要"按键反馈"（如果冻抖动）时在壳侧监听输入事件，再通过 IPC 推给前端，比纯前端监听更可靠。
- **`hidden` 属性切换的遮罩/弹窗/浮层**：样式表顶层写 `[hidden]{display:none !important}`；组件自己的 `display:flex` 会压过浏览器默认的 `[hidden]{display:none}`，页面一打开遮罩就常驻（AOT3 管理器实测：`.drop-overlay{display:flex}` 导致"松开鼠标导入"遮罩全程可见，加规则后恢复）。列表/网格切换用容器 class + WAAPI 淡入缩放（`opacity .35→1, scale .985→1` 200ms），视图偏好与面板折叠状态存 localStorage。

## 5. 资源与 MOD（已迁出）

游戏资源改写 / MOD 管理（Godot PCK 加解密重建、.gdc 常量改写、UE4SS、同长度补丁、加载顺序与冲突）走 **`mod-manager-dev`**；本技能只管壳、打包、系统集成与分发。

## 6. 部署与交付

- 装到 `%LOCALAPPDATA%\Programs\<app>`（免管理员），不要写 `C:\Program Files`；
- 提供 `install.cmd` / `uninstall.cmd` 或 MSI/NSIS；卸载要清：程序目录、开机自启项、用户数据（询问后再删）；
- 升级：版本号写在 exe 资源里 + 一个 `VERSION` 文件，启动时比对；
- 覆盖安装前先 `Stop-Process` 目标进程并等待/重试复制（运行中 exe 被锁）；复制后比对源/目标 SHA-256 与大小，一致再启动并确认新进程/窗口；记录最终 exe 字节数用于回滚核对。
- **收尾清理（中间文件）**：任务交付后按用户要求清理本次产生的中间文件，别把运行必需物一起删：① 先枚举落盘位置——用户 `Downloads`（浏览器原始下载）、项目内副本（如 `mod_zips/`、`_downloads/`）、`%TEMP%` 的截图/临时脚本、`_selftest/` 沙箱、`build/`/`spec/`、`__pycache__`、上传临时目录；② 分类——**可删**=原始下载包/截图/沙箱/构建中间目录，**必留**=已安装程序与数据（`%LOCALAPPDATA%\<App>` 的 library payload/state/backups）、程序内资源（如 `web/previews`）、用户自己改过的状态；用户目录里其它文件（别的任务产物）不碰；③ 删前记数（文件数/体积/启用数/deployed 数）删后复核一致——清理不得改动管理器/游戏目录状态（AOT3 实测清理前后 library_mods=13、enabled=2、deployed=3250 不变）；④ 若自测依赖被删的下载包（selftest 需要 ZIP），在 README 写明重跑前重新下载到 `mod_zips/` 或设 `AOT3MM_ZIP_DIR`，并同步安装目录的 README 副本。
- 交付前跑 §7。

## 7. 验证顺序（每次改完必跑）

1. 冷启动（无缓存、无管理员）→ 界面出得来、托盘在；
2. 单实例：再启动一次 → 不新开、原窗口前置；
3. 打包产物在**干净目录**解压运行 → 不缺 DLL/资源；
4. 改过 UI → 截图对比（1280 与 2560 两个宽度）；
5. 改过资源 / MOD → 走 `mod-manager-dev` 的 §8 验证。
6. 改过缩略图/预览/外部库路径 → 真实重启后确认缓存目录有新文件、UI 截图真有图，而不是只确认命令不报错。

## 8. 反例

- 按目录名猜属性（`engine/` 是 PyInstaller 产物，`engine-rs/` 才是源码）；
- 体积大就先删功能，而不是先看 `du -sm`；
- 托盘不显示就重装系统组件（多数是消息循环/句柄问题）；
- 把"某框架的 bug"写成"所有桌面应用都这样"。
- 改完前端只同步 dist 就以为部署完成；或构建报编译错误仍把旧 `target\release` exe 当新构建复制上线。
- 把 Tauri 2 release 构建写成普通 `cargo build --release`，忽略 `custom-protocol` 特性。

## 9. 项目档案（`reference/`，按需读）

| 文件 | 项目 |
|---|---|
| `reference/xiaolan-deskpet.md` | 「小蓝」桌宠：三窗口透明覆盖层、13 项设置热更新、点击果冻抖动、单实例 |

> 项目档案只放"这个项目的事实"（基线数字、路径、坑位）；可复用的判据要提炼回上面 §1–§7。

## 10. 维护协议

- 触发：新项目接入、踩到新的桌面开发坑、已有结论被推翻；
- 规则：通用判据写本文件，项目事实写对应 `reference/`；纠错走 `skillcraft-from-retro` §11.8；
- 播报：格式见 `~/.dsh/SKILLS-MANAGED.md` §四；本技能播报名 `desktop-app-dev`。

## 11. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-12-06 | 新建：由三个项目技能（ac8-modmanager / xiaolan-deskpet / defilade-modmanager）合并为按类型分类；项目正文移入 `reference/` |
| 2026-12-06 | 拆分：MOD / 资源改写内容迁出到 `mod-manager-dev`；本技能保留壳与分发，项目档案仅剩 xiaolan |
| 2026-12-20 | 补充 Tauri 2 `custom-protocol`/frontendDist、PyInstaller 侧车、构建失败门禁、停进程重试复制与 SHA-256 校验、真实预览链路验证 |
| 2026-12-20 | §4 补 `[hidden]{display:none !important}`（组件 display 压过 hidden 导致遮罩常驻）与容器 class + WAAPI 的视图切换写法（AOT3 管理器实测） |
| 2026-12-20 | §6 补「收尾清理（中间文件）」：多落盘位置枚举、可删/必留分类（Downloads+项目副本 vs library payload/previews/state）、删前后计数比对、selftest 依赖 ZIP 的 README 说明（AOT3 实测）；description 补“收尾清理中间文件”触发词 |
