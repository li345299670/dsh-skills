---
name: windows-desktop-app-permissions
description: "Windows 桌面应用（Tauri/Electron/原生 exe）在开发与分发中遇到系统权限类拦截时的排障与修复指南：托盘图标注册失败（Shell_NotifyIcon 返回 FALSE / GetLastError=5 拒绝访问）、低完整性(Low Mandatory Level)与 UIPI、SmartScreen\"发布者未知\"、杀软拦截、开机自启写注册表失败、单实例互斥等。当出现\"托盘没图标\"\"点了没反应\"\"无法启动/被安全拦截\"\"权限不够\"这类症状，且程序是从 DSH/沙箱工作区构建或启动的时候，优先使用本技能。也包含本技能的维护协议。"
---

# Windows 桌面应用 · 权限与系统拦截排障

用于"代码明明没问题，但系统层面就是不让你干活"的场景。所有结论都来自实测，附判定命令。

**分类**：平台排障（`windows-` 前缀）。**不适用**：具体项目的业务坑位（写 `skillcraft-<project>`）、DSH 插件自身问题（走 `dsh-plugin-triage`）。

---

## 0. 排障顺序（照这个顺序走，别跳）

1. 先看**进程完整性**是不是被降级了（80% 的怪问题在这里）
2. 再看 **API 返回值 + GetLastError**（不要看"失败"两个字就猜）
3. 然后看**安全软件/策略**是否介入
4. 最后才是代码逻辑

> **反模式（血泪教训）**：看到"失败了"就直接改代码、重新构建、再试。这次为此连续烧了十几轮构建（1 分钟一次）都没定位到问题，真正的根因是三行命令就能查出来的完整性标签。**每一步都要有一个能否证伪的观测**，不要靠"这次可能对了"。

---

## 1. 头号杀手：DSH 工作区的低完整性标签

### 现象
- 托盘图标怎么都不出现（代码返回成功也一样）
- `Shell_NotifyIconW(NIM_ADD, ...)` 返回 `FALSE`，`GetLastError()` = `5`（拒绝访问）
- 双击 exe 弹 SmartScreen **"发布者未知 / 无法识别的应用"**
- 某些 shell 集成、拖放、剪贴板功能异常
- 写 `%USERPROFILE%\.cargo`、`%TEMP%` 等目录报"拒绝访问"

### 根因
DSH 的 `workspace-write` 会给工作区目录打 **Low Mandatory Level** 完整性标签：

```
icacls <workspace>\wks1
  Mandatory Label\Low Mandatory Level:(OI)(CI)(NW)
```

构建产物继承该标签。**Windows 在执行带低完整性标签的文件时，会让新进程以低完整性 (4096) 运行**（不是只限制文件写入）。而资源管理器 Explorer 是 Medium (8192)，UIPI（用户界面特权隔离）**禁止低完整性进程向高完整性进程发送窗口消息** —— `Shell_NotifyIcon` 恰恰是往 `Shell_TrayWnd` 发消息，于是被拒。

### 判定
```bash
# 1) 看目录标签
icacls "<workspace>\wks1"

# 2) 看进程完整性（4096=Low，8192=Medium）
#    最直观：从工作区启动 exe，然后看托盘有没有图标 + 日志里的 GetLastError=5
```
判据：**工作区有 Low 标签 + exe 从那里启动 + Shell_NotifyIcon 错误 5** = 命中本条。

### 解决
把可执行文件**部署到正常用户目录**再运行，不要从工作区直接跑：

```
%LOCALAPPDATA%\Programs\<AppName>\<app>.exe
```

部署脚本要点：
- 先 `taskkill /IM <app>.exe /F`，等 1 秒（Windows 文件占用）
- 用 `ping -n 2 127.0.0.1 >nul` 代替 `timeout /t 1`（MSYS 环境下 `timeout` 会解析成 GNU timeout 而报 `invalid time interval`）
- 复制后**校验哈希**（`md5sum` 源和目标一致），失败要 `exit /b 1`，不要只打印 "Deployed"
- 快捷方式、启动脚本全部指向部署后的路径
- 配置/数据目录跟着 exe 走（`exe同级/data/`），复制时保留

### 试过但没用（别再试）
- `icacls <文件> /setintegritylevel Medium` —— 在沙箱内返回 Access denied
- 代码签名 —— 不改变完整性等级
- 关闭杀毒软件 —— 与完整性无关
- 计划任务 / WMI 启动 —— 只要 exe 本身带低标签，进程仍是低完整性

---

## 2. 托盘图标注册（Shell_NotifyIcon）的硬性要求

即使完整性正常，下面每一条都可能导致**"注册成功但不显示"**或**"点了没反应"**。

| 要求 | 说明 |
|---|---|
| 窗口必须是真顶层窗口 | **不能用 `HWND_MESSAGE`**（message-only 窗口不支持托盘）。用 `WS_POPUP` 且不 Show 的隐藏窗口 |
| 必须有消息泵 | 托盘回调窗口要建在有消息循环的线程上（通常是主线程）。建在临时线程上 → 图标在，点击无响应 |
| 图标必须有效 | 显式 `include_bytes!` 一个 PNG/ICO，`LoadImageW(..., LR_LOADFROMFILE)` 或 `Image::from_bytes`；不要依赖框架的 `default_window_icon()`（未打包时常为 None） |
| 框架的句柄要保活 | **Tauri v2 的 `TrayIcon` 是引用计数的，`build()` 返回值一被 drop，图标立刻消失**。必须 `app.manage(tray)` 存起来 |
| 失败要重试 | shell 可能启动瞬间未就绪，1.5–5 秒间隔重试若干次是合理的 |

排查顺序：
```bash
# 1) 进程里有没有这个 exe 的托盘登记
reg query "HKCU\Control Panel\NotifyIconSettings" /s | findstr /i "<app>"

# 2) 溢出面板里有没有它（Win11 新图标默认进溢出区）
#    UIA 枚举 Shell_TrayWnd → 点“显示隐藏的图标”→ TopLevelWindowForOverflowXamlIsland 的子元素名字

# 3) 自己的日志里有没有 tray OK / GetLastError
```

> 注意：Win11 任务栏由 DirectComposition 渲染，**GDI 的 `CopyFromScreen` 截不到任务栏**，用截图验证托盘的结论不可靠。`PrintWindow(..., PW_RENDERFULLCONTENT=2)` 能拍任务栏左侧，但拍不到右侧通知区。

---

## 3. SmartScreen / "发布者未知"

### 现象
双击 exe 弹「Windows 已保护你的电脑 / 发布者未知」。

### 原因
- 本地编译、无代码签名 → 必然
- **叠加低完整性标签时更容易触发**（见第 1 节，低完整性文件本身就被视为不可信）

### 处理
1. 用户侧：点「更多信息」→「仍要运行」（一次性）
2. 开发侧（本机免打扰）：自签名证书 + 导入信任库
   ```powershell
   $c = New-SelfSignedCertificate -Type CodeSigningCert -Subject "CN=<App> Dev" `
        -CertStoreLocation "Cert:\CurrentUser\My" -NotAfter (Get-Date).AddYears(5) `
        -KeyUsage DigitalSignature -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
   Export-Certificate -Cert $c -FilePath .\dev.cer
   Import-Certificate -FilePath .\dev.cer -CertStoreLocation "Cert:\CurrentUser\Root"
   Import-Certificate -FilePath .\dev.cer -CertStoreLocation "Cert:\CurrentUser\TrustedPublisher"
   signtool sign /sha1 $c.Thumbprint /fd SHA256 "app.exe"
   ```
   - **只对本机有效**，别的机器仍然会弹
   - 自签名**消除不了 SmartScreen 的声誉提示**（SmartScreen 只认公共 CA 签名 + 下载量）
   - 导出 `.pfx` 可能被安全策略拦（敏感扩展名），用 `/sha1` 从证书库签名可绕开导出
3. 正式分发：购买 OV/EV 代码签名证书，或做安装包积累声誉

---

## 4. 开机自启

写 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`，值名为应用标识，数据是**带引号的 exe 绝对路径**。

- 开启：`RegSetValueExW(hKey, name, 0, REG_SZ, data, len)`
- 关闭：`RegDeleteValueW`；返回 `2`（ERROR_FILE_NOT_FOUND，本来就没有）也要当作成功
- **开关状态不要存进配置文件**，每次打开设置页都去读注册表真实状态，否则会出现"开关显示开、实际没生效"
- 验证：`reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v <Name>`

---

## 5. 单实例 / 进程互斥

需求是"再启动一次就把旧的关掉"时：
- `CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS)` 枚举同名 exe，`OpenProcess(PROCESS_TERMINATE|SYNCHRONIZE)` + `TerminateProcess` + `WaitForSingleObject`
- 排除自身 PID；启动前执行，结束后 sleep 几百毫秒再建窗口
- 需求是"只允许一个，第二次启动直接退出"时，改用命名互斥量（`CreateMutexW` + `ERROR_ALREADY_EXISTS`）

---

## 6. 其他踩过的系统级坑（顺手记）

| 坑 | 现象 | 处理 |
|---|---|---|
| DPI 缩放 | 窗口尺寸是屏幕的 1.5 倍，元素跑到屏幕外 | `SPI_GETWORKAREA` 返回物理像素，而某些框架的 `set_size` 还会再乘一次缩放 → 传逻辑尺寸 `physical/scale` |
| 透明置顶窗口挡任务栏 | 铺满整屏后任务栏被隐藏 | 只铺工作区（屏幕减任务栏），别铺全屏 |
| 运行时创建 WebView2 窗口 | 窗口框出来了但永远白屏，后续代码不执行 | 在命令/事件回调里 `build()` 会死锁。**改成启动时预建并 `.visible(false)`，运行时只 show/hide** |
| 关闭窗口用 destroy | 关掉后下次打不开 | 拦截 `CloseRequested`：`prevent_close()` + `hide()`，需要时再 `show()` |
| MSYS 里跑 `.cmd` | 中文乱码、`timeout` 报错 | 脚本全用 ASCII；`timeout` 换 `ping` |
| 中文 PowerShell 脚本 | 解析报错 `Unexpected token` | 存成 **UTF-8 with BOM**，否则 PS 5.1 按 ANSI 读 |

---

## 7. 验证清单（改完必跑）

```bash
# 完整性 / 部署位置
icacls "$LOCALAPPDATA\Programs\<App>\<app>.exe"
ls "$LOCALAPPDATA\Programs\<App>\<app>.exe"      # 确认真的在部署目录

# 托盘是否注册
reg query "HKCU\Control Panel\NotifyIconSettings" /s | findstr /i "<app>"

# 应用自己的日志（要打 GetLastError！）
tail -20 "$LOCALAPPDATA\Programs\<App>\data\app.log"

# 开机自启
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v <Name>
```

判定标准：日志里出现 `tray OK` 且注册表能查到本 exe，才算真的成功；只看"程序跑起来了"不算。

---

## 8. 本技能的维护协议（必须遵守）

**触发维护的时机**：遇到任何新的权限类/系统拦截类问题，或者发现本文档某条结论被推翻。

**每次维护必须做的事**：

1. **先存证据，再下结论**：记录原始返回值（`GetLastError`/HRESULT/事件日志原文）、复现步骤、受影响的环境（系统版本、是否管理员、装了什么安全软件）。不要只写"改成 X 就好了"。
2. **一次只变一个变量做 A/B**：换路径 / 换签名 / 换启动方式 / 换完整性等级，分别测，别混着改。
3. **给出可复现的最小判定命令**，并加进第 7 节的验证清单。判定命令要能直接粘贴运行。
4. **追加成一节**，固定格式：
   ```
   ### 现象
   ### 根因
   ### 判定（命令）
   ### 解决
   ### 试过但没用
   ```
   "试过但没用"必须写 —— 它能把下次的搜索空间砍掉一半。
5. **推翻旧结论**：按 `skillcraft-from-retro` §11.8 六步执行（先标【存疑】→ 扫传播面 → 标【已修正】另起一节写新结论与证据），不删历史。
6. **更新 frontmatter 的 description**：把新症状的关键词加进去（比如"托盘不显示""0x5""被拦截"），否则下次路由不到本技能。
7. **更新第 0 节的排障顺序**：如果新问题应该更早被检查，把它插到对应位置。

**不要做的事**：不要把一次性业务逻辑写进来；不要把"某框架的 bug"写成"所有框架都这样"；没有实测过的结论标 `（待验证）`。

**复核周期**：每次 App 分发方式变化（加安装包、换签名、上架）、DSH 升级大版本（沙箱策略可能变）、或换机器/换安全软件后，回来重跑第 7 节验证清单。

## 9. DSH 统一维护协议（跨技能）

本技能由 DSH 创作，纳入统一维护范围；与 `skillcraft-from-retro` §11 保持一致。

- **受管**：本技能的所有条目（§1–§6）在出现新证据时必须更新；
- **手动触发**：用户说"总结一下经验 / 复盘 / 更新技能"时立即维护；
- **自动触发**：新权限类坑位、同一拦截第二次出现、旧结论被推翻（标 `【已修正 日期】` 后另起条目）；
- **播报**：格式见 `~/.dsh/SKILLS-MANAGED.md` §四；本技能播报名 `windows-desktop-app-permissions`；未改动不播报；
- **分工**：平台通用判据留本技能；具体项目细节写 `skillcraft-<project>`，不要混写；
- **其余细则**（触发词全集、记账要求、结构自查、维护相关提问先贴受管技能表）一律以 `skillcraft-from-retro` §11 为准，本节不复制，避免两边漂移。

## 10. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-27 | 初版：低完整性、托盘注册、SmartScreen、开机自启、单实例等排障条目 |
| 2026-11-27 | §9 改为指针式，去掉与 retro §11 不同步的副本；补 §10 变更记录 |
| 2026-11-27 | §8.5 推翻旧结论改为引用 retro §11.8 纠错六步，不再自写流程 |
| 2026-11-27 | 播报行收敛为指针（格式以清单 §四为准），删掉本文件里的重复格式 |
| 2026-11-27 | 补「分类 / 不适用」边界段（原缺，与其他受管技能不一致） |
