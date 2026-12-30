# 英语每个点的学、练、考核对表（2026-12-30，按服务端 v1 编码）

口径：以 kp-idmap 的 111 点为准；类别 A/B/C 取 kp-map 的 class（C 为了解类，只在讲解里带到，不要求学习页和题）。
「学」取 docs/data/english-pep-g3a-lesson-kp-map.json 的状态（covered/registered/gap）；「练」取题库里带该 v1 编码的题数（`knowledgePointsV1`，来自 #8773 的逐题重标；游戏里的按词首答另计，见下）；「考」取 apps/english/assets/data/exam 里该点的考试题数（含已合并的 EN-T-760）。

## 汇总
- A/B 类点 83 个：学习页缺 16 个；题库练习题不足 5 道的 41 个；考试无题 18 个。
- 5 个考试点（u03.k005、u04.k008、u06.k007/k010/k011）已在 claude/en-fix-t 补学习屏与各 5 题，合并后这表里它们会变 covered 且练习题 5。
- 重要限度：练习题数只数题库的选择类题；字母音（Letters and sounds）、词卡拖拼、点词成句等游戏的首答由 recordGameItems 按词记到点，不在这个数里，所以「练=0」的字母点不一定没有练习，需要按游戏记录再核。这张表是「还需核」的范围，不是「确认缺」的结论。

## A/B 类点中学习缺或练习不足的清单
| 单元 | 点 | 名称 | 类 | 学 | 练题数 | 考题数 | v1 码 |
|---|---|---|---|---|---|---|---|
| Unit 1 | en.g3a.u01.a.letters-a-d | Letters and sounds Aa–Dd | A | covered | 0 | 3 | english.g3.v1.u01.k007 |
| Unit 1 | en.g3a.u01.a.letters-sounds | Letters and sounds 字母音与例词 | B | gap | 0 | 0 | english.g3.v1.u01.k017 |
| Unit 1 | en.g3a.u01.a.letters-read | Letters and sounds：Can you r | A | gap | 0 | 0 | english.g3.v1.u01.k018 |
| Unit 1 | en.g3a.u01.b.word-can | 词 can | B | covered | 0 | 3 | english.g3.v1.u01.k019 |
| Unit 1 | en.g3a.u01.c.project-self | Project 交友思维导图与 Self-check | A | covered | 1 | 2 | english.g3.v1.u01.k011 |
| Unit 1 | en.g3a.u01.r.reading | Reading time（Zoom 的故事） | A | covered | 0 | 3 | english.g3.v1.u01.k012 |
| Unit 2 | en.g3a.u02.a.greet-chant | chant：How do you do? / How a | A | covered | 1 | 3 | english.g3.v1.u02.k005 |
| Unit 2 | en.g3a.u02.a.letters-e-h | Letters and sounds Ee–Hh | A | covered | 0 | 4 | english.g3.v1.u02.k006 |
| Unit 2 | en.g3a.u02.a.look-family | Look! This is my family / 词  | A | covered | 3 | 3 | english.g3.v1.u02.k012 |
| Unit 2 | en.g3a.u02.a.letters-sounds | Letters and sounds 字母音与例词 | B | gap | 0 | 0 | english.g3.v1.u02.k014 |
| Unit 2 | en.g3a.u02.a.letters-read | Letters and sounds：Can you r | A | gap | 0 | 0 | english.g3.v1.u02.k015 |
| Unit 2 | en.g3a.u02.b.i-have | I have a/an ___. | A | covered | 4 | 4 | english.g3.v1.u02.k003 |
| Unit 2 | en.g3a.u02.b.words-have-big | 词 have、big | B | covered | 1 | 3 | english.g3.v1.u02.k016 |
| Unit 2 | en.g3a.u02.c.project-self | Project 家庭树与 Self-check | A | covered | 1 | 3 | english.g3.v1.u02.k009 |
| Unit 2 | en.g3a.u02.r.reading | Reading time | A | covered | 0 | 3 | english.g3.v1.u02.k010 |
| Unit 3 | en.g3a.u03.a.letters-i-l | Letters and sounds Ii–Ll | A | covered | 0 | 4 | english.g3.v1.u03.k006 |
| Unit 3 | en.g3a.u03.a.letters-sounds | Letters and sounds 字母音与例词 | B | gap | 2 | 0 | english.g3.v1.u03.k015 |
| Unit 3 | en.g3a.u03.a.letters-read | Letters and sounds：Can you r | A | gap | 0 | 0 | english.g3.v1.u03.k016 |
| Unit 3 | en.g3a.u03.b.word-go | 词 go | B | gap | 0 | 0 | english.g3.v1.u03.k017 |
| Unit 3 | en.g3a.u03.c.project-self | Project 动物图画书与 Self-check | A | covered | 2 | 3 | english.g3.v1.u03.k010 |
| Unit 3 | en.g3a.u03.r.reading | Reading time | A | covered | 0 | 3 | english.g3.v1.u03.k011 |
| Unit 4 | en.g3a.u04.a.letters-m-p | Letters and sounds Mm–Pp | A | covered | 0 | 5 | english.g3.v1.u04.k006 |
| Unit 4 | en.g3a.u04.a.letters-sounds | Letters and sounds 字母音与例词 | B | gap | 1 | 0 | english.g3.v1.u04.k013 |
| Unit 4 | en.g3a.u04.a.letters-read | Letters and sounds：Can you r | A | gap | 0 | 0 | english.g3.v1.u04.k014 |
| Unit 4 | en.g3a.u04.b.word-them | 词 them（We can help them） | B | gap | 0 | 0 | english.g3.v1.u04.k015 |
| Unit 4 | en.g3a.u04.c.project-self | Project 纸花园与 Self-check | A | covered | 2 | 3 | english.g3.v1.u04.k009 |
| Unit 4 | en.g3a.u04.r.reading | Reading time | A | covered | 0 | 3 | english.g3.v1.u04.k010 |
| Unit 5 | en.g3a.u05.a.mix-colours | Red and blue make purple. | A | covered | 2 | 4 | english.g3.v1.u05.k003 |
| Unit 5 | en.g3a.u05.a.letters-q-u | Letters and sounds Qq–Uu | A | covered | 0 | 5 | english.g3.v1.u05.k005 |
| Unit 5 | en.g3a.u05.a.letters-sounds | Letters and sounds 字母音与例词（Qq | B | gap | 5 | 0 | english.g3.v1.u05.k013 |
| Unit 5 | en.g3a.u05.a.letters-read | Letters and sounds：Can you r | A | gap | 0 | 0 | english.g3.v1.u05.k014 |
| Unit 5 | en.g3a.u05.b.start-to-read | Start to read：颜色含义与混色（No!、Go | A | covered | 1 | 3 | english.g3.v1.u05.k008 |
| Unit 5 | en.g3a.u05.b.draw-some | Let's draw some ___ | A | gap | 0 | 0 | english.g3.v1.u05.k015 |
| Unit 5 | en.g3a.u05.c.project-self | Project 颜色书与 Self-check | A | covered | 2 | 3 | english.g3.v1.u05.k009 |
| Unit 5 | en.g3a.u05.r.reading | Reading time | A | covered | 0 | 3 | english.g3.v1.u05.k010 |
| Unit 6 | en.g3a.u06.a.letters-v-z | Letters and sounds Vv–Zz | A | covered | 0 | 4 | english.g3.v1.u06.k008 |
| Unit 6 | en.g3a.u06.a.words-old-year | 词 old、year | B | covered | 0 | 3 | english.g3.v1.u06.k015 |
| Unit 6 | en.g3a.u06.a.letters-sounds | Letters and sounds 字母音与例词 | B | gap | 3 | 0 | english.g3.v1.u06.k017 |
| Unit 6 | en.g3a.u06.a.letters-read | Letters and sounds：Can you r | A | gap | 2 | 0 | english.g3.v1.u06.k018 |
| Unit 6 | en.g3a.u06.b.go-to-shop | go to the shop | A | gap | 0 | 0 | english.g3.v1.u06.k019 |
| Unit 6 | en.g3a.u06.c.project-self | Project 生日卡与 Self-check | A | covered | 2 | 3 | english.g3.v1.u06.k012 |
| Unit 6 | en.g3a.u06.r.reading | Reading time | A | covered | 0 | 3 | english.g3.v1.u06.k013 |
