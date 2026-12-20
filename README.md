# DSH 经验技能库（dsh-skills）

一套由 DSH 自建、可持续维护的「经验技能」集合：把踩过的坑、验证过的流程固化成技能，装到新的 DSH / WorkBuddy 上就能直接复用。

**仓库描述**：DSH 自建经验技能集（复盘沉淀 / 难题固化 / 项目总账 / 平台排障 / 交付发布），一条命令装到新的 DSH 或 WorkBuddy。

## 一键安装

Windows（PowerShell）：

```powershell
irm https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/install.ps1 | iex
```

macOS / Linux / Git Bash：

```bash
curl -fsSL https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/install.sh | bash
```

装到自定义目录（例如 WorkBuddy 或测试 profile）：

```powershell
# PowerShell
& ([scriptblock]::Create((irm https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/install.ps1))) -Target 'D:\other\.dsh\skills'
```

```bash
# bash
curl -fsSL https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/install.sh | bash -s -- --target ~/other/.dsh/skills
```

脚本行为：下载仓库 zip → 解压到临时目录 → 把 `skills/*` 逐个复制进目标目录；**已存在的同名技能会先备份为 `<name>.bak-<时间戳>` 再覆盖**，不会静默丢内容。装完重启会话即可在技能目录里看到。

> 下载通道说明：安装脚本走 **jsDelivr CDN**（`raw.githubusercontent.com` 在国内常不可达），仓库 zip 走 **codeload.github.com**（比 `github.com/archive` 快十几倍）。安装脚本本身兼容无 `unzip` 的环境（自动回退 `tar` / `python`）。
> 如果更新后拿到的还是旧版脚本，刷新一次 CDN 缓存：
> `curl https://purge.jsdelivr.net/gh/li345299670/dsh-skills@main/install.ps1`（或把 `install.ps1` 换成 `install.sh`）。

## 更新到最新（已安装过的设备）

装了之后想拉最新版，跑升级脚本（只覆盖有变化的技能，旧版自动备份）：

```powershell
# Windows PowerShell
irm https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/update.ps1 | iex
```

```bash
# macOS / Linux / Git Bash
curl -fsSL https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/update.sh | bash
```

只想看有没有更新、不动磁盘：

```powershell
& ([scriptblock]::Create((irm https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/update.ps1))) -Check
```

```bash
curl -fsSL https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/update.sh | bash -s -- --check
```

更新逻辑：按目录逐文件比 SHA-256 → 一致就跳过、有差异就把旧目录改名成 `<name>.bak-<时间戳>` 再写入；装完在目标目录写 `.dsh-skills-version`（记录远端 `VERSION` 与本次更新时间），下次可据此判断落后与否。

**想让它自动更新**（Windows，每天 9:00 静默检查并更新）：

```powershell
schtasks /create /tn "dsh-skills-update" /tr "powershell -NoProfile -WindowStyle Hidden -Command \"irm https://cdn.jsdelivr.net/gh/li345299670/dsh-skills@main/update.ps1 | iex\"" /sc daily /st 09:00
```

> 注意：定时更新只改 `~/.dsh/skills` 里的文件，新技能仍要等下一轮会话刷新（或重启 DSH）才会出现在技能目录里。

## 包含哪些技能

| 技能 | 分类 | 作用 |
|---|---|---|
| `skillcraft-from-retro` | 技能工程 / meta | 复盘沉淀流程；维护协议权威版本（§11）、命名与分类规范、全技能自检 |
| `skillcraft-from-blockers` | 技能工程 / meta | 难题反复触发后的固化流程（四问门槛、8 步） |
| `desktop-app-dev` | **类型：桌面应用** | Windows 桌面工具开发与分发（Tauri/Electron/Godot/pywebview）：选型、打包体积、启动与系统集成、部署交付；项目档案在 `skills/desktop-app-dev/reference/`（小蓝） |
| `mod-manager-dev` | **类型：MOD 管理器** | 游戏 MOD 管理器 / 汉化补丁器：UE4SS 与 Godot PCK 解析、读写保存语义、同长度补丁、加载顺序与冲突、完整性校验、启停 UI；项目档案在 `skills/mod-manager-dev/reference/`（ac8、Defilade） |
| `windows-desktop-app-permissions` | 平台排障 | Windows 权限/拦截类问题排障（托盘、UIPI、SmartScreen、单实例） |
| `web-human-verification` | 通用 web | 人机验证过不去时改用用户真实浏览器 |
| `dsh-plugin-triage` | DSH 机制 / 运维 | 插件分诊、删留判据、卸载残留清理 |
| `github-artifact-publish` | 交付 / 运维 | 本机产物 → GitHub 仓库/Release 全流程（判归属、脱敏、认证推送） |
| `game-cg-unlock` | **类型：游戏工具** | 解锁单机游戏 CG/画廊/回想并导出有进度的全解锁存档（Unity / RPG Maker / Utage）；项目档案在 `skills/game-cg-unlock/reference/` |
| `vam-resource-download` | **类型：游戏资源维护** | VaM / F95zone 收藏作者资源更新：版本比对、MediaFire/PixelDrain 下载、VAR 校验、日期归档、管理器刷新 |

## 维护方式

- 本仓库是**发布副本**，源头在维护者的 `~/.dsh/skills`；每次维护后重新同步并提交。
- 上游维护协议见 `skills/skillcraft-from-retro/SKILL.md` §11（细则在 `reference/maintenance.md`）。
- 内容已做路径脱敏（不含本机用户目录与工作区绝对路径），可安全公开。

## 目录结构

```
skills/<技能名>/SKILL.md        # 技能正文（frontmatter: name + description）
skills/<技能名>/reference/*.md  # 按需加载的细则（可选）
install.ps1 / install.sh        # 一键安装脚本
```

命名规范：小写 kebab-case，`name` 必须匹配 `^[a-z0-9]+(-[a-z0-9]+)*$`（否则 DSH 会以 `invalid skill name` 忽略该技能）。
