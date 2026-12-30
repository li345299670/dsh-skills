---
name: minimax-h3-video-prompt
description: "MiniMax H3 本地视频（R2V）提示词与 LoRA 搭配：正常位/抽插动作、二次元或写实画风、女性尖细娇喘与啪啪声、体液、偷窥/NTR 氛围与黑框/门缝构图、插入可见性、NSFW LoRA 强度步数。当用 ComfyUI 跑 MiniMax H3（ref2va）生成视频、调提示词，或修「男性跨坐 / 上下晃 / 看不清插入 / 画风跑偏 / 啪啪像敲鼓 / 呻吟太粗 / 没偷窥感」时使用。含维护协议。"
---

# MiniMax H3 本地视频提示词（R2V）与 LoRA 搭配

**分类**：AI 视频生成 / 提示词调教（本地 ComfyUI，16GB 级）。**不适用**：Wan、Sulphur 2、LTX 等其它模型。

## 判定
- 提示词用三段：`integrated_multimodal_description:` / `overall_soundscape:` / `non_diegetic_music:`（最后一段可写 `N/A`）。
- 验收：抽帧看动作、画风、插入是否可见；音轨看 `/history` 里有没有 `mp4a`（124 帧 = 5.17 s @24 fps）。
- R2V 参考图走 `MiniMaxH3ReferenceToVideo` 的 `ref_images.ref_image_N`，提示词用 `<Picture 1>` 等，序号按**启用**的参考图顺序。

## 根因 / 规律（实测）
1. 体位：`kneels between her legs` 容易变成“跨坐”。写法：女性平躺、双膝弯曲抬高、两腿张开；男的在两腿之间；她双腿夹住他的腰、脚踝在后腰交叉。**别写否定句**（`not sitting on her torso` 反而引出该动作）；不要同时写「两腿刻意分开」和「夹住腰」，会打架。
2. 动作：只写 `thrusts steadily` → 上下晃。要**时间分段 + 抽出/顶入**：`[0s-1.5s]` 抽出到几乎整根 → 顶回到根部；`[1.5s-3.5s]` 重复；`[3.5s-5s]` 加快。镜头放侧面、髋部高度、全身。
3. 画风：**一个锚**为原则。跟 `<Picture 1>` → `same art style as <Picture 1>: same linework, shading, palette`；同段不要再写 Raikaken / photorealistic / film look。要写实：`Photorealistic live-action footage, shot on 35mm film, natural skin texture, realistic lighting and shadows`。要雷火剑：写风格名 + 特征词并删掉「same as Picture 1」。
   - 实测：底模写实占优，二次元线稿在 832×480、远景下更容易糊/崩；NSFW LoRA 也把画面往写实拉（降强度 0.45–0.6、步数 12–16、提高分辨率、近景，可改善二次元）。
4. 动作参考图：真人截图当 `<Picture 2>` 会把写实感与别人的脸带进来（姿势错会一直错）。要么不用（文字锁姿势），要么先用 Z-Image img2img 转成同画风再当参考。
5. 声音：`overall_soundscape` 单独一行，用**拟声词**帮忙：
   - 女性：`thin, high, soft and sweet, airy little whimpers / sharp high-pitched nasal "hm! hm~" squeaks`；写 `never low or coarse`；**别用 `moans`**（会变粗哑）。
   - 去掉男声：`only her voice, no other male voice`。
   - 啪啪声：别用 `slapping / rhythmic / driving` 这类会被合成成鼓点的词；写成 `loud wet skin-on-skin slapping — "plap, plap, plap", damp and meaty with a wet squelch, not a hollow drum and not musical`。
   - `non_diegetic_music: N/A`（去掉配乐节拍）。
6. 体液：`wet pussy lips glistening`、`thin clear strand stretching when he pulls out`、`dripping onto the sheet`、`wet dark stain under her hips`、`thighs shine wet`。
7. 偷窥 / NTR 氛围（**氛围为主，不靠道具**）：
   - 构图：第一人称隐藏观察者；门缝（`narrow vertical gap, door frame/door edge as black foreground`）或**黑框**（`wide, irregular pure-black frame with soft shadowed edges`）；`obstructed and limited — only a partial glimpse of the bed and two figures`；镜头不动、轻微手持呼吸、never moving closer。
   - 氛围词：`the dead quiet of a house at night / heavy, breathless quiet / oppressive, furtive tension / shame and stolen pleasure / every sound swallowed`；声音加 `the faint hum of a TV left on somewhere far away`。
   - 女方表演：捂嘴、咬唇、屏息发抖、湿眼、潮红、愧疚、惊慌地瞟门口/镜头一眼再闭眼、把腿夹更紧。
   - 实测：婚照/婚戒/丈夫剪影/走廊鞋外套这些具象道具不是必需，写多了反而抢戏。
8. **插入可见**（看不清时的修法）：
   - 男性改成 `kneels upright between her thighs, hands on the bed either side of her shoulders, torso raised so their bellies do not touch — a clear gap between them`（不压在她身上）；
   - 机位 `three-quarter left side angle, slightly low at hip height`；`legs hook around his waist`；
   - 描写：`long, thick, glistening erect penis fully inside her vagina, lips stretched around the shaft, visible from the side below his belly`；抽出时 `the whole glistening length pulled out into view` + `thin clear strand`；插入时 `wet squelch, wet and foamy at the base`。
   - 远景/昏暗会牺牲插入可见度 → 用中景 + 床头灯照亮床。
9. R2V LoRA 搭配：`minimax-h3_ref2v_8step_nsfw_rc1.safetensors`（强度 0.8、10 步、自带 8 步加速）→ 把 `ref2v turbo 4step` LoRA **绕过**（两个加速一起开会崩）。崩坏时强度 0.65–0.7、steps 12–14，多换 seed。`ref_image_size` 用 `match`，想更贴脸用 `max`（更慢）。
10. 工作流开关：`仅文生图（不生成视频）`、`使用文生图生成参考图1`、`使用参考图` 按需设；`H3Save*IfEnabled` 自定义输出节点用 lazy 输入实现“关掉就不跑上游”。

## 处理
1. 定画风锚（参考图1 或风格词）；
2. 写姿势（正面、无否定、腿只写一种状态）；
3. 写动作分段（抽出 → 顶入）；
4. 写插入可见、体液、衣服、环境；
5. 写偷窥/氛围构图（门缝或黑框 + 受限视野）；
6. 写声音（尖细女声 + 湿吻/水声/肉响拟声 + N/A 配乐）；
7. 定 LoRA 强度 / steps / 是否绕过 turbo；
8. 换 2–3 个 seed 复跑。

## 反例
- 加真人动作参考图 → 姿势更错（跨坐）；
- 只写 `thrusts steadily` → 上下晃；
- 声音写 `moaned` / 只写 breathy → 太粗/只有喘气；`slapping` + `rhythmic` → 鼓点声；
- `same art style as <Picture 1>` 与 `photorealistic film look` 同段 → 风格互搏；
- 否定句 `not sitting on her torso` → 更容易出现该动作；
- 男伏在她身上（无空隙）→ 插入被挡；
- 婚照/戒指/剪影道具一堆 → 氛围反而被稀释；
- 镜头越远越暗，越看不见插入（取舍）。

## 维护协议
- 触发：换新 H3 权重 / LoRA、前端或采样节点变化、发现新词有效或旧词失效 → 回来更新词表与数值。
- 规则：只有实测通过的结论才写；标日期。

## 变更记录
| 日期 | 变更 |
|---|---|
| 2026-12-27 | 初版（体位 / 动作分段 / 画风锚 / 声音 / 体液 / 偷窥 NTR / LoRA 数值） |
| 2026-12-27 | 增补：插入可见写法（男上身撑起、3/4 侧髋高、整根露出描写）、女性尖细声词表、啪啪声 `plap` 拟声、NTR 氛围替代道具、黑框构图、二次元质量对策、腿只写一种状态 |
