# 物理「先学后练、玩中学」设计（PH-IN-14）

【设计｜物理｜#2859】2026-12-17 起草（工作 issue #3348），状态：四维度自审通过，进入 stage:design-final，交总监（PH-RV-106）定稿。
依据：决定 0081（含 12-17 修订第 7–11 条）、`docs/planning/learn-first-play-2026-12-17.md`、`docs/planning/benchmark-langdubao-2026-12-17.md`、`docs/product/physics-by-lesson-design.md`（28 节课表，已定稿）。范围：apps/physics 与本文件。
来源：第 3–6 章按 `docs/data/physics-g8a-ch03-06-page-index.md` 与知识点核验表写；第 1–2 章无内部原文，按 `docs/data/physics-g8a-ch01-knowledge-check.md`、`physics-g8a-ch02-06-knowledge-check.md` 的知识点清单写，数据一律标「待核对」，由审核泳道定稿时核对教材，只核对不搬原文。

## 1 每节「学习关」

节页第一步固定为「学」，每节 3–6 屏、约 2–4 分钟，可暂停、可重看，一屏一件事。屏类型（`type`）：

| type | 形式 | 说明 |
| --- | --- | --- |
| `phenomenon` | 生活现象动画 | 自编情境提出一个问题（如「为什么先看到闪电后听到雷声」）；复用 K2–K5 概念镜头（`lib/concept/`）；系统「减少动态效果」时改静态逐镜；不闪烁（0043） |
| `sim` | 可操作模拟（先预测再对照） | 现有各章观测页前移为学习屏：学生先选预测，再拖/滑动参数看结果对照；观测页本身的判定不变 |
| `rule` | 规律卡 | 公式、单位、定义，字幕可读，首期无配音（如 v = s/t、ρ = m/V、单位换算） |
| `check` | 小检查 | 1–2 题，不计分；答错只重放对应屏，不出失败画面 |
| `keypoints` | 本节要点 | 最后一屏，3–5 条，收入知识卡册 |

屏序模板：`phenomenon → sim → rule → check → keypoints`。无可复用模拟的节用 `phenomenon → rule → check → keypoints`（4 屏）；跨学科实践节（各章末节，工坊关）的 `rule` 屏写本节项目要用到的前面各节规律，工坊本身留在「闯」。

### 28 节逐节覆盖（复用素材与屏序）

| 章 / 节 | 学习屏（序） | 复用素材 |
| --- | --- | --- |
| 一/1 长度和时间的测量 | phenomenon（用什么量课桌）→ sim（刻度尺读数，估读到分度值下一位）→ rule（单位换算、分度值）→ check → keypoints | P1 刻度尺页；K2 时间镜头 |
| 一/2 运动的描述 | phenomenon（坐在车里看窗外）→ sim（切换参照物看谁在动）→ rule（参照物、运动与静止相对）→ check → keypoints | K3 参照物镜头、P4 页 |
| 一/3 运动的快慢 | phenomenon（赛跑怎样比快慢）→ rule（v=s/t、m/s 与 km/h）→ sim（匀速与变速对照）→ check → keypoints | K4 镜头、P2、P3 页 |
| 一/4 速度的测量 | phenomenon（斜面小车）→ sim（斜面小车观测，先预测时间）→ rule（测路程、测时间、求平均速度）→ check → keypoints | `ch01_observation_*`、K5 镜头 |
| 二/1 声音的产生与传播 | phenomenon（敲鼓看纸屑跳）→ sim（真空罩听铃声，先预测）→ rule（振动、介质、真空不能传声）→ check → keypoints | `ch02-sound-concept` 概念页 |
| 二/2 声音的特性 | phenomenon（尺子伸出桌边长短）→ sim（音调观测）→ rule（音调、响度、音色）→ check → keypoints | `ch02_pitch_observation_page` |
| 二/3 声的利用 | phenomenon（蝙蝠找路）→ rule（超声与次声、回声测距 s = vt/2）→ check → keypoints | 补 phenomenon、rule |
| 二/4 噪声的危害和控制 | phenomenon（教室外装修）→ rule（分贝、三条控制途径）→ check → keypoints | 补 |
| 二/5 制作隔音房间模型 | phenomenon → rule → check → keypoints | 补；工坊 `ch02_workshop_soundproof` 留在「闯」 |
| 三/1 温度 | phenomenon（手摸冷热不可靠）→ sim（温度计读数）→ rule（摄氏度、热胀冷缩、读数方法）→ check → keypoints | `ch03_temperature_page`、读数页 |
| 三/2 熔化和凝固 | phenomenon（冰块变水）→ sim（熔化观测，先预测）→ rule（晶体与非晶体、熔点）→ check → keypoints | `ch03_melting_observation_page` |
| 三/3 汽化和液化 | phenomenon（烧水冒白气）→ sim（沸腾观测）→ rule（蒸发与沸腾、液化）→ check → keypoints | `ch03_boiling_observation_page` |
| 三/4 升华和凝华 | phenomenon（樟脑丸变小）→ rule（升华吸热、凝华放热）→ check → keypoints | `ch03_sublimation_page`，补 phenomenon、rule |
| 三/5 探索厨房中的物态变化问题 | phenomenon → rule → check → keypoints | 补；工坊 `ch03_workshop_kitchen` 在「闯」 |
| 四/1 光的直线传播 | phenomenon（手影、小孔成像）→ sim（直线传播观测）→ rule（沿直线传播、光速）→ check → keypoints | `ch04_straight_light_observation_page` |
| 四/2 光的反射 | phenomenon（镜子里的光斑）→ sim（反射观测，先预测反射角）→ rule（反射定律）→ check → keypoints | `ch04_reflection_observation_page` |
| 四/3 平面镜成像 | phenomenon（照镜子）→ sim（平面镜成像观测）→ rule（像与物等大、等距、虚像）→ check → keypoints | `ch04_mirror_image_observation_page` |
| 四/4 光的折射 | phenomenon（水里的筷子变弯）→ sim（折射观测，拖拽光路）→ rule（折射规律）→ check → keypoints | `ch04_refraction_series_page` |
| 四/5 光的色散 | phenomenon（彩虹）→ rule（色散、色光）→ check → keypoints | `ch04-dispersion-concept`，补 phenomenon、rule |
| 五/1 透镜 | phenomenon（放大镜）→ rule（凸透镜会聚、凹透镜发散、焦点）→ check → keypoints | `ch05_lens_concept_page` |
| 五/2 生活中的透镜 | phenomenon（照相机、投影仪）→ rule（三种应用对应的物距）→ check → keypoints | 补 |
| 五/3 凸透镜成像的规律 | phenomenon（蜡烛成像）→ sim（凸透镜成像观测，先预测像的大小正倒）→ rule（物距、像距、成像规律）→ check → keypoints | `ch05_lens_image_observation_page` |
| 五/4 眼睛和眼镜 | phenomenon（近视看黑板）→ rule（近视、远视与镜片）→ check → keypoints | 补 |
| 五/5 制作望远镜 | phenomenon → rule → check → keypoints | 补；工坊 `ch05_workshop_telescope` 在「闯」 |
| 六/1 质量 | phenomenon（橡皮和铁块）→ sim（天平读数）→ rule（质量与形状、位置无关，单位 kg、g）→ check → keypoints | 质量与密度概念页、天平页 |
| 六/2 密度 | phenomenon（同体积不同重）→ rule（ρ=m/V、单位、m-V 图像）→ check → keypoints | 密度计算页，补 |
| 六/3 测量液体和固体的密度 | phenomenon（怎样量不规则石块）→ sim（密度测量，预测与排序）→ rule（量筒读数、排水法）→ check → keypoints | `ch06_density_observation_page` |
| 六/4 密度的应用 | phenomenon（金属块是什么材料）→ rule（鉴别、选材）→ check → keypoints | 补 |

复用素材：K2–K5 概念镜头与各章观测、概念页；不依赖私有 AI 库，不放 AI 生成的图像、视频、配音；AI 只离线起草文本（0048、0076），走审核泳道定稿。

## 2 学习数据结构与存放

- 路径：`apps/physics/assets/learn/ch01.json` … `ch06.json`，一节一条；hub 下按物理已有资源包路径读取（与 `assets/data` 同一方式，需在 pubspec 登记 assets）。
- 五科统一字段：

```json
{"source":"人教版八年级上册（册、页码；第 1–2 章待核对）","authored_by":"ai|human",
 "lessons":[{"lessonId":"ch01-l3",
   "screens":[{"type":"phenomenon|sim|rule|check|keypoints","text":"…","conceptKey":"k4_speed","simId":"ch01_observation",
     "check":{"stem":"…","options":["…"],"answer":0,"replayScreen":1},"keyPoints":["…"]}]}]}
```

- `lessonId` 沿用课表课键 `chNN-lM`；`check.replayScreen` 是答错重放屏号，也是练习页「回到学习」的落点。

### 「本节要点」改写口径（0003、0012、0048）
- 依据课本内容提要（学习目标、知识要点、小结）用自己的话写，用自编情境与例子；每节 3–5 条，每条不超过 40 字（初中）。
- 与课本原文连续相同不超过 8 个字（术语、定义、公式、单位除外）；不照搬课本例题、插图说明和实验步骤原句。
- 文件头写 `source`（册、页码）与 `authored_by`；代码与资源不得引用 `docs/source-texts/`。
- 第 1–2 章无内部原文，数据标「待核对」；第 3–6 章已有页码索引，可标页码。

## 3 门槛与回链

- 首次进节默认先学；学完（看到「本节要点」）开放「练」；之后可跳过、可随时重看。
- `LELEXUE_UNLOCK_ALL=true` 时不拦「练」「闯」，节页第一项仍是「学」，练习页顶部保留「先去学」入口；与课表第 4 节解锁判断统一。
- 知识卡册：每节学完得一张要点卡；集齐本章卡开放章 Boss（在原有「本章所有课通过」条件上再加这一条）。
- 答错回链（A2）：答错直接翻到讲解卡（该题知识点对应的学习屏，带「回到学习」按钮），不出失败画面，本组末尾再来一次。
- 答对自动进下一题（A3），一题一次有效操作；连对计数（连击）与小结「本次学会了」，不闪烁、不倒计时。
- 星级、经验、掌握事件判定不变（0022）；学习关本身不计星、不产生掌握事件。

## 4 单元地图与「学、练、闯」三盏灯

- 章页：节为站点，三盏灯：学（学习关完成）、练（达到该节星级目标）、闯（本节实验室解谜完成）。物理补一个章页站点图（沿用课表分组，不新增入口）。
- 剧情串联：每节学习关开场是灯灯（现有角色）遇到问题；闯关用本节知识解决；章 Boss 收尾。剧情文本自编。
- **核心玩法「实验室解谜」**（第一章样板）：调参数（角度、温度、距离、速度）让光、声、物态到达目标。
  - 玩的动作就是知识本身：调参数对应规律（如调速度与时间让小车同时到达），不是答题（B）。
  - 参数不对只给温和文字与静态示意，不出失败画面，回到该步重调；结束给一句「你刚才用到的道理」（B1）。
  - 三档自选不排名（B3）：基础（有目标刻度提示）、标准（提示按需看）、提高（无提示、多一个干扰参数）；不显示高低排名。
  - 样板范围：第一章 1–4 节（刻度读数对准、参照物、速度与时间配合、斜面小车），复用 `ch01_observation_sim` 等现有组件；其余章只换数据。

## 5 练习组织：一组约 5 分钟（A5、决定 0081 第 7 条）

- 一组 1–2 个知识点深练（初中口径），约 5 分钟，随时可停不丢进度。
- 同一内容至少两种形式换感官：如先概念选择，再观测预测或数值读数；同一题型不连续超过 3 题。
- 课表第 3 节的每步最少题量与现有关卡题库不变，只在组装时按题型穿插。

## 6 各章每课学习数据缺口清单

| 章 | 可复用 | 缺口（需新写） |
| --- | --- | --- |
| 一（4 节） | K2–K5 镜头、P1–P4 页、观测 `ch01_observation` | 每节 phenomenon 脚本、rule 卡文字、check 题、keypoints；1/4 节前移观测为 sim；全部标「待核对」 |
| 二（5 节） | 1 概念页、2 音调观测 | 2/1、2/2 的 phenomenon 与 rule；2/3–2/5 整套 4 屏；全部标「待核对」 |
| 三（5 节） | 温度、读数、熔化、沸腾观测与升华概念页 | 3/4、3/5 整套；其余各节 phenomenon、rule |
| 四（5 节） | 直线、反射、平面镜、折射观测与色散概念页 | 各节 phenomenon、rule；4/5 整套 |
| 五（5 节） | 透镜概念页、成像观测 | 5/2、5/4、5/5 整套；其余 phenomenon、rule |
| 六（4 节） | 质量与密度概念页、天平、密度观测 | 6/2、6/4 整套；其余 phenomenon、rule |

规模：28 节 × 3–5 屏；第一章 4 节先落（PH-IN-16），其余 24 节走 PH-IN-17。

## 7 四维度自审

- 技术：复用 `concept/`、观测页与概念页；学习数据按 JSON 资源包读取，不改题库与判定；不碰共享包，不依赖私有 AI 库；今日小任务、成长一页走共通 S-50、S-51。通过。
- 趣味：先看生活现象，再动手调参数、先预测再对照；闯关用「实验室解谜」，玩的动作就是规律本身；三档自选不排名。通过。
- 故事：灯灯遇到问题 → 学 → 练 → 闯，一节一个小问题。通过。
- 吸引性：一组约 5 分钟、答错不出失败画面、知识卡册与三盏灯给可见收获；不用广告、排行、积分换物（0081 第 11 条）。通过。

### 「不累」七条（对标 C）逐条核对

1. 一组约 5 分钟、随时可停不丢进度：见第 5 节，进度按屏与题保存。通过。
2. 一屏一件事：每屏只放一个现象、一次预测或一张规律卡。通过。
3. 不用倒计时、扣血、公开排行：章 Boss 现有「生命值」（`ch01_boss_logic` 等）是 Boss 的血条，答对减一，答错不扣学生任何东西，不设时限与连击加成（`ch02_boss_logic` 注释已写明），属攻击进度而非惩罚；保留，文案统一为「Boss 剩余能量」，不出现扣血与失败画面。新增「实验室解谜」不设倒计时与生命值。通过。
4. 同一题型不连续超过 3 题：第 5 节组装时穿插。通过。
5. 连续没答对自动降一档并给提示：练习连续答错 2 题后当前题给提示并翻到对应学习屏；解谜「提高」档连续失败自动降为「标准」。通过。
6. 完成后先肯定收获：小结「本次学会了」先于下一组入口，不催下一组；断学不惩罚、不清零。通过。
7. 0043：无闪烁（每秒不超过 3 次）、可跳过、字幕可读、减少动态效果时改静态。通过。

## 8 开发拆分（对应 WBS，不改依赖与排期）

- PH-IN-15 学习框架：节页第一步、学习关播放、小检查、门槛、知识卡册、错题回链、答错翻讲解卡、答对自动进、连击与小结。
- PH-IN-16 第一章（4 节）学习数据。
- PH-IN-17 第 2–6 章（24 节）学习数据。
- PH-IN-18 章页三盏灯、「实验室解谜」样板、三档、「你刚才用到的道理」。
- PH-RV-111 验收：进节到开始学习不超过 2 次点击；一组约 5 分钟；答错都能看到讲解并在同组再遇；「不累」七条；请孩子试用回答累不累、想不想再来一组、刚才学会了什么。
