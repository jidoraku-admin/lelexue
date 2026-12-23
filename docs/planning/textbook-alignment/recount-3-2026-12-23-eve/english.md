# 英语（人教版 PEP·三年级上册）知识点覆盖第三次统计（最新 main，只读；2026-12-23 晚，main 头 b1171d746 / #5462）

# 摘要

1. **总数/全覆盖/部分/缺（上次→现在）**：沿用 60 条清单，按 0085 口径（数据层，与上次一致，字母页/阅读/附录数据也算）：**全覆盖 24→48、部分 22→12、缺 14→0**。如果只算「学生在 app 里实际点得到」：**18→47 全、16→11 部分、26→2 缺**（字母页与 Reading time 已由 EN-T-341 接进「字母与阅读」按钮；缺的 2 条是 Revision 与附录 1–2，数据在仓库但 lib 没有读取）。为把上次漏掉的 3 个标题级句子（U1 p9 I am nice to my friends、U4 p40 I like the fresh air、U4 p43 We can plant new trees）补进判定，本次比上次多加了 3 个关键词；不加这 3 个词则是 51/9/0，两个数字都列在下面。
2. **最大缺口**：已从「整单元/整板块缺」变成「单句补点」。12 条部分里，**Revision + 附录（4 条）数据有、界面无入口**，其余 8 条是单句：U1 p5 Listen and do 其余指令、U1 p9 I am nice to my friends、U3 p31 Miss White、U4 p40 fresh air、U4 p43 plant new trees、U4 p45 Plants can give us many things、U5 p57 混色练习、U6 p64 Me too。另外严格口径（每个词句至少 1 道练）下还有 3 个「全」其实有词句无练（U5 p55–56 What colours do you like?/I like red and pink./draw/some；U2 grandmother；U3 bird）。
3. **无行负责的缺口 5 个**（行文字没写到）：U3 Miss White、U4 fresh air、U4 plant new trees（+school/new 的练）、U6 Me too，以及横向的「Revision/附录 1–2/5/6 数据接入界面」；另有 2 个严格口径小项（grandmother、bird 的练）。其余缺口都落在仍在做的 EN-T-335（L370）行文字里。建议新行 5 条见第三节。

关键数字：总数 60；全覆盖 48 / 部分 12 / 缺 0；上次 24 / 22 / 14；app 实际可达口径 47 / 11 / 2（上次 18 / 16 / 26）；严格口径（每词句≥1 练）全覆盖 45（数据层）/ 43（可达）；无行负责缺口 5（+2 小项）。

---

## 一 单元统计表（上次→现在）

### 1.1 知识点覆盖（网站内容：学页卡、讲解脚本、词卡、题库、阅读/字母/附录数据）

判定（0085，同上次）：至少一处「学」（learn/pep 学页、cards 词卡、explain_manifest 讲解）且至少两道「练」（题库题；字母页听首音/读词、Reading time 题、appendix.json 练习题也算）；该条所列词句**全部**在学里出现，且被练到的词句不少于一半，才算「全」。数据层口径把 appendix.json 的练习算进「练」（与上次把 letters.json/reading_time.json 算进来一致）。

| 单元 | 总数 | 全 | 部分 | 缺 | 上次（全/部分/缺） | 变化（全/缺） | 可达口径（全/部分/缺） | 被游戏触及 | 被讲解脚本触及（全/至少一词） |
|---|---|---|---|---|---|---|---|---|---|
| U1 Making friends | 10 | 8 | 2 | 0 | 3/4/3 | +5 / −3 | 7/3/0 | 6 | 2 / 5 |
| U2 Different families | 9 | 9 | 0 | 0 | 5/3/1 | +4 / −1 | 9/0/0 | 6 | 1 / 3 |
| U3 Our animal friends | 9 | 8 | 1 | 0 | 3/5/1 | +5 / −1 | 8/1/0 | 6 | 1 / 4 |
| U4 Plants around us | 10 | 7 | 3 | 0 | 6/3/1 | +1 / −1 | 7/3/0 | 7 | 2 / 5 |
| U5 The colourful world | 10 | 9 | 1 | 0 | 2/3/5 | +7 / −5 | 9/1/0 | 7 | 2 / 4 |
| U6 Useful numbers | 8 | 7 | 1 | 0 | 5/2/1 | +2 / −1 | 7/1/0 | 5 | 1 / 5 |
| Revision 与附录 | 4 | 0 | 4 | 0 | 0/2/2 | 0 / −2 | 0/2/2 | 0 | 0 / 0 |
| **合计** | **60** | **48** | **12** | **0** | **24/22/14** | **+24 / −14** | **47/11/2** | **37** | **9 / 26** |

说明：
- **清单**：沿用上次的 60 条（U1 10、U2 9、U3 9、U4 10、U5 10、U6 8、Rev 与附录 4），条数不变，**没有清单修正**。为让「标题里写了、关键词里漏了」的句子进入判定，把 3 个词句补进关键词（U1 p9 nice to my friends、U4 p40 fresh air、U4 p43 plant new trees），因此 U1/U4 比不加时各少 1–2 个「全」。**不加这 3 个词的数字：全 51、部分 9、缺 0**（U1 9/1，U4 9/1）。上次表里「变化」列与本次一致口径，只受这 3 词影响。
- **可达口径**：lib 里读取数据的只有 learn/pep/unit1–6.json、cards、explain_manifest、题库，以及 lesson_list_page.dart 的「字母与阅读」按钮 → pep_extras_page.dart（读 letters.json、reading_time.json）。appendix.json（Revision r1–r4、附录 2 歌谣、附录 5 表达法、附录 6 字母表）只有测试 learn_pep_appendix_data_test.dart 读，**lib 无引用**（git log -S 也查不到），所以 Revision/附录 1–2 记「缺」、附录 5、6 记「部分」。可达口径下 U1 p5 身体部位也降为「部分」（单元题库里没有 ear/eye/mouth/hand 的题，只在 Revision r1 里有 2 题和学页 3 个小检查）。
- **敏感性（把学页里的「小检查」也当练习项）**：全 48 / 部分 10 / 缺 2。小检查把 U1 p5 身体部位拉回「全」；其余不变。
- **严格口径（每个词句至少 1 道练，题库 + 小检查 + appendix.json）**：数据层全 45；可达 43。扣掉的是 U1 p4 My name is（可达口径下没练；数据层靠附录 5 e1）、U2 p16–17 grandmother、U3 p28 bird、U5 p55–56 的 What colours do you like? / I like red and pink. / draw / some。
- **被游戏触及**：该条词句过半出现在游戏数据里（大厅游戏：吃单元词表的 7 个、吃句型的 2 个、有独立数据的 6 个——消除配对 6 单元、拼修复 6 单元、对话摆演 U1–U3、分拣篮 U4/U6、摆摊 U6；listen_place 已清空）。上次 26 → 现在 37 条（摆摊 U6 重建、U4 分拣篮）。有独立数据的游戏触及 27 条。U4–U6 仍没有对话摆演数据。
- **被讲解脚本触及**：explain_manifest 18 课讲解 + U1 的 6 个概念动画配音。全 9（上次 8）/ 至少一词 26（上次 24）。**不含**无脚本的 film_directions。
- 这一节所有匹配是启发式的字符串匹配（含复数），命中不等于讲解质量合格；音频、插画、游戏界面实际表现未运行、未听、未看。

### 1.2 讲解片（单列，不与上表混算）

只算已合并、有脚本或成片的：

| 类别 | 现状 | 覆盖 |
|---|---|---|
| 讲解脚本 explain_manifest（assets/data/pep） | 18 课，每课「是什么/为什么/演示」脚本；3 课（u1-b、u1-c、u3-a）带片段登记，videoPath 全空，scriptPath 指向的 learn/en-u1-*.script.md 仓库里仍不存在；u1-d、u1-e、u2-d、u3-d、u4-d、u5-d、u6-d（Letters 之外的 Project/Self-check 课）没有讲解 | 有脚本无成片；U2–U6 无成片 |
| 概念动画（docs/product/english-u1-concept-anim-001…006.md、docs/data/…-voice.json、art/concept/001–006） | 仅 U1 的 6 个，002 讲 Goodbye（教材 p77 才有，属超出） | 有脚本和页面；U2–U6 为零 |
| 单元故事片 scripts/assets/film_directions.json | 6 部**方向**，key_points 已对齐教材（U1 现含身体部位、We can share、Oh no!；U3 含 Come in/I like your dog；U5 含混色；seed/leaf/I see 已删）；无脚本无成片 | 不计入覆盖 |

对照 docs/planning/explainer-coverage-u1.md 的 U1 英语计划与已合并脚本，未变：My name is …、身体部位 + Wave your hand 等指令、We can share./Thank you/Oh no!/It's OK.、Start to read（say、I say "Hi!"）、Big Question 在已合并讲解脚本和概念动画里都**没有**；Hello/Hi、I'm …、Nice to meet you (too)、What's your name?、smile/listen/help/share 有。film_directions U4 key_points 仍写「植物与高矮：tall、short」（教材 U4 无此内容，属超出，见第四节）。

---

## 二 缺口清单（带负责 WBS 行）

WBS 行号 = docs/planning/wbs-english.md 文件行号。**现在唯一在做的行**：EN-T-335（L370，「进行中」，最近 PR #5460 Revision、#5462 U5 p57）。其余开发行 EN-T-327/329/331/333/337/339/341/343/345/347/348 状态均「已完成」，审核行 EN-T-338/340/342/344/346/349 「已完成」。行状态只用来找行；是否做完以实测为准。

「缺什么」：学 = 没有学页/词卡/讲解；练 = 题库/练习项不足；两者 = 都缺。「行在做」= 对应行文字覆盖到该缺口且该行仍在做（EN-T-335）。

### 2.1 统计表里的 12 条「部分」（数据层）

| # | 单元/页 | 知识点 | 缺什么（实测） | 负责行 |
|---|---|---|---|---|
| 1 | U1 p5 | Listen and do：Look into my eyes. / Point to your ear. / Point to your mouth. / Wave your arm.（产品只有 Wave your hand. 一条；应答 Hi!/Listen!/Smile! 只有 Bye 出现） | 学、练（其余 4 条指令） | EN-T-335 L370 「U1 ear/eye/mouth/hand/arm 与 Listen and do」**行在做** |
| 2 | U1 p9 | Start to read：I am nice to my friends.（say、friend、good 有）。产品全仓没有这句 | 学、练 | EN-T-335 L370「say/friend/good/can」「各单元 Start to read」**行在做**（句子没点名） |
| 3 | U3 p31 | Miss White（Let's go to the zoo!、What's that?、red panda、cute 都已有；人物称呼 Miss White 学与练都无，仅词 Miss） | 学、练 | **无行**（EN-T-335 U3 行文列了 zoo 等，没写 Miss White；EN-T-337 只写 p28/p29） |
| 4 | U4 p40 | I like the fresh air.（Do you like the farm? 数据里有；fresh air 学页、卡、题全无） | 学、练 | **无行**（EN-T-331 L366 只写 farm、air 单词，已完成） |
| 5 | U4 p43 | We can plant new trees.（cards 里只有 We can plant a tree.）；school、new 无练 | 学（整句）、练（整句、school、new） | **无行**（EN-T-331 L366 只列 plant 单词，已完成） |
| 6 | U4 p45 | Start to read：Plants can give us many things.（词 give 有；整句无；us、them 无练） | 学（整句）、练（us、them 与整句） | EN-T-335 L370「各单元 Start to read」**行在做**；EN-T-331 L366 只写 give 单词 |
| 7 | U5 p57 | Start to read：颜色含义已有（红 No!、绿 Go!、黄 Be careful! 各 1 题；蓝 Use again! 无题）；混色 yellow + red = orange、blue + red = purple 学页只讲 yellow+red，**没有混色题**（题库只有 Red and blue make purple. 的 p52 两题） | 练（混色 2 题、蓝 Use again!）；学（blue+red） | EN-T-335 L370「U5 混色与 draw/some…」**行在做**（#5462 刚补学） |
| 8 | U6 p64 | Me too.（How old are you? I'm five years old. old、year 都有；Me too. 学页、卡、题都没有，只在 ruin_puzzle 与 U2 一道题里字面出现） | 学、练 | **无行**（EN-T-331 L366 只写 How old are you? 整句，EN-T-335 无 Me too） |
| 9 | Rev p74–77 | Revision Being a good guest：appendix.json 的 r1–r4 各 2 题已有（身体部位、数量/颜色/怎么帮忙、礼貌表达、Knock Knock 流程）。缺 p74 Nice to meet you too. / This is for you.、p76 Read and talk：What's this? It's a bear. / Is that a tiger? No, it's a lion.、chant 里的 share/listen；**界面无入口** | 内容：学、练（4 句）；界面：入口 | 内容 EN-T-335 L370「Revision Being a good guest（p74–77）」**行在做**；界面接入：**无行** |
| 10 | 附录 p78–82 | 附录 1 歌曲（6 首，p78–79）：产品无；附录 2 语音歌谣（p80–82）：appendix.json 6 条各 2 题已有；界面无入口 | 附录 1：学、练；附录 2：界面 | 附录 1：EN-T-335 L370「附录 1 歌曲」**行在做**（尚无 PR）；附录 2 界面：**无行** |
| 11 | 附录 p89–90 | 附录 5 常用表达法：appendix.json 只收 6 句（My name is、Nice to meet you、Do you have a pet?、Do you like ___?、How old are you?、How many ___?）各 2 题；其余约 40 句散在各单元；整个产品里没有的只剩 4 句：I am nice to my friends.、I like the fresh air.、We can plant new trees.、Me too.（即 #2、#4、#5、#8）；界面无整页入口 | 学、练（4 句）；界面：入口 | 4 句分别归 #2、#4、#5、#8 的行；界面接入：**无行** |
| 12 | 附录 p91 | 附录 6 字母表：appendix.json 26 个字母大小写 + 例词（无题）；字母页（界面可达）逐单元出现 A–Z 并有听首音题，但无整表顺序学/练 | 练（整表 ≥2 题）；界面：入口 | EN-T-335 L370「附录 6 字母表」**行在做**（数据 #5453 已合并，题未补）；界面接入：**无行** |

### 2.2 可达口径下才多出来的缺口，和「全」里有词句无练的小项

| # | 单元/页 | 知识点 | 缺什么 | 负责行 |
|---|---|---|---|---|
| 13 | U1 p5（可达口径） | 身体部位 ear、eye、mouth、hand、arm：单元题库里没有对应题（只有 U1 p10–11 导图题里的 arm 干扰项）；仅学页 3 个小检查，Revision r1 里有 2 题但无入口 | 练（单元题库 ≥2 题） | EN-T-335 L370 「U1 ear/eye/mouth/hand/arm」**行在做**（学已做、练缺） |
| 14 | U5 p55–56（计为全） | What colours do you like? / I like red and pink. / draw / some：学页有，**题库与小检查里没有这几个词句的题**（颜色词本身练习充分） | 练 | EN-T-333 L368（写了该问句，已完成）+ EN-T-335 L370（「draw/some」）**行在做** |
| 15 | U1 p4（可达口径，计为全） | My name is ___：学有，可达口径下无练（数据层靠附录 5 e1 的 2 题） | 练 | EN-T-335 L370 写了「My name is ___」 **行在做** |
| 16 | U2 p16–17（计为全） | grandmother（全称）：学有（卡），题库无 | 练（小项） | **无行** |
| 17 | U3 p28（计为全） | bird：学有，题库无（Sing like a bird 在学页） | 练（小项） | **无行** |
| 18 | U4 p43（并入 #5） | school、new 无练 | 练 | 同 #5 **无行** |

### 2.3 清单之外、未计入 60 条的残留（不影响上面数字）

- U6 p69 odd/even 分组：只在 guess_sort U6 游戏里，学页/题库无；U6 p68 Listen and chant（数身体部位、动物腿数）无。
- U6 p67 Great! Let's go to the shop!、p69 It's seven o'clock. Hurry!、Oh, one more cut for the dog. 等单句未单列，产品里没有（o'clock、cut、eat、cake 单词有）。
- U3 p28 Do a survey 类活动未核到。
- 各单元 chant（U1 p8、U2 p17、U4 p41、U5 p53、U6 p65）的涉及句型/词：现在都有学页屏（U1 Am I a good friend?、U2 How do you do?/How are you?、U4 Do you like grapes?、U5 What colour is it?+duck/bear/sea、U6 How old are you?），上次「全册无 chant」已补，EN-T-339 的内容**实测属实**。

---

## 三 无行负责缺口与建议新行

无行（行文字没覆盖）：#3 Miss White、#4 fresh air、#5 plant new trees（+school/new 练）、#8 Me too、横向「appendix.json 数据接入界面」，另有 #16/#17 两个严格口径小项。建议新行（5 条，各配 1 条审核行）：

1. **U3/U4/U6 单句补点**（#3、#4、#5、#8，并带 school/new 的练）：U3 p31 Miss White（learn/pep/unit3.json u3-b 学页、cards/unit3.json 补人物称呼；question_bank/unit3_* 至少 2 题）；U4 p40 I like the fresh air.、p43 We can plant new trees.（learn/pep/unit4.json、cards/unit4.json、explain_manifest u4 对应讲解；question_bank/unit4_* 各句至少 2 题，补 school、new 练）；U6 p64 Me too.（learn/pep/unit6.json u6-a、cards/unit6.json、question_bank/unit6_* ≥2 题）。同步 explain_manifest 与 kp-map 对应点。若 EN-T-335 已排 U1 p9、U4 p45 就不重复。
2. **Revision 与附录数据接入界面**（#9–#12 的界面部分）：把 assets/learn/pep/appendix.json 的 revision r1–r4、appendix2、appendix5、appendix6 接进 lib（新页「复习与附录」，入口放在 lesson_list_page.dart 单元列表之后或单元地图），读 appendix.json 的 practice 当练习项；widget 测试覆盖「从入口能学到 Revision 4 页、6 首歌谣、6 句表达法、26 个字母」。附录 6 同时补整表顺序的 ≥2 题；Revision 补 p74 Nice to meet you too./This is for you.、p76 What's this? It's a bear./Is that a tiger? No, it's a lion. 两组句子的学与题（可与 EN-T-335 并行，文件不同）。
3. **句子级练习补强（严格口径）**：U5 p55–56 What colours do you like?/I like red and pink./draw/some 各至少 1 题（question_bank/unit5_*）；U1 My name is 题（unit1_*）与身体部位 ear/eye/mouth/hand 至少 2 题（unit1_*）；U2 grandmother、U3 bird 各 1 题（unit2_*、unit3_*）。与 EN-T-335 有交叉的只是 U1/U5 两处，可合并认领。
4. **知识点校验测试收紧**：apps/english/test/pep_lesson_kp_map_test.dart 与 apps/english/tool/gen_kp_map.py 里 covered 的判定是「terms 里任意一词有学且任意一词有练」（`terms.any`），所以 Me too、Miss White、身体部位等被记为 covered；改为「每个词句各至少 1 处学、整点至少 2 道练」，并重算 docs/data/english-pep-g3a-lesson-kp-map.json 的 status（letters 6 页、Reading time 6 篇现在也该改 covered/registered）；kp-map 补 U1 p5 Listen and do 的 4 条指令、U5 p56 Listen and do、U6 p68 chant、U6 p69 odd/even。
5. **超出内容残留二次清理**（见第四节仍在项）：题面非教材人名（Amy 43、Tom 18、Ben 14、Mia 4、Lily 1、灯灯 1 处，改教材角色 Mike/Sarah/Chen Jie/Wu Binbin/Zip/Zoom 等）、audio 里 i-see-*×9、it-s-short、stand-up、i-m-lily/tom/amy/dengdeng 等、art/pep/words 里 12 张非教材词图、概念动画 002 的 Goodbye、film_directions U4 的 tall/short、cards/unit3 g-an 与 explain u3-b 的 a/an 规则、cards/unit3「I see a panda at the zoo.」例句。

另外建议：EN-T-335 行状态列（「进行中（PR …#5460；本 PR：U5 …）」）等 #1、#2、#6、#7、#9、#10、#12 做完后再回写；EN-T-329/331/333 已标「已完成」，但上述超出残留与 #4、#5、#8 说明它们的验收没有逐课核到句子级。

---

## 四 超出项复核（上次第四节 16 项逐条）

| # | 上次的超出项 | 现状 | 依据 |
|---|---|---|---|
| 1 | U4 整单元错位（seed/leaf/short/tall/颜色、Look at the ___） | **部分清理**：data/learn/cards/题库/explain/游戏里 seed、leaf、short、Look at the 全无；上次那道「Look at the apple.」干扰项也没了。残留：音频 it-s-short、look-at-the-flower/grass/orange/tree、i-like-the-flower/tree/purple 等句子音频；film_directions U4 key_points 仍写「植物与高矮：tall、short（本单元词表）」（教材 U4 无此内容） | grep assets；film_directions.json L78 |
| 2 | 摆摊找零 shop_stall U1–U3 36 项 | **已清理**：U1–U3 数据为空，U6 按 p67–68 重建（How many ___? 答数字；顾客名用 Amy/Ben/Tom/Lily，属第 10 项） | shop_stall.json |
| 3 | 听音摆放 listen_place U1–U3（Put the ___ on the desk） | **已清理**：units 为空，note 写明待按教材重建。大厅入口是否仍显示未核 | listen_place.json |
| 4 | 分拣篮 guess_sort 超出（U1 a/an、U2 only child、U3 ant/owl、U4 a/an、U5 暖冷色） | **已清理**：现仅 U4（水果篮/植物需要篮）与 U6（单双数篮，教材 p69） | guess_sort.json |
| 5 | U6 句型 I see ___ | **部分清理**：U6 学、练、讲解、游戏、film_directions 都无 I see；残留音频 i-see-two…ten 9 个、cards/unit3 例句「I see a panda at the zoo.」、reading_time U3/U5 两篇短阅读用 I see（教材 U4 p38 有 I see an apple，轻微） | grep assets |
| 6 | Goodbye 放在 U1 | **部分清理**：unit1.json、cards、题库（含 U2/U3 两处对话）、游戏、story_open、growth 里都已无 Goodbye；Revision p77 属教材（appendix.json）。残留：概念动画 002（docs/data/english-u1-concept-anim-002-voice.json 与 docs/product 002）仍整集讲 Goodbye、audio goodbye.wav、bye-grandma、bye-panda | grep |
| 7 | 对话摆演 U2 的 bag/pen/brother's、Who is this?；U3 的 Do you like cats?、elephant toy | **已清理**：dialogue_play.json 里 bag、pen、Who is this、Do you like cats、toy 全无。残留非教材人名 Amy（10 处）、Tom（9 处） | dialogue_play.json |
| 8 | U2 题库 cd001（Who is he?）、cd005（Do you have a brother?） | **已清理**：cd001 现为 This is my ___. / Nice to meet you.，cd005 现为 I have ___ aunt. | unit2_complete_dialogue.json |
| 9 | 概念动画只覆盖 U1，且 002 Goodbye 不属 U1；001 旧背景 | **仍在**：6 个仍全在 U1，002 仍是 Goodbye；001 美术未核是否换过 | docs/data、art/concept |
| 10 | 题面非教材人名与词（Amy、Ben、Tom、Lily、Sam、灯灯；pencil、ball、Good night、isn't） | **部分清理**：pencil、ball、Good night 已 0；仍在：Amy 43、Tom 18、Ben 14、Mia 4、Lily 1、灯灯 1、isn't 1（Sam 5 处教材里有，不算）；另有 fine 4、teacher 2、eraser 1 处英文词在教材文本里找不到（启发式，待核） | 全题库 token 比对 |
| 11 | 旧精通版素材：58 张非教材词图、21 个非教材词音频、concept/001 背景 | **部分清理**：art/pep/words 里非教材词图从约 60 降到 12（buy、face、foot、hair、her、moon、mouse、nose、star、subject、tomorrow、want；启发式）；单词级音频只剩 amy/ben/tom 3 个，句子级非教材音频约 25 个（i-see-*×9、人名句 10 个、it-s-short、stand-up、fine-thank-you、i-m-fine、no-it-is-not、no-it-s-not）；是否仍被引用未核 | assets/art、audio 目录 |
| 12 | a/an 规则讲解 | **仍在（轻微）**：cards/unit3 g-an（动物名元音开头用 an）、explain u3-b「a 与 an」；教材 p32 有 It's an elephant. 但不讲规则。guess_sort a/an 篮已删 | cards/unit3.json；explain_manifest |
| 13 | 原创故事开场 story_open_u1–u6 | **部分清理**：「Look at the rabbit!」已无；原创角色故事仍在（U1 约 200 行、U2–U6 各 30 行），是否保留仍待总监定 | story_open_u*.json |
| 14 | U2 explain u2-a 写 mom、u2-b 句型与教材不一致 | **已清理**（mom 0 处；cards 也 0 处） | grep |
| 15 | Unit 3 名称 Animals | **已清理**（数据）：index.json 为 Our animal friends；各课名 WBS 称已改板块名。旧精通版单元名文档（plan-english-g3a.md 等）本次只抽查 docs/product/english.md，未发现 Animals，其余文档未逐个核 | index.json |
| 16 | 单元数据 validation: not_checked | **部分清理**：data/pep/unit1–6.json 已 passed；index.json 里 6 个单元、cards/unit*.json、listen_place/shop_stall 仍 not_checked | grep validation |

小结：16 项里 **已清理 7**（2、3、4、7、8、14、15）、**部分清理 7**（1、5、6、10、11、13、16）、**仍在 2**（9、12）。上次是 2/4/10。

另：letters.json 自编例词 ray、web，reading_time.json 的 Mia、her、pear、story、today，appendix.json 附录 2 例词 ink、jam、umbrella、window、yo-yo 不在教材文本里（自编例词/人名，轻微，不计入上面各项）。

---

## 五 未核与口径说明

1. **清单粒度**：60 条沿用上次；上次没有逐条编号，本次按上次第四节要点重建（单元条数完全一致），所以只能比单元合计，逐条无法对「上次」。
2. **关键词是启发式的**：按词/句型关键词（含复数）在三类语料里做字符串匹配。命中不等于讲得对；词卡例句里顺带出现的词会算「学」（会略高估）；未核答案正确性、音频内容、插画、游戏界面。
3. **kp-map 不可信，且条目不全**：docs/data/english-pep-g3a-lesson-kp-map.json 共 59 点（U1 10、U2 9、U3 9、U4 10、U5 10、U6 8 + 7 个 backMatter 只登记名称无逐点），自带状态 45 covered / 14 gap。判定函数是 `terms.any`（任一词有学、任一词有练），所以下列点被标 covered，实测有缺：U1 Listen and do（terms 只写应答 Listen!/Smile!/Bye，没有 Wave your hand 等 5 条指令）、U1 身体部位（练只有导图题里的 arm）、U1 My name is（练无）、U3 Miss White（学无）、U5 p57（混色练无）、U6 Me too（学练全无）、U4 p43（school/new 练无）。「gap」里的字母 6 页与 Reading time 6 篇其实已可达；U2 I have a/an 标 gap，实测有学有练。抽查 kp-map 与教材（/tmp/tb/english.txt）：U1 p5、p7、p9，U2 p17、p19、p21，U3 p28、p29、p31、p33，U4 p40、p43、p45，U5 p52、p55、p56、p57，U6 p64、p67–68、p69 共 19 条都能在教材文本里找到；kp-map 遗漏：U1 p5 的 4 条指令、U5 p56 Listen and do、U6 p68 chant、U6 p69 odd/even、Revision 与附录逐点、U1–U6 Big Question。
4. **界面可达性**是读代码得出的（lesson_list_page.dart 的 open-pep-extras 按钮 → pep_extras_page.dart；lib 中 grep appendix/revision 无读取），没有运行 app，也没查 apps/hub、packages。
5. **练的口径**：只算题库题、letters/reading 的题、appendix.json 的 practice（数据层）；学页「小检查」单列敏感性。Project/Self-check 的题多是「做 Project 时先做什么/Self-check 是什么」类元题，按 0085 数字上算「练」，但对知识点本身的练习价值有限；Reading time 每篇 2 题，达到「两道练」的下限。
6. **页码**沿用「课本页 = PDF 页 − 5」；本次没有逐页重看 PDF 图像，只对照 /tmp/tb/english.txt 文本。附录 3/4（词表）未单列统计：unit*.json 的 words 与 cards vocab 逐词比对教材文本，**全部在教材文本里**；黑体运用词区别未核。
7. **进行中 PR**：只算已合并；未查 GitHub 开放 PR。#5462（U5 p57）、#5460（Revision）、#5457（U6 Project/Self-check）等已合并并计入。
8. **WBS 对应**只依据 wbs-english.md 行文；行文没点名的子点（Miss White、fresh air、plant new trees、Me too）按「无行」处理。EN-T-335 的「各单元 Start to read」算覆盖 #2、#6，但具体句子未点名，属宽松认定。
9. 讲解片只算已合并的 explain_manifest 脚本与 U1 概念动画配音；film_directions 是方向文件，不计。
10. 未新增学生个人信息采集，无需法务复核事项。

**可保存为记忆的信息（来自本次读取，供主会话参考）**：英语数据路径 apps/english/assets/data/pep（unit*.json、cards、question_bank/unit{N}_{choose,complete_dialogue,judge_passage,listen_choose,transform}.json、explain_manifest.json、各游戏 json）、assets/learn/pep（unit*.json、letters.json、reading_time.json、appendix.json）；letters 与 Reading time 经 lesson_list_page.dart 的「字母与阅读」按钮可达，appendix.json 未接界面；kp-map 校验测试用 `terms.any` 判定，偏宽松；统计脚本在 /tmp/audit4/w_en（final.py、eval4.py、items.py、strict.py）。
