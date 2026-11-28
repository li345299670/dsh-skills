---
name: skillcraft-xiaolan-deskpet
description: "「小蓝」桌面宠物（Tauri v2 + WebView2 全屏透明覆盖层 + Rust Win32 托盘 + DeepSeek 识图）的项目经验总账：三窗口架构（pet/settings/menu）、设置页 13 项参数热更新、AI 控制节奏（巡游/看屏幕间隔）、点击果冻抖动（Rust 侧按键检测 + hover 定时重算）、单实例、部署到 %LOCALAPPDATA%\\Programs 的原因与流程、以及每次改动后的验证命令。当要维护小蓝、加设置项、改交互、重新构建部署，或遇到托盘/设置窗口/DPI/点击穿透相关问题时使用。含维护协议与变更记录。"
---

# 小蓝桌宠 · 项目经验总账

**分类**：项目经验（一项目一技能）。**不适用**：其他 Tauri 项目的通用权限问题 —— 那些走 `windows-desktop-app-permissions`。

---

## 0. 它是什么

一台 Windows 上的桌面宠物：全屏透明覆盖层里跑一个小蓝球，会自己飘、会说话、会看屏幕、有托盘、有设置页。

技术栈：**Tauri v2 + WebView2 + Rust 1.100 + MSVC**。视觉层是网页（`core/pet.js`），壳是 Rust。

---

## 1. 当前基线（改之前先对一下数）

| 项 | 值 |
|---|---|
| 产物 | `xiaolan-pet.exe` ≈ **8.5 MB**（单文件，无安装器） |
| 部署位置 | `%LOCALAPPDATA%\Programs\Xiaolan\xiaolan-pet.exe` |
| 配置 | exe 同级 `data/config.json` |
| 日志 | exe 同级 `data/pet.log` |
| 构建 | `app-tauri\build.cmd`，增量 ≈ 65–80 秒 |
| 部署 | `deskpet\deploy.cmd`（杀进程 → 复制 → 校验） |
| 源码根 | `<workspace>\deskpet` |

> **Electron 版已废弃**：本机 Electron GUI 启动即 `0xC0000005`（crashpad 都起不来），任何最小复现都崩，所以改 Tauri。体积也从 ~150 MB 降到 8.5 MB。

---

## 2. 三窗口架构（关键不变量）

| 窗口 | 作用 | 创建时机 | 关闭方式 |
|---|---|---|---|
| `pet` | 全屏透明覆盖层，画宠物；铺**工作区**不是整屏 | 启动 | 常驻 |
| `settings` | 设置页 480×750 | **启动时预建并 `.visible(false)`** | `CloseRequested` → `prevent_close()` + `hide()` |
| `menu` | 右键菜单（自绘 DSH 风格） | 首次右键托盘时创建 | 点击项 / Esc / 失焦 → `hide()` |

**铁律**：
- 运行时用 `WebviewWindowBuilder::build()` 建新窗口会**死锁**（窗口框出来、内容永远白屏、后续代码不执行）。所以设置窗口必须预建。
- 窗口不能 `destroy`，否则下次打不开。只能 hide。
- 不要调用 `win.url()`（WebView2 上阻塞等导航）。

---

## 3. 改动后的验证命令（每次必跑）

```bash
DEST="~/AppData/Local/Programs/Xiaolan"

# 1) 进程与日志
powershell -NoProfile -Command "(Get-Process xiaolan-pet -ErrorAction SilentlyContinue|Measure-Object).Count"
grep -E "tray OK|settings window prebuilt|open_settings|settings closed" "$DEST/data/pet.log" | tail -5

# 2) 托盘真的注册了吗（唯一可靠判据）
powershell -NoProfile -Command "(Get-ItemProperty 'HKCU:\Control Panel\NotifyIconSettings' -EA SilentlyContinue | Out-String) -match 'xiaolan'"

# 3) 部署的是新二进制吗（防"测了个旧的"）
md5sum app-tauri/src-tauri/target/release/xiaolan-pet.exe "$DEST/xiaolan-pet.exe"

# 4) 配置语义
cat "$DEST/data/config.json"
```

判定标准：日志出现 `tray OK` **且** md5 一致 **且** 注册表能查到本 exe，才算成功。只看"进程起来了"不算。

---

## 4. 踩过的坑（项目级）

| 坑 | 根因 | 判据 | 解法 |
|---|---|---|---|
| 托盘怎么都不出现 | DSH 工作区低完整性 → 进程 4096 → UIPI 拒 `Shell_NotifyIcon` | 日志 `GetLastError = 5` | 部署到 `%LOCALAPPDATA%\Programs\`，见 `windows-desktop-app-permissions` |
| 设置窗口纯白、点不动 | 运行时建 WebView2 窗口死锁 | 日志 `open_settings ENTER` 后无下文 | 启动预建 + hide/show |
| 关掉设置后打不开 | destroy 了窗口 | 日志无 `settings window prebuilt` | 拦截 `CloseRequested` |
| 小蓝跑到屏幕外 | `SPI_GETWORKAREA` 给物理像素，`set_size` 又乘一次缩放 → 窗口 1.5 倍 | `innerWidth` 是屏幕物理宽 | 传 `LogicalSize(physical/scale)` |
| 任务栏被藏起来 | 覆盖层铺满整屏，被当全屏应用 | 截图看不到任务栏 | 只铺工作区（屏幕减任务栏） |
| 点小蓝没反应 | hover 只在鼠标移动时算，宠物自己飘走后状态过期 | `NEAR_PET=false` 而光标就在它上面 | 每 80ms 定时重算 near |
| 点击完全没有抖动 | 覆盖层里 DOM 的 pointer 事件不可靠 | 无 `say` 也无形变 | Rust 侧 `GetAsyncKeyState(VK_LBUTTON)` + `emit("poke")` |
| 点击只有 3px 位移 | 纯速度脉冲被弹簧迅速吃掉 | 连拍测宽度几乎不变 | 叠加 `pokeAmp*sin(phase)*0.30` 挤压振荡 |
| `deploy.cmd` 说成功但没换 | 旧进程占用 exe，copy 失败仍往下走 | md5 不一致 | 先 taskkill + 等，copy 后 `if errorlevel 1 exit /b 1` |
| MSYS 下 `timeout /t 1` 报错 | GNU timeout 抢占 | `invalid time interval` | 换 `ping -n 2 127.0.0.1 >nul` |
| 中文 `.cmd` 乱码/解析失败 | GBK 读取 | 命令行为乱码 | 启动脚本全 ASCII |
| 中文 `.ps1` 解析报错 | PS 5.1 按 ANSI 读无 BOM 文件 | `Unexpected token` | 存 UTF-8 **with BOM** |

---

## 5. 设置项清单（权威，改前先看）

| 分组 | 参数 | 类型/范围 | 说明 |
|---|---|---|---|
| 外观 | `name` | 文本 | 显示名 |
| | `orbSize` | 16–44 | 球体像素 |
| | `orbColor` | #RRGGBB | 球体颜色（CSS 变量 `--pet-blue`） |
| 动作 | `wobble` | 0–100 | 抖动幅度 → `setWobble()`（改 zeta+squash） |
| | `spring` | 3–24 | 移动刚度 |
| | `zeta` | 0.35–1.15 | 阻尼比 |
| | `dragLag` | 0.05–0.50 | 拖动跟手 |
| | `wanderGap` | 2000–120000 ms | 巡游间隔（core 里是 `[0.7x,1.3x]` 区间） |
| | `auto` | bool | 自动巡游 |
| | `trail` | bool | 拖尾 |
| | `ripple` | bool | 待机波纹 |
| 感知 | `scanGap` | 8000–120000 ms | 看屏幕间隔 |
| | `apiKey` / `baseURL` / `model` | 文本 | 模型接入 |
| 启动 | 开机自启 | 开关 | **不进 config**，读写 `HKCU\...\Run\XiaolanPet` |
| AI | `wanderGapAI` / `scanGapAI` | bool | 该间隔交给模型决定 |

**新增一个设置项要同步 4 处**（漏一处就"改了没反应"）：
1. `dist/settings.html`：HTML 控件 + `els` 映射 + `collect()` + `fill()` + 监听
2. `dist/pet.html`：`applyCfg()` 里应用（CSS 变量或 `pet.set`）
3. `core/pet.js`：`cfg` 默认值 + 真正用它的地方
4. `NOTES.md` 的设置项清单

---

## 6. 由 AI 控制节奏

`see` 命令的提示词要求模型额外返回：

- `wander_ms` 2500–60000
- `next_scan_ms` 8000–120000

Rust `clamp` 后随 `worthy` 一起返回；`pet.html` 里只在开关打开时采用：
`wanderGapAI` → `pet.set({wanderGap:[0.7x,1.3x]})`；`scanGapAI` → `scanOverride` + `restartScanTimer()`。
**没配 API Key 时不会调模型**，自动回退滑杆值。

---

## 7. 交付流程（固定四步）

```
1) app-tauri\build.cmd      # sync core → dist，cargo build --release
2) deskpet\deploy.cmd       # taskkill → copy → 校验
3) 从 %LOCALAPPDATA%\Programs\Xiaolan 启动
4) 按 §3 验证 + 截图
```

桌面快捷方式 `小蓝.lnk` 指向部署后的 exe；`启动小蓝.cmd` 同样。

---

## 8. 维护协议

遵守 `skillcraft-from-retro` §11 总则。项目专属补充：

- **改交互/动画**：必须用连拍（35–70ms 间隔）或日志事件验证"确实发生了"，不能只看截图单帧。
- **改窗口/DPI**：验证 `innerWidth` 是否等于屏幕 CSS 宽，以及宠物能否到四角。
- **加设置项**：按 §5 的四处同步清单。
- **升级 Tauri/WebView2 大版本**：重跑 §3，重点看托盘与设置窗口预建是否仍成立。
- **结论过期**：按 `skillcraft-from-retro` §11.8 走（标【存疑】→ 扫传播面 → 标【已修正】另起条目），不删历史。
- **播报**：格式见 `~/.dsh/SKILLS-MANAGED.md` §四；本技能播报名 `skillcraft-xiaolan-deskpet`；未改动不播报。

---

## 9. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-27 | 初版：整理三窗口架构、13 项设置、点击抖动、AI 节奏、交付与验证流程 |
| 2026-11-27 | §8 结论过期改为引用 retro §11.8 纠错流程 |
| 2026-11-27 | §8 补播报名（格式以清单 §四为准），与其他受管技能一致 |
