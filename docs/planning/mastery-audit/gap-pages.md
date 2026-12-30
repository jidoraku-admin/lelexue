# 产品暂缺点分类与补学习页（2026-12-30）

来源：五科知识点清单对教材逐课复核后定稿的版本（未合并 PR #8709、#8710、#8712、#8714、#8715 分支上的 `docs/data/*kp-map.json`）里，标为「产品暂缺」（gap／gaps）的点：产品里没有对应学习页和题。分类口径：`standard.md` v2 的 A／B／C 三类。只记点名与页码，不抄教材原文。Refs #8148。

## 一、口径
- **A 核心**（概念、技能、句型）：必须有学页讲清，点所属题 ≥3 道不同题，备用题 ≥2 道。
- **B 识记**（字词、单词、符号、术语）：一屏可多点，每点 ≥2 次作答（题型不同），备用 ≥1 道。
- **C 了解**（活动、阅读材料、STS、史话）：只在讲解里带到，不加必做题，不建开发行。
- 分类依据：以清单自带的类别（英语 `class`、数学 `cls`、化学 `kp_class`）为准；清单未标类别的（英语 2 点、物理全部）按本文判定并写理由。边界点在「理由」列单列。
- 补学习页行：A、B 类按课或单元合并，每科 3–6 行开发行，每行紧跟配对审核行。数据依赖写「清单 PR 合并」（要用定稿后的点号），行与行之间互相并行。
- 学页要求：讲清（讲解或演示，不仅是题干）、不超纲、不抄教材原文；答错回到讲该点的屏并从同点备用题换题再练（M5）；点号写入各科清单并通过清单校验。

## 二、各科点数汇总

| 科目 | 暂缺点 | A | B | C | 补学习页开发行 |
|---|---|---|---|---|---|
| 英语 | 39 | 8 | 8 | 23 | EN-T-830、832、834（审核 831、833、835） |
| 数学 | 11 | 8 | 0 | 3 | MA-220、221、222（审核 MA-RV-295、296、297） |
| 语文 | 4 | 0 | 0 | 4 | 无（全是 C 类，不建行） |
| 物理 | 14 | 5 | 1 | 8 | PH-IN-201、202、203、204（审核 PH-RV-290、291、292、293） |
| 化学 | 11 | 7 | 1 | 3 | C-IN-297、298、299（审核 C-RV-293、294、295） |
| 合计 | 79 | 28 | 10 | 41 | |

## 三、英语（39 点）

清单：`docs/data/english-pep-g3a-lesson-kp-map.json`（status=gap）。学页数据：`apps/english/assets/learn/pep/`（letters.json 已有各单元 Letters and sounds 页 u1-letters…u6-letters，但没有点号和题）；题：`apps/english/assets/data/pep/`。

| 点号 | 点名 | 教材页码 | 类别 | 要补在哪一课学页 | 练习要求 | 理由 |
|---|---|---|---|---|---|---|
| en.g3a.u01.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 p78） | p2-3 | C | Unit 1 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u01.a.role-play | Role-play | p4 | C | Unit 1 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u01.a.letters-sounds | Letters and sounds 字母音与例词 | p6 | B | letters.json 页 u1-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u01.a.letters-read | Letters and sounds：Can you read the words（拼读） | p6 | A | letters.json 页 u1-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u01.b.activities | Part B 活动：Look and match、Listen and chant（I ___）、Start to read 圈词与 Are you a good friend | p7-9 | C | Unit 1 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u02.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 My family、Finger family song p78） | p14-15 | C | Unit 2 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u02.a.sing-play | Listen, sing and play | p16 | C | Unit 2 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u02.a.letters-sounds | Letters and sounds 字母音与例词 | p18 | B | letters.json 页 u2-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u02.a.letters-read | Letters and sounds：Can you read the words（拼读） | p18 | A | letters.json 页 u2-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u02.b.activities | Part B 活动：Ask and answer、Listen and chant（I have an uncle）、Start to read 勾家人与画家人 | p19-21 | C | Unit 2 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u03.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 Animal song p78-79） | p26-27 | C | Unit 3 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u03.a.listen-do | Listen and do：run、sleep、sing、hop、swim | p29 | C | Unit 3 Part A 讲解里带到 | 不加必做题 | Listen and do 听指令做动作，5 个动词为活动用词，不考拼写（沿用清单 C 标注） |
| en.g3a.u03.a.survey | Do a survey | p28 | C | Unit 3 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u03.a.letters-sounds | Letters and sounds 字母音与例词 | p30 | B | letters.json 页 u3-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u03.a.letters-read | Letters and sounds：Can you read the words（拼读） | p30 | A | letters.json 页 u3-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u03.b.word-go | 词 go | p31 | B | unit3.json Part U03 学页 | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 单词识记，课文生词，Part B 一屏带出 |
| en.g3a.u03.b.activities | Part B 活动：Play with hand shadows、Listen and chant（What's this?）、Start to read 圈动物与分组 | p31-33 | C | Unit 3 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u04.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 Plants and us p79） | p38-39 | C | Unit 4 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u04.a.activities | Part A 活动：Ask and answer、Listen and chant（水果歌谣） | p40-41 | C | Unit 4 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u04.a.letters-sounds | Letters and sounds 字母音与例词 | p42 | B | letters.json 页 u4-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u04.a.letters-read | Letters and sounds：Can you read the words（拼读） | p42 | A | letters.json 页 u4-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u04.b.start-to-read | Start to read：Plants can give us many things | p45 | C | Unit 4 Part B 讲解里带到 | 不加必做题 | Start to read 属阅读材料（Reading time），清单类别未定，本文按 C 处理：只带到、不加必做题；若总监要求其中词句进句型，再升 A |
| en.g3a.u04.b.word-them | 词 them（We can help them） | p45 | B | unit4.json Part U04 学页 | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 单词识记，课文生词，Part B 一屏带出 |
| en.g3a.u04.b.activities | Part B 活动：Look and talk、Listen and chant（air/water/sun）、Start to read 圈物与说植物 | p43-45 | C | Unit 4 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u05.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 Colour song p79） | p50-51 | C | Unit 5 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u05.a.activities | Part A 活动：Guess and check、Listen and chant（I see colours） | p52-53 | C | Unit 5 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u05.a.letters-sounds | Letters and sounds 字母音与例词（Qq 的音为 /kw/） | p54 | B | letters.json 页 u5-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u05.a.letters-read | Letters and sounds：Can you read the words（拼读） | p54 | A | letters.json 页 u5-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u05.b.draw-some | Let's draw some ___ | p55 | A | unit5.json Part U05 学页 | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 句型/短语运用（Let's draw some ___ / go to the shop 要会用），需学页+练习 |
| en.g3a.u05.b.activities | Part B 活动：Colour and say、Start to read 圈颜色与混色涂色 | p55-57 | C | Unit 5 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u06.a.open | 开篇页：Look and think、Let's chant、Let's sing（附录 1 Numbers p79） | p62-63 | C | Unit 6 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u06.a.activities | Part A 活动：Choose and role-play、Listen and chant（数数） | p64-65 | C | Unit 6 Part A 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |
| en.g3a.u06.a.letters-sounds | Letters and sounds 字母音与例词 | p66 | B | letters.json 页 u6-letters | B：每点≥2 次作答（听选、看选/拼读不同题型）、备用≥1 道 | 字母与首音、例词属识记，一屏可多点 |
| en.g3a.u06.a.letters-read | Letters and sounds：Can you read the words（拼读） | p66 | A | letters.json 页 u6-letters | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 拼读是技能（看形读音），要学页+练习；与教材 Can you read 的要求对应 |
| en.g3a.u06.b.chant-body | Listen and chant：数身体部位与动物腿数（含 head、child、spider） | p68 | C | Unit 6 Part B 讲解里带到 | 不加必做题 | chant 用词，沿用清单 C |
| en.g3a.u06.b.odd-even | odd / even 单双数分组 | p69 | C | Unit 6 Part B 讲解里带到 | 不加必做题 | 数学化词汇，了解即可，沿用清单 C |
| en.g3a.u06.b.start-to-read | Start to read：o'clock、Happy birthday、cut、eat、cake、It's seven o'clock、Hurry! | p69 | C | Unit 6 Part B 讲解里带到 | 不加必做题 | Start to read 属阅读材料（Reading time），清单类别未定，本文按 C 处理：只带到、不加必做题；若总监要求其中词句进句型，再升 A |
| en.g3a.u06.b.go-to-shop | go to the shop | p67 | A | unit6.json Part U06 学页 | A：≥3 道不同题（拼读/运用）、备用≥2 道、不超纲 | 句型/短语运用（Let's draw some ___ / go to the shop 要会用），需学页+练习 |
| en.g3a.u06.b.activities | Part B 活动：Count and say、Start to read 圈数与分组说数 | p67-69 | C | Unit 6 Part B 讲解里带到 | 不加必做题 | 教材活动，不要求掌握，不考拼写 |

边界点：
- `en.g3a.u04.b.start-to-read`、`en.g3a.u06.b.start-to-read`：清单未标类别。Start to read 是阅读材料，按 C 处理；其中 give us、Happy birthday 等词句若总监要进句型，再升 A。
- `en.g3a.u03.b.word-go`、`en.g3a.u04.b.word-them`：两个词随 Part B 出现，按 B 与同屏其他词合并出题。
- 发音点（letters-sounds）每单元 6 个左右例词，一屏带出；按 B 类，每词 ≥2 次作答（听音选词＋看词选音）。

C 类「在讲解里带到」的点（23 个，不建行）：
- 各单元开篇页（Look and think、Let's chant、Let's sing）：u01.a.open、u02.a.open、u03.a.open、u04.a.open、u05.a.open、u06.a.open，带到各单元 Part A 学页开头一句。
- 各单元 Part A／B 活动页：u01.a.role-play、u01.b.activities、u02.a.sing-play、u02.b.activities、u03.a.survey、u03.b.activities、u04.a.activities、u04.b.activities、u05.a.activities、u05.b.activities、u06.a.activities、u06.b.activities，带到对应 Part 学页末「课堂活动」一屏。
- 词句类 C：u03.a.listen-do（p29）、u06.b.chant-body（p68）、u06.b.odd-even（p69），带到对应 Part 学页词块下方。
- Start to read：u04.b.start-to-read（p45）、u06.b.start-to-read（p69），带到 Part B 末「读一读」一屏。

## 四、数学（11 点）

清单：`docs/data/math-g3a-lesson-kp-map.json`（各课 `gaps`，类别取清单 `cls`）。学页：`apps/math/assets/pep/g3a/learn/unit0N.json`；题：`apps/math/assets/pep/g3a/data/math-g3-unit0N-*-items.json`；新增点号进 `catalog.json` 与清单。

| 点号 | 点名 | 教材页码 | 类别 | 要补在哪一课的学页 | 练习要求 | 理由 |
|---|---|---|---|---|---|---|
| 3.16 | 估计后实际测量（粉笔、文具盒、课桌等） | 24 | A | 第 3 单元第 2 课「分米的认识与单位换算」学页（math.g3.v1.u03.l02） | A：≥3 道不同题、备用≥2 道 | 技能：先估后量，需要动手量的学页和题 |
| 3.17 | 选合适的质量单位（选一选） | 35、97 | A | 第 3 单元第 5 课「质量单位（克、千克、吨）」学页（math.g3.v1.u03.l05） | A：≥3 道不同题、备用≥2 道 | 选单位是质量单位课的应用技能，需例子讲清 |
| 3.15 | 成语里的质量单位、古代质量单位 | 37、38 | C | 第 3 单元第 5 课「质量单位（克、千克、吨）」讲解里带到 | 不加必做题 | 成语与古代质量单位，文化性了解 |
| 4.6 | 用估算检验笔算结果是否合理 | 45 | A | 第 4 单元第 4 课「笔算乘法（连续进位）」学页（math.g3.v1.u04.l04） | A：≥3 道不同题、备用≥2 道 | 估算检验是笔算乘法的方法，是技能 |
| 4.13 | 书号（ISBN）的含义；第一代与第二代身份证号码位数不同 | 57、60 | C | 第 4 单元第 8 课「综合与实践 数字编码」讲解里带到 | 不加必做题 | 书号、身份证号为数字编码生活常识，清单标 C |
| 5.13 | 角的大小与张口大小有关，与边的长短无关 | 66 | A | 第 5 单元第 3 课「角的认识」学页（math.g3.v1.u05.l03） | A：≥3 道不同题、备用≥2 道 | 角大小的概念，常见误解点，必须讲清 |
| 5.11 | 两条直线相交组成几个角 | 72 | A | 第 5 单元第 5 课「整理和复习」学页（math.g3.v1.u05.l05） | A：≥3 道不同题、备用≥2 道 | 相交组成几个角，概念与数角技能 |
| 5.12 | 正方体、长方体上的直角个数（选做） | 72 | C | 第 5 单元第 5 课「整理和复习」讲解里带到 | 不加必做题 | 选做，清单标 C |
| 6.6 | 分数表示长度和时间（1/10 分米、米尺、1/12 小时） | 76、79、89 | A | 第 6 单元第 2 课「认识几分之几」学页（math.g3.v1.u06.l02） | A：≥3 道不同题、备用≥2 道 | 分数表示长度和时间，是应用情境，教材要求会用 |
| 7.13 | 用 2、5、7 组成没有重复数字的两位数 | 102 | A | 第 7 单元第 5 课「数学广角（搭配、比赛场次）」学页（math.g3.v1.u07.l05） | A：≥3 道不同题、备用≥2 道 | 搭配/组数，数学广角的核心题型 |
| 7.14 | 搭配：选一种方式用加法，分两步搭配用乘法的对比 | 101、102 | A | 第 7 单元第 5 课「数学广角（搭配、比赛场次）」学页（math.g3.v1.u07.l05） | A：≥3 道不同题、备用≥2 道 | 两种搭配方式对比，核心方法 |

边界点：5.12 带「待核」（图内文字未核）；3.15、4.13、5.12 清单已标 C，沿用。数学无 B 类暂缺点。

## 五、语文（4 点，全是 C 类，不建行）

清单：`docs/data/chinese-g3a-lesson-kp-map.json`，新增 4 个了解点（tier=C，status=missing）。语文识字表 277、写字表 250、词语表 250 已逐课核对无差异，字词没有暂缺点，所以没有 A、B 类缺口，**不加 CH 行**。

| 点号（清单位置） | 点名 | 教材页码 | 类别 | 在讲解里带到的位置 | 练习要求 | 理由 |
|---|---|---|---|---|---|---|
| unitItems/4：快乐读书吧书目 | 快乐读书吧《在那奇妙的王国里》书目与读法提示 | P57–58 | C | 第 4 单元读书吧页（reading-bar4）加一屏书目和读法提示 | 不加必做题 | 阅读推荐，教材只要求了解 |
| unitItems/5：例文任务 | 例文两项任务（找淘气可爱的部分、填表体会细致观察） | P67–68 | C | composition5 习作例文页讲解里带到任务说明 | 不加必做题 | 习作例文任务，清单标 C（partial：composition5-2 已有读例文学写具体） |
| lessons/6 afterClassItems：阅读链接 | 阅读链接（《太阳时钟》选段） | P21 | C | 第 6 课 after-class-l6 增加一张要点卡 | 不加必做题 | 阅读链接；第 5、21 课已有同类卡 |
| lessons/26 afterClassItems：课后提示 | 查资料了解赵一曼事迹并向他人介绍 | P103 | C | 第 26 课 after-class-l26 增加一张提示卡 | 不加必做题 | 课后拓展活动，不要求掌握 |

说明：清单另有两处 partial，不属暂缺点，不在本批：第 7 单元园地七 garden7-redup 未对应接龙句式（待在 Lisa 看图核）、第 4 单元喊叫类动作词是否在 garden4-sound 里（待产品侧核对）。若核后确属缺口，再补行。

## 六、物理（14 点）

清单：`docs/data/physics-g8a-lesson-kp-map.json`（各课 `gaps`，清单没标 A/B/C，按本文判定）。学页：`apps/physics/assets/pep/g8a/learn/chNN.json`；题：`apps/physics/assets/pep/g8a/data/`。PH-IN-200 是清单对教材逐课复核行，这些缺口的 `fixRow` 指向它（2.1.9 指向 PH-IN-59），本批 PH-IN-201–204 承接补学页，不合并、不改 PH-IN-200 范围。

| 点号 | 点名 | 教材页码 | 类别 | 要补在哪一课的学页 | 练习要求 | 理由 |
|---|---|---|---|---|---|---|
| 1.1.10 | 用刻度尺测作业本、课本的长、宽、厚（实验） | 13 | C | 第 1 章第 1 课「长度和时间的测量」讲解里带到 | 不加必做题 | 动手实验，教材要求做，不考新知识；带到「长度测量」学页末 |
| 1.1.11 | 特殊测量法：累积法、辅助法（纸厚、铜丝直径、硬币周长、活塞直径；含 6.1 回形针累积法） | 16、29、143 | A | 第 1 章第 1 课「长度和时间的测量」学页（ch01-l1） | A：≥3 道不同题、备用≥2 道 | 累积法、辅助法是测量方法，要会用，需讲清和 3 道题 |
| 1.3.10 | 读速度表；常见物体速度的数量级 | 21、23 | B | 第 1 章第 3 课「运动的快慢」学页（ch01-l3） | B：每点≥2 次作答、备用≥1 道 | 读速度表、常见速度数量级是识记，一屏多点 |
| 2.1.9 | 用回声时间计算距离（2.1 练习与应用） | 36 | A | 第 2 章第 1 课「声音的产生与传播」学页（ch02-l1） | A：≥3 道不同题、备用≥2 道 | 回声测距是主线计算题型，教材练习要求会算 |
| 2.1.10 | 显示鼓面微小振动的方案（转换法，第二章复习与提高） | 56 | C | 第 2 章第 1 课「声音的产生与传播」讲解里带到 | 不加必做题 | 复习与提高的方案设计，了解转换法思路 |
| 2.1.11 | 制作「土电话」验证固体传声（第二章复习与提高） | 56 | C | 第 2 章第 1 课「声音的产生与传播」讲解里带到 | 不加必做题 | 动手制作，不要求掌握 |
| 2.2.10 | 自制乐器：水瓶琴、活塞哨（练习与应用） | 43 | C | 第 2 章第 2 课「声音的特性」讲解里带到 | 不加必做题 | 自制乐器，动手活动 |
| 3.1.9 | 自制温度计（想想做做） | 59 | C | 第 3 章第 1 课「温度」讲解里带到 | 不加必做题 | 想想做做，动手活动 |
| 3.4.8 | 霜的形成实验：易拉罐加冰、盐（练习与应用） | 80 | C | 第 3 章第 4 课「升华和凝华」讲解里带到 | 不加必做题 | 实验现象了解，已有升华凝华点覆盖原理 |
| 4.2.8 | 黑板反光作图与改善建议（想想议议） | 96 | A | 第 4 章第 2 课「光的反射」学页（ch04-l2） | A：≥3 道不同题、备用≥2 道 | 作图并提改善建议，反射作图是技能，需题 |
| 4.3.6 | 制作潜望镜并画光路（练习与应用） | 102 | A | 第 4 章第 3 课「平面镜成像」学页（ch04-l3） | A：≥3 道不同题、备用≥2 道 | 平面镜成像作图（潜望镜光路）是技能，需题 |
| 4.5.6 | 不用三棱镜的色散：水盘加平面镜（想想做做） | 108 | C | 第 4 章第 5 课「光的色散」讲解里带到 | 不加必做题 | 色散演示的另一种做法，了解 |
| 5.2.7 | 水滴当放大镜（第五章复习与提高，动手） | 137 | C | 第 5 章第 2 课「生活中的透镜」讲解里带到 | 不加必做题 | 动手活动，了解水滴放大镜 |
| 5.3.5 | 圆柱形玻璃瓶盛水当透镜，笔远移时像的变化（练习与应用） | 124–125 | A | 第 5 章第 3 课「凸透镜成像的规律」学页（ch05-l3） | A：≥3 道不同题、备用≥2 道 | 像的变化判断是凸透镜成像规律的应用，需题 |

边界点：
- 1.1.10、2.1.10、2.1.11、2.2.10、3.1.9、3.4.8、4.5.6、5.2.7 清单标「拓展」，按 C。注意物理清单校验（0085/0087）要求拓展点「至少一张学页卡加一道题」；若清单校验保持该要求，C 类需加 1 道**选做**题（不计入必做），写在清单 PR 的校验口径里，总监已定（12-30）：一张学页卡加一道选做题，选做不计入掌握和必做题量，校验改成接受选做题，由物理线程改；本批不建行。
- 1.1.11 含累积法测纸厚、铜丝直径等，是方法技能，按 A（拓展→A，因为教材要求会用）。
- 4.2.8、4.3.6 清单标拓展，但都是作图技能，按 A。

## 七、化学（11 点，KP-194～204）

清单：`docs/data/chemistry-g9a-kp-map.json`（`gap:true`，类别取 `kp_class`）。学页：`apps/chemistry/assets/rj/g9a/learn/unit0N.json`；题：`apps/chemistry/assets/rj/g9a/data/chemistry_lesson_questions.json` 等。

| 点号 | 点名 | 教材页码 | 类别 | 要补在哪一课的学页 | 练习要求 | 理由 |
|---|---|---|---|---|---|---|
| KP-201 | 闻气体气味的正确方法(用手扇闻，注意栏) | 12 | A | 第一单元 课题1 物质的变化和性质 学页 | A：≥3 道不同题、备用≥2 道 | 气体闻味操作是实验技能，需操作判断题 |
| KP-203 | STS：氩氦刀 | 35 | C | 第二单元 课题1 我们周围的空气 讲解里带到 | 不加必做题 | STS，了解 |
| KP-196 | 碳、硫、铁与氧气反应的文字表达式及三个反应的共同特点(思考与讨论) | 39–40 | A | 第二单元 课题2 氧气 学页 | A：≥3 道不同题、备用≥2 道 | 三个反应的文字表达式是方程式书写基础，需讲清和题 |
| KP-197 | 过氧化氢(二氧化锰)制氧的反应与文字表达式；两种实验室制氧法比较 | 44–46 | A | 第二单元 课题3 制取氧气 学页 | A：≥3 道不同题、备用≥2 道 | 过氧化氢制氧反应与两法比较，核心 |
| KP-202 | 资料卡片：张青莲与相对原子质量的测定(化学家故事) | 68 | C | 第三单元 课题2 原子结构 讲解里带到 | 不加必做题 | 化学家故事，了解 |
| KP-198 | 常见元素名称、符号与相对原子质量表(资料卡片)；元素符号由来、道尔顿符号 | 74 | B | 第三单元 课题3 元素 学页 | B：每点≥2 次作答、备用≥1 道 | 元素名称符号表，识记 |
| KP-199 | 化合价规则：金属正非金属负、同一元素可显不同价、单质中为0 | 99 | A | 第四单元 课题3 物质组成的表示 学页 | A：≥3 道不同题、备用≥2 道 | 化合价规则，核心 |
| KP-200 | 配平方法：最小公倍数法(资料卡片) | 119 | A | 第五单元 课题2 化学方程式 学页 | A：≥3 道不同题、备用≥2 道 | 最小公倍数配平法，核心技能 |
| KP-194 | 金刚石的性质与用途(最硬、透明；裁玻璃、钻头、光学涂层与散热) | 128–129 | A | 第六单元 课题1 碳单质的多样性 学页 | A：≥3 道不同题、备用≥2 道 | 金刚石性质与用途，整本没有，核心 |
| KP-195 | 石墨的性质与用途(软、滑腻、导电、熔点高；铅笔芯、电极、受电弓滑板) | 129 | A | 第六单元 课题1 碳单质的多样性 学页 | A：≥3 道不同题、备用≥2 道 | 石墨性质与用途，整本没有，核心 |
| KP-204 | STS：我国可燃冰试采 | 172 | C | 第七单元 课题2 化石能源的合理利用 讲解里带到 | 不加必做题 | STS，了解 |

边界点：KP-198 是资料卡片，但内容是元素名称与符号，教材要求认识的元素符号在 u03 已有，按 B 补一屏；KP-196 的「共同特点」带到氧化反应讲解即可。

## 八、新增补学习页 WBS 行

| 科 | 开发行 | 审核行 | 范围 | 点号 |
|---|---|---|---|---|
| 英语 | EN-T-830、832、834 | EN-T-831、833、835 | learn/pep/letters.json、unit3–6.json、data/pep 题 | 14 个 A/B 点 |
| 数学 | MA-220、221、222 | MA-RV-295、296、297 | learn/unit03–07.json、data 题 | 3.16、3.17、4.6、5.13、5.11、6.6、7.13、7.14 |
| 物理 | PH-IN-201–204 | PH-RV-290–293 | learn/ch01、02、04、05.json、data 题 | 1.1.11、1.3.10、2.1.9、4.2.8、4.3.6、5.3.5 |
| 化学 | C-IN-297、298、299 | C-RV-293、294、295 | learn/unit01–06.json、data 题 | KP-194、195、196、197、198、199、200、201（共 8 个） |
| 语文 | 无 | 无 | 无 | 4 个 C 类点，不建行 |

行内依赖统一写「清单 PR 合并」（英语 #8715、数学 #8714、物理 #8712、化学 #8709）：补学页要用定稿后的点号，行与行之间并行，不串行等待。语文无行。
