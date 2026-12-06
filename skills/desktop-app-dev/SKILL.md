---
name: desktop-app-dev
description: "Windows 桌面工具开发与分发（Tauri / Electron / Godot / pywebview / PyInstaller）的类型级经验：技术选型复盘、打包与体积、exe 被拦或启动即退、托盘不显示、单实例与开机自启、DPI 与点击穿透、全屏/超宽布局、MOD 与资源改写（Godot PCK 解密重建、.gdc 常量改写）、安装卸载脚本与部署路径。要新建/维护一个桌面工具、打包发版，或遇到「点了没反应」「托盘没图标」「装不上」「被杀软拦」「打包太大」这类症状时使用；具体项目档案在 reference/。含维护协议与变更记录。"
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
| 界面贴不底、全屏/超宽错位、切换主题有脏状态 | §4 |
| 要改游戏资源 / 做 MOD / PCK 打不开 | §5 |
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

## 5. 资源与 MOD（游戏方向）

- **Godot PCK**：先确认是否自定义引擎（导出模板改过就解不开）；PCK 有目录表，重建时必须重算偏移与哈希；
- **.gdc 常量改写**：只能**同长度**替换，长度变了会破坏字节码；
- **参数型 MOD**：以"同长度补丁 + 配置开关"实现，避免整包替换；
- 原则：改完必须用原版启动器跑一遍，确认没有被完整性校验打回。

## 6. 部署与交付

- 装到 `%LOCALAPPDATA%\Programs\<app>`（免管理员），不要写 `C:\Program Files`；
- 提供 `install.cmd` / `uninstall.cmd` 或 MSI/NSIS；卸载要清：程序目录、开机自启项、用户数据（询问后再删）；
- 升级：版本号写在 exe 资源里 + 一个 `VERSION` 文件，启动时比对；
- 交付前跑 §7。

## 7. 验证顺序（每次改完必跑）

1. 冷启动（无缓存、无管理员）→ 界面出得来、托盘在；
2. 单实例：再启动一次 → 不新开、原窗口前置；
3. 打包产物在**干净目录**解压运行 → 不缺 DLL/资源；
4. 改过 UI → 截图对比（1280 与 2560 两个宽度）；
5. 改过资源/MOD → 用原版启动器验证未被完整性校验打回。

## 8. 反例

- 按目录名猜属性（`engine/` 是 PyInstaller 产物，`engine-rs/` 才是源码）；
- 体积大就先删功能，而不是先看 `du -sm`；
- 托盘不显示就重装系统组件（多数是消息循环/句柄问题）；
- 把"某框架的 bug"写成"所有桌面应用都这样"。

## 9. 项目档案（`reference/`，按需读）

| 文件 | 覆盖 |
|---|---|
| `reference/ac8-modmanager.md` | ACE COMBAT 8 MOD 管理器：Tauri + Rust 引擎 + PyInstaller 旧版、UE4SS MOD 读写、逐字节差分移植 |
| `reference/xiaolan-deskpet.md` | 「小蓝」桌宠：三窗口透明覆盖层、13 项设置热更新、点击果冻抖动、单实例 |
| `reference/defilade-modmanager.md` | Defilade Demo 汉化 + MOD 管理器：Godot 4.7 三层加密 PCK、.gdc 常量改写、pywebview→Tauri 选型 |

> 项目档案只放"这个项目的事实"（基线数字、路径、坑位）；可复用的判据要提炼回上面 §1–§7。

## 10. 维护协议

- 触发：新项目接入、踩到新的桌面开发坑、已有结论被推翻；
- 规则：通用判据写本文件，项目事实写对应 `reference/`；纠错走 `skillcraft-from-retro` §11.8；
- 播报：格式见 `~/.dsh/SKILLS-MANAGED.md` §四；本技能播报名 `desktop-app-dev`。

## 11. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-12-06 | 新建：由三个项目技能（ac8-modmanager / xiaolan-deskpet / defilade-modmanager）合并为按类型分类；项目正文移入 `reference/` |
