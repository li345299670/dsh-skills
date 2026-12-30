---
name: skillcraft-from-retro
description: "用户说「总结一下经验 / 总结经验 / 总结下经验 / 复盘 / 沉淀一下 / 把经验写进技能 / 更新技能 / 维护所有技能」时必须先加载本技能：把经验直接写进 ~/.dsh/skills 下的现有类型技能（没有同类才新建类型技能），不要只新建一份 xxx经验.md 文档。流程：素材取证、筛选矩阵（可复用性/验证强度/维护成本）、四类归档、分类与命名权威规范、7 步固化流程、分类台账、防无限增殖规则、模板与检查清单；顺境经验（项目做完、有好方法）走本技能，遇到「同一问题反复触发、多次未解决」的难题型沉淀改走 skillcraft-from-blockers。"
---

# 项目复盘 → 沉淀成技能（Retro → Skill）

**分类**：技能工程 / meta（`skillcraft-` 前缀）。
**分工**：本技能处理"**顺境经验**"——项目/阶段做完，总结出下次能省时间、能防错的好方法；难题型沉淀见 `skillcraft-from-blockers`。本文件 §5 是**分类与命名的权威规范**。

> **最小读取路径**（省钱，也防乱引）：只做沉淀 → 读 §1–§9 就够；要播报/记账 → 只用 §11.3、§11.4；要纠错 → 只读 §11.8。不要为了"完整"通读全文，也不要为了一个播报格式把整节读进来。

## 0. 开工前先查（比复盘更省事的一步）

新项目/新阶段开始前，先花 10 秒看两处，再决定技术栈：

```bash
ls ~/.dsh/skills | grep -i skillcraft-      # 有没有同类项目技能
grep -l "Tauri\|Electron\|pywebview" ~/.dsh/skills/*/SKILL.md
```

为什么写进流程：Defilade 项目一开始选 pywebview，而同一台机器上 AC8 项目早已是 Tauri、
技能库里就写着；等用户点出来才迁移，代价是整套工具链返工。**已有项目技能 + 用户既有栈偏好
是选型的第一手证据，比现场权衡更快也更准。** 拿不准就问一句"桌面端想用什么栈"。

## 1. 什么时候做复盘沉淀（触发）

- 一个项目/里程碑交付后（安装包能跑、验收通过）；
- 一次长任务收尾（>1 天、>20 次工具调用）；
- 用户说"总结一下经验 / 总结经验 / 总结下经验 / 复盘 / 沉淀一下 / 把经验写进技能 / 更新技能"；
- 复盘中发现了重复出现的模式（哪怕是好事，比如某个验证流程特别有效）。

**硬性要求（2026-12-20）**：用户说「总结经验」时，**交付物是 `~/.dsh/skills` 下的技能文件更新**，不是在工作区新建一份 `xxx经验.md`。
正确顺序：读本技能 → 查 `~/.dsh/skills` 里有没有同类类型技能（`ls ~/.dsh/skills`）→ 有就扩写它（必要时加 `reference/<项目>.md`）→ 更新 §7 台账与变更记录 → 按 §11.3 播报。
**反例（已多次发生）**：只把核心要点整理成 `VAM资源下载经验.md` 之类的文档就交付，技能本身一字未改 —— 下次换会话依然调不到。

频率约束：**同一项目在一个阶段内最多做 1 次**，避免每次小改动都产技能（手动触发不受此限，见 §11.2）。

## 2. 素材来源（没有证据不写）

| 素材 | 用途 |
|---|---|
| `git diff --stat` / 变更文件清单 | 判断改了什么、范围多大 |
| 测试与自检输出（条数、通过率） | 证明方法有效 |
| 部署/安装日志、哈希对比 | 证明交付可复现 |
| 截图/录屏 | UI 结论的证据 |
| 耗时/体积基线 | 量化收益（如 25 MB → 6.4 MB） |

## 3. 值不值得写成技能（筛选矩阵）

按 **可复用性 × 验证强度 ÷ 维护成本** 排序，只保留高价值项：

| 维度 | 高分特征 | 低分特征（不写） |
|---|---|---|
| 可复用性 | 换项目还会用（流程、判据、工具链） | 只对这个仓库/这次数据成立 |
| 验证强度 | 有命令、有数字、有前后对比 | "感觉好多了" |
| 维护成本 | 结论稳定，半年不用改 | 依赖会频繁变的第三方行为 |

**明确不写成技能**：一次性业务规则、某个用户的目录、临时脚本参数、README 的复述。

## 4. 归类（四类，先归类再动笔）

1. **工程流程**：需求拆解、验证顺序、发布检查单；
2. **工具链**：构建/打包/部署/调试的具体命令与坑；
3. **UI / 交互**：布局、状态管理、动画、可访问性；
4. **交付 / 运维**：安装包、快捷方式、卸载、回滚。

跨类的，放"主类"技能里，其他类只加一行指针，不复制全文。

## 5. 分类与命名规范（权威）

```
~/.dsh/skills/<name>/SKILL.md      # 目录名 = frontmatter name
name = <category>-<slug>
```

| 分类前缀 | 含义 | 例子 | 上限 |
|---|---|---|---|
| `skillcraft-` | 技能工程 / meta（如何沉淀技能） | `skillcraft-from-retro`、`skillcraft-from-blockers` | 固定 3 个以内 |
| `<domain>-` | **类型 / 领域能力（默认形态）** | `desktop-app-dev`、`windows-desktop-app-permissions`、`web-human-verification` | 按主题 |
| `dsh-` | DSH 自身机制 | `dsh-doc`、`dsh-plugin-triage` | 按主题 |

**项目不建技能**（2026-12-06 起）：项目名不进技能名。项目特有的事实写进所属**类型技能**的 `reference/<项目>.md`，可复用的判据提炼回 SKILL.md 正文。理由见 §5.1。

规则：
- slug 只表达**一个能力**，用连字符；禁止 `and`、`misc`、`other`、`v2`；
- 一个分类下同一主题只能有一个技能，扩写而不是新建；
- 每个技能必须有 `description`（含触发词）、分类与边界、判定/验证、维护协议、变更记录；
- 新建或改名后同步更新本文 §7 的台账。
- `description` 用双引号时，正文里不能出现未转义的英文双引号（会 YAML 解析失败、技能静默消失）；用中文引号或 `\"`。
- 每次改完 frontmatter，必须确认该技能仍出现在技能目录（例如 `ls ~/.dsh/skills` 且系统技能列表可见）。

### 5.1 为什么技能会「调用不到」（路由反模式，必读）

DSH 只把每个技能的 `description` 注入上下文，模型**靠这段描述匹配当前任务**。能否被调用几乎完全由 description 决定。实测踩过的四类反模式：

1. **名字里带项目名** → 只有"提到那个项目"才命中。曾建过 `skillcraft-ac8-modmanager`、`skillcraft-xiaolan-deskpet`、`skillcraft-defilade-modmanager`，做**同类新项目**（另一个 Tauri 桌面工具）时一次都没被路由到。**修法**：改成类型名（`desktop-app-dev`），触发词写症状与技术栈。
2. **description 写"项目介绍"而不是"何时该用"** → 通篇项目背景/成绩，没有用户会说的词。**修法**：句首就是症状（「点了没反应」「托盘没图标」「打包太大」）+ 技术栈（Tauri/Godot/PCK），最后一句才是"含维护协议"这类元信息。
3. **同类技能互相稀释** → 名里有重叠词（`dev-expert`/`dev-god`/`game-developer` 都命中"写代码"），模型会选通用那个。**修法**：类型技能只覆盖别人不覆盖的细分（桌面应用分发、Godot PCK），第一句就点明"不是通用编程"。
4. **技能存在但没被加载** → frontmatter 坏了（`name` 非法、`description` 引号未转义）会被**静默丢弃**，目录里看不到就永远调不到。**修法**：改完必查技能目录里还在不在。
5. **把经验写成工作区 md 文档而不是技能** → 模型把"总结经验"理解成"写一份总结文档"，于是新建 `VAM资源下载经验.md` 之类，技能文件一动不动；下次会话自然调不到。**修法**：`总结一下经验` 的交付物必须是技能文件更新；工作区文档最多当草稿，还要在文档里链接被更新的技能。

判定方法：拿 5 句"用户真实会说的话"去对 description，命中 0 句就是写错了。

## 6. 固化流程（7 步）

1. 复盘：列出"做对了什么/绕了什么弯路"；
2. 取证：调用上面的素材，留下数字；
3. 归类：按 §4 选主类；
4. 查重：`ls ~/.dsh/skills` 或 `find-skills`，同类存在 → 扩写原技能；
5. 抽象：把项目细节提炼成"判据 + 步骤 + 反例"；
6. 落盘：按 §5 命名，写 frontmatter 与正文；
7. 验收：技能出现在会话技能目录；用一次真实场景验证它确实能被路由到（description 关键词是否命中）。

## 7. 分类台账（每次变更必须更新）

| 技能 | 分类 | 覆盖内容 | 最后更新 |
|---|---|---|---|
| `skillcraft-from-retro` | 技能工程 / meta | 复盘沉淀流程、命名规范、防增殖、路由反模式（为什么调用不到） | 2026-12-20 |
| `skillcraft-from-blockers` | 技能工程 / meta | 难题固化流程、四问门槛 | 2026-12-20 |
| `desktop-app-dev` | 类型：桌面应用开发 | Tauri/Electron/Godot/pywebview 选型、打包体积、Tauri 2 `custom-protocol`/前端嵌入、PyInstaller 侧车、构建失败门禁与部署校验、启动与系统集成、部署交付、`[hidden]` 遮罩与视图切换、收尾清理中间文件（下载原包/沙箱/截图）；项目档案在 `reference/`（小蓝） | 2026-12-20 |
| `mod-manager-dev` | 类型：MOD 与资源库管理器 | 资源格式解析、读写保存语义、同长度补丁、加载顺序冲突、完整性校验、批量启停/排序、预览图与灯箱、交付后可删/必留、链接型库接管/回滚、外部库根白名单与缩略图、IndexedDB 只读迁移、清理分析；**插件管理侧车合并、下载前严格版本比对(dedupRoot)、Hub 缺失依赖精确补全、服务端真实分页与页窗口、更新检查 N+1、受保护能力回归、DB/localStorage 单一真相源、构建工作区同步**；项目档案在 `reference/` | 2026-12-20 |
| `windows-desktop-app-permissions` | 平台排障 | Windows 权限/拦截类问题 | 2026-11-27 |
| `web-human-verification` | 通用 web | 人机验证/Cloudflare 卡住时改用用户浏览器；Nexus Mods 默认 profile Chrome + DSH bridge；同源 fetch 批量取页面/图链；**F95 `/dl/` hCaptcha 用 NoneCap 扩展自动通过 + 等 token 后点 Continue** | 2026-12-20 |
| `dsh-plugin-triage` | DSH 机制 / 运维 | 插件三类分诊、删留判据、删除残留清理、配置三铁律 | 2026-11-27 |
| `github-artifact-publish` | 交付 / 运维 | 本机产物 → GitHub 仓库 + Release：判归属、选源、脱敏闭环、认证推送、资产上传 | 2026-12-20 |
| `game-cg-unlock` | 类型：游戏工具 | 解锁单机游戏 CG/画廊/回想/图库并导出全解锁存档：Unity Mono/IL2CPP/PlayerPrefs 注册表、RPG Maker VX Ace/MV/Utage/Electron（含 Electron+Cocos）的持久化 flag、入口条件、补丁核对、网上存档下载限制；reference 含 NtrOffice、Fleeting Iris、Incubus、My Special Summer Vacation 2、Scars of Summer / After、SPITE、My Summer Vacation、ElectronicStore、V-Lover、Cosplayer 妻、Village Rhapsody、Workplace Rhapsody | 2026-12-22 |
| `vam-resource-download` | 类型：游戏资源维护 | VaM 收藏作者更新：F95 合集解析、AddonPackage2 严格基名+版本比对/候选目录比对、MediaFire/PixelDrain/MEGA、VAR 校验/日期归档、双管理器刷新；**NoneCap 自动 hCaptcha、F95 网络不可达判定、Hub 精确依赖补全、Hub getResources 的 username/category/服务端分页、getResourceDetail 预览字段、作者级更新聚合** | 2026-12-20 |
| `comfyui-workflow-layout` | 类型：ComfyUI 工作流排版 | 节点/分组框遮挡、高度公式、UI 自动加宽后二次校验、分组标题留白 | 2026-12-27 |
| `minimax-h3-video-prompt` | 类型：本地视频提示词 | MiniMax H3 R2V 提示词（体式/动作分段/画风锚/声音/体液/偷窥 NTR）与 LoRA 数值 | 2026-12-27 |

> **机器可读清单**：`~/.dsh/SKILLS-MANAGED.md` —— 任何会话讨论「技能管理」前先读它，
> 受管范围以该文件为准；第三方技能只读、不主动提及。

## 8. 防无限增殖（与 blockers 共用）

1. **先查后建**；同类存在就扩写。
2. **项目不建技能**：项目事实写进类型技能的 `reference/<项目>.md`；meta 技能固定 3 个以内。
3. **一个能力一个 slug**；禁止"大杂烩"技能。
4. **季度清理**：连续 2 季未被引用 → 合并/删除（先备份）。
5. **新增必须记账**：§7 台账 + 技能内变更记录。
6. **禁止**：为单次任务建技能、把文档整篇复制成技能、用技能存业务数据。

## 9. 模板

```markdown
# <一句话标题>

**分类**：<类别>。**不适用**：<边界>。

### 判定 / 验证
```bash
<命令或检查项>
```

### 做法
1. …
2. …

### 反例
- <看似有效但没用>

### 维护协议
- 触发：
- 规则：

### 变更记录
| 日期 | 变更 |
|---|---|
```


## 10. 交付前检查清单

- [ ] 有素材证据（数字/命令/截图）
- [ ] **交付物是技能文件更新**（不是只在工作区新建 `xxx经验.md`）
- [ ] 已查重，选择"扩写"而非"新建"
- [ ] 命名符合 §5，一个能力一个 slug
- [ ] 写了反例与维护协议
- [ ] 更新了 §7 台账与变更记录
- [ ] 技能在目录中可见，description 含触发词

## 11. 维护协议总则（全 DSH 技能通用 · 权威版本）

> **细则全文在 `reference/maintenance.md`**。本文件只留索引：需要哪节读哪节，不要整份加载。

| 小节 | 管什么 | 什么时候读 |
|---|---|---|
| 11.1 受管范围 | 谁能改、谁只读 | 拿不准某技能归谁管 |
| 11.2 触发方式 | 手动 / 自动 / 不触发，以及顺境 vs 难题分流 | 判断"这次要不要维护" |
| 11.3 播报 | 最后一行播报格式 | 实际写入技能之后 |
| 11.4 硬要求 | 证据、不删历史、记账、结构自查 | 每次动笔改技能 |
| 11.5 关系 | 与其他技能的分工 | 不确定归属 |
| 11.6 先贴表 | 维护相关提问先贴受管技能表 | 用户问维护相关问题时 |
| 11.7 全技能自检 | 一次跑完全部受管技能的脚本 | 改完任一受管技能后 |
| 11.8 错误经验自修复 | 纠错六步 + 纠错台账 | 发现技能里写错了 |
| 11.9 大技能拆分 | 超过 8KB 时限渐进披露拆 reference | 技能正文太胖、触发成本高 |

**必读三律**（播报格式、旧结论不删、记账）：权威版本在 `~/.dsh/SKILLS-MANAGED.md` §四，本技能不复述，避免多版本。

## 12. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-27 | 初版：复盘沉淀流程、命名规范、防增殖 |
| 2026-11-27 | 新增 §11 维护总则与播报；补 YAML 引号校验 |
| 2026-11-27 | 修正章节编号：合并重复检查清单（§10 唯一）、§12 空标题移除 |
| 2026-11-27 | §11.4.6 自查命令改为只匹配编号标题，排除 §9 模板代码块内的示例标题 |
| 2026-11-27 | 台账新增 skillcraft-xiaolan-deskpet（小蓝项目经验总账） |
| 2026-11-27 | 新增 §11.6：维护相关提问先用受管技能表开头 |
| 2026-11-27 | 台账新增 dsh-plugin-triage（DSH 插件分诊与瘦身） |
| 2026-11-27 | §11.1 受管判据改为指向 SKILLS-MANAGED.md；§5 前缀表补 dsh-plugin-triage；各技能维护协议统一为「指针 + 差异」 |
| 2026-11-27 | 新增 §11.7 全技能自检脚本；§11.2 加顺境/难题分流；description 与 blockers 互指；§9 模板内标题降为 `###` |
| 2026-11-27 | 新增 §11.8 错误经验自修复（判定/降级/传播面扫描/纠错台账/纠错型播报）；各技能零散「已修正」条款改为指针 |
| 2026-11-27 | 解耦：头部加「最小读取路径」，§11.7 名册改为从 SKILLS-MANAGED.md 解析（去掉硬编码第二份名册） |
| 2026-11-27 | 拆分：§11 细则移入 `reference/maintenance.md`（按需读），主文件只留索引；播报格式收敛到清单 §四 |
| 2026-11-27 | reference §11.3 去掉格式串改为指针，播报格式真正只存清单 §四一处 |
| 2026-11-28 | §11.7 补「脚本看不到的四项」人工检查；新增 §11.9 大技能拆分（渐进披露）并写入实测收益 |
| 2026-11-28 | §7 台账新增 `github-artifact-publish`（本机产物→GitHub 仓库+Release 全流程） |
| 2026-12-04 | §7 台账新增 `skillcraft-defilade-modmanager`（Defilade 汉化+MOD 管理器项目总账） |
| 2026-12-04 | 新增 §0「开工前先查」：新项目先看同类项目技能与既有栈偏好，再定技术栈（Defilade 选型教训） |
| 2026-12-06 | **按类型重构**：三个项目技能合并为 `desktop-app-dev`（项目正文移入 `reference/`）；§5 前缀表取消 `skillcraft-<project>`，新增 §5.1 路由反模式（为什么调用不到）；§8.2 改为「项目不建技能」 |
| 2026-12-19 | §7 台账新增 `game-cg-unlock`（单机游戏 CG/画廊解锁类型技能，项目档案 reference/ntroffice.md） |
| 2026-12-20 | `game-cg-unlock` 扩写：全解锁存档必交付、优先有进度的新存档/网上 100% 存档、补丁先核对再打；新增 RPG Maker MV/NW.js 与 Scars of Summer / After、My Special Summer Vacation 2 档案，§7 台账更新 |
| 2026-12-20 | `web-human-verification` 补 Nexus Mods 实测：ego-browser 过不了 CF 并重置 about:blank；用 CUA 启动默认 profile Chrome 让 DSH Bridge 连上即可过，React 页面用 `browser_eval` 取数；§7 台账更新 |
| 2026-12-20 | `mod-manager-dev` 扩写 §2.1–2.4（链接型资源库接管/回滚、新库根白名单与缩略图链路、Chromium IndexedDB 只读迁移、可验证清理）并新增 `reference/vam-manager.md`；`desktop-app-dev` 补 Tauri 2 `custom-protocol`/前端嵌入、PyInstaller 侧车、构建失败门禁与部署校验；§7 台账更新 |
| 2026-12-20 | `mod-manager-dev` 新增 AOT3 项目：批量一键启停（依赖拓扑 + 统一 reconcile）、加载器开关文件共存、运行时生成物≠部署物、Steam 用 `steam://rungameid/<appid>` 启动并看 loader done 日志，新增 `reference/aot3-mod-manager.md`；`desktop-app-dev` 补 `[hidden]{display:none !important}`；`web-human-verification` 补 Start-Process 启动默认 profile Chrome 与同源 fetch 批量取图链；§7 台账更新 |
| 2026-12-20 | 补“收尾清理中间文件”：`desktop-app-dev` §6 加多落盘位置枚举/可删与必留分类/删前后计数比对/selftest 依赖 ZIP 的 README 说明；`mod-manager-dev` §7 加下载原包可删 vs library payload/previews/state 必留；`reference/aot3-mod-manager.md` 增清理记录；§7 台账更新 |
| 2026-12-20 | 新增 `vam-resource-download`：沉淀 VaM 收藏作者 F95zone 资源下载、版本比对、MediaFire/PixelDrain 取链、VAR 校验、按日期归档、双管理器刷新经验；§7 台账与 `SKILLS-MANAGED.md` 已同步 |
| 2026-12-20 | **强化触发（修复"总结经验不触发、反而新建 md 文档"）**：description 首句改为「用户说…时必须先加载本技能 + 写进现有类型技能，不要只新建 xxx经验.md」；§1 加硬性要求与反例；§5.1 加反模式 5（写文档代替改技能）；§10 加交付物检查项；§7 台账更新 |

| 2026-12-20 | 本轮（2026-12-20 晚）复盘：`web-human-verification` 增 F95 NoneCap hCaptcha 实测；`vam-resource-download` 增严格版本比对/目录比对/MEGA/NoneCap/网络不可达/Hub consent cookie；`mod-manager-dev` 增插件管理侧车合并、dedupRoot 前后端兜底、Hub 精确依赖补全 |
| 2026-12-20 | 晚二轮复盘：`mod-manager-dev` 增 §2.8 远程分页/更新 N+1/关注作者/更新卡片/入队语义、§2.9 受保护能力回归/单一真相源/构建同步；`vam-resource-download` 增 Hub getResources username/category/分页字段、getResourceDetail 预览字段、作者级更新；`mod-manager-dev/reference/vam-manager.md` 增第二轮交付状态与已知残余 |
| 2026-12-22 | 复盘本轮 7 款游戏：`game-cg-unlock` 增 MEGA 无头 Chrome 下载、Baidu 匿名 dlink 31360/31362 限制；新增 `reference/workplace-rhapsody.md` 记录 h_storage 双 .qt 与失败原因；去重 RPG Maker MV 重复条；§7 台账更新 |
| 2026-12-27 | 新增两个类型技能：`comfyui-workflow-layout`（工作流排版遮挡）、`minimax-h3-video-prompt`（H3 提示词与 LoRA 搭配）；§7 台账更新 |
