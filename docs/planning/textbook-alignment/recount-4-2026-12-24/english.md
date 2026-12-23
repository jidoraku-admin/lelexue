# 英语（人教版 PEP·三年级上册）知识点覆盖第四次统计（最新 main 3212e2e0b，只读；2026-12-24 凌晨）

# 摘要

1. **总数/全覆盖/部分/缺（上次→现在）**：沿用 60 条清单、0085 口径（数据层，与上次一致）：**全 48→59、部分 12→1、缺 0→0**。按「学生在 app 里实际点得到」口径：**全 47→59、部分 11→1、缺 2→0**（「复习与附录」按钮已接入单元页，Revision/附录 1、2、5、6 都可达）。若按 kp-map 逐点校验（含清单修正后的 63 点）：**59 全 / 1 部分 / 3 缺**。
2. **最大缺口**：只剩 1 条沿用清单内的部分（U1 p5 Listen and do 的应答词 Listen!/Smile!，产品里指令已全、应答词没有），外加 3 条「清单修正」新增点（U4 p43 The school gardens need help.、U6 p68 Listen and chant、U6 p69 odd/even），它们在昨天清单里没有单列，实测学练都缺。另有 4 个严格口径小项（Use again! 只当干扰项、U5 p52 It's green 无题、U3 p33 animal 无练、U5 p55 What colours do you like? 只在讲解脚本里学）。
3. **无行负责的缺口 3 个**（p43 need help、p68 chant、p69 odd/even；EN-T-356 只写了「kp-map 补条目」，没写产品内容）；U1 Listen and do 应答词归 EN-T-335（L370，行在做）；4 个严格小项无行。建议新行 2 条（见第三节）。

关键数字：总数 60；全覆盖 59 / 部分 1 / 缺 0；上次 48 / 12 / 0；可达口径 59/1/0（上次 47/11/2）；严格口径（每词句≥1 练）全 58（上次 45）；清单修正后 63 点：59/1/3；被游戏触及 38（上次 37）；被讲解脚本触及 全 10 / 至少一词 26（上次 9/26）；无行负责缺口 3（+4 小项）。

---

## 一 单元统计表（上次→现在）

### 1.1 知识点覆盖（沿用 60 条清单）

判定同上次（0085）：至少一处学（learn/pep 学页、cards 词卡、explain_manifest 讲解、letters/reading/appendix 数据）加至少两道练（题库题、字母页听首音/读词、Reading time 题、appendix.json 练习题）；该条词句全部在学里出现，且被练到的词句不少于一半才算「全」。

| 单元 | 总数 | 全 | 部分 | 缺 | 上次（全/部分/缺） | 变化（全/部分） | 可达口径（全/部分/缺） | 被游戏触及 | 被讲解脚本触及（全/至少一词） |
|---|---|---|---|---|---|---|---|---|---|
| U1 Making friends | 10 | 9 | 1 | 0 | 8/2/0 | +1 / −1 | 9/1/0 | 7（上次 6） | 2 / 5 |
| U2 Different families | 9 | 9 | 0 | 0 | 9/0/0 | 0 | 9/0/0 | 6 | 1 / 3 |
| U3 Our animal friends | 9 | 9 | 0 | 0 | 8/1/0 | +1 / −1 | 9/0/0 | 6 | 1 / 4 |
| U4 Plants around us | 10 | 10 | 0 | 0 | 7/3/0 | +3 / −3 | 10/0/0 | 7 | 2 / 5 |
| U5 The colourful world | 10 | 10 | 0 | 0 | 9/1/0 | +1 / −1 | 10/0/0 | 7 | 2 / 4 |
| U6 Useful numbers | 8 | 8 | 0 | 0 | 7/1/0 | +1 / −1 | 8/0/0 | 5 | 2 / 5（上次 1/5） |
| Revision 与附录 | 4 | 4 | 0 | 0 | 0/4/0 | +4 / −4 | 4/0/0（上次 0/2/2） | 0 | 0 / 0 |
| **合计** | **60** | **59** | **1** | **0** | **48/12/0** | **+11 / −11** | **59/1/0**（上次 47/11/2） | **38**（上次 37） | **10 / 26**（上次 9/26） |

说明：
- **U5 p57 的判定**：清单词里「yellow + red」写法与产品「yellow 加 red，会变成 orange」不同，脚本字符串匹配会漏；人工核：学页 u5-b 含红 No!、绿 Go!、黄 Be careful!、蓝 Use again! 与 yellow+red=orange，u5-a/u5-d 含 Red and blue make purple.；题库 ch026/ch028/ch029（红绿黄各 1 题）、ch027（yellow+red）、ch017/ch018（混色 purple），记「全」。严格口径下 Use again! 只作干扰项出现，没有以它为答案的题。
- **U1 p5 Listen and do 仍记「部分」**：教材 5 条指令 Wave your hand./Look into my eyes./Point to your ear./Point to your mouth./Wave your arm. 现在学页（含小检查）与题库都有（#5541）；教材配的应答词 Hello!/Hi!/Listen!/Smile!/Bye! 里，Listen!、Smile! 作为应答在学页、题库、卡片里都没有（Hello/Hi/Bye 在别处有）。若不把应答词算知识点，这条就是全，则 60/0/0。
- **Revision 与附录**：「复习与附录」按钮（lesson_list_page.dart → pep_appendix_page.dart，key open-pep-appendix）读 appendix.json：Revision r1–r4（p74–77，含 Nice to meet you too./This is for you./What's this? It's a bear./Is that a tiger? No, it's a lion.，每页 2–4 题）、附录 1 歌曲 6 首各 2 题、附录 2 歌谣 6 首各 2 题、附录 5 六句表达法各 2 题（并且清单里附录 5 的 4 句：I am nice to my friends.、I like the fresh air.、We can plant new trees.、Me too. 现在都在各单元学页与题库里）、附录 6 字母表 26 个字母＋3 道整表顺序题。有 pep_appendix_page_test.dart。
- **字母页与 Reading time**：经「字母与阅读」按钮（pep_extras_page.dart）可达，各 6 页/6 篇，每篇阅读 2 题。
- **敏感性/严格口径**：严格（每词句至少 1 道练，题库+appendix.json）全 58，剩 U1 p5 应答词（Listen!/Smile!）与 U5 p57 的 Use again!（仅干扰项）；以下 4 个小项脚本算「全」但严格有缺：U5 p57 Use again!、U5 p52 It's green（无题）、U3 p33 animal（无练）、U5 p55 What colours do you like?（学只在 explain_manifest，没有学页卡；练 2 题）。
- **被游戏触及**：该条词句过半出现在游戏数据里；U1 比上次多 1，其余同上次。U4–U6 仍没有对话摆演数据。
- **被讲解脚本触及**：explain_manifest 18 课 + U1 的 6 个概念动画配音。全 10 / 至少一词 26（启发式字符串匹配）。

### 1.2 清单修正（昨天清单的错漏）

对照教材文本和 kp-map（63 个单元点）逐点核，沿用清单有 3 处没有单列，实测学练皆缺：

| 位置 | 知识点 | 教材页 | 产品现状 |
|---|---|---|---|
| U4 | The school gardens need help. | p43 | 全仓 0 处「need help」；cards/unit4 只有 The school garden is nice.；need、help 单词有 |
| U6 | Listen and chant：数身体部位与动物腿数 | p68 | learn/cards/题库没有 legs 或该 chant 的任何内容 |
| U6 | odd / even 单双数分组 | p69 | 学页、题库没有；只在 guess_sort U6 游戏数据里 |

清单修正：**60 → 63 条**（U4 10→11、U6 8→10）。修正后统计：**全 59 / 部分 1 / 缺 3**（U4 10/0/1，U6 8/0/2，其余同上表）。另：kp-map 里 U5 p56 的词「stand up」不在教材文本里，应删；「I like pink」是教材 I like red and pink. 的拆写，无碍。

### 1.3 讲解片（单列，不与上表混算）

| 类别 | 现状 | 覆盖 |
|---|---|---|
| explain_manifest（assets/data/pep） | 18 课脚本；3 课（u1-b、u1-c、u3-a）带片段登记，videoPath 全空，scriptPath 指向的 learn/en-u1-*.script.md 仍不存在 | 有脚本无成片；U2–U6 无成片 |
| 概念动画（docs/product/english-u1-concept-anim-001…006、docs/data/…-voice.json） | 仅 U1 的 6 个；002 仍是 Goodbye（教材 p77 才有，属超出） | 有脚本；U2–U6 为零 |
| scripts/assets/film_directions.json | 6 部方向，无脚本无成片；U4 key_points 仍写「植物与高矮：tall、short」 | 不计入覆盖 |

---

## 二 缺口清单（带负责 WBS 行）

WBS 行号 = docs/planning/wbs-english.md 的文件行号。行状态只用来找行，是否做完以实测为准。

| # | 单元/页 | 知识点 | 缺什么（实测） | 负责行 |
|---|---|---|---|---|
| 1 | U1 p5 | Listen and do 的应答词 Listen!、Smile!（5 条指令已全） | 学、练（仅这两个应答词） | EN-T-335 L370 「U1 ear/eye/mouth/hand/arm 与 Listen and do」，**行在做**（#5541 补了指令，应答词没补；行文字覆盖到「Listen and do」） |
| 2 | U4 p43（清单修正新增） | The school gardens need help. | 学、练 | **无行**（EN-T-331 L366 写的是 need、help 单词与 How can we help?，没写这句；EN-T-350 L382 只写 fresh air/plant new trees/school/new） |
| 3 | U6 p68（清单修正新增） | Listen and chant：数身体部位与动物腿数 | 学、练 | **无行**（EN-T-339 L374 只写 U6 p65 chant；EN-T-356 L388 只写「kp-map 补 U6 p68 chant 条目」，不是补产品内容） |
| 4 | U6 p69（清单修正新增） | odd / even 单双数分组 | 学、练（只在游戏里） | **无行**（同上，EN-T-356 只补 kp-map 条目） |
| 5 | U5 p57（严格小项） | Use again!（蓝色含义） | 练（只当干扰项，无以它为答案的题） | EN-T-335 L370 写了 U5 混色，没有点名「Use again!」；**无行** |
| 6 | U5 p52（严格小项） | It's green. | 练 | **无行**（EN-T-333 L368 已完成） |
| 7 | U3 p33（严格小项） | animal | 练 | **无行** |
| 8 | U5 p55（严格小项） | What colours do you like?（学只在 explain_manifest） | 学（学页/词卡） | **无行**（EN-T-335 L370 写了「U5 混色与 draw/some」，此句没点名） |

说明：沿用清单 60 条里，部分只有 #1。#2–#4 是清单修正新增点；#5–#8 是严格口径小项（脚本数「全」）。

---

## 三 无行负责缺口与建议新行

无行：#2、#3、#4（清单修正的 3 条缺），以及 #5–#8 4 个严格小项。建议新行 2 条（各配 1 条审核行）：

1. **U4 p43 与 U6 p68–69 补点（清单修正）**：U4 p43 The school gardens need help.（learn/pep/unit4.json 学页、cards/unit4.json、explain_manifest u4 对应课，question_bank/unit4_* 至少 2 题）；U6 p68 Listen and chant（数身体部位与动物腿数，只写知识点：数词配 legs/eyes/toes 之类，不抄歌词）与 p69 odd/even 单双数分组（learn/pep/unit6.json 学页卡、cards/unit6.json、question_bank/unit6_* 各至少 2 题；guess_sort U6 已有的数据作游戏，不算练）。同步 kp-map 条目与 explain_manifest。
2. **严格口径小项补练 + kp-map 校对**：U5 p57 Use again!（作答案的 1 题）、U5 p52 It's green. 1 题、U3 p33 animal 1 题、U5 p55 What colours do you like? 的学页/词卡（learn/pep/unit5.json、cards/unit5.json）；kp-map 删非教材词 stand up，补 p43 need help、p68、p69 的 terms。可与建议 1 同一 PR。

另：EN-T-335（L370）还差 U1 p5 应答词 Listen!/Smile!；它的行文字里「各单元 Start to read」「附录 1 歌曲」「Revision」「附录 6」实测都已兑现，建议在收口时回写状态。

### 上次建议新行（EN-T-350～359）完成情况（逐条查产品）

| 行 | 宣称补的内容 | 实测 |
|---|---|---|
| EN-T-350 L382（PR #5494） | U3 Miss White、U4 fresh air/plant new trees（+school/new 练）、U6 Me too | **属实**：每点学页 1 屏、卡 1 张、题 2 道（school 题 1 道，new 2 道） |
| EN-T-352 L384（#5481、#5515） | appendix.json 接入「复习与附录」；Revision p74/p76 句子；附录 6 整表 ≥2 题 | **属实**：按钮在单元页，5 个分区；revision 四页含 4 个新句；附录 6 有 3 题；有 widget 测试 |
| EN-T-354 L386（#5472） | U5 p55–56 句子/draw/some、U1 My name is、身体部位、U2 grandmother、U3 bird 各补题 | **属实**：What colours do you like? 2 题、I like red and pink. 1 题、draw 2、some 2、My name is 2、身体部位 6、grandmother 1、bird 1 |
| EN-T-356 L388（#5474） | 校验测试收紧、kp-map 重算、补 4 条条目 | **部分兑现**：pep_lesson_kp_map_test 改为「每个词全有学、整点≥2 练」，kp-map 重算为 63 点（52 covered / 11 gap）；但 kp-map 里 11 个 gap 里有些是词的写法问题（Point to your mouth 被学页写成「ear/mouth」、stand up 不在教材），不等于产品缺；gap 不会被测试拦（登记即可） |
| EN-T-358 L390（#5473…#5561，**行在做**） | 超出内容二次清理 | **部分兑现**，见第四节 |
| EN-T-335 L370（行在做） | 补漏总行 | 附录 1 歌曲、Revision、附录 6、U1 p9、U4 p45、U5 p57 都已兑现；U1 应答词未补 |

---

## 四 超出项复核（上次列的残留逐条）

| # | 上次的残留 | 现状 | 依据 |
|---|---|---|---|
| 1 | 题库非教材人名 Amy 43、Tom 18、Ben 14、Mia 4、Lily 1、灯灯 1 | **已清理**（题库全部 0；现为 Sarah 47、Mike 20、Chen Jie 7、Sam 5 等教材角色）。残留：isn't 1 处；reading_time.json 自编人名 Mia 3 处；appendix.json 例句 My name is Amy. 1 处；learn/pep/unit1–6.json 学页旁白里「灯灯」27 处（学习向导角色，非教材人物）；story_open_u4/u6 里灯灯 3 处 | grep question_bank、learn、story_open |
| 2 | 音频 i-see-*×9、it-s-short、stand-up、i-m-lily/tom、i-m-dengdeng | **大部分已清理**：i-see-*、it-s-short、stand-up、i-m-dengdeng、i-m-lily 已无；残留 amy、ben、tom、hi-i-m-amy、i-m-amy、i-m-amy-too、hi-what-s-amy、hi-you-re-amy 等 Amy/Tom/Ben 人名音频，bye-grandma、bye-panda、bye-too、goodbye，look-at-the-flower/grass/orange/tree，it-s-an-fish、hello-brother 等；是否仍被引用未核 | assets/audio 目录 |
| 3 | art/pep/words 12 张非教材词图 | **部分清理**：缺教材词的图片 11 张（buy、face、foot、hair、her、moon、mouse、nose、star、tomorrow、want；比上次少 subject），另 goodbye.svg | assets/art/pep/words 与教材文本比对 |
| 4 | 概念动画 002 的 Goodbye | **仍在**（docs/data/english-u1-concept-anim-002-voice.json 标题「告别」，Goodbye! 配音） | 文件 |
| 5 | film_directions U4 的 tall/short | **仍在**（scripts/assets/film_directions.json 「植物与高矮：tall、short（本单元词表）」） | grep |
| 6 | cards/unit3 g-an 与 explain u3-b 的 a/an 规则 | **仍在**（cards/unit3.json id g-an、point「a 与 an」；explain_manifest u3-b 标题「a 与 an」；教材只在 It's an elephant. 里用，不讲规则） | grep |
| 7 | cards/unit3「I see a panda at the zoo.」 | **已清理**（该例句 0 处） | grep |
| 8 | 数据 validation: not_checked | **部分清理**：data/pep/unit1–6.json 全 passed；index.json（6 处）、cards/unit1–6.json（各 1 处）、listen_place.json、shop_stall.json 仍 not_checked | grep |
| 9 | 原创故事开场 story_open | **仍在**（原创角色故事，是否保留待总监定；本次未逐条核行数） | story_open_u*.json |

小结：9 项里已清理 2（1、7）、大部分清理 1（2）、部分清理 2（3、8）、仍在 4（4、5、6、9）。EN-T-358（L390）行在做，其行文字还写着第 4、5、6 项，EN-T-359 审核行未开始。

另：letters.json 例词 ray、web，reading_time.json 的 her、pear、story、today，appendix.json 附录 2 例词 ink、jam、umbrella、window、yo-yo 不在教材文本里（自编例词，轻微，不计入上面各项）。

---

## 五 未核与口径说明

1. **清单粒度**：沿用上次 60 条（U1 10、U2 9、U3 9、U4 10、U5 10、U6 8、Revision 与附录 4）。清单修正只加 3 条（第 1.2 节），统计表同时给沿用清单数字。上次没有逐条编号，本次按单元合计对比，逐条无法对应。
2. **启发式匹配**：词/句型关键词（含复数）字符串匹配，命中不等于讲得对；词卡例句里顺带出现的词算「学」；未核答案正确性、音频内容、插画、游戏界面。脚本复用 /tmp/audit4/w_en（final.py 等），本次的汇总脚本为 /tmp/audit5/en_final.py、/tmp/audit5/en_kp.py。U5 p57 的一条是人工核，脚本口径会判部分。
3. **kp-map 不可全信**：docs/data/english-pep-g3a-lesson-kp-map.json 现 63 个单元点（上次 59）+7 个 backMatter 登记；自带状态 52 covered / 11 gap / 7 registered。11 个 gap 里：Point to your mouth（学页写成 ear/mouth 合写）、stand up（教材没有）、grandma 那条的词 me、Is that your、It's green 等是匹配写法问题，产品里其实有；真缺的是 p43 need help、p68、p69、Listen!/Smile! 应答词。抽查 kp-map 与教材文本：U1 p4、p5、p7、p9，U2 p16–17、p19、p21，U3 p28、p31、p33，U4 p40、p43、p45，U5 p52、p55、p56、p57，U6 p64、p67–69 共 20 条；63 点的 terms 逐词对教材文本，只有 stand up、I like pink 以及 6 个 Project 名的中文称呼（思维导图、家庭树、图画书、纸花园、翻翻书、生日卡）找不到原文。
4. **界面可达性**读代码得出（lesson_list_page.dart 的 open-pep-extras 与 open-pep-appendix 两个按钮，以及对应页与测试），没有运行 app。
5. **练的口径**：题库题、letters/reading 的题、appendix.json 的练习；学页小检查不计（单列敏感性时才计）。Project/Self-check 的题多是元题（先做什么），按 0085 数字算「练」，对知识点本身练习价值有限。
6. **页码**沿用「课本页 = PDF 页 − 5」；对照 /tmp/tb/english.txt 文本，没有逐页重看 PDF 图像。附录 3/4 词表未单列。
7. **进行中 PR**：gh 的 GraphQL 不可用，没有查 GitHub 开放 PR；只算已合并。EN-T-335、EN-T-358 的在途 PR 未核，缺口照列。
8. 讲解片只算已合并的 explain_manifest 与 U1 概念动画配音；film_directions 是方向文件，不计。
9. 音频与图片资源的「非教材」判断是文件名与教材文本的字符串比对（撇号、连字符会造成假阳性，已人工剔除明显项），是否被界面引用未核。listen_place 大厅入口是否仍显示未核。
10. 未新增学生个人信息采集，无需法务复核事项。

**可保存为记忆的信息（来自本次读取，供主会话参考）**：英语「复习与附录」按钮已在 lesson_list_page.dart（open-pep-appendix）接入 appendix.json；kp-map 校验测试 pep_lesson_kp_map_test.dart 现为「每个词有学、整点≥2 练」；英语统计脚本在 /tmp/audit4/w_en 与 /tmp/audit5/en_final.py。
