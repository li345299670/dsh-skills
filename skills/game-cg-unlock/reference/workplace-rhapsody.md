# Workplace Rhapsody / 职场狂想曲（Electron + Cocos Creator 2.x）项目档案

- Steam AppID 1585570；安装目录 `G:\SteamLibrary\steamapps\common\rhapsody`；`rhapsody.exe`（约 4.9MB）；`version.txt` = 2.0.7
- app：Cocos Creator 2.x（`assets/main/index.jsc` 等 `encrypted:true`，`src/*.jsc`）+ Electron 打包；包含 `adult_dlc`（DLC 资源）
- **存档目录：游戏根目录 `h_storage\`**；应生成两个文件：
  - `<数字>_extend.qt`
  - `<数字>_extend_binary.qt`
  - 教程称“先进游戏运行一次”后生成；前缀数字可能来自账号/本机（教程示例 123456、678453、34875，未确认是 Steam accountID 还是随机值）。本机 `h_storage` 目前为空；启动游戏只生成 `AppData\Local\rhapsody\jsb.sqlite`，未生成存档文件。
- 2DFan 无该游戏存档；可用来源：
  - ygyxc（月光游戏城）Baidu 分享 `https://pan.baidu.com/s/1_2m-lXoJGZbvrpAqRrlpqA?pwd=6666`（永久分享），在 `存档/职场狂想曲存档-已更新/` 下：
    - `全CG存档-去除解压密码.zip` 65,347B
    - `初始满金币存档.zip` 53,963B
  - `acgatm`「ver2.010 全DLC+全画廊解锁存档」、`atomon.cn/7601`（评论可见，需登录）
  - `hgamefree` MEGA 的 v2.010 完整版（无明确存档文件）
- **Baidu 下载结论**：`share/init` 密码验证、`share/list` 列目录、`share/tplconfig` 取 `sign/timestamp` 都成功；但匿名 `api/sharedownload`（clienttype=0，BDCLND cookie）返回的 dlink 中 `dstime` 为当前时间-1h、`expires=1h`，立即下载仍 403 `error_code 31360 expire time out`；改 `dstime` 会变 `31362 sign error`。需要登录账号转存后下载，或换镜像；不要仅凭“能列出文件”判断可下载。
- 结论：本轮未取得保存文件，未安装、未导出；`game-cg-unlock/reference` 保留此档供后续补全。
