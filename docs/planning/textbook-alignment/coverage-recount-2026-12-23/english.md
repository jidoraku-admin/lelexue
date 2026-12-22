# 英语（人教版 PEP·三年级上册）知识点覆盖重新统计（最新 main，只读；2026-12-22）

# 摘要

1. **总数/全覆盖/部分/缺**：沿用昨天 60 条清单（按昨天第四节同样粒度重建，U1 10、U2 9、U3 9、U4 10、U5 10、U6 8、Revision 与附录 4），按 0085 口径统计：**全覆盖 24（昨天 12）、部分 22（昨天 12）、缺 14（昨天 36）**。其中字母拼读 6 条与 Reading time 6 条只有数据文件、**界面没有入口**（letters.json、reading_time.json 只被测试读取，app 的 lib 里没有引用）；如果只算「学生在 app 里实际能学到的」，则是 **全 18、部分 16、缺 26**。
2. **最大缺口**：U5 整单元仍是旧内容（unit5.json 没有 green/red/yellow/colour/make，还留着 Look at the ___），混色、duck/bear/sea、p56 Listen and do、p57 颜色含义、Project 全缺（U5 仅 2 条全覆盖、5 条缺）；其次是各单元的 Project/Self-check（6 条仅 U2 有一点）、Revision 与附录歌曲（无）、U1 的身体部位与 We can share（无）。超出项里 listen_place、guess_sort、dialogue_play、Goodbye、非教材人名、旧精通素材基本没动，EN-T-329 只完成了 shop_stall 一项。
3. **无行负责的缺口**：36 条缺口中 **4 条完全无行**（U3 p28 Come in/I like your dog、U3 p29 Listen and do、U5 p56 Listen and do、附录 5 常用表达法），**1 条半无行**（附录 2 语音歌谣）；另有 2 类横向缺口无行（字母/阅读数据接入界面；各单元 chant）和 2 类超出清理无行（U5 的 Look at the ___、故事片方向文件里的 seed/leaf/I see）。建议新行见第三节（5 条）。

关键数字：总数 60；全覆盖 24 / 部分 22 / 缺 14；昨天 12 / 12 / 36；有 1 个界面可达的敏感性口径 18 / 16 / 26；无行负责缺口 5（4 条全无行 + 1 条半无行）。

---

## 一 单元统计表（含昨天对比）

### 1.1 知识点覆盖（网站内容：学页卡、讲解脚本、词卡、题库、阅读/字母数据）

判定（0085）：至少一处「学」（学页 learn/pep、词卡 cards、讲解脚本 explain_manifest）且至少两道「练」（题库题；字母页的听首音/读词、阅读的题也算练习项）；该条所列词句**全部**在学里出现才算全，缺任一词句记「部分」（所以比昨天略严；放宽到「只缺 1 个次要点也算全」则全覆盖 28）。

| 单元 | 总数 | 全 | 部分 | 缺 | 昨天（全/部分/缺） | 变化（全/缺） | 被游戏触及 | 被讲解脚本触及（全/至少一词） |
|---|---|---|---|---|---|---|---|---|
| U1 Making friends | 10 | 3 | 4 | 3 | 2/2/6 | +1 / −3 | 4 | 2 / 5 |
| U2 Different families | 9 | 5 | 3 | 1 | 4/2/3 | +1 / −2 | 5 | 1 / 3 |
| U3 Our animal friends | 9 | 3 | 5 | 1 | 3/2/4 | 0 / −3 | 3 | 1 / 4 |
| U4 Plants around us | 10 | 6 | 3 | 1 | 0/1/9 | +6 / −8 | 6 | 2 / 5 |
| U5 The colourful world | 10 | 2 | 3 | 5 | 1/3/6 | +1 / −1 | 3 | 1 / 2 |
| U6 Useful numbers | 8 | 5 | 2 | 1 | 2/1/5 | +3 / −4 | 5 | 1 / 5 |
| Revision 与附录 | 4 | 0 | 2 | 2 | 0/1/3 | 0 / −1 | 0 | 0 / 0 |
| **合计** | **60** | **24** | **22** | **14** | **12/12/36** | **+12 / −22** | **26** | **8 / 24** |

说明：
- 清单粒度：昨天报告只给了各单元条数与 ✔/部分/✘ 数、没有逐条编号，我按第四节每条要点重建成同样条数（各单元条数与昨天完全一致）。昨天的逐条判定不可回溯，所以「昨天」列只能比到单元合计。
- 「被游戏触及」：该条的词句有一半以上出现在游戏数据里（20 个大厅游戏：吃单元词表的 7 个、吃句型的 2 个、有独立数据的 5 个——消除配对、拼修复、对话摆演、听音摆放、分拣篮——和 5 个吃题库的游戏；摆摊找零现在没有数据，考场切磋只引用别的数据，没单独计）。26 条被至少一个游戏触及，被触及的条目一般同时被 8–19 个游戏用到（多是单元词表游戏）。**有独立数据的游戏只覆盖 U1–U3 的对话摆演、听音摆放；U4–U6 没有。**昨天没有知识点级的游戏数字，无法对比；昨天产品项级「游戏对得上 60%」也未重算。
- 「被讲解脚本触及」：explain_manifest 的 18 课讲解脚本 +（仅 U1）6 个概念动画的配音脚本里出现该条词句。全 = 词句都出现；至少一词 = 任意一词出现。
- **界面可达性敏感性口径**（字母页 6 条记缺、Reading time 6 条记缺）：全 18 / 部分 16 / 缺 26。分单元（全/部分/缺）：U1 2/3/5，U2 4/2/3，U3 2/4/3，U4 5/2/3，U5 1/2/7，U6 4/1/3，Rev 0/2/2。
- 昨天（对比用，直接引自昨天报告）：产品内容项对得上 430/578（74%），题库对得上 160/206（78%），游戏 104/172（60%），讲解 18/24（75%）；本次没有重算这套产品项口径，只在第四节逐条复核超出项。题库现在 235 题（昨天 206：U4 37、U6 60，其余 U1 32、U2 37、U3 37、U5 32），全部仍是 draft / not_checked。

### 1.2 讲解片（单列，不与上表混算）

只算已合并到 main、有脚本或成片的：

| 类别 | 现状 | 覆盖 |
|---|---|---|
| 讲解脚本（assets/data/pep/explain_manifest.json） | 18 课每课有「是什么/为什么/演示」脚本；其中 3 条带片段登记（u1-b、u1-c、u3-a），videoPath 全为空，scriptPath 指向的 learn/en-u1-*.script.md 仓库里没有 | 有脚本无成片 |
| 概念动画（docs/product/english-u1-concept-anim-001…006.md、docs/data/…-voice.json、assets/voice/concept/001–006、concept_animation_00N_page.dart） | 仅 U1：Nice to meet you、Goodbye、Hello/Hi、问名字、I'm ___、互相介绍；001 自述配音、美术仍是旧稿 | 有脚本和页面；U2–U6 为零；002 Goodbye 不属 U1 |
| 单元故事片（scripts/assets/film_directions.json） | 6 部**方向**（片名+要讲到的点），无脚本无成片；EN-T-300 上片「未开始」 | 不计入覆盖 |

对照 docs/planning/explainer-coverage-u1.md 的英语 U1 计划（片子应讲的点）与已合并脚本：

| 计划里「片子」讲的点 | 页码 | 已合并脚本/成片是否有 |
|---|---|---|
| Hello/Hi、I'm …、Nice to meet you (too)、What's your name? | p3–4 | 有（讲解 u1-a/u1-b + 概念动画 003–006）；**My name is … 没有** |
| ear/eye/mouth/hand/arm；Wave your hand 等指令 | p5 | **无** |
| We can share. / Thank you / Oh no! / It's OK. | p7 | **无** |
| smile/listen/help/share；Am I a good friend? | p8 | 有 smile/listen/help/share（讲解 u1-c，成片未做）；chant 句无 |
| Start to read：say、I say "Hi!" | p9 | **无** |
| Big Question: How do we make friends? | p2 | **无** |
| 不在 Unit 1：Goodbye | p77 | **概念动画 002 与讲解 u1-a 仍在讲 Goodbye（超出）** |

其他单元：讲解脚本触及 U2 3 条、U3 4 条、U4 5 条、U5 2 条、U6 5 条（均无成片）。U5 讲解脚本仍含 Look at the ___ ___（超出）。film_directions 里 U4 方向仍写 seed、leaf、Look at the…，U5 仍写 It's…、I like…（可用），U6 仍写 How many?、I see…（I see 非教材 U6 句型），均与教材不一致。

---

## 二 缺口清单（带负责 WBS 行）

WBS 行号 = docs/planning/wbs-english.md 的文件行号。开发行：EN-T-327（L362，进行中 #4906）、EN-T-329（L364，进行中 #4891）、EN-T-331（L366，进行中 #4950；写明 U4 已做 #4909、U6 学练讲解已做）、EN-T-333（L368，进行中 #4892）、EN-T-335（L370，进行中 #4893、本 PR）。对应审核行 EN-T-328/330/332/334/336（L363/365/367/369/371）全部「未开始」。以上 5 条开发行的状态都还是「进行中」，但相关 PR 实际已合并（见第五节），状态没有回写缺口剩余情况。

「缺什么」：学 = 没有学页/词卡/讲解；练 = 题库题不足两道；两者 = 都缺。

| # | 单元/页 | 知识点 | 状态 | 缺什么 | 负责行 |
|---|---|---|---|---|---|
| 1 | U1 p4 | My name is ___（Hello/Hi/I'm 已有） | 部分 | 学、练 | EN-T-335 L370（行文有「My name is ___」） |
| 2 | U1 p5 | 身体部位 ear、eye、mouth、hand、arm（素材图与音频文件有，但学页与题目无） | 缺 | 两者 | EN-T-335 L370 |
| 3 | U1 p5 | Listen and do 指令（Wave your hand 等；只有 Bye） | 部分 | 学、练（指令句） | EN-T-335 L370 |
| 4 | U1 p7 | Oh no! / It's OK. / We can share. / Thank you | 缺 | 两者 | EN-T-335 L370 |
| 5 | U1 p9 | Start to read：say、good（friend、nice 有） | 部分 | 学（say、good）、练（say） | EN-T-335 L370 |
| 6 | U1 p10–11 | Project 思维导图 + Self-check | 缺 | 两者 | EN-T-335 L370（「Project/Self-check」） |
| 7 | U1 p12–13 | Reading time | 部分 | 数据有（reading_time.json），练仅 1 题，**界面无入口** | 题数：EN-T-335 L370；界面接入：**无行** |
| 8 | U2 p17 | chant：How do you do? / How are you? | 缺 | 两者 | EN-T-335 L370（行文有「How do you do?」） |
| 9 | U2 p21 | Start to read：They love each other；small 的练 | 部分 | 学、练 | EN-T-335 L370（有「small/They love each other」） |
| 10 | U2 p22–23 | Project 家庭树 + Self-check | 部分 | 学页只有 1 屏讲家庭树句，题库 1 题；无 Project 活动、无 Self-check | EN-T-335 L370 |
| 11 | U2 p24–25 | Reading time | 部分 | 练仅 1 题；界面无入口 | 题数 EN-T-335；界面接入：**无行** |
| 12 | U3 p28 | Come in. / I like your dog.（Do you have a pet? 与宠物词已有；Good morning/Do a survey 未核到） | 部分 | 学、练 | **无行**（EN-T-335 行文只列 U3 的 zoo 等 p31–33 内容） |
| 13 | U3 p29 | Listen and do：run、sleep、sing、hop、swim | 部分（仅 sing） | 两者 | **无行**（EN-T-335 行文只写了 U1 的 Listen and do） |
| 14 | U3 p31 | Let's go to the zoo!、zoo、What's that?、red panda、cute、Miss White（What's this? It's a fox. 有） | 部分 | 两者 | EN-T-335 L370（有前五项，没写 Miss White） |
| 15 | U3 p33 | Start to read：giraffe、tall、fast、big/small 分组 | 部分 | 两者（仅 small 一词有） | EN-T-335 L370（有 giraffe/tall/fast/animal） |
| 16 | U3 p34–35 | Project 动物图画书 + Self-check | 缺 | 两者 | EN-T-335 L370 |
| 17 | U3 p36–37 | Reading time | 部分 | 练仅 1 题；界面无入口 | 题数 EN-T-335；接入：**无行** |
| 18 | U4 p43 | school、garden、new、We can plant new trees（How can we help? We can water… 有） | 部分 | 学、练 | EN-T-331 L366（行文「Unit 4 整单元 p40–47」，但状态写 U4「已做」，缺口未回写） |
| 19 | U4 p45 | Start to read：them（us 仅在词卡例句）、Plants can give us many things | 部分 | 学（them）、练（us、them） | EN-T-331 L366（有 give）+ EN-T-335 L370（Start to read） |
| 20 | U4 p46–47 | Project 纸花园 + Self-check | 缺 | 两者 | EN-T-335 L370 |
| 21 | U4 p48–49 | Reading time | 部分 | 练仅 1 题；界面无入口 | 题数 EN-T-335；接入：**无行** |
| 22 | U5 p52 | Red and blue make purple.（make）；colour 一词有 | 缺 | 两者 | EN-T-333 L368（colour、make）+ EN-T-335 L370（混色） |
| 23 | U5 p52–53 | 颜色词：green、yellow 无（blue/purple/brown/orange 有） | 部分 | 学、练（green） | EN-T-333 L368（并回 green/red/yellow） |
| 24 | U5 p53 | duck、bear、sea | 缺 | 两者 | EN-T-335 L370 |
| 25 | U5 p55–56 | What colours do you like? I like red and pink.、red、draw、some（pink/white/black 有） | 部分 | 学、练 | EN-T-333 L368（问句）+ EN-T-335 L370（draw/some） |
| 26 | U5 p56 | Listen and do（sit down、turn around、touch the ground、jump up and down） | 缺 | 两者 | **无行** |
| 27 | U5 p57 | Start to read：颜色含义（No!/Go!/Use again!/Be careful!）、混色练习 | 缺 | 两者 | EN-T-335 L370（只写了「各单元 Start to read」） |
| 28 | U5 p58–59 | Project 颜色翻翻书 + Self-check | 缺 | 两者 | EN-T-335 L370 |
| 29 | U5 p60–61 | Reading time | 部分 | 练仅 1 题；界面无入口 | 题数 EN-T-335；接入：**无行** |
| 30 | U6 p64 | Me too.（How old are you? I'm ___ years old.、old、year 有） | 部分 | 学、练 | EN-T-331 L366（行文有 How old are you? 整句，没单列 Me too） |
| 31 | U6 p70–71 | Project 生日卡 + Self-check | 缺 | 两者 | EN-T-335 L370 |
| 32 | U6 p72–73 | Reading time | 部分 | 练仅 1 题；界面无入口 | 题数 EN-T-335；接入：**无行** |
| 33 | Rev p74–77 | Revision Being a good guest | 缺 | 两者 | EN-T-335 L370（有） |
| 34 | 附录 p78–82 | 附录 1 歌曲、附录 2 语音歌谣 | 缺 | 两者 | 附录 1：EN-T-335 L370；**附录 2：无行** |
| 35 | 附录 p89–90 | 附录 5 常用表达法 | 部分 | 无整页学/练（句子散在各单元） | **无行** |
| 36 | 附录 p91 | 附录 6 字母表 | 部分 | 无字母表整体顺序学/练（Aa–Zz 分散在字母页，且字母页无界面） | EN-T-335 L370（有「附录 6 字母表」） |

清单外的横向缺口（未计入上面 60 条）：
- **字母拼读 6 页（U1–U6 Letters and sounds）与 Reading time 6 篇的数据已合并，但没有任何 lib 代码读取，学页流程只读 learn/pep/unit{N}.json。**即学生在 app 里看不到。无行负责。
- **各单元 chant**（U1 p8、U4 p41、U5 p53、U6 p65；U2 p17 已列在 #8）：全册没有 chant 内容。无行负责。
- U6 p69 的 odd/even 分组（只在 guess_sort U6）、U3 p33 的 big/small/tall/fast 分组、各单元 Count and say/Guess and check 类活动：均无专门学练。
- 游戏侧：U4–U6 没有对话摆演、听音摆放数据；摆摊找零 U1–U6 全空（大厅入口仍在，代码显示「这个单元还没有可摆的货」，未运行验证）；EN-T-331 的「摆摊找零改放 U6」未做。

---

## 三 无行负责缺口与建议新行

合并成 5 条（建议各配一条审核行）：

1. **U3/U5 补 Listen and do 与 Part A 对话补句**（覆盖缺口 #12、#13、#26）：U3 p28 的 Come in./I like your dog./Good morning 与调查活动、p29 的 run/sleep/sing/hop/swim；U5 p56 的 sit down/turn around/touch the ground/jump up and down。改 apps/english/assets/learn/pep/unit3.json、unit5.json、data/pep/unit3.json、unit5.json、cards/unit3、unit5、question_bank/unit3_*、unit5_*（每条至少 2 题）与 explain_manifest 对应课。
2. **各单元 chant 的知识点**（横向缺口）：补 U1 p8（Am I a good friend? Yes, I am.）、U4 p41、U5 p53、U6 p65 的 chant 涉及的句型与词（不抄歌词），以学页卡 + 每条 2 题落到 learn/pep/unit1/4/5/6.json 与对应题库。
3. **字母页与 Reading time 接入界面并补练习**（覆盖缺口 #7、#11、#17、#21、#29、#32，以及字母 6 页）：把 assets/learn/pep/letters.json、reading_time.json 接进课程流程（lesson_list_page.dart、learn_flow_page.dart、learn_script.dart 或新页），每篇 Reading time 题补到至少 2 题（assets/learn/pep/reading_time.json）。验收：从单元入口能学到 6 页字母与 6 篇阅读。
4. **附录 2 语音歌谣与附录 5 常用表达法**（覆盖缺口 #34 下半、#35；附录 1 与 6 已在 EN-T-335）：新增 assets/learn/pep/appendix.json（或并入 Revision 学页）+ question_bank 题，只记表达法名称与句型，不抄歌词。
5. **U5 超出内容清理与故事片方向修订**（超出项）：删 U5 的 Look at the ___（unit5.json 的 k004 与 look、cards/unit5.json、learn/pep/unit5.json u5-b、explain_manifest u5 的 k004 讲解、题库 11 处：unit5_choose×5、complete_dialogue×2、transform×2、judge_passage×1、unit4_choose×1）、story_open_u3 的 Look at the rabbit!、cards/unit2.json「My grandfather is tall.」例句；改 scripts/assets/film_directions.json U4（seed、leaf、Look at the）、U6（I see）两部的 hint 并同步 U1 之外的 key_points。

另建议：
- **回写 EN-T-327/329/331/333/335 的状态列**（目前都停在「进行中（PR #N）」，PR 实际已合并，而 EN-T-329 只做了 shop_stall，EN-T-333 只做了 explain u2-a/u2-b，EN-T-331 的 U4 p43/p45 与 U6 Me too 有剩余）。需要重新开口的是 EN-T-329（listen_place、guess_sort、dialogue_play、Goodbye、cd001/cd005、旧素材）与 EN-T-333（U5 词表并回、人名、释义、旧单元名文档）。
- 游戏侧缺口（U4–U6 对话摆演/听音摆放/U6 摆摊数据）可并入 EN-T-331 的收尾或另开一行。

---

## 四 超出项复核（昨天第三节逐条）

| # | 昨天的超出项 | 现状 | 依据 |
|---|---|---|---|
| 1 | U4 整单元错位（seed/leaf/short/tall/颜色、Look at the ___） | **部分清理**：unit4.json、cards、learn、题库 37 题、explain、游戏 U4 段已按教材 p40–47 重做，data/learn 里已查无 seed/leaf/short；仍留 U4 choose 一道干扰项「Look at the apple.」；音频 seed、leaf、short、it-s-tall、it-s-short、i-like-the-*、look-at-the-* 等与词图（seed、leaf、short、tall）仍在；film_directions U4 方向仍写 seed/leaf | PR #4909；grep assets |
| 2 | 摆摊找零 shop_stall U1–U3 36 项 | **已清理**（units 为空）；大厅入口仍在，数据为空，U6 版未做 | PR #4891；shop_stall.json |
| 3 | 听音摆放 listen_place U1–U3（Put the ___ on the desk） | **仍在**：18 任务原样，场景 desk/shelf/box/bag 未动，仍含 goodbye | listen_place.json |
| 4 | 分拣篮 guess_sort 超出（U1 a/an、U2 only child、U3 ant/owl、U4 a/an、U5 暖冷色） | **部分清理**：U4 已重做成水果/需要篮；U1 a/an 篮（pen、eraser、book、orange、bag、egg）、U2 an 篮（only child）、U3（ant、owl）、U5 暖色/冷色篮**仍在**；U6 单双数篮对应 p69，属教材内 | guess_sort.json |
| 5 | U6 句型 I see ___ | **学、练、讲解、游戏已清理**（data/learn 里 U6 无 I see）；音频 i-see-two…ten 9 个仍在；film_directions U6 方向仍写 I see；新写的 reading_time 里 U3、U5 短阅读用了 I see 句式（教材只在 U4/U5 的歌谣里出现，轻微） | PR #4950 |
| 6 | Goodbye 放在 U1 | **仍在**：unit1.json 词、句，cards/unit1，match_clear U1，listen_place U1，ruin_puzzle u1-p2，题库 unit1_choose/listen_choose/complete_dialogue、**另新发现 U2「Goodbye, grandma」、U3「Goodbye, panda」两处题库对话**，story_open_u1，概念动画 002，explain u1-a，growth/codex-pages | grep |
| 7 | 对话摆演 U2 的 bag/pen/brother's、Who is this?；U3 的 Do you like cats?、elephant toy | **仍在**：dialogue_play.json 未改（仍有 Is this your bag?、Is that your pen?、Who is this?、Do you like cats?、含 toy 的一处） | dialogue_play.json |
| 8 | U2 题库 cd001（Who is he?）、cd005（Do you have a brother?） | **仍在**，题号与题面原样 | unit2_complete_dialogue.json |
| 9 | 概念动画只覆盖 U1，且 002 Goodbye 不属 U1；001 旧背景 | **仍在**：6 个仍全在 U1；001 的音频与美术仍是旧稿（concept/001 里还是 bg-morning/afternoon/evening/night） | docs/product 001；assets/art/concept/001 |
| 10 | 题面非教材人名与词（Amy、Ben、Tom、Lily、Sam、灯灯；pencil、ball、Good night、isn't） | **仍在**：题库里 Amy 44 处、Ben 13、Tom 17、Sam 5、Lily 1、灯灯 1；pencil 1、ball 2、Good night 1、isn't 1。其余英文词按教材词表抽检，题库里再无其他超出词 | 全题库 token 比对（启发式） |
| 11 | 旧精通版素材：58 张非教材词图、21 个非教材词音频、concept/001 背景 | **仍在**：词图 213 张（字母页新增 9 张）里约 60 张不在教材正文（启发式，含 oclock 误判），单词音频约 20 个（ball、bike、crayon、doll、eraser、find、gift、jigsaw、leaf、often、pencil、schoolbag、seed、sharpener、she、short、sorry、sure、toy 等），另有 i-see-*、look-at-the-*、it-s-tall/short 等句子音频；**没有清理** | assets 目录 |
| 12 | a/an 规则讲解（cards/unit3 g-an、explain u3-b「a 与 an」） | **仍在**，并有 guess_sort a/an 篮 | cards/unit3.json、explain_manifest.json |
| 13 | 原创故事开场（小栗/阿圆/团团，U1 约 29 镜，U2–U6 各 3 镜） | **仍在**（story_open_u1–u6 未动）；story_open_u3 仍有「Look at the rabbit!」；是否保留仍待总监定 | story_open_u*.json |
| 14 | U2 explain u2-a 写 mom、u2-b 句型与教材不一致 | **已清理**（mom→mum，u2-b 改 Is this/that your ___?）；解释页 grandma「奶奶；外婆」与附录 3「奶奶；姥姥」、orange「橙色」与「橙红色」仍有出入（轻微） | PR #4892；cards |
| 15 | Unit 3 名称 Animals | **部分清理**（index.json 已为 Our animal friends）；各课名仍自拟（Say hello、Good friends 等）未改成 A/B/C 板块名；旧精通版单元名仍在 plan-english-g3a.md、content/plan-english-g3a.md、english-design-v2.md、english-pep-migration.md、english-v0.16-revision.md、english.md | index.json；grep |
| 16 | 单元数据 validation: not_checked | **仍在**（index.json 与各数据文件）；kp-map 自己标 checked，但 EN-T-327 行要求把单元数据改已核对没做 | index.json |

小结：16 项里 **已清理 2**（摆摊找零、U2 讲解术语）、**部分清理 4**（U4、guess_sort、U6 I see、U3 单元名/课名/旧文档）、**仍在 10**。

---

## 五 未核与口径说明

1. **清单口径**：昨天只给了各单元条数与 ✔/部分/✘ 数，没有逐条编号。我按昨天第四节的要点重建了同样条数（U1 10、U2 9、U3 9、U4 10、U5 10、U6 8、Rev 4）。**没有发现昨天清单有错漏需要「清单修正」**；kp-map（59 条，无 Revision/附录）抽查 14 条（U1 p5 身体部位与 Listen and do、U1 p6 字母、U2 p17 chant、U2 p19、U3 p28 Come in、U3 p29、U3 p33 giraffe、U4 p43/p44、U5 p52 混色/p55 问句/p56、U6 p64/p67–68、U6 p69 odd/even）均能在 /tmp/tb/english.txt 找到。kp-map 的遗漏：无 Revision 与附录条目；U5 p56 Listen and do、U6 p69 odd/even 与 Count and say 没单列。
2. **kp-map 不可全信**：其自带状态 32 covered / 27 gap。我回到数据核实后，下列「covered」实际只是部分：U1 listen-do（只有 Bye）、U2 start-to-read（缺 love each other 与 small 的练）、U2 project-self（学页 1 屏+1 题）、U3 pet-dialog（缺 Come in/I like your dog）、U3 zoo-dialog 与 wild-words（缺 zoo、cute、red panda、What's that? 等）、U4 we-can-help（缺 school/garden/new）、U5 colour-words-a（缺 green/yellow）、U5 colour-words-b（缺 draw/some/What colours do you like）、U6 how-old（缺 Me too）。反过来 U2 b.i-have 被 kp-map 记为 gap，实际词卡与题库都有（脚本没读 cards）。kp-map 里的 productWordsNotInTextbookPoints 与测试的 knownOutOfScope 也不全（没有 Goodbye 之外的句型超出）。
3. **匹配方法**：按词/句型关键词（含复数）在三个语料里字符串匹配——学（learn/pep/unit1–6.json 的屏文本与要点、cards、explain_manifest 脚本）、练（unit{N}_*.json 题库的题面、选项、解析）、游戏（各游戏数据与词句表）。**这是启发式**：命中不等于讲解质量合格；词卡例句里顺带出现的词（如 small、us）也算学，会略高估；「Listen and do」类、chant 类按指令句命中，不核动作演示。题库答案正确性、音频内容、插画、游戏界面实际表现均未运行/未听/未看。
4. **学生可达性**：字母页、Reading time 的数据在 main，但 app 代码不读取（lib 里无引用，仅有 test 读）；我给了数据层与界面可达两套数字，主表用数据层（与昨天口径相近）。是否有别的入口（例如 hub 包）读取，已查 apps/english 全部 lib，hub 未查。
5. **练习的定义**：字母页算 4–5 道听首音 + 3–5 个读词；Reading time 每篇仅 1 题，故记「部分」。若把 Reading time 的阅读本身算练习，则 6 条变全。Project/Self-check 除 U2 的 1 屏 1 题外，全册未搜到 Self-check、思维导图、翻翻书、纸花园、图画书、生日卡。
6. **页码**：沿用昨天按教材文本页脚得出的页码（课本页 = PDF 页 − 5），本次未逐页重看 PDF 图像，只抽查 english.txt 文本。黑体「运用词」与普通词的区别（附录 3）未核。
7. **进行中 PR**：本次只算已合并。已合并相关提交：#4906（kp-map 与校验测试）、#4891（删摆摊）、#4909（U4 重做）、#4950（U6 重做）、#4892（讲解术语）、#4893（字母 6 页数据）、#4975（Reading time 6 篇数据）。未查是否有尚未合并的 EN-T-329/333/335 PR（不核对 GitHub，只看 git 历史），WBS 行写的「本 PR」未能对上具体号。
8. **WBS 对应**：只依据 docs/planning/wbs-english.md 行文；行文没写到的子点（如 Miss White、Me too）我按「同句型整体覆盖」归入有行；这些小点是否会被做到，由审核行判断。游戏、讲解片覆盖未和产品项级昨天数字对比（口径不同）。
9. 未新增学生个人信息采集，无需法务复核事项。

可保存为记忆的信息（来自本次读取，供主会话参考）：英语项目 PEP 三上数据路径为 apps/english/assets/data/pep、assets/learn/pep、question_bank/unit{N}_{choose,complete_dialogue,judge_passage,listen_choose,transform}.json；letters.json、reading_time.json 没有接入界面。
