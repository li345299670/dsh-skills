# Village Rhapsody / 乡村狂想曲（Electron + Cocos2d-JS）项目档案

- Steam AppID 2109460；安装目录 `G:\SteamLibrary\steamapps\common\VillageRhapsody`；版本 1.7.0；Electron 18.3.15 + Cocos2d-JS
- 代码：`resources\app\main.js`（混淆，Electron 主进程）、`resources\app\game\assets\main\index.7594d.js`（Cocos 游戏逻辑，2.2MB，可读）
- 存档：`<游戏根目录>\data\villagedb_<Steam账号ID>.qt`（JSON）
  - 代码：`h.getUserId` → `storageFileName="villagedb_"+id`；`saveData(storageFileName+".qt", ...)`
  - 本机 Steam 账号 76561198321533719 → accountID `76561198321533719-76561197960265728 = 361267991` → `villagedb_361267991.qt`
  - 同目录 `resolution.txt` / `resolutionSize.txt` 是分辨率设置；`electron_18` 用户目录存 localStorage 镜像，删掉会回退到 qt 文件；本机原本 `data` 为空、无 `AppData\Roaming\electron_18`
- 2DFan 44500「乡村狂想曲全CG存档」（2026-07-17，55.42KB）：`villagedb_2143556818.qt`，451,525B，JSON `version=122`
  - `datas` 中 `gameData.unlockCgList` 20 个 CG key：guafu, shugensao, hongying, niu, gou, feiying, lv, furen, meiyi, she, huli, shuangfei, moshengnv, feifei, hushia, hushib, yishenga, yishengb, yishengc, mingzhu；这 20 个 key 在当前 assets 中 20/20 存在
  - 另含 storageKeys [100002,200001,300001]、languageType=1、newCvType=1 与多个 playerData_* 进度块
- 已改名安装为 `data\villagedb_361267991.qt`（本机账号）；导出 `<workspace>\ws2\VillageRhapsody_全解锁存档\data\villagedb_361267991.qt`
- 注意：2DFan 说明要先让游戏生成 `villagedb_xxxxx.qt` 再改名覆盖；本机未运行所以直接按本机账号 ID 命名。未实机验证
