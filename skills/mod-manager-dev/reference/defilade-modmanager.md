# 项目档案：Defilade Demo 汉化 + MOD 管理器

> 本文件是 `desktop-app-dev` 的项目实例档案，按需读。通用判据在 SKILL.md。


# Defilade Demo 汉化 + MOD 管理器 · 项目经验总账

**分类**：项目经验（`skillcraft-<project>` 系列）。
**不适用**：通用 Windows 权限/拦截 → `windows-desktop-app-permissions`；Tauri/PyInstaller 的通用打包坑 → 也可看 `mod-manager-dev/reference/ac8-modmanager.md`（那边更细）。

## 0. 项目地图（先认路）

| 内容 | 位置 |
|---|---|
| 业务引擎（Python） | `<workspace>\wks1\modmanager`（`pcklib.py` / `build_pack.py` / `gdctext.py` / `params.py` / `engine/` / `server/`） |
| 界面（原生 JS，无依赖） | `modmanager/web`（`index.html` / `app.css` / `app.js` / `params-ui.js`） |
| Tauri 外壳（现役） | `<workspace>\wks1\modmanager-tauri` |
| 可分发产物 | `dist-tauri\`（主程序 3.27 MB + `defilade-backend.exe` 25.3 MB） |
| 安装目录 | `%LOCALAPPDATA%\Programs\DefiladeMODManager` |
| 桌面快捷方式 | `Defilade MOD 管理器.lnk` → 上面那个 exe |
| 游戏 | `D:\Program Files (x86)\Steam\steamapps\common\Defilade Demo` |
| 文档 | `README.md` / `汉化策略.md` / `参数MOD.md` |

基线数字：汉化 479 个 `.gdc`、6193 处替换、7.61 MB；重建整包 19–24 s / 3.9 GB / 14962 条目。

## 1. 选型复盘：为什么先 pywebview，后来必须 Tauri

**当时的理由（成立的部分）**
- 引擎全在 Python（numpy / pycryptodome / zstandard），pywebview 可以在**同一进程**里起 HTTP 服务，界面一行不用改；
- PyInstaller onefile 出**单个 26.6 MB exe**，双击即用，不用装运行时；
- 机器上当时**没有 Rust**；Tauri 还要 MSVC 链接器 + sidecar 进程管理，起步成本明显更高。

**代价（不成立的部分）**
- onefile 启动要往 `%TEMP%` 解包，而 `<workspace>` 带 **Low Mandatory Level** → `Could not create temporary directory!`，只能部署到 `%LOCALAPPDATA%` 才能跑；
- 没有安装包/托盘/自动更新的演进路径。

**真正的失误**：开工时**没查技能库、没问技术栈偏好**。`mod-manager-dev/reference/ac8-modmanager.md` 就装在库里、开头写着「Tauri 工程（现役）」，`ls ~/.dsh/skills` 一眼可见；问一句"桌面端想用什么技术栈"也只要一行。省下的 10 秒，后面用整套迁移来还（rustup 装进工作区、vcvars、ASCII bat、sidecar TEMP、WebView2 data_directory，约 4 轮返工）。

**当前结论（默认策略）**
- 桌面应用：**Tauri 外壳 + 重依赖引擎做 sidecar**；除非用户明确只要"免安装单文件"。
- 迁移成本参考：首建 `cargo` 1m49s，增量 48–55 s；sidecar PyInstaller 16.6 s。

## 2. 格式与引擎（改之前先读）

- **PCK 三层**：外层 splitmix64 XOR 流 → 标准 Godot PCK v4 → 每文件 AES-256-CFB（条目头 `md5[16]|len(u64)|iv[16]`，总长 `40+pad16`）。
- **`SEED_A=4812619809447421604`、`SEED_B=17971813919438731711`、AES key 在 `pcklib.py`**。
- **重建铁律**：条目以「整段 40+pad16」为单位复制，不能只搬数据区；布局规划**按新尺寸**预留；收尾必须**全量逐条 MD5 校验**（曾靠它抓出两处漏头）。
- **`.gdc`**：`GDSC` + u32 版本 + u32 长度 + zstd 负载；字符串常量是 `04000000 | len | utf8 | pad4`，改字符串靠**令牌按索引引用常量**所以长度可变。
- **数值常量编码（两套，别混）**：

| 场景 | 头 4 字节 | 值 |
|---|---|---|
| 脚本 `.gdc` 小整数 | `02 00 00 00` | int32 |
| 脚本 `.gdc` 大整数 | `02 00 01 00` | int64 |
| 脚本 `.gdc` 小数 | `03 00 01 00` | double |
| 资源 `.res/.scn` 整数 | `02 00 00 00` | int64 |
| 资源 `.res/.scn` 小数 | `03 00 00 00` | double |

判定方法：看一段连续浮点是不是 `03000100` + 8 字节；是则为脚本编码，否则标准 Variant。

## 3. 参数型 MOD（同长度补丁）

- 只替换「值」那一段，**总长度不变** → 不移动偏移、不重算常量表，比改字符串安全。
- 必须带 `from`（旧值）校验，对不上**整批拒绝**；重复构建**幂等**（已是目标值就跳过）。
- 打包顺序：`原始包 → 覆盖 files/ → 再打数值补丁`，日志写明「基线=MOD「xxx」」。
- **已知坑**：改了 ≠ 游戏会读。教学关 HUD 的 1,720 补给、340 工厂在 `scripts/core/game.gdc` 里确有对应 i32，改掉重建后游戏显示**不变**（运行时重算/场景覆盖）。定位要靠「整包搜值 → 逐条构建试」。
- 代码位置：`modmanager/params.py`（KINDS / value_offsets / **safe_offsets** / apply / all_numbers），接口 `/api/params/{scan,check,kinds}`。
- **字节模式会打到令牌流**：`02 00 00 00 + 4 字节` 在 .gdc 里不止出现在常量表，令牌数组里也有。
  早期版本按"哪先命中改哪"，直接把 `game.gdc` 改出 `Parse Error: Could not resolve class "DevPanel"`
  游戏起不来。现在脚本类补丁一律走 `safe_offsets()`，只允许落在常量表区间
  `[16+Σ(4+4*len(ident)), len-8*n_tokens-4*n_lines)` 内，否则拒绝改写。
  **但这只是必要条件**：区间是从头部计数反推的，`menu.gdc` 的 960 通过检查后改完仍坏脚本，
  所以每次只改一处、构建后必须进游戏验证。
- **常量表已完整解析（`modmanager/gdcconst.py`）**：全库 1492/1493 脚本通过，槽位改写往返逐字节一致。
  关键事实：`game.gdc` 常量表真实区间 `285360..359452`，而旧代码当成"1720 常量"的偏移 `532476`
  **在常量表之后的字节码区** —— 这就是所有"改了没反应"的根因。改常量一律走
  `gdcconst.set_value(payload, index, new)`，并带 `selftest_gdcconst.py` 回归自检。
- **已做出实测生效的修改器**：`scripts/logistics/facility.gdc` 常量表里 **#0–#6 是建筑名、
  #7–#13 是对应造价**（170/340/260/300/160/380/500），改成 1.0 后 HUD 价格牌立刻显示 1
  （`mods/trainer_cheap_build`，用 index 改写）。判定依据要选**稳定的显示值**（价格牌、开局补给），
  不要用随场面实时变化的"每分钟收入"（同一包两次跑出 +66/+71/+137 这种波动）。
- **旧的四轮失败路线**（保留作反面教材）：教学关补给 1720、遭遇战补给 960/+66 每分钟、HUD 造价
  340/300/160/100 全都改过且重建验证 —— 游戏显示不变，说明这些值是运行时按模式/难度算的。
  全库哨兵扫描（1720/113/340/210，172 文件）直接产生 214 处 Parse Error。
  可靠做修改器的前提是先写**完整的 .gdc 常量表解析器**（逐条 Variant 走完拿到精确边界），
  再配合"一次一处 + 进游戏验证"。

## 4. 界面：主题与假脏

- 加主题前**先 grep 统计硬编码颜色**（`#hex`、`rgba(255,255,255,...)`），全部抽成变量再写主题块；浅色主题必须补一组「反相 alpha」变量，否则白底白字。
- 强调色用 `--accent-rgb`（`rgb` 分量）配 `rgba(var(--accent-rgb), .x)`，换主题只改一个值。当前 6 套：战术深色 / Win11 深·亮 / VS Code 深·亮·纯白，默认 `win11-dark`，存 `config.json` 的 `theme`。
- **假脏**：数值比较要归一（`1720` 与 `1720.0` 视为相同）；初始化不要改草稿；每行给 ↺ 恢复默认；数值输入框固定宽度（148px）防止长数字被裁；状态徽标用**固定宽度槽**，文案变长不能挤动按钮。

## 4.5 整页布局（底部状态栏贴底）

问题现象：窗口拉高后，底部状态栏停在内容末尾，下面空一大片（用户 1262×1144 复现）。

根因：`body` 只有 `min-height:100vh` 但**不是 flex 容器**，`main` 不会撑开，`footer` 紧跟内容。
修法（三步，缺一不可）：

```css
body { min-height:100vh; min-height:100dvh; display:flex; flex-direction:column; }
.layout { flex:1 1 auto; }
.pagefoot { margin-top:auto; flex:0 0 auto; }
```

**坑中坑**：`.pagefoot` 原规则末尾还有 `margin-top:6px`，同一规则内**后声明覆盖前声明**，
`auto` 直接失效 → 表现是"改了但没效果"。改完必须量一下：

```js
const r = document.querySelector('.pagefoot').getBoundingClientRect();
innerHeight - r.bottom   // 期望 0；内容超一屏时允许为负
```

验证法：把 `.layout` 临时 `display:none`（模拟内容不足一屏），量 `innerHeight - footBottom` 必须为 0；
用 CDP `Emulation.setDeviceMetricsOverride` 可以把视口临时改成用户的尺寸复现，比猜快。

**第二个坑（改完 flex 才暴露）**：`body` 变成 flex 容器后，`.layout` 上的 `margin: 0 auto`
会让这个 flex 子项**收缩成内容宽度**，不再是块级的"自动铺满"。现象：1920/2560 下 `.layout`
宽度都只剩 1004px，整个界面挤在中间。解法是显式 `width: 100%`。

## 4.6 全屏 / 超宽适配

| 症状 | 原因 | 修法 |
|---|---|---|
| 大屏左右各留一大块空白 | `max-width:1760px` 对 2560/3440 太小 | 提上限（现在 `--shell-max: 2200px`）并让顶栏/工具栏/页脚用 `padding-inline: max(20px, calc((100% - var(--shell-max))/2 + 20px))` 与内容对齐 |
| 卡片只占左边几条、右边空一大截 | `repeat(auto-fill, minmax(...))` 会保留空轨道 | 换 `auto-fit`，卡片用完整个行宽 |
| 右侧控制台在大屏上显得窄 | 固定 396px | `clamp(330px, 24%, 520px)` |

验收要量化，别只看截图：记录 `layoutW / 卡片列数 / 列宽 / consoleW / scrollWidth>innerWidth`。
实测基线（3 个 MOD）：1280→2 列、1600→3 列、1920→4 列(464px)、2560→3 卡各 535px、3440 同一行铺满；
各尺寸 `hOverflow=false`、`footGap=0`。

## 5. 构建与交付

```bat
:: 管理器（开发）
cd modmanager && python app.py --no-browser --port 8811

:: Tauri 版
cd modmanager-tauri
python build\prepare.py      :: 图标 + ui 占位 + PyInstaller 打 sidecar
build\build.bat              :: 加载 vcvars64 → npx tauri build --no-bundle
```

- 产物必须**部署到 `%LOCALAPPDATA%\Programs\...`** 再跑（工作区低完整性会让 onefile/sidecar 的 %TEMP% 解包失败）。
- 桌面快捷方式用 `WScript.Shell.CreateShortcut` 建，**PowerShell 脚本存 UTF-8 带 BOM**，否则中文名变乱码。
- 改了 `web/` 或 Python 引擎后，**必须重打 sidecar**，否则界面是旧的。

## 6. 反例（都踩过）

- 把"游戏里看得见的变化"写进验收目标，然后花大量轮次猜 HUD 数值存在哪（脚本/资源/裸数组四种编码全试）——应先做"改一个标志位验证文件是否被读取"的控制实验。
- 用两个公共行做 `str.replace(..., 1)` 的锚点，补丁插进了另一个函数（`refreshAll` 而不是 `init`）——锚点要带足够上下文，改完 grep 确认落点。
- 前端补丁脚本写好了**漏跑**，界面只有事件绑定没有按钮——多脚本改同一批文件时，每步 grep 校验元素存在。
- `.bat` 里写中文：cmd 按 GBK 解码会把命令拆断（`'c' is not recognized`）——批处理一律纯 ASCII。


## 7. 验证经济：什么时候才用浏览器

**判断依据是证据形态**：像素/布局 → 开浏览器；数值/字节/结构 → 不开。

- **必须网页**：布局与视觉、只在浏览器运行期暴露的问题（JS 报错/事件未绑/异步顺序/层叠覆盖）、新 UI 面首次交付、用户明确要截图。
- **完全不用网页**：引擎逻辑（脚本断言、读回字节、哈希）、`.gdc`/`.pck` 格式工作（往返比对）、纯文本改动（grep / ast / node --check）、打包部署（退出码+大小）、已验收界面的同性质微调。
- **成本阶梯**：静态检查 → 数据断言 → 接口调用 → 无头 DOM 探针（ego_js 量 rect/computed，不截图）→ 截图 → 起完整应用。
- **硬规则**：同一 UI 面每轮改动最多一次视觉验收（放最后）；一次截图回答多个问题；能量出来就不截图；数值结论一律读字节不截图；同一功能多次重打包只对最终产物做一次启动验收。

（本项目细则见仓库根 `开发约定.md`。）

## 维护协议

- **触发**：本项目新增坑位/推翻旧结论/用户说「总结一下经验」→ 回填本文件，并在末尾播报。
- **规则**：不改历史结论，只追加或标注"已修正"；新增内容带证据（命令、数字、截图路径）。
- **边界**：通用 Tauri/PyInstaller 坑若与 AC8 重复，只写一行指针，不复制全文。

## 变更记录

| 日期 | 变更 |
|---|---|
| 2026-12-04 | 初版：选型复盘（pywebview→Tauri）、PCK/.gdc 格式、参数型 MOD、主题与假脏、构建交付、反例 |
| 2026-12-04 | 补 §4.5 整页布局与底栏贴底（body flex + margin-top:auto 被同规则后续声明覆盖的坑） |
| 2026-12-04 | 补 §4.6 全屏/超宽适配：flex 子项 margin:auto 会收缩、auto-fill→auto-fit、右栏 clamp、shell-max 与工具栏对齐 |
| 2026-12-04 | 补 §3：常量表区间安全规则（字节模式会打到令牌流）、修改器逐项验证结论 |
| 2026-12-04 | 夜间：写出 gdcconst.py 完整常量表解析器（1492/1493），确认 1720 不是常量；支持按 index 改写 |
| 2026-12-04 | 新增修改器 trainer_cheap_build：facility.gdc #7–#13 造价→1，实测 HUD 价格牌生效 |
| 2026-12-04 晚 | 事故复盘 §3.0：Steam 更新 0.1.212 导致旧 MOD 灰屏；加版本闸门 + 版本化备份 + 汉化重建脚本 |
| 2026-12-04 深夜 | 构建基线改为原始备份；放行「零 MOD 构建」= 还原；修复取消勾选后仍中文 |
| 2026-12-04 | 新增 §7 验证经济：何时用浏览器、何时完全脱离网页 + 成本阶梯 |
## 3.0 游戏更新会让旧 MOD 直接把游戏打灰屏（2026-12-04 实发）

- **症状**：点「构建并应用」后游戏窗口在、FPS 在、画面全灰。
- **根因**：Steam 把游戏 0.1.210→0.1.212（appid 5592220），旧版 479 个 `.gdc` 盖到新包上，
  脚本初始化失败。包里可验：条目数 15062（新版多 101 个 `.godot/imported/*`），
  `scripts/modes/sandbox_pause.gd.remap` 已被移除。
- **恢复**：`steam://validate/5592220`（会重下 3.9 GB 的 pck）。
- **必须有**：① 构建前比对 MOD 的 `game_version` 与 `project.binary` 里的当前版本，不一致直接中止；
  ② 备份按版本归档（`.orig-0.1.210`），否则游戏更新时新版原始包会被旧 `.bak` 逻辑跳过而永久丢失；
  ③ 更新后用 `tools/rebuild_zh_for_version.py` 以新包为基线重跑词典（0.1.212 实测 482 文件 / 6198 处）。
- **教训**：桌面 MOD 工具一定要把「游戏版本」当一等公民；备份"存在就跳过"在游戏会自更新的平台上就是数据丢失。

### 构建基线的铁律（2026-12-04 二次踩坑）

- 现象：用户取消全部 MOD 后点「构建并应用」，游戏仍是中文。
- 四处原因：API 409 拦截、前端 toast 拦截、build.py 内部 raise、以及**基线用了已被改过的当前包**。
- 修法：一个 MOD 都不启用 = 用原始备份重打干净包；`_pick_base_pack()` 优先取与当前版本一致的
  `Defilade.pck.orig` / `.bak` / `.orig-<版本>`，选不到才退回当前包并警告。
- 验证：空 MOD 构建后 `facility.gdc` 的 MD5 必须与原始包一致，主菜单回到英文。
- 铁律：**基线永远是原始包，当前包只是输出目标**。否则"关掉 MOD"会变成空操作。

## 8. 打包性能：位置相关加密下 19s → 2.6s（2026-12-07）

- **先量再改**：`shutil.copyfile` 复制 3.9 GB 只要 **1.7 s**，而原重建要 **19.3 s** → 瓶颈在 CPU。
- **根因**：旧 `rebuild()` 对 15061 条逐条做「按旧位置 XOR 解密 → 按新位置 XOR 加密」，
  每次都要用 numpy 重算一遍 splitmix64 keystream，合计约 2×3.9 GB 的向量运算。
- **解法（`build_pack.rebuild_fast`）**：
  1. 整包顺序复制（不解密）
  2. 覆盖文件**就地**写回原偏移（放得下原槽位时）
  3. 放不下的追加到文件末尾，目录记新偏移
  4. 末尾写新目录 + 回填头部 `dir_offset`
  5. 布局不变 → 14579 个文件完全不用重新加/解密
- **再加一层**：覆盖集算 SHA1 指纹 + 记录包 mtime，都没变就跳过重建（0.35 s）。
- **实测**：启用汉化+修改器 18–21 s → **2.6–3.0 s**；重复点击 → **0.35 s**。
- **必须做的验证**：全量条目按目录 md5 逐条校验（0 失败）+ 进游戏实测；快速路径异常要能回退旧实现。
- **可迁移结论**：重打包「位置相关加密」的容器时，**保持布局 + 就地打补丁**永远比重新加密整包快一个数量级。

