# My Special Summer Vacation 2（RPG Maker MV / NW.js）项目档案

- 安装目录：`G:\SteamLibrary\steamapps\common\My Special Summer Vacation 2`
- 引擎：RPG Maker MV 1.6.2，NW.js 壳；`package.json` 的 main 为 `www/index.html`
- 游戏内标题：`我秘密的暑假时光2 v1.01`（repack）
- 存档编码：RPG Maker MV 的 `LZString.compressToBase64(JsonEx.stringify(...))`，文件为 `*.rpgsave`；JSON 里数组/对象用 `@c`/`@a` 引用（`_data['@a']` 才是实际数组）
- 存档目录：`www\save\`（`StorageManager.localFileDirectoryPath()` 用 `process.mainModule` 的目录 + `save/`；实测 `www\save\config.rpgsave` 即在此）
- 存档文件：`file1.rpgsave`、`file2.rpgsave`（进度槽，global.rpgsave 记录 playtime 1:11:53 / 1:12:57）、`global.rpgsave`、`config.rpgsave`、`common.rpgsave`（UTA_CommonSave，存游戏级开关/变量：多数场景开关为 true）、`achievements.rpgsave`（Torigoya_Achievement2）、`AnotherNewGameMk2.rpgsave`（AnotherNewGame）
- 游戏根目录自带 `全回想存档\ぼくのひみつの夏休み2 save\`（repack 附带的全回想+有进度存档，7 个文件，2023-08）
- 安装方式：备份 `www\save\config.rpgsave` 到 `www\save\bak-before-cg-unlock\`，把 `全回想存档\ぼくのひみつの夏休み2 save\` 内 6 个进度/公共/成就文件复制到 `www\save\`（保留用户原 `config.rpgsave` 不改设置）；文件哈希与来源一致
- 导出副本：`<workspace>\life1\MySpecialSummerVacation2_全解锁存档\www\save\`（含完整 7 个文件，按 `www\save` 结构）
- 加载：启动游戏 → 读取存档 1 或 2（`file1.rpgsave` / `file2.rpgsave`）即带进度与全回想
- 未启动游戏做实机验证（静态验证：解码 file1/file2/common/global 成功，file1 379 个开关/114 true、file2 401 开关/112 true、common 95 个 true）
