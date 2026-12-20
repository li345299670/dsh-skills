# Scars of Summer / Scars of Summer: After（RPG Maker MV / NW.js）项目档案

## 共用机制

- 两款都是 RPG Maker MV 1.6.2 + NW.js，游戏名中文《夏色泡影》《夏色泡影After》
- 存档目录：`www\save\`；`.rpgsave` = `LZString.compressToBase64(JsonEx.stringify(...))`；JsonEx 数组取 `_data['@a']`
- 回想房间由 **AnotherNewGame** 插件提供（标题画面命令）：
  - 是否显示由 `www\save\AnotherNewGame.rpgsave` 决定：`{"visible":true,"enable":true,"newGameHidden":false}`（LZString base64）
  - 变量名/地图在 `plugins.js` 的 AnotherNewGame 参数：Scars `name=回想房间, map_id=476`；After `name=回想部屋, map_id=509`
  - 入口地图：Scars 476 →（开关 505=ON）→ 475；After 509 → 公共事件 8/9/53 → 505
- 回想条目的解锁条件 = 回想地图事件页条件使用的开关（`switch1Valid`/`switch2Valid`）。这些开关属于 **UTA_CommonSave** 的共享开关，存放在 `common.rpgsave` 的 `gameSwitches`；读档/新游戏时自动应用。把对应开关写 true 即全回想：
  - Scars（Map475，77 事件）：**487–493、503、504、506–516**（20 个；505 不在页条件里）
  - After（Map505，311 事件）：**503–510、794、901–927、929–945**（53 个）
- 修改前备份 `common.rpgsave`、`AnotherNewGame.rpgsave` 为 `*.bak-before-cg-unlock`；验证用 LZString 解码后检查上述开关全 true。
- 游戏运行中修改存档：当前已加载的 common/ANG 不会重读，需要重启游戏；标题菜单“回想房间/回想部屋”才会出现，全部回想条目可选。

## Scars of Summer

- 安装目录：`G:\SteamLibrary\steamapps\common\Scars of Summer`；Steam AppID 1405470
- 当前版本：`夏色泡影 v1.02`；`System.json` 被 repack 加了 `t.me/farrslgrpg` 水印
- **补丁状态：已打官方 CN 无码补丁 v1.02（无需再打）**。用 `sfextract` 解包官方安装器（Setup Factory 9.5）得到 2637 个 `%AppFolder%` 文件，与游戏内文件 SHA256 逐个比对：2637/2637 完全相同。
  - 补丁源：`Scars of Summer CN Patch v1.02.zip`（872MB，内含 914MB 安装器），kagurafan 页面；补丁缓存 `downloads\Scars of Summer CN Patch v1.02.zip`
  - 注：直接跑安装器 `/S` 退出码 0 但没有写游戏目录（检测到已装同版本？），所以以解包比对为准；确认无需重打
- 存档/解锁：
  - 线上 100% 存档：`Scars_naughty_save190.zip`（naughtygamehub `save-190.zip`，2021-04-10，53KB）含 `file1.rpgsave`（68KB，map140，00:00:33 进度）、`common.rpgsave`（33 true，含全部 20 个回想开关）、`global.rpgsave`、`AnotherNewGame.rpgsave`
  - 已安装到 `www\save`：`common/global/AnotherNewGame/file1`（保留用户 config，不覆盖）
  - SteamAQ/ savegame.info 的 common-only 包（`Scars_of_Summer_steamaq.zip`）只有 common+global+ANG，无进度存档
  - 16 存档进度包（MEGA `GwhREQxA`）未下载（本机 MEGA API 被代理返回 -2）
- 导出副本：`<workspace>\life1\ScarsOfSummer_全解锁存档\www\save\`
- 加载：启动 → 标题选「回想房间」→ 里面对应条目（或读取 file1 的 33 秒进度存档）

## Scars of Summer: After

- 安装目录：`G:\SteamLibrary\steamapps\common\Scars of Summer After`；Steam AppID 4041630
- 当前版本：`夏色泡影After v1.01`；最新 CN 无码补丁包为 v1.02（2026-01-28，约 1.9GB，安装器 `Scars of Summer After CN Patch v1.02.exe`）
- **补丁状态：用户确认此前已经打过补丁；本次不再安装**。安装器 `-Verb RunAs /S` 在游戏运行中返回退出码 5，未改动任何游戏文件；`www` 文件时间仍是 2025-12-18。未重复打补丁。
  - 注：`sfextract` 的 Setup Factory 8 解析器对 After 安装器有 bug（解出的第一个文件损坏），无法用解包哈希比对；以用户确认 + 游戏运行/未改动为准
- 存档/解锁：
  - 用户原 `www\save`: `file1.rpgsave`（98KB，map505，7:35 进度），`common.rpgsave` 已有大多数回想开关，仅 794 false
  - 线上 100% 存档：`ScarsAfter_naughty_save194.zip`（naughtygamehub `save-194.zip`，2026-10-20，96KB）含 file1（10:53:25）、file4（10:55:39）、common（116 true，53 个回想开关全 true 含 794）、global、ANG
  - 已安装：`common/AnotherNewGame` 用线上版（全部 53 个回想开关 true）；原 `file1` 保留；线上 `file1` → `file2.rpgsave`，线上 `file4` → `file4.rpgsave`；`global.rpgsave` 合并槽位 1（原 7:35）、2（线上 10:53:25）、4（线上 10:55:39），其余清空
  - 备份：`backup\ScarsAfter_save_before_online\`（含原 common/global/file1），`common.rpgsave.bak-before-cg-unlock`
- 导出副本：`<workspace>\life1\ScarsOfSummerAfter_全解锁存档\www\save\`（common/global/ANG/config/file1/file2/file4）
- 加载：重启游戏后标题选「回想部屋」；进度存档读取槽位 2 / 4（10 小时进度），槽位 1 是原有 7 分钟进度

## 通用教训

- 判断补丁是否需要：**先解包官方补丁安装器**，把补丁内文件与已装文件按 SHA256 比对；全部一致 = 已打，不要重打；不要只看标题版本号（补丁版本和游戏显示版本可能不同）。
- Setup Factory 9 安装器可用 `sfextract` 解包；Setup Factory 8 安装器解析器可能出错，需另找工具或人工确认。
- 安装器在游戏运行中会失败（After 退出码 5）；打补丁前先确认游戏未运行，并先确认是否真的需要打。
