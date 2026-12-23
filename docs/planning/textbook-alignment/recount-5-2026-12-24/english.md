# 英语（人教版 PEP·三年级上册）知识点覆盖第五次统计（最新 main 31f561316，只读；2026-12-24）

# 摘要

1. **总数/全覆盖/部分/缺（上次→现在）**：按 0085 口径、昨天修正后的 63 条清单：**全 59→63、部分 1→0、缺 3→0**（沿用最初 60 条清单：59/1/0 → 60/0/0）。按学生在 app 里实际点得到：63/0/0（字母页与 Reading time 走「字母与阅读」按钮，Revision 与附录走「复习与附录」按钮，两个按钮都在单元页，有 widget 测试）。严格口径（清单里每个词句各至少 1 道练）60/60 全（上次 58），3 个新增点同样满足。被游戏触及 38→39，被讲解脚本触及 全 10 / 至少一词 26（不变）。
2. **最大缺口**：按 0085 已没有缺口，剩下的是质量项：(a) U6 p68 Listen and chant 的产品内容与教材歌谣不对应（教材是 child / spider / bee 的 legs、toes、eyes、wings，产品写成「人两条腿、小狗四条腿」，spider、bee、wings、toes、eyes、head 在产品里 0 处）；(b) 选项排布：EN-T-362 已兑现（题库答案位置由 76–100% 在第 1 项降到最高 41%），但「对话演练」dialogue_play 13 个选择 13 个正确答案都在第 1 项，没有洗牌，Reading time 12 题洗牌后 58% 在第 2 项；(c) 超出内容残留：非教材例词、孤儿音频、12 张非教材词图（PR #5680 在途）、概念动画 002 的 Goodbye、film_directions U4 的 tall/short。
3. **无行负责的缺口 4 类**（均为质量项，不是 0085 的缺/部分）：U6 p68 chant 内容对应、dialogue_play 选项排布、非教材例词/灯灯/孤儿音频清理、kp-map 4 条假 gap 与 U4 p43 explain_manifest 未接。建议新行 4 条（第三节）。

关键数字：总数 63（清单修正后；沿用 60）；全覆盖 63 / 部分 0 / 缺 0；上次 59 / 1 / 3；无行负责缺口 4（质量项，0085 口径下为 0）；被游戏触及 39（上次 38，按 60 条口径；63 条口径下上次同为 38）。

---

## 一 单元统计表（上次→现在）

判定同上次（0085）：至少一处学（learn/pep 学页、cards 词卡、explain_manifest 讲解、letters/reading/appendix 数据）加至少两道练（题库题、字母页听首音/读词、Reading time 题、appendix.json 练习题）；该条词句全部在学里出现，且被练到的词句不少于一半才算「全」。脚本复用 /tmp/audit4/w_en（final.py）与 /tmp/audit5/en_final.py，拷贝在 /tmp/w7。

### 1.1 知识点覆盖（63 条清单 = 昨天 60 条 + 清单修正 3 条）

| 单元 | 总数 | 全 | 部分 | 缺 | 上次（全/部分/缺） | 变化 | 被游戏触及 | 被讲解脚本触及（全/至少一词） |
|---|---|---|---|---|---|---|---|---|
| U1 Making friends | 10 | 10 | 0 | 0 | 9/1/0 | +1 / −1 | 7（上次 7） | 2 / 5 |
| U2 Different families | 9 | 9 | 0 | 0 | 9/0/0 | 0 | 6 | 1 / 3 |
| U3 Our animal friends | 9 | 9 | 0 | 0 | 9/0/0 | 0 | 6 | 1 / 4 |
| U4 Plants around us | 11 | 11 | 0 | 0 | 10/0/1 | +1 缺→全 | 7 | 2 / 5 |
| U5 The colourful world | 10 | 10 | 0 | 0 | 10/0/0 | 0 | 7 | 2 / 4 |
| U6 Useful numbers | 10 | 10 | 0 | 0 | 8/0/2 | +2 缺→全 | 6（上次 5，p69 odd/even 在 guess_sort） | 2 / 5 |
| Revision 与附录 | 4 | 4 | 0 | 0 | 4/0/0 | 0 | 0 | 0 / 0 |
| **合计** | **63** | **63** | **0** | **0** | **59/1/3** | **+4 / −1 / −3** | **39**（上次 38） | **10 / 26**（不变） |

按沿用的 60 条清单：全 60 / 部分 0 / 缺 0（上次 59/1/0）。

### 1.2 其他口径

| 口径 | 全/部分/缺 | 上次 |
|---|---|---|
| 学生在 app 里实际能学到（可达） | 63/0/0 | 59/1/0 |
| 严格（每个词句各 ≥1 练） | 63 全（60 条口径 60 全） | 60 条口径 58 全 |
| kp-map 自带状态（63 个单元点，另 7 个 backMatter 登记） | 59 covered / 4 gap（4 个都是假 gap，见第五节） | 52 / 11 |

### 1.3 本次核对「上次剩的缺口」实测

| 上次缺口 | 现状（实测，EN-T-335/360 的 PR 已合并） |
|---|---|
| U1 p5 应答词 Listen!/Smile! | **已补**：学页 u1-d 有说明，题库 unit1_choose ch031、ch032 各 1 题（五条指令各 1–2 题）。但学页表述偏离教材（见第二节 Q3）。 |
| U4 p43 The school gardens need help. | **已补**：learn/pep/unit4.json u4-b、cards/unit4.json，题库 unit4 ch035、ch036 两题；explain_manifest 没接（见 Q1）。 |
| U6 p68 Listen and chant | 学页 u6-c、题库 unit6 ch035、ch036 两题；**内容与教材歌谣不对应**（见 Q2）。 |
| U6 p69 odd/even | **已补**：学页 u6-c，题库 ch037、ch038 两题，guess_sort U6 也有。 |
| U5 p57 Use again! | **已补**：ch034 以 Use again! 为答案。 |
| U5 p52 It's green. | **已补**：ch035。 |
| U3 p33 animal | **已补**：ch035、ch036 两题。 |
| U5 p55 What colours do you like? 学 | **已补**：learn u5-b、cards/unit5 有；ch030、ch031 两题。 |

### 1.4 讲解片（单列，不与上表混算）

| 类别 | 现状 | 覆盖 |
|---|---|---|
| explain_manifest | 18 课脚本；u1-b、u1-c、u3-a 三条 clips 的 videoPath 全空，scriptPath（learn/en-u1-*.script.md、en-u3-a-*.script.md）文件仍不存在 | 有脚本无成片；U2–U6 无成片 |
| 概念动画（docs/product/english-u1-concept-anim-001…006、docs/data/…-voice.json） | 仅 U1 的 6 个：很高兴认识你、告别、打招呼、询问名字、自我介绍、互相介绍 | 有脚本；U2–U6 为零 |
| scripts/assets/film_directions.json | 方向文件，无脚本无成片 | 不计 |

---

## 二 缺口清单（带负责 WBS 行）

0085 口径下沿用 60 条与清单修正 63 条**都没有缺或部分**。下列为实测发现的质量/对应性项，按「学、练是否到位」已不缺，但与教材内容有偏差或遗漏，供审核排期。WBS 行号 = docs/planning/wbs-english.md 文件行号，行状态只用来找行。

| # | 单元/页 | 项 | 问题（实测） | 负责行 |
|---|---|---|---|---|
| Q1 | U4 p43 | The school gardens need help. 的 explain_manifest | EN-T-360 行文写了「explain_manifest」，u4-b 讲解脚本只有 How can we help?/We can water the flowers./Plants need air, water and sun.，没有 need help 句（全仓 explain_manifest 无该句） | EN-T-360 L392 行文覆盖（已标完成），**行写了没兑现一项**（学页卡、cards、2 题已兑现） |
| Q2 | U6 p68 | Listen and chant | 教材歌谣：One head, two legs, ten toes（child）；eight eyes, eight legs（spider）；four wings, six legs（bee）。产品 learn/pep/unit6.json u6-c 写「人有 two legs，小狗有 four legs」，题库 ch035 问「数小狗的腿」，教材没有 dog；spider、bee、wings、toes、eyes、head、child 产品 0 处。按字面（legs 有学有 2 练）算全，内容对应偏弱 | **无行**：EN-T-335 L370 行文没写 p68；EN-T-360 L392 只写「核对 U6 p68～69 学练是否各 ≥2 题」（只核数量） |
| Q3 | U1 p5 | Listen and do 应答词 | 教材每条指令配一个要说的词：Wave your hand.–Hello!、Look into my eyes.–Hi!、Point to your ear.–Listen!、Point to your mouth.–Smile!、Wave your arm.–Bye!。产品学页写成「做完动作，别人会回应 Listen!（请大家安静听）、Smile!（请露出笑脸）」，Hello!/Hi!/Bye! 没挂在这组指令上；题库 ch031/ch032 问「听到 Smile! 应该怎么做」 | EN-T-335 L370（已完成）行文「Listen and do」覆盖，**表述偏差未被审出**；严格说无行专门负责 |
| Q4 | kp-map | 4 条状态 gap | U1 p5 其余指令（Point to your mouth 写在学页「ear/mouth」合写里匹配不到）、U2 p16–17 家人词（me 只在 cards）、U2 p19（Is that your 只在 cards）、U5 p52（It's orange 只在 cards）。产品里都有学有练；是 gen_kp_map.py 只把 learn 学页算「学」造成的假 gap | EN-T-356 L388（已完成）管校验测试，行文没写「cards 计学」；**无行** |

附：沿用清单里没有任何一条是部分或缺，因此「缺什么」栏为空。进行中的 PR：#5680（EN-T-358 删 12 张非教材词图），不计入。

---

## 三 无行负责缺口与建议新行

建议新行 4 条（各配 1 条审核行，只限教材知识点与对应质量收口，不改已有行）：

1. **U1 p5 / U4 p43 / U6 p68 内容对应收口（按课）**：U6 p68 学页 u6-c、cards/unit6.json、题库 unit6_* 按教材歌谣内容改（child 两条腿十个脚趾、spider 八只眼八条腿、bee 四个翅膀六条腿，只写知识点，不抄歌词；删小狗腿数题 ch035），至少 2 题；U4 p43 把 The school gardens need help. 补进 explain_manifest u4-b；U1 p5 学页把五条指令与 Hello!/Hi!/Listen!/Smile!/Bye! 一一对应（学页 u1-d、cards/unit1.json、题库 ch031/ch032 同步）。
2. **dialogue_play 与 Reading time 选项排布**：dialogue_play_adapter.dart / dialogue_play_page.dart 的选择按场景 id 固定种子洗牌（现 13/13 正确答案在第 1 项，运行时只洗场景顺序）；reading_time.json 12 题洗牌后 58% 在第 2 项，补题或换种子使各位置 ≤50%；EN-T-362 的测试只覆盖 choose 与 listen_choose，补 complete_dialogue、judge_passage、学页检查、appendix、reading_time 的位置占比断言；说明 unit_loader.dart 的闯关词义题按 index%4 轮换，位置可预测，可一并改成按词 id 种子洗牌。
3. **超出内容残留收口（EN-T-358 的补充）**：letters.json 例词 web、reading_time.json 的 Today、appendix.json 附录 2 例词 ink/jam/nose/umbrella/window 换教材词；learn/pep/unit1–6.json 里「灯灯」26 处与 story_open_u4/u6 里 3 处改为教材角色或删；audio 目录孤儿音频 bye-too、goodbye、hello-brother、it-s-an-fish、look-at-the-flower/grass/orange/tree 8 个（只在 audio_index.json 登记）删除；learn/pep/unit3.json 第 95、127 行与 explain u3-b 的「a 篮/an 篮」演示里残留的元音规则讲解改为只说教材整句；stand_up.svg 等词图随 PR #5680 核对。
4. **kp-map 与校验测试对齐**：gen_kp_map.py 与 pep_lesson_kp_map_test.dart 把 cards 与 explain_manifest 也计「学」，并把「Point to your ear/mouth」这类合写拆开匹配，重算 kp-map（4 个假 gap 变 covered）；kp-map U5 p56 的词 I like pink（教材原句是 I like red and pink.）改为原句。

### 昨晚/上批建议新行完成情况（逐条查产品）

| 行 | 宣称补的内容 | 实测 |
|---|---|---|
| EN-T-360 L392（#5609，已完成） | U4 p43 学页卡、cards、explain_manifest、≥2 题；Use again!、It's green.、animal 各 1 题；What colours do you like? 学页卡；kp-map 删 stand up、补 p43 与 p68～69 terms；核对 U6 p68～69 | **基本属实**：学页、cards、题（unit4 ch035/036，unit5 ch034/035，unit3 ch035/036）都在；kp-map 无 stand up、p43/p68/p69 已登记 covered；**explain_manifest 的 p43 没接**；U6 p68～69 数量够（2 题）但 p68 内容对应偏差（Q2） |
| EN-T-362 L394（#5625，已完成） | choose/dialogue/passage/listen_choose/acceptance 加载时按 id 固定种子洗牌并重算答案；learn_script/pep_appendix/pep_extras 同改；测试 | **属实**（lib/domain/option_shuffle.dart、五类解析、learn_script.dart:91、pep_appendix.dart:93、pep_extras.dart:108/117、acceptance_bank.dart:60 全部接入）；测试 option_shuffle_test.dart 只断言 choose+listen_choose 的占比≤50%，其他类别没有断言；dialogue_play 与 unit_loader 不在范围（见选项位置一节） |
| EN-T-335 L370（#5649，已完成） | 补漏总行：U1 Listen and do、p9、U3 animal、U5、U6 p68–69、附录 1 歌曲等 | **学练属实**（见 1.3）；Listen and do 学页表述偏差（Q3）、p68 内容偏差（Q2） |
| EN-T-358 L390（在做，PR #5473…#5650，另有 #5680 在途） | 超出内容二次清理 | **部分兑现**，见第四节 |

---

## 四 超出项复核（上次列的残留逐条）

| # | 上次的残留 | 现状 | 依据 |
|---|---|---|---|
| 1 | 题库非教材人名（Amy/Tom/Ben/Mia/Lily/灯灯）；isn't 1 处；reading_time Mia 3、appendix My name is Amy.；学页旁白灯灯 27、story_open 灯灯 3 | **大部分已清理**：题库、reading_time、appendix、cards、学页里 Amy/Tom/Ben/Mia/Lily 全仓 0（按词边界匹配）；isn't 仍在 1 处（unit3_complete_dialogue 的选项，教材文本无 isn't）；**灯灯仍在**：learn/pep/unit1–6.json 26 处（上次 27）、story_open_u4/u6 共 3 处（学习向导角色，非教材人物） | grep 题库、learn、cards、data/pep |
| 2 | 非教材音频：amy/ben/tom 系、i-see-*、it-s-short、stand-up、i-m-lily/tom/dengdeng、bye-grandma/bye-panda/bye-too/goodbye、look-at-the-*、it-s-an-fish、hello-brother | **部分清理**：Amy/Ben/Tom/i-see-*/it-s-short/stand-up/i-m-* 人名类与 bye-grandma/bye-panda 已无；**仍在 8 个**：bye-too、goodbye、hello-brother、it-s-an-fish、look-at-the-flower/grass/orange/tree。这 8 个只在 audio/audio_index.json 里登记，题库、学页、cards 都不引用（孤儿文件） | assets/audio 目录与引用 grep |
| 3 | art/pep/words 11 张非教材词图（buy、face、foot、hair、her、moon、mouse、nose、star、tomorrow、want）+ goodbye.svg | **仍在**：11 张仍在，另 stand_up.svg 教材无该词（共 12 张），goodbye.svg 教材 p77 有，不算超出；**PR #5680（EN-T-358，在途）要删 12 张，未合并，不计** | 与教材文本比对，12 张均不在单元词表数据里引用 |
| 4 | 概念动画 002 的 Goodbye | **仍在**（docs/data/english-u1-concept-anim-002-voice.json 标题「告别」，配音 Goodbye!；docs/planning/explainer-coverage-u1.md 自己写「不在 Unit 1：Goodbye（第 77 页 Revision）不讲」，与成品矛盾） | 文件 |
| 5 | film_directions U4 的 tall/short | **仍在**（scripts/assets/film_directions.json 约 78 行「植物与高矮：tall、short（本单元词表）」） | grep |
| 6 | cards/unit3 g-an 与 explain u3-b 的 a/an 规则 | **部分清理**：cards g-an 已改成整句 It's an elephant.，explain u3-b 标题改为 It's an elephant.；**仍残留**：explain u3-b demo「把词拖进 a 篮或 an 篮」、learn/pep/unit3.json 第 95、127 行「元音开头用 an」 | grep |
| 7 | cards/unit3「I see a panda at the zoo.」 | **已清理**（0 处） | grep |
| 8 | 数据 validation: not_checked | **未变**：data/pep/unit1–6.json 已核对；index.json 6、cards 各 1（6）、question_bank 389 条题、各游戏数据文件各 1 仍 not_checked | grep |
| 9 | 原创故事开场 story_open | **仍在**（6 个 story_open_u*.json，自写情节，是否保留待总监定） | 文件 |
| 10 | 自编例词（上次附带）：letters 的 ray、web，reading_time 的 her、pear、story、today，appendix 2 的 ink、jam、umbrella、window、yo-yo | **部分清理**：残留 letters web、reading_time Today、appendix 2 的 ink、jam、nose、umbrella、window（教材文本里查无） | 与教材文本比对 |

小结：10 项里已清理 2（7、1 的人名部分），大部分/部分清理 3（1 含灯灯、2、6、10 视同部分），仍在 4（3、4、5、9）。EN-T-358（L390）行文覆盖了 3、4、5、6，没写灯灯 26 处与例词（建议新行 3）。

---

## 五 未核与口径说明

### 5.1 选项位置（本次新增）

用 Dart 3.14.5 在 /tmp/dl7 解压运行（不在仓库里），把 lib/domain/option_shuffle.dart 原文件拷贝执行，对每个题库按运行时同样的种子（题 id、学页检查「text|prompt」、附录 stem、阅读 q、字母页 word）重算洗牌后的答案位置（原生 VM 结果；Flutter Web 的整数乘法精度不同，种子哈希会与原生不一致，分布性质相同，逐题位置未核）。

| 组 | 题数 | 源顺序答案位置 0/1/2/3 % | 运行时洗牌后 0/1/2/3 % | 最大位置占比 | 上次（源顺序，未洗牌） |
|---|---|---|---|---|---|
| 题库 choose | 184 | 77/18/4/0 | 35/32/34/0 | 35% | 76% 在第 1 项 |
| 题库 listen_choose | 71 | 97/3 | 31/41/28 | 41% | 97% |
| 题库 complete_dialogue | 36 | 100/0/0 | 39/22/39 | 39% | 100% |
| 题库 judge_passage | 33（4 选项 30） | 100/0/0/0 | 24/21/39/15 | 39% | 100% |
| 学页小检查 unit1–6 | 26 | 96/0/4 | 35/38/27 | 38% | 71%（含附录） |
| 附录/Revision 练习 | 51 | 76/12/12 | 29/41/29 | 41% | 76% |
| Reading time | 12 | 100/0/0 | 25/**58**/17 | **58%** | 100% |
| 字母页听首音 | 26 | 各位置 23%（原本打散） | 27/35/12/15/12 | 35% | — |

结论：整库层面除 Reading time（12 题，7 题在第 2 项，属小样本偏差）外没有位置 >50% 的题库；**分到单元文件的小库有 10 个 >50%**，都是 4–21 题的小样本：unit1_complete_dialogue 57%、unit2_choose 57%、unit2_judge_passage 60%、unit3_complete_dialogue 71%、unit4_complete_dialogue 75%、unit4_judge_passage 75%、unit5_judge_passage 80%、unit5_listen_choose 60%、unit6_judge_passage 57%、unit6_listen_choose 53%（题少，偶然偏差，不构成「总点第一项」）。

**未洗牌的页面/数据**：
- `apps/english/assets/data/pep/dialogue_play.json` + `lib/domain/dialogue_play_adapter.dart`、`lib/ui/dialogue_play_page.dart`（对话演练）：choices 按数据顺序显示，只对场景顺序 shuffle；13 个选择步骤 13 个正确答案都在第 1 项（100%）。
- `lib/domain/unit_loader.dart:135-170`（闯关词义题）：正确答案位置 = 词序号 % 4，即 0,1,2,3 循环，整体均匀但可预测；没有随机洗牌。
- 其余选择类（choose、听选、补全对话、判断阅读、验收、诊断、补救、商店、寻宝、废墟、首关、学页检查、附录、阅读、字母页听首音）都已洗牌；看图认词（recognize_from_unit）现生成现洗；拖词、拼句、摆放、配对类是非选择题，另有 shuffleSeed。
- EN-T-362 的测试（option_shuffle_test.dart）只断言 choose 与 listen_choose 全库各位置 ≤50%，其余类别没有断言。

### 5.2 口径与限制

1. **清单粒度**：沿用昨天的 60 条（U1 10、U2 9、U3 9、U4 10、U5 10、U6 8、Revision 与附录 4）+ 清单修正 3 条（U4 p43、U6 p68、U6 p69）= 63。本次再核没有新增清单修正；教材附录 3 单元词表用正则取出 108 个词，全部在产品学页/卡/讲解文本里出现，且每词至少 1 道题（启发式匹配）。
2. **kp-map 校对**：现 63 个单元点（含 phonics/reading 类，和上面的 63 条清单是不同的切分，数字相同属巧合）+7 个 backMatter 登记。63 点的所有英文 terms 逐词对教材文本，只有 I like pink 一处找不到原文（教材是 I like red and pink.）；其余 U1–U6 每单元都抽到；6 个 Project 名的中文称呼未核。**kp-map 自带状态不可信**：4 条 gap 都是匹配写法问题，产品里有学有练。
3. **启发式匹配**：词/句型关键词（含复数）字符串匹配，命中不等于讲得对；词卡例句里顺带出现的词算「学」；未核答案正确性、音频内容、插画、游戏界面。U5 p57（yellow + red 写法）脚本会判部分，人工核为全（学页 u5-b、题 ch026–ch029）。
4. **界面可达性**读代码得出（lesson_list_page.dart 的 open-pep-extras 与 open-pep-appendix 按钮，对应 pep_extras_test.dart、pep_appendix_page_test.dart），没有运行 app。
5. **练的口径**：题库题、letters/reading 的题、appendix.json 的练习；学页小检查不计。Project/Self-check 的题多是元题，按 0085 算练。
6. **页码**沿用「课本页 = PDF 页 − 5」，对照 /tmp/tb/english.txt，没有逐页重看 PDF 图像；p68 歌谣与 p5 应答词的教材原文已看文本。
7. **进行中 PR**：gh REST 查到开放英语 PR 只有 #5680（EN-T-358 删 12 张词图），不计；EN-T-358 行仍写「进行中」。
8. 讲解片只算已合并的 explain_manifest 与 U1 概念动画配音；成片与脚本文件均不存在，所以「被讲解片覆盖」只能按脚本文本计；film_directions 不计。
9. 音频与图片「非教材」判断是文件名与教材文本的字符串比对，是否被界面引用已用 grep 核（孤儿）；listen_place 大厅入口是否仍显示未核。
10. 未新增学生个人信息采集，无需法务复核事项。

**可保存为记忆的信息（来自本次读取，供主会话参考）**：英语选项洗牌实现在 apps/english/lib/domain/option_shuffle.dart（FNV 种子 + Dart Random），可用 Dart SDK（下载到 /tmp/dl7/sdk，运行 main.dart）复算分布；dialogue_play 与 unit_loader 是英语里仅剩的未随机洗牌的选择入口；英语统计脚本在 /tmp/w7（拷贝自 /tmp/audit4/w_en、/tmp/audit5/en_final.py）。
