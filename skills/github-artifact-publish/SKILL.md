---
name: github-artifact-publish
description: "把本机工作区产物整理成 GitHub 私有仓库并发 Release 的完整流程：产物判归属、选源、.gitignore 精简、路径脱敏闭环、git 认证与推送、Release 资产上传（含 Windows 上 CON 文件与 curl 路径这两个实测坑）"
---

# 把工作区产物整理成 GitHub 仓库并发布

**分类**：交付 / 运维。**不适用**：只是给已有项目做版本管理（不需要"筛选产物 + 脱敏 + 发版"这三步）。

实测基线（2026-11-28，一次会话内完成）：13 个会话共用 `<workspace>\wks1`，整理出 6 个私有仓库
（文件数 21 / 43 / 38 / 11 / 6 / 39），3 个 Release 资产 2118 KB / 8724 KB / 506 KB，
工作区 1.2 GB + 1.8 GB 的工程压到 0.6 MB / 1.6 MB 的仓库。

## 1. 判定 / 验证

```bash
# 1) 归属：可疑压缩包/安装包先读署名，第三方（MIT 等）不能当自己的项目发布
unzip -p pkg.zip README.txt | head -5

# 2) 体积诱因：先看大目录再写 .gitignore（target/ node_modules/ dist-app/ 打包产物）
du -sm <project>/* | sort -rn | head

# 3) 脱敏：必须**零命中**才算完成，不是"改过几个文件"
grep -rIn -E 'D:\\[A-Za-z]|C:\\Users\\[A-Za-z]' <repo> \
  --include='*.md' --include='*.rs' --include='*.js' --include='*.cmd' --include='*.json'
python -c "import ast;ast.parse(open(r'<改过的.py>',encoding='utf-8').read())"

# 4) 发布后核对远端与本地一致
git -C <repo> ls-files | wc -l
curl -s -H "Authorization: Bearer $T" \
  "https://api.github.com/repos/$O/$R/git/trees/main?recursive=1" \
  | python -c "import sys,json;print(len([t for t in json.load(sys.stdin)['tree'] if t['type']=='blob']))"
```

## 2. 做法

1. **盘点**：列出每个顶层目录的体积/文件数，读 README、LICENSE、署名判断归属；第三方软件只能 fork 或引用。
2. **选源**：同一产物有多份时选最完整的那个——安装目录（`%LOCALAPPDATA%\Programs\...`）常比 `backups/*.bak` 单文件全得多（带 README、模块拆分、tests、预览图）。
3. **暂存而不是原地**：用脚本 `copytree` 到独立目录再 `git init`；工作区本身混着构建物、调试脚本、配置。
4. **精简**：`.gitignore` 掉 `target/`、`node_modules/`、`dist-app/`、PyInstaller 的 `engine/`、构建 zip；大截图转 JPEG（宽 1280、q85），13.5 MB → 340 KB。
5. **脱敏**：`grep → 改 → 再 grep` 到零命中；改过的 Python 再跑 `ast.parse`。
6. **认证**：所有 git 网络命令（**包括 `ls-remote`**）统一带 `http.extraHeader`；脚本首行 `export GIT_TERMINAL_PROMPT=0`；不写 remote，token 不落 `.git/config`。
7. **建库 + 推送**：新仓库若被 auto_init 生成了 README，先 `fetch` 再 `merge --allow-unrelated-histories -X ours`，否则 push 被拒。
8. **发版**：Release 用 API 建 tag；资产用 Python `urllib.request` 上传（读 `Path.read_bytes()`）。
9. **收尾**：逐库核对文件数/`private`/资产 `state=uploaded`，删掉本地 token 文件。

## 3. 反例

- 只给 `push` 加认证、`ls-remote` 裸跑：Windows 上弹出 `Username for 'https://github.com':`，被 MSYS 重定向成名为 `CON` 的文件写进每个仓库，同时"远端是否已有提交"的检查静默失效，最后以 non-fast-forward 的形式才暴露。
- 用 POSIX 路径 `/d/...` 喂原生 curl 的 `--data-binary @file`：报 `error encountered when reading a file`，而同一脚本里的 JSON API 调用全部正常，很容易误判成权限问题。
- 改了 `build.cmd` 就宣称"路径已清理"：README、`diff-report.md`、`tools/*.py` 里还有 6 处。
- 按目录名猜属性：`engine/` 是 PyInstaller 产物，`engine-rs/` 才是源码。
- 用 GitHub 插件的"提交文件"推二进制（图标/exe）：只能走文本通道，必须 git push 或 Release 资产。

## 4. 维护协议

- 触发：再次把本机产物发布到 GitHub 或其它托管；或发布流程里出现新的阻断（认证、体积、脱敏、发版）。
- 规则：新坑先对照 `skillcraft-from-retro` §11.8 判断是否已覆盖；同类在本节扩写，不新建技能。
- 边界：只管"从本机产物到远端仓库/Release"；git 日常操作、CI 配置不在此技能范围。

## 5. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-28 | 初版：6 个仓库 + 3 个 Release 实测；收录 CON 文件、curl 路径、auto_init 合并、脱敏闭环、第三方判归属五条坑 |
| 2026-12-20 | 标题规范化：补充连续章节号 1–5（全技能自检脚本通过，内容不变） |
