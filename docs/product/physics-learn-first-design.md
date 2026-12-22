# 物理「先学后练、玩中学」设计（PH-IN-14）

【设计｜物理｜#2859】2026-12-17 起草，状态：四维度自审通过，进入 stage:design-final，交总监（PH-RV-106）定稿。
依据：决定 0081（含 12-17 修订第 7–11 条）、`docs/planning/learn-first-play-2026-12-17.md`、`docs/planning/benchmark-langdubao-2026-12-17.md`、`docs/product/physics-by-lesson-design.md`（28 节课表）、`docs/data/physics-g8a-ch01-knowledge-check.md`、`docs/data/physics-g8a-ch02-06-knowledge-check.md`。范围：apps/physics 与本文件。
内容来源：第 1–2 章无内部原文，按上述知识点核验表写，学习数据标「待核对」，由审核泳道定稿时核对教材，只核对不搬原文；第 3–6 章有页码索引（`physics-g8a-ch03-06-page-index.md`），按页码核对要点。

## 1 每课「学习关」

课页第一步固定为「学」，每节 3–6 屏、约 2–4 分钟，可暂停、可重看，一屏一件事。屏类型（`type`）：

| type | 形式 | 说明 |
| --- | --- | --- |
| `phenomenon` | 生活现象动画 | 自编情境提出问题（如「为什么先看到闪电后听到雷声」），复用概念镜头 `concept_player`；系统「减少动态效果」时改静态逐镜；不闪烁（0043） |
| `sim` | 可操作模拟 | 学生拖、滑、点，**先预测再对照**；把现有各章「观测」页的模拟前移为学习屏（只读模式：不判星、不产生掌握事件） |
| `card` | 规律卡 | 公式、单位、示意图，字幕可读，首期无配音（沿用现有语音资源的节除外） |
| `check` | 小检查 | 1–2 题，不计分；答错只重放对应屏，不出失败画面 |
| `keypoints` | 本节要点 | 最后一屏，3–5 条，收入知识卡册 |

屏序模板：`phenomenon → sim → card → check → keypoints`。概念类节（无合适模拟，如温度、质量、透镜）用 `phenomenon → card → check → keypoints`；跨学科实践节（x）用 `phenomenon → sim（工坊简化预览）→ check → keypoints`。

复用素材：K2–K5 概念镜头（第 1 章 `k*_shots.dart`）；各章观测页（`ch01_observation`、`ch02_pitch_observation`、`ch03_melting/boiling_observation`、`ch04_*_observation`、`ch05_lens_image_observation`、`ch06_density_observation`）的模拟核心抽成只读 `sim` 屏；`ch05_lens_concept_page` 等概念页；吉祥物灯（`lamp/`）作讲解角色。不依赖私有 AI 库，不放 AI 生成的图像、视频、配音；AI 只离线起草文本（0048、0076）。

## 2 学习数据结构与存放

- 路径：`apps/physics/assets/learn/ch01.json` … `ch06.json`，一章一个文件、一节一条；hub 下按物理已有资源包路径读取（与 `assets/data` 同一方式，需在 pubspec 登记 assets）。
- 五科统一字段：

```json
{"source":"人教版八年级上册（章、页码，待核对）","authored_by":"ai|human",
 "lessons":[{"lessonId":"ch01-l3",
   "screens":[{"type":"phenomenon|sim|card|check|keypoints","text":"…","shotKey":"k4_speed","simId":"ch01_observation","formula":"v = s / t",
     "check":{"stem":"…","options":["…"],"answer":0,"replayScreen":1},"keyPoints":["…"]}]}]}
```

- `lessonId` 沿用按课设计的课键（`chNN-lM`，见 physics-by-lesson-design 第 4 节）；`check.replayScreen` 是答错重放屏号，也是练习页「回到学习」的落点。
- 学习进度（每节已学屏）随章进度存，经 PH-IN-13 的服务端同步通道，不新增接口。

### 「本节要点」改写口径（0003、0012、0048）
- 依据知识点核验表与课本内容提要，用自己的话和自编情境写；每节 3–5 条，每条不超过 40 字。
- 与课本原文连续相同不超过 8 个字（术语、定义、公式、单位、仪器名除外）；不照搬课本例题、插图说明和实验步骤原句。
- 文件头写 `source`（册、页码）与 `authored_by`；代码与资源不得引用 `docs/source-texts/`。
- 第 1–2 章标「待核对」，审核泳道定稿时核对；第 1 章第 1 节「停表小表盘读分钟」要点未能确认（见核验表），学习数据暂不写该条。

## 3 门槛与回链

- 首次进课默认先学；学完（看到「本节要点」）开放「练」；之后可跳过、可随时重看。
- `LELEXUE_UNLOCK_ALL=true` 时不拦「练」「闯」，课页第一项仍是「学」，练习页顶部保留「先去学」入口。
- 知识卡册：每节学完得一张要点卡；集齐本章卡开放章 Boss（沿用现有章解锁，只加这一条件）。
- 答错回链（A2）：答错直接翻到讲解卡（该题知识点对应的学习屏，带「回到学习」按钮），不出失败画面，本组末尾再来一次。
- 答对自动进下一题（A3），一题一次有效操作；连对计数（连击）与小结「本次学会了」，不闪烁、不倒计时。**章 Boss 现有口径不变：「不设时限与连击加成」，连击只用于练习小结的肯定语，不进 Boss。**
- 星级、经验、掌握事件判定不变（0022，MasteryChanged 口径不变）；学习关本身不计星、不产生掌握事件。

## 4 单元地图与「学、练、闯」三盏灯

- 章页：节为站点，站点三盏灯：学（学习关完成）、练（达到该节星级目标）、闯（本节「实验室解谜」完成）。沿用现有节顺序与解锁，补一个章页站点图，不新增入口。
- 剧情串联：学习关开场是灯（lamp）遇到问题；闯关是用本节知识解决；章 Boss 收尾。剧情文本自编，复用 `physics-ch1-story-*` 的角色。
- **核心玩法「实验室解谜」**（第一章样板）：调参数（角度、温度、距离、速度）让光、声、物态到达目标。
  - 玩的动作就是知识本身（B）：第 1 章用「斜面小车」调坡度与起点，看路程与时间，让平均速度 v = s / t 命中目标区间；拖动的量就是公式里的量。
  - 样板范围：第 1 章第 3 节（运动的快慢）与第 4 节（速度的测量），复用 `ch01_observation_sim`、`p2_speed_page`、K4/K5 镜头；其余章只换数据（第 2 章音调与响度、第 3 章熔化沸腾曲线、第 4 章光路、第 5 章物距像距、第 6 章密度）。
  - 参数不对没有失败画面：只给一句温和提示与「为什么」，再回到调参数；无倒计时、无扣血。
  - 游戏结束给一句「你刚才用到的道理」（B1）。
  - 三档自选不排名（B3）：基础（有目标区间提示线）、标准（提示可按需看）、提高（无提示线、目标区间更窄）；自选，不显示高低排名。

## 5 练习组织：一组约 5 分钟（A5、决定 0081 第 7 条）

- 一组 1–2 个知识点深练（初中口径），约 5 分钟，随时可停不丢进度；进度按屏与题保存。
- 同一内容至少两种形式换感官：先「选择 / 读数（概、仪）」，再「观测预测或应用情境」，同一题型不连续超过 3 题。
- 现有「每步 ≥ 5 题、观测 ≥ 3 轮」口径与题库不变，只在组装一组时按题型穿插。

## 6 各章每节学习数据缺口清单

「可复用」指现有概念镜头、观测模拟、概念页；「缺口」为需新写的屏。

| 章 | 节 | 可复用 | 缺口（需新写） |
| --- | --- | --- | --- |
| 一 | 1 长度和时间的测量 | K1 刻度尺镜头、K2 时间镜头 | phenomenon、card（分度值、放置、视线、记单位）、check、keypoints |
| 一 | 2 运动的描述 | K3 参照物镜头 | sim（换参照物看运动）、check、keypoints |
| 一 | 3 运动的快慢 | K4 速度镜头、K5 匀速镜头、`p2/p3` 页 | phenomenon、card（v = s / t）、keypoints |
| 一 | 4 速度的测量 | K6 斜面镜头、`ch01_observation_sim` | phenomenon、card（实验器材）、check、keypoints |
| 二 | 1 声音的产生与传播 | 概念关页 | phenomenon、sim（真空罩传声）、card、check、keypoints |
| 二 | 2 声音的特性 | `ch02_pitch_observation` | phenomenon、card（音调、响度、音色）、check、keypoints |
| 二 | 3 声的利用 | 应用关情境 | phenomenon、sim（回声测距）、card、check、keypoints |
| 二 | 4 噪声的危害和控制 | 应用关情境 | phenomenon、card（三条控制途径）、check、keypoints |
| 二 | 5 跨学科实践：隔音房间 | `ch02_workshop_soundproof` | phenomenon、sim（工坊预览）、check、keypoints |
| 三 | 1 温度 | `ch03_temperature_page` | phenomenon、card（热胀冷缩、摄氏度）、check、keypoints |
| 三 | 2 熔化和凝固 | `ch03_melting_observation` | phenomenon、card（晶体与非晶体）、check、keypoints |
| 三 | 3 汽化和液化 | `ch03_boiling_observation` | phenomenon、card、check、keypoints |
| 三 | 4 升华和凝华 | `ch03_sublimation_page` | phenomenon、sim、check、keypoints |
| 三 | 5 跨学科实践：厨房物态变化 | `ch03_workshop_kitchen` | phenomenon、sim（预览）、check、keypoints |
| 四 | 1 光的直线传播 | `ch04_straight_light_observation` | phenomenon、card、check、keypoints |
| 四 | 2 光的反射 | `ch04_reflection_observation` | phenomenon、card（反射定律）、check、keypoints |
| 四 | 3 平面镜成像 | `ch04_mirror_image_observation` | phenomenon、card、check、keypoints |
| 四 | 4 光的折射 | `ch04_refraction_observation` | phenomenon、card、check、keypoints |
| 四 | 5 光的色散 | 概念关页 | phenomenon、sim（三棱镜）、card、check、keypoints |
| 五 | 1 透镜 | `ch05_lens_concept_page` | phenomenon、card、check、keypoints |
| 五 | 2 生活中的透镜 | 应用关情境 | phenomenon、card、check、keypoints |
| 五 | 3 凸透镜成像的规律 | `ch05_lens_image_observation` | phenomenon、card（物距像距关系）、check、keypoints |
| 五 | 4 眼睛和眼镜 | 应用关情境 | phenomenon、sim（矫正对比）、check、keypoints |
| 五 | 5 跨学科实践：望远镜 | `ch05_workshop_telescope` | phenomenon、sim（预览）、check、keypoints |
| 六 | 1 质量 | 概念关、天平读数 | phenomenon、card、check、keypoints |
| 六 | 2 密度 | m-V 图像页 | phenomenon、card（ρ = m / V）、check、keypoints |
| 六 | 3 测量液体和固体的密度 | `ch06_density_observation` | phenomenon、card（测量步骤）、check、keypoints |
| 六 | 4 密度的应用 | 应用关情境 | phenomenon、card、check、keypoints |

规模：28 节 × 3–6 屏；第一章 4 节先落（PH-IN-16），其余 24 节走 PH-IN-17。

## 7 四维度自审

- 技术：复用概念镜头、观测模拟与概念页，观测页抽成只读 `sim`；学习数据按 JSON 资源包读取，不改题库与判定；不碰共享包，不依赖私有 AI 库；今日小任务、成长一页走共通 S-50、S-51，不在本设计内改动。通过。
- 趣味：先看生活现象，再拖动参数预测、对照；「实验室解谜」里调的量就是公式里的量；三档自选不排名。通过。
- 故事：灯遇到问题 → 学 → 练 → 闯 → Boss，一节一个小问题，复用现有角色。通过。
- 吸引性：一组约 5 分钟、答错不出失败画面、知识卡册与三盏灯给可见收获；不用广告、排行、积分换物（0081 第 11 条）。通过。

### 「不累」七条（对标 C）逐条核对

1. 一组约 5 分钟、随时可停不丢进度：见第 5 节。通过。
2. 一屏一件事：学习屏每屏只放一个现象、一次操作或一张规律卡。通过。
3. 不用倒计时、扣血、公开排行：**物理现有 Boss「生命值」是 Boss 的血量（学生答对才减），不是学生扣血；各章 Boss 逻辑均写明「不设时限与连击加成」**，学生答错不扣任何东西。新增学习、练习、闯关同样不引入倒计时、学生扣血与排行，无需改现有玩法。灯的闲置提示计时（`lamp_coach`）只用于提示，不限时。通过。
4. 同一题型不连续超过 3 题：第 5 节组装时穿插。通过。
5. 连续没答对自动降一档并给提示：练习连续答错 2 题后，当前题给提示并翻到对应学习屏；「实验室解谜」提高档连续 2 次没命中目标自动降为标准，给提示，不出失败画面。通过。
6. 完成后先肯定收获：小结「本次学会了」先于下一组入口，不催下一组；断学不惩罚、不清零。通过。
7. 0043：无闪烁（每秒不超过 3 次）、可跳过、字幕可读、减少动态效果时改静态。通过。

## 8 开发拆分（对应 WBS，不改依赖与排期）

- PH-IN-15 学习框架：课页第一步、学习关播放、观测抽成只读 `sim`、小检查、门槛、知识卡册、错题回链、答错翻讲解卡、答对自动进、连击与小结。
- PH-IN-16 第一章（4 节）学习数据。
- PH-IN-17 其余章（24 节）学习数据。
- PH-IN-18 章页三盏灯、「实验室解谜」样板、三档、「你刚才用到的道理」。
- PH-RV-111 验收：进课到开始学习不超过 2 次点击；一组约 5 分钟；答错都能看到讲解并在同组再遇；「不累」七条；请孩子试用回答累不累、想不想再来一组、刚才学会了什么。

## 9 待核对与风险

- 第 1–2 章学习数据全部「待核对」，审核泳道定稿时核对教材页码；第 1 章第 1 节停表读数要点沿用核验表结论（暂不写）。
- 观测页抽成只读 `sim` 须保持原观测关判星逻辑不变，由 PH-IN-15 用现有测试回归。
