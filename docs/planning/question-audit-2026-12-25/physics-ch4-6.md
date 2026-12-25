# 物理第 4–6 章逐题核对（2026-12-25）

核对人：物理第 4–6 章块 agent。仓库只读，未改 apps/ 下任何文件。教材页码口径同 `docs/planning/textbook-alignment/physics.md`（书内页码）。教材 PDF 未读，凡需看课本的一律标「待对课本」。

## 1 核对范围与口径

### 1.1 被产品实际加载的题文件（均已 grep 加载处确认：levels.json / catalog.json / check_mapping.json / lib/review/review_session.dart / lib/data/question_bank.dart / 各 chXX_*_observation.dart）

| 文件（assets/pep/g8a/…） | 题数 | 加载处 | 核对方式 |
|---|---|---|---|
| data/ch04-boss.json（正式 9 + 备用 5） | 14 | ch04_boss_page → question_bank.dart | 脚本+人工逐条 |
| data/ch04-review.json | 51 | review_session.dart | 脚本+人工逐条 |
| data/ch04-application.json | 21 | levels.json、check_mapping（t2_light） | 脚本+人工逐条 |
| data/ch04-dispersion-concept.json | 5 | levels.json、check_mapping | 同上 |
| data/ch04-observation-reflection.json | 5 题（另有 4 档读数） | ch04_reflection_observation.dart | 同上；读数 20/30/45/60 全部 入射=反射 |
| data/ch04-observation-mirror-image.json | 5 题（另有 3 档读数） | ch04_mirror_image_observation.dart | 同上；读数 10/15/20 像距=物距 |
| data/ch04-observation-refraction.json | 预测 2 + 拼图 2 | ch04_refraction_observation.dart | 人工 |
| data/ch04-straight-light-observation.json | 场景 5 | ch04_straight_light_series_page.dart | 人工（孔位 [2,2,2] 等逐个核对是否共线） |
| data/t2_scenes_ch04.json | 场景 5 | t2_light | 脚本重算入射角/像距 |
| data/ch05-boss.json（正式 9 + 备用 4） | 13 | ch05_boss_page | 脚本+人工 |
| data/ch05-review.json | 53 | review_session.dart | 脚本+人工 |
| data/ch05-lens-concept.json | 5 | entry.dart:1171 | 同上 |
| data/ch05-lens-application.json | 12 | levels.json、check_mapping（camera_studio） | 同上 |
| data/ch05-observation-lens-image.json | 题 10 + 物距档 5 | entry.dart:1176 | 脚本重算 v=fu/(u-f) |
| data/camera_studio.json | 场景 6 | camera_studio_page.dart | 脚本核对 uRange 与 f、2f 关系 |
| data/ch05-workshop-telescope.json | 预测 1 + 小结 1 | ch05_workshop_telescope.dart | 人工 |
| data/ch06-boss.json（正式 8 + 备用 4） | 12 | ch06_boss_page | 脚本+人工 |
| data/ch06-review.json | 43 | review_session.dart | 脚本+人工 |
| data/ch06-mass-density.json | 7 | levels.json、check_mapping（weigh_appraise） | 同上 |
| data/ch06-balance-reading.json | 7 | 同上 | 同上 |
| data/ch06-density-calculation.json | 8 | 同上 | 同上 |
| data/ch06-density-application.json | 7 | 同上 | 同上 |
| data/ch06-observation-density.json | 预测 5 + 排序 3 | ch06_density_observation.dart | 脚本重算 |
| data/weigh_appraise.json | 场景 5 | t6_weigh | 脚本重算 ρ、砝码组合能否凑出质量 |
| learn/ch04.json、ch05.json、ch06.json「小检查」 | 5+5+4 | learn_data.dart | 同上；卡片/要点文字人工通读 |

- **总计 332 项**：选择题 297（脚本全量导出+全量人工逐条读）+ 场景/排序题 35（camera_studio 6、weigh_appraise 5、t2_scenes_ch04 5、straight-light 5、refraction 预测 2+拼图 2、telescope 2、density 排序 3、lens-image 物距档 5）。
- **Dart 文件**：lib/data/ch04/05/06_boss_questions.dart 只是读取器与页面文案键（Ch0XBossTexts），**内嵌题数 0**，题全部在对应 json；ch04-boss-page.json、ch06-boss-page.json 只有页面文案，已读，无题。
- **无章号文件归属**：camera_studio.json→第 5 章；weigh_appraise.json、substance_table.json→第 6 章；t2_scenes_ch04.json→第 4 章；check_mapping.json 只是题库映射表（无题）；story-ch04/05/06、explain_scripts.json 的第 4–6 课脚本无题，但按「讲解片超本册」要求通读（见 §4）。
- **死文件**：未发现第 4–6 章题文件无加载处。`ch04-observation-refraction.json` 的 `indices`（空气 1.0/水 1.33/玻璃 1.5，即折射率）是内部数据，界面文案里未出现「折射率」三字（grep 确认），不算超纲但见 §4。
- **答案位置**：原始数据答案过度集中在 A（选择题 297 题里 A 占 151 题=51%，B 92，C 44，D 10；ch04-review 51 题 A 占 42，ch06-density-application 7 题全是 A，learn 14 题全是 A）。运行时 `lib/data/option_shuffle.dart` 按题 id 确定性洗牌（choice_level.dart 另按序号 slot 轮换），所以学生看到的位置已打散；**建议加一条 Dart 测试**统计 ch04/05/06 boss+review 洗牌后答案位置分布（我无法运行 Dart，未能验）。不计入错误。

### 1.2 脚本（python3 -I 运行，均在 /home/user/lelexue/docs/planning/question-audit-2026-12-25/scripts/）
- `physics_ch4-6_dump.py`：把全部选择题导出为易读文本（287 条，不含 lens-image 10 题）并统计各文件答案位置，供人工逐条读。
- `physics_ch4-6_check.py`：全量 297 题检查：答案在选项内、选项内部重复、题干含「备选——」、跨题重复/近似重复（difflib>0.8）、天平读数求和重算、ρ=m/V 重算、解析里 a op b = c 算式重算、51 道手工登记的计算题（密度/质量/体积/单位换算/镜像距离/望远镜倍率等）期望值与正确选项比对、答案位置分布。结果：除下表所列，**全部数值题答案正确**。脚本输出里 2 条 `!!`（ch06-density-application#6、ch06-boss#i611）是脚本对「选项为文字/带单位等式」的解析限制导致的误报，已人工确认两题答案正确（8.9 g/cm³ 实心；2.5 kg=2500 g）。
- 另用 Python 手算复核：camera_studio 6 个场景的 uRange 全落在对应区间内（c1/c2 u>2f，p1/p2 f<u<2f，m1/m2 u<f），weigh_appraise 5 个场景的质量均可由给定砝码组+0.2 g 游码凑出、体积+初读数未超量筒、ρ（2.7/7.9/8.9/19.3/7.9）与解析一致，t2_scenes 像距 20/34/26 格与靶位一致、反射 r1 入射角 35.5°、r2 40.9° 与解析「约 35.5°/41°」一致，lens-image 10 个物距档与规则一致（f=10：u=30→v=15 在 f~2f 之间 ✓），ch06 排序题读数（54 g/20→40 mL → 2.7；72−36=36 g/30 cm³=1.2）✓。

### 1.3 已人工读的部分
全部 297 道选择题的题干、4 个（或 3 个）选项、答案、解析逐条读（含 L2 提高题、备用题）；全部学页卡片文字与要点（learn/ch04–06）；explain_scripts 第 4–6 课；游戏文本里的讲解句。

## 2 确认错误表

本块**没有发现答案错、也没有发现「第二个也正确」的题**；全部数值/单位/配平式（物理无方程式）/ 公式变形重算无误。确认的问题均为文案、情境错位、重复。

| # | 题号（文件+id/序号） | 错在哪 | 应改成什么 | 严重度 |
|---|---|---|---|---|
| E1 | ch04-review.json#i703 | 题干原文「灯灯：备选——要检验三个小孔是否在一条直线上，可以怎么做？」，「备选——」是出题时的内部标记，学生会看到 | 「灯灯：要检验三个小孔是否在一条直线上，可以怎么做？」 | 文案 |
| E2 | ch04-review.json#i706 | 「灯灯：备选——入射光线垂直射向镜面，反射角是多少？」 | 删「备选——」→「灯灯：入射光线垂直射向镜面，反射角是多少？」 | 文案 |
| E3 | ch04-review.json#i709 | 「灯灯：备选——人远离平面镜时，镜中像的大小怎样变化？」 | 删「备选——」 | 文案 |
| E4 | ch04-review.json#i712 | 「灯灯：备选——光垂直射向水面，传播方向会怎样？」 | 删「备选——」 | 文案 |
| E5 | ch04-review.json#i715 | 「灯灯：备选——彩虹的形成属于什么现象？」 | 删「备选——」 | 文案 |
| E6 | ch05-review.json#i703 | 「灯灯：备选——凸透镜的焦点是指什么？」 | 删「备选——」 | 文案 |
| E7 | ch05-review.json#i709 | 「灯灯：备选——用放大镜看小虫，虫子应放在？」 | 删「备选——」 | 文案 |
| E8 | ch05-review.json#i712 | 「灯灯：备选——实像与虚像相比，下列哪项正确？」 | 删「备选——」 | 文案 |
| E9 | ch05-review.json#i715 | 「灯灯：备选——凹透镜矫正近视，利用了它的什么作用？」 | 删「备选——」 | 文案 |
| E10 | ch05-review.json#i718 | 「灯灯：备选——老花眼镜是哪种透镜？」 | 删「备选——」 | 文案 |
| E11 | ch04-observation-refraction.json 拼图 `refr-pool` | story 写「池底有一枚硬币。拼出完整光路，解释池水为什么看起来变浅」，但该关 from=空气、to=水，槽位是「入射光线（空气中）」「折射光线（水中）」，正确件是「向法线偏折」。池水变浅是光从水斜射入空气（远离法线）看到的，与所拼光路（空气→水）方向相反，情境与题目不符 | 改 story 为「一束光从空气斜射入水中。拼出光在水中的路径，看看它向哪边偏折。」；`apparent` 槽「眼睛看到的方向」/件「折射光线的反向延长线」若保留，应改到水→空气关卡（from=水、to=空气、正确件 bend=away）再讲池水变浅。**同关 `refr-glass` 也有「眼睛看到的方向」槽，空气→玻璃讲反向延长线无意义，一并核对** | 文案/情境（拼图答案本身「向法线偏折」对） |
| E12 | ch04-application.json#8 与 #17 | 重复题：#8「在教室里，每个同学都能看清黑板上的字，主要是因为黑板表面发生了什么现象？（B 漫反射）」与 #17「教室里各个座位的同学都能看清黑板上的字……（C 漫反射）」同题同考点 | 删 #8，保留 #17（选项更完整）；或把 #8 改考镜面反射实例：「平静的水面上能看到岸边景物的倒影，主要是光发生了什么？」选项 A 镜面反射（对）B 漫反射 C 折射 D 色散 | 重复 |
| E13 | ch04-review.json#i808（题干/选项/解析）、learn/ch04.json 的 ch04-l1 卡片与要点 | 光速写作「3×10^8 m/s」，界面会直接显示脱字符 ^；同一产品其他处用上标（10⁻³、10⁴） | 全部改「3×10⁸ m/s」（选项 A「3×10⁸ m/s」、C「3×10⁵ m/s」、D「3×10³ m/s」，解析「c≈3×10⁸ m/s」；学页卡片「约 3×10⁸ m/s」、要点「真空中光速约 3×10⁸ m/s，最快」） | 文案 |
| E14 | learn/ch06.json ch06-l3 卡片 | 「视线与凹液面最低处相平」——教材（审计文档 §摘要 4）用词是「液面」，不用「凹液面」；而同课要点、ch06-boss i613、observation 题都写「液面」，前后不一 | 改「视线与液面相平」（若教材原文写明读凹液面底部，则以教材为准，见待对课本 T1） | 文案/术语 |
| E15 | 跨题库重复（同题干同答案，出现在两个会同时抽到的库）：ch04-boss#b701 ≈ ch04-review#i701；ch04-boss#b704 ≈ ch04-application#6 ≈ ch04-review#i706；ch04-boss#i802 ≈ ch04-review#i705；ch05-boss#i501 ≈ ch05-review#i701；ch04-review#i714 ≈ ch04-dispersion-concept#4 ≈ learn ch04-l5；ch05-boss#i603 ≈ ch05-observation-lens-image#8 | Boss 与复习、关卡与学页是不同入口，不一定同一轮抽到，但同一学生一天内会遇到近乎一模一样的题 | 不必删。建议：boss 备用题或 review 里改数值/情境（例如 b704 改「光垂直射到水面……」不可，会变折射题；可改 b701 为「光在真空中沿什么路径传播？」）。仅作提示，不计入确认错误数 | 重复（轻） |

> 说明：E1–E10 是同一问题的 10 处实例。实际改动：全文替换「备选——」为空，涉及 ch04-review（5 题）、ch05-review（5 题）。

## 3 待对课本表

| # | 题号 | 疑点 | 需要查的页/内容 |
|---|---|---|---|
| T1 | ch06-boss.json#i613（备用）、learn ch06-l3 卡片 | 教材读量筒时到底写「液面」还是「凹液面底部」；i613 选项 A「液面的最高处」与 B「液面」措辞接近，若教材写的是「凹液面最低处」，则 B 应改为「凹液面最低处」 | 教材 p.149 量筒使用 |
| T2 | ch04-review.json#i823 | 「夏天在沙漠里有时能看到远处空中浮着景物的像」：沙漠里典型是「下现蜃景」（地面像有水）。教材海市蜃楼（科学世界）用的是海上/沙漠哪种描述，题干要不要改成教材例子 | 教材 p.105 海市蜃楼 |
| T3 | ch04-review.json#i819 | 潜望镜「看到正立虚像」。物理上正确，但教材只写「口镜、潜望镜是平面镜应用」，是否讲到像的性质 | 教材 p.101 |
| T4 | ch05-review.json#i884（并带 ch05 学页 l5 拓展句） | 「还能接收到被大气挡住的波段」：教材太空望远镜只写「不受大气影响」还是还讲了波段（紫外、X 射线）。若教材未写，解析删去后半句 | 教材 p.134–135 |
| T5 | ch06-review.json#i861 | 「千克……后来用国际千克原器作标准」。2019 年起千克已由普朗克常数定义；教材 2022 版是否仍写原器。不确定时题干改为「最初由一定体积纯水的质量规定」并删「后来用国际千克原器作标准」 | 教材 p.142–143 千克的由来 |
| T6 | ch05-review.json#i867、#i868 解析 | 解析用词「睫状肌」，教材（与本章学页）用「睫状体」 | 教材 p.126 |
| T7 | ch05-review.json#i856 | 电子天平「去皮（清零）」键是否在教材出现，否则按 0085「术语用教材叫法」去掉括号 | 教材 p.142 |
| T8 | ch05-review.json#i729、i730 | 「视角」概念及解析「像虽小，但离眼睛很近，视角比远处物体大」是否与教材表述一致 | 教材 p.131 |
| T9 | ch05-review.json#i863 | 「明视距离约 25 cm」教材是否出现（审计文档列为拓展且产品原为 ✗） | 教材 p.127 |
| T10 | ch06-review.json#i866、#i867 | 瑞利与氩：「空气中得到的氮密度略大一点点」方向与数字是否同教材（物理史实正确，需与教材一致） | 教材 p.150 科学世界 |
| T11 | ch06-review.json#i859、learn ch06-l1「一枚鸡蛋约 50 g、一名中学生约 50 kg」 | 数量级例子是否同教材小资料 | 教材 p.140 |
| T12 | ch04-review.json#i918 | 「多次改变入射角，使结论具有普遍性」是否是教材实验的说法 | 教材 p.94 |
| T13 | explain_scripts.json ch05-l4 脚本 | why 句「晶状体太凸**或眼球太长**」，教材近视成因是否提到眼球过长 | 教材 p.127 |
| T14 | explain_scripts.json ch04-l5 clip.voiceText 与 demo | 「红光偏得最少，紫光偏得最多」，教材是否讲到各色光偏折程度不同 | 教材 p.107 |
| T15 | ch06-boss.json#i604 | 题目是直接代入 ρ=m/V，kp 标 u06.k004「密度公式的变形应用」，可能应标 k003/k005；i607、i608 是 m=ρV、V=m/ρ，应是 k004。属标注不属题错，请对知识点表确认 | knowledge-points.json 与教材 p.145–147 |

## 4 超纲或不符本课表

| # | 位置 | 内容 | 为什么算超/不符 | 建议 |
|---|---|---|---|---|
| O1 | ch04-application.json#2 | 「入射角 40°……反射光线与入射光线的夹角是多少？」（答 80°） | 教材第 2 节只讲法线、入射角、反射角；「入射光线与反射光线夹角」不在 p.93–97 知识点清单里，需要先推出夹角=2×入射角，属提前加深 | 改为「……反射角是多少？」（选项 20°/40°/50°/80°，答 40°），或删本题 |
| O2 | ch04-observation-refraction.json `indices`（空气 1.0、水 1.33、玻璃 1.5） | 折射率数据 | 折射率超本册；目前界面未显示（grep 无「折射率」），仅数据字段 | 删 `indices` 字段，或确认代码不渲染；以后任何文案不得出现「折射率」 |
| O3 | 讲解片「分子 / 物体颜色（青、品红）/ 力矩」三处 | 题目要求特别检查 | 在第 4–6 章范围内**已不存在**：ch04-l5 脚本只讲色光与三原色，ch06-l1 脚本写「天平靠两边平衡来比较质量」，没有力矩；第三章的「分子」不在本块（由第 1–3 章块负责）。本块所有题目与卡片 grep「分子/力矩/青/品红/折射率」均无命中 | 无需改 |
| O4 | ch05-workshop-telescope.json 零件表 | 提供焦距 30、15、5 cm 三块凸透镜，允许搭出 30÷5=6 倍望远镜；教材自制建议倍率 2–3 倍（p.131） | 不是题，是搭建关的取值；若要紧扣教材，可把「焦距 5 厘米」件换成「焦距 10 厘米」（30÷10=3 倍，15÷10=1.5） | 建议改，非必须 |

## 5 统计汇总

- 共核对 **332** 项（选择题 297 + 场景/排序 35）。
- **确认错 14 条**（E1–E14；其中 E1–E10 是同一个「备选——」文案问题的 10 处实例，E11 情境错位，E12 重复题，E13 上标，E14 术语）；答案错 0、第二个正确 0、拼写错 0、数值错 0。另有跨库重复 E15（轻，仅提示）。
- **待对课本 15 条**（T1–T15）。
- **超纲/不符 4 条**（O1–O4，其中真正的题目超纲 1 题：ch04-application#2；O3 为「无」）。
- 数值、单位、公式变形、天平读数、密度、质量/体积、镜像距离、反射角、透镜物距像距、望远镜倍率共 51 道手工登记计算题 + 全部解析内算式脚本重算，**全部答案正确**。
