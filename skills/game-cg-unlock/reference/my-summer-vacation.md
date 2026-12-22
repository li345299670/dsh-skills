# My Summer Vacation / 大叔的暑假（RPG Maker MV / NW.js）项目档案

- Steam：AppID 3644610，标题 `大叔的暑假 (Steam Version)`；原版 DLsite RJ01254193，2024-09-29
- 安装目录：`G:\SteamLibrary\steamapps\common\My Summer Vacation`
- 引擎：RPG Maker MV 1.6.2 + NW.js；存档目录 `www\save`；`.rpgsave` = LZString+JsonEx（数组取 `_data['@a']`）
- 存档：`file1.rpgsave` / `global.rpgsave`；本机原本没有任何存档（只有 steam_autocloud.vdf）
- 回想房间：`AnotherNewGame` 插件（多条目参数 `anotherDataList`）：
  - 条目 `name=回忆, mapId=16, mapX=9, mapY=5, fileLoad=true`
  - 标题选「回忆」→ 先打开读档界面（需要已有存档）→ 载入后传送到 Map16（回忆之屋）
  - Map16 EV007 有「全開放」NPC，选“是的”会设置以下开关为 true（回忆/性爱之旅全解锁）：
    `5-20, 21-179, 186-196, 222-225, 241-270, 281-310, 461-480, 331-333`
  - 回想地图：Map383（音乐/图画书）、Map388（淫秽的温宁镇汇编）、Map69（回忆室，106 事件）；
    其事件页条件开关均落在上述区间内（Map388 另有 338/339 是隐藏 NPC 的开关，不属回忆解锁）
- 可用全解锁存档：
  - dlsitesavedata.blog.jp「おじさんの夏休み save.zip」（MEGA `f75BDYRZ`，15KB，2024-10-01）
  - 内含 `www\save\file1.rpgsave`（18,248B，Map16 x9 y4，00:00:40，**273/273 个回想开关 true**）与 `global.rpgsave`
  - 已安装到游戏 `www\save`（SHA256 与来源一致），并导出到 `<workspace>\ws2\MySummerVacation_全解锁存档\www\save\`
  - 版本差异：存档 `system._versionId=47065645`，当前 Steam 版 System.json `versionId=7591818`；读档由 `reload_map_if_updated` 重载地图。未实机验证
- 补丁：Steam 版另有 R18 修正补丁（2DFan 87.9MB，XP3 打包，需自行解包）；本次未安装/未改动
- 加载：启动 → 标题「回忆」→ 读档 file1；或在普通读档界面读 file1（已在回忆之屋）
- 备注：按用户要求本轮不启动游戏验证，只做数据层 LZString 回读校验
