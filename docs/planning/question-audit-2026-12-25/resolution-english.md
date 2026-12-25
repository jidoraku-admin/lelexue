# 英语 U1–U6 待对课本与超纲条目定案（resolution-english，2026-12-25）

范围：`english-u1-3.md` §3（T1–T7）、§4（S1–S9），`english-u4-6.md` §3（1–12）、§4（1–15）。
依据：PEP 三年级上册（吴欣主编）PDF，课本页 = PDF 页 − 5（已核实）。教材原文只作内部核对，本文只引页码与要点。
`docs/source-texts` 的英语页记录只有来源与页码、没有正文，所以全部条目靠 PDF 定。
合并到题库时仍以 0085 为准：只能出现本课或之前课教材里有的词、句型。

---

## A) 待对课本逐条结论

### A1 Unit 1–3

| 题号 | 结论 | 依据页码要点 | 若错应改成什么 |
|---|---|---|---|
| T1 `unit1_choose` u01.ch019；学页 u1-e 第 2 屏与小检查 | **确认错** | U1 p10–11 Project：思维导图中心是 Make friends 两个词（不是 friend）；p10 给出 7 条可往外写的事：说 Hi、说 Bye、smile、listen、help、share，还有「…」留空 | ch019 stem「做交友思维导图时，中间应该写什么？」；options `["Make friends","arm","bye"]`，answer 0；explanation「p11 的导图中心是 Make friends，周围写 smile、listen、help、share 这些好朋友做的事。」学页 u1-e 第 2 屏改为「思维导图：中间写 Make friends，旁边写 say Hi、say Bye、smile、listen、help、share。」；小检查 options `["Make friends","arm","bye"]`（answer 0，prompt 改「交友思维导图中间写什么？」） |
| T2 `unit1_choose` u01.ch020、`unit3_choose` u03.ch028；学页 u1-e、u2-d、u3-d 的 Self-check 屏（U4–6 同类见 A2 的 4、5、6 条） | **确认错** | U1 p11、U2 p23、U3 p35 的 Self-check：四条 I can…，旁边是三个小怪物表情（I still need help / I can mostly do it / I can do it!）；没有星标，也没有「画星」 | 所有「会的就画星 / 都会了就给自己画颗星」改为「对着四条 I can…，选一个小怪物表情给自己评一评：还要帮忙 / 基本会了 / 我会了」。ch020 explanation、ch028 explanation 同改；学页三个 Self-check 屏结尾同改 |
| T3 `unit2_choose` u02.ch015；学页 u2-d 第 3 屏 | **确认错** | U2 p22 家庭树：最上排是爷爷（E）和奶奶；中间一排四位大人；**me 在最下排最右一格**，和 brother、sister、cousin 同排，不在中间 | ch015 stem「做家庭树时，me（自己）画在哪一排？」options `["最下面一排","最上面一排","中间一排"]` answer 0；explanation「p22 的家庭树里，爷爷奶奶在最上面，me 和兄弟姐妹、cousin 在最下面一排。」学页 u2-d：「Project 家庭树：最上面是 grandfather、grandmother，中间是爸爸妈妈和 uncle、aunt，最下面一排是 me、brother、sister、cousin。」 |
| T4 `unit3_choose` u03.ch025、u03.ch027、u03.ch028；学页 u3-d 前三屏 | **确认错** | U3 p34–35 Project：先看孩子们喜欢哪些动物；把动物分组（如 cat、panda 各一组）；Step 1 从分好的组里选一组，Step 2 做书；分享句是 This is my book. This is a monkey. It's cute.。Self-check 四条是：介绍自己的宠物、说野生动物、给动物分组、读写 Ii–Ll。没有 What's this? 与 Do you have a pet? 的检查句，也没有「一页画一只动物写一句话」 | ch025 stem「做动物图画书 Project 时，第一步要做什么？」options `["从分好的动物组里选一组","一页只写数字","一页画很多房子"]` answer 0；explanation「p35 Step 1：从分好的组里选一组，再做成书。」ch027 stem「Self-check 里，下面哪一条是要检查的？」options `["我会向别人介绍我的宠物","我会数到一百","我会唱英文歌"]` answer 0；explanation「p35 第 1 条：I can tell others about my pets.」ch028 explanation 同 T2。学页 u3-d：Project 改成「先把动物分组，选一组做成图画书；分享时说 This is my book. This is a monkey. It's cute.」，删掉「一页画一只动物，下面写一句话 / 最后说 I like the panda」；Self-check 屏改写成上面四条意思；小检查 prompt「动物图画书里，一页画着老虎，下面可以写哪一句？」改为「图画书里这页是 monkey，分享时可以说？」options `["This is a monkey.","Yes, I do.","Come in."]`（This is a monkey. 在 p35） |
| T5 `unit3_choose` u03.ch016、`unit3_judge_passage` jp007、`unit3_transform` tr007；学页 u3-a、卡片 | **确认错** | p29 Listen and do 的口令是 Hop, hop, hop like a rabbit，兔子是蹦着跳；附录 3/4（p83–88）没有收 hop，教材没有给「单脚跳」的释义 | 统一改成「蹦跳」：ch016 options[0]「蹦跳」，explanation「hop 是蹦跳，像兔子一样。」；jp007 options[1]「蹦跳」，explanation「口令依次是 Hop（蹦跳）、Swim（游）、Sleep（睡）。」；tr007 stem「写出表示“蹦跳”的口令（一个单词，加感叹号）。」accepted 不变；学页 u3-a「Hop! 单脚跳」→「Hop! 蹦跳」；cards/unit3.json 里同样的释义同改。另 jp007 的说话人「Teacher」不在教材，改「Miss White」（U3 p31） |
| T6 `learn/pep/letters.json` u1-letters 例词 | **确认错** | U1 p6 Letters and sounds 的例词：apple、bag（Aa），bed、Bob（Bb），cat、can（Cc），dog、sad（Dd） | B 组例词改为 `["bed","Bob"]`；A 组保留 `["apple","bag"]` |
| T7a `unit1_choose` u01.ch021–034、learn u1-d 的 5 条指令与应答词 | **无误（课本 p.5）** | p5 Listen and do：挥手配 Hello!、Look into my eyes 配 Hi!、指耳朵配 Listen!、指嘴配 Smile!、挥手臂配 Bye!，与产品一一对应 | 不用改（E15 的措辞改动仍按 E15 做） |
| T7b `listen_place.json` unit1 的 "Point to your eye." | **确认错** | p5 里没有这一句，只有 Look into my eyes. | 该条 en 改为 "Look into my eyes."，zh「看着我的眼睛」；音频若按旧句生成，需按新句重录/重生成并更新 `audio_index.json` |

### A2 Unit 4–6

| 题号 | 结论 | 依据页码要点 | 若错应改成什么 |
|---|---|---|---|
| 1 `unit4_choose` ch016、`learn/pep/unit4.json` u4-c 第 4 屏 | **确认错** | U4 p41 chant 讲的是 Grapes are small. Bananas are long. 等，没有 Do you like grapes? 问答；Do you like apples? / Yes, I do. / No, I don't. 在 p40（Ask and answer）与 p41（Let's learn） | ch016 stem「有人问 Do you like grapes? 你喜欢，应该答：」（去掉「chant 里」）；u4-c 第 4 屏改为「Let's learn 里反复问答水果：Do you like apples? Yes, I do. / No, I don't. I like bananas.」（顺带去掉「水果多个时词尾加 s」，见超纲 6） |
| 2 `unit5_choose` ch013、学页 u5-c 第 4 屏 | **确认错** | U5 p53 chant 是 I see colours here and there. 与紫花、绿草、蓝海、棕熊，没有黑板，也没有 What colour is it? 问答；What colour is it? / It's green. 在 p52 Let's talk | ch013 stem「Let's talk 里有人指着颜色问 What colour is it? 应该答：」，options 不变（It's black. 在 p56 之后才出现，这里改答案文字为 `It's green.`，options `["It's green.","I'm green.","Yes, I do."]`，answer 0）；u5-c 第 4 屏：「Let's talk 里一边指颜色一边问答：What colour is it? It's green. 换成 orange 也一样。」 |
| 3 `unit6_choose` ch022 | **确认错** | U6 p65 chant 只有数数与 Jump，没有年龄问答；How old are you? / I'm five years old. 在 p64 Let's talk | stem「Let's talk 里问 How old are you? 你五岁，应该答：」，其余不变 |
| 4 `unit4_choose` ch018、ch020、ch021；学页 u4-d | **确认错** | U4 p46 Project：听并连线孩子们喜欢的水果；小组聊水果树需要什么、怎么帮忙、能给我们什么（词条有 air、apples、bananas、grapes、oranges、plant the tree、sun、water、water the tree）。p47：Step 1 做一些卡片（卡片上写 sun、water、apple tree 等），Step 2 做纸花园；分享句以 This is my garden. 开头。Self-check 四条：问水果并说自己喜欢的水果；说出一些植物并说它们怎么长；说我们怎样帮植物、植物怎样帮我们；读写 Mm–Pp。没有「彩纸剪 flower、tree、grass」，没有画星 | ch018 stem「做纸花园 Project 的第 1 步是什么？」options `["做一些写着 sun、water 的卡片","画一只狗","唱一首歌"]` answer 0；explanation「p47 Step 1：先做一些卡片，Step 2 再做花园。」ch020 explanation 同 T2。ch021 stem「Self-check 里，下面哪一条是要检查的？」options `["我会说植物需要什么、怎么长","我会数到一百","我会唱英文歌"]` answer 0；explanation「p47 第 2 条：说出一些植物，并说它们怎么长。」学页 u4-d：Project 句改为「先做一些卡片，写上 sun、water、apple tree，再摆成一座纸花园」；介绍句 This is my garden. The apple trees need air, water and sun. We can help them.；Self-check 屏改写成上面三条；小检查 prompt「做纸花园的卡片上可以写哪个词？」options `["sun","dog","cat"]` answer 0 |
| 5 `unit5_choose` ch022、ch024、ch025；学页 u5-d | **确认错** | U5 p58 Project：听并圈出孩子们说的颜色；把颜色和东西配对、加颜色标签（green 已给出示范）；问答 What colour is it? / It's green.；p59 Step 1 选自己喜欢的颜色，Step 2 做书，分享句为 This is my book. I like yellow, red and blue.。Self-check 四条：说看到和喜欢的颜色；说东西的颜色；说颜色的含义；读写 Qq–Uu。没有「翻翻页」「画星」 | ch022 stem「做颜色书 Project 时，把东西和颜色配对后要加什么？」options `["颜色标签，如 green","一个数字","一个人的名字"]` answer 0；explanation「p58：给配好颜色的东西加上颜色标签。」ch024 stem「Self-check 里，下面哪一条是要检查的？」options `["我会说自己看到和喜欢的颜色","我会数到一百","我会唱英文歌"]` answer 0；explanation「p59 第 1 条：说出看到的、喜欢的颜色。」ch025 explanation 同 T2。学页 u5-d：Project 改为「把东西和颜色配对，加颜色标签；再选自己喜欢的颜色做一本书」，介绍句 This is my book. I like yellow, red and blue.；删去「翻开后下面写这个颜色」；Self-check 屏改写；小检查 prompt「同学指着一只绿色的东西问 What colour is it?，你可以答？」options `["It's green.","Yes, I do.","Come in."]` |
| 6 `unit6_choose` ch024、ch025、ch026、ch027；学页 u6-d | **确认错** | U6 p70：生日邀请卡上有数字（日期、时间、岁数）；Project 要「读卡，圈出数字」；卡上没有蜡烛数代表年龄的说法。p71：做生日卡，送给朋友，说 Happy birthday!，对方答 Thanks!。Self-check 四条：问年龄和数量；数 1–10；在不同场合用 1–10；读写 Vv–Zz。没有 Happy birthday! 的检查条目，也没有画星 | ch024 stem「读生日卡（Project 第 2 步）时，要圈出什么？」options `["卡上的数字","卡上的颜色","卡上的动物"]` answer 0；explanation「p70：Read the card and circle the numbers.」ch025 stem「朋友把生日卡送给你，你对他说 Happy birthday!，他会回答：」options `["Thanks!","Here you are.","It's seven o'clock."]` answer 0；explanation「p71：Happy birthday! — Thanks!」ch026 stem「Self-check 里，下面哪一条是要检查的？」options `["我会问年龄和数量","我会唱英文歌","我会画画"]` answer 0；explanation「p71 第 1 条：问年龄和数量。」ch027 explanation 同 T2。学页 u6-d：Project 改为「读生日卡，圈出卡上的数字；自己做一张生日卡送给朋友，说 Happy birthday!，对方答 Thanks!」，删去蜡烛数；Self-check 屏改写；小检查换成：prompt「朋友收到你的生日卡，你说 Happy birthday!，他会答？」options `["Thanks!","How many?","Here you are."]` answer 0 |
| 7 U5 动作口令（ch015、ch016、lc009、lc010、cd005、cd006、jp005、tr005、学页 u5-b、unit5.json、cards/unit5.json） | **无误（课本 p.56）** | p56 Listen and do 的四句口令：Black, black, sit down. / White, white, turn around. / Pink and red, touch the ground. / Orange and red, jump up and down. 四个动作都在教材里 | 不用改。（jp005 的 Teacher 见超纲 U4–6 #10） |
| 8 U5 颜色含义（ch026、ch028、ch029、ch034、学页 u5-b） | **无误（课本 p.57）** | p57 Start to read：红→No!，绿→Go!，蓝→Use again!，黄→Be careful!，与产品一一对应 | 不用改 |
| 9 U6 chant（ch035–ch042、学页 u6-c 第 3 屏） | **无误（课本 p.68）** | p68 Listen and chant：child（腿 2、脚趾 10）、spider（腿 8、眼 8）、bee（翅膀 4、腿 6）。所有名词与数字与产品一致。odd/even 在 p69 Start to read | 不用改。ch037、ch038（odd/even）的 `lesson` 实际出自 p69，仍属 B 课，跟随超纲 #15 的 lesson 改法（改 2） |
| 10 `unit6.json` words[six].page | **无误（课本 p.67）** | 附录 4（p88）six 标 p.67（p67 就有 I have six yuan）；p68 的 Let's learn 才集中讲 six–ten | 不用改，page 保持 67 |
| 11a `learn/pep/letters.json` u6 readWords | **无误（课本 p.66）** | p66 Letters and sounds：词 van、vet、we、win、box、six、yellow、yo-yo、Zip、quiz；「Can you read the words?」栏是 vat、won、yes、yum、zig | 产品 van、win、box、yes、zip 都在 p66 出现，不用改。可选：改成 p66 读词栏的 vat、won、yes、yum、zig，与教材逐词一致 |
| 11b `appendix.json` appendix2 的 u5-chant 与 u6-chant | **确认错** | 附录 2（p82）：Unit 5 歌谣是 Q、R、S、T、U 五个字母（Uu 属 U5，p54 Letters 页与 p59 Self-check 都是 Qq–Uu）；Unit 6 歌谣是 V、W、X、Y、Z | u5-chant 覆盖 Qq–Uu（把 Uu 的 /ʌ/ up、run 条目放进 u5-chant）；u6-chant 覆盖 Vv–Zz（去掉 Uu） |
| 12 `appendix.json` appendix5 e4–e6 textbookPage、appendix1 s4–s6 | **无误（课本 p.90、p.79）** | 附录 5：Unit 4–6 的常用表达在 p90（Unit 1–3 在 p89）；附录 1 歌曲：Unit 4–6 在 p79（Unit 1–3 在 p78） | 不用改（e4 单元归属的问题见超纲 U1–3 S7） |

---

## B) 超纲条目逐条结论

类别：删 / 换 / 撤销。「换」都是同位置换成教材内的内容，题数不变。

### B1 Unit 1–3

| 题号 | 类别 | 换成什么 / 依据页 | 删后该课该组题量与要补几题 |
|---|---|---|---|
| S1 `sentence_tap.json` u1-s5、u1-s6；`read_along_score.json` u1-r5、u1-r6（How are you? / How do you do?） | **删** | 两句在 U2 p17 chant，不在 U1。U2 已有各 6 条，不必移过去 | sentence_tap U1 6→4，read_along_score U1 6→4（U2 都是 6，U3 sentence_tap 是 5）。**各补 2 条，共补 4 题**：新 u1-s5/u1-r5 = `Hello! I'm Mike Black.`（zh「你好！我是迈克·布莱克。」，p4）；新 u1-s6/u1-r6 = `Hi! My name is Wu Binbin.`（zh「嗨！我叫吴斌斌。」，p4）。音频需登记 `audio_index.json` |
| S2 u01.cd006「Here is a cake for you.」 | **换** | cake 在 p69（U6）、for you 在 p74 Revision。换成 p7：stem「A: We can share.\nB: ____」options `["Thank you.","Oh no!","Bye!"]` answer 0；explanation「别人说 We can share.，你说 Thank you.」 | 不变 |
| S3 u01.cd004、u01.jp005、cards/unit1.json 句型卡「Oh no! I need help.」 | **换** | need 在 p43（U4）。cd004 换成 p7 情景：stem「A: Oh no!\nB: It's OK. We can ____.」options `["share","smile","bye"]` answer 0，explanation「We can share. 是我们可以分享。」（与 E2 的新题二选一，用这一版即可）；jp005 的 Chen Jie 改说 `Oh no!`；卡片例句改 `Oh no!` | 不变 |
| S4 u01.cd005「Sorry!」；appendix.json appendix1 s1 练习选项「Sorry.」 | **换** | Sorry 整本教材没有。cd005 stem 改 `A: Oh no!\nB: ____ We can share.`（options 不变）；appendix1 s1 的 Sorry. 换成 `Hi.`（p5） | 不变 |
| S5 u01.ch014 选项「bus / red」 | **换** | bus 在 p54（U5），red 在 p31（U3 的 red panda）。options 改 `["help 帮忙","arm 手臂","mouth 嘴"]` answer 0 | 不变 |
| S6 u03.ch022、u03.ch024；`reading_time.json` u3；`cards/unit3.json` | **换** | p33 Start to read：giraffe–tall、lion–fast、elephant–big、fish–small。mouse 整本没有，I see a ___. 的句型在 p53（U5）。ch022 stem「狮子跑得很快，可以说：It's ___.」options 不变；ch024 stem「小鱼很小，可以说：It's ___.（small 是小的）」；阅读 u3 的 I see… 改成 `It's a panda. It's cute.`（p31），fast tiger 改 fast lion；卡片「The tiger is fast.」→「The lion is fast.」 | 不变 |
| S7 `appendix.json` appendix5 e4「Do you like ___?」 | **换** | 句型在 U4 p40，附录 5 的 Unit 4 一栏（p90）。把 e4 的 unit 改成 Unit 4 | 附录 5 的 Unit 3 组少 1 条。教材该栏有 Do you have a pet? / No, I don't. / Yes, I do. I have a cat.，核对 U3 组是否已有这一句；若没有，**补 1 条**（Do you have a pet?，p89）。U4 组多 1 条，总量不变 |
| S8 u01.jp002、u03.jp004 的 Sam | **换** | Sam 是 U6 的人物（p64、p69）。jp002、jp004 的 Sam 改 Wu Binbin（p4）。另 jp002 的 `What's your name?` 在教材里没有，见「附带发现」 | 不变 |
| S9 `cards/unit3.json`「Come in, please.」、`cards/unit2.json` have 词卡「I have a pen.」 | **换** | please 在 p51 起的后面单元；Come in. 在 p28（U3）。pen 在 p42（U4 Letters）。例句改 `Come in.` 与 `I have a brother.`（brother p19） | 不变 |

### B2 Unit 4–6

| 题号 | 类别 | 换成什么 / 依据页 | 删后该课该组题量与要补几题 |
|---|---|---|---|
| 1 `unit4_choose` ch019 | **换** | 「paper garden」是 p46–47 Project 的名称，但分享句是 This is my garden.（p47）。options[0]「This is my garden.」；stem「纸花园做好后，分享时可以说哪一句？」；explanation「p47：分享时说 This is my garden.」 | 不变 |
| 2 `unit4_complete_dialogue` cd004 | **换（干扰项 see 撤销）** | see 在 p45（What fruit do you see?，U4 内），干扰项可保留 `need / are / see`。What do plants need? 不是教材句，p46 是 What do fruit trees need?：stem「A: What do fruit trees need?\nB: They ____ air, water and sun.」answer 0 | 不变 |
| 3 `unit4_choose` ch018 的 pen、book、bag | **撤销** | bag 在 p6（U1 Letters）、book 在 p34–35（U3 Project 的 picture book）、pen 在 p42（U4 Letters）。三词都在本课及之前的页上。注意该题整题已被 A2 第 4 条改写，改写后此选项不再出现 | 不变 |
| 4 ch007 干扰项「What colour is it?」 | **换** | U5 p52。options[2] 换 `Do you like the farm?`（p40） | 不变 |
| 5 ch016 干扰项「It's blue.」 | **换** | blue 在 p52。options[2] 换 `It's a cat.`（p30） | 不变 |
| 6 ch017；学页 u4-c | **换** | 教材只给词形 apples，没有「加 s」规则。ch017 stem「Do you like ___?（苹果，多个）空格填：」explanation「教材写作 apples（p41）。」；u4-c 句改「水果这里写成 apples、bananas、grapes、oranges。」 | 不变 |
| 7 `unit5_complete_dialogue` cd002；cards/unit5.json 例句 | **换** | 教材只有 What colour is it?（p52）。cd002 stem「A: What colour is it?\nB: ____ black.」，卡片例句「What colour is the bird?」→「What colour is it?」。注意 black 在 p56（B 课）；cd002 若在 A 课，把 black 换成 green（p52）：`B: ____ green.` | 不变 |
| 8 cd003、cd010 | **换** | p55：What colours do you like? / I like red and pink.。cd003：stem「A: What colours do you like?\nB: I ____ red and pink.」options `["like","am","it's"]` answer 0，explanation「回答喜欢的颜色：I like ___ and ___.」。cd010：stem「A: What colours do you like?\nB: ____」options `["I like purple and brown.","It's purple and brown.","Bye."]` answer 0（purple、brown 在 p52–53，p55 对话里也有 purple and brown） | 不变 |
| 9 ch014、ch024 | **换** | How old are you? 在 p64。ch014 options[2]→「Nice to meet you.」；ch024 已按 A2 第 5 条整题改写，不再含该选项 | 不变 |
| 10 `unit5_judge_passage` jp005 | **换** | Teacher 在教材无；Miss White 在 p31、p89。「Teacher:」→「Miss White:」 | 不变 |
| 11 `cards/unit5.json` bear / duck / sea 例句 | **换** | p53：a brown bear、a yellow duck、blue sea。例句改成这三个短语 | 不变 |
| 12 `cards/unit4.json` give 例句 | **换** | p45：Plants can give us many things.。例句改成这句（fruit 在 p45，可用，但句型以教材为准） | 不变 |
| 13 `cards/unit6.json` cut 例句 | **换** | p69 有 Let's eat!，Let's 在 p31 起；教材没有 Let us。例句改 `Let's cut the cake.` | 不变 |
| 14 `unit5.json` lessons、`learn/pep/unit5.json` u5-a/u5-b | **换（换课）** | 附录 3 与页码确认：Part A（p52–53）colour、orange、green、red、blue、make、purple（p52），brown、bear、yellow、duck、sea（p53）；Part B（p55–56）some、pink、draw、white、black。u5-a.words 改 `["colour","orange","green","red","blue","make","purple","brown","bear","yellow","duck","sea"]`；u5-b.words 改 `["some","pink","draw","white","black"]`。学页两课的 vocab 屏按此换位，u5-a 讲 Part A 的颜色与 duck、bear、sea，u5-b 讲 pink、white、black 与 draw、some | 不变（词在两课间换位，总数不变）。涉及 A 课、B 课的题 `lesson` 标注随 #15 一起改 |
| 15 题目 `lesson` 标注 | **换（改标注）** | U4 A 课（p40–41）、U5 A 课（p52–53）、U6 B 课（p68）。ch016、ch017（U4）改 lesson 1；ch013、ch014、ch019、ch020、ch021（U5）按审计表改 1，但 ch020、ch021 若题干内容是 p58–59 的 Project，则保持 3，动手前看题干；ch035–ch042（U6）改 2 | 不变 |

---

## C) 汇总数字

按本文表里的行数计（T7、11 各拆成 a/b 两行）：

- 待对课本：共 **21 行**。**确认错 14**（U1–3 的 T1–T6、T7b 共 7；U4–6 的 1–6、11b 共 7），**无误 7**（T7a；U4–6 的 7、8、9、10、11a、12），**仍待对 0**。教材 PDF 98 页都读得到，没有读不到的页。
- 超纲：共 24 行（U1–3 九条 S1–S9，U4–6 十五条）。**删 1**（S1，涉及 4 个数据条目），**换 22**，**撤销 1**（U4–6 第 3 条，pen、book、bag 教材里有）。
- 需补题：**共 4 题**（U1 sentence_tap 2 + read_along_score 2）。S7 若 U3 附录 5 组缺 Do you have a pet? 再补 1 条，属有条件项，没算进 4。

## 附带发现（不在原两张表里，请总监/开发留意）

1. **orange 释义：审计报告 u4-6 §2 第 5 条要改成「橙色」，这是错的。** 教材 p52 与附录 3、4（p84、p87）都写「橙红色；橙红色的」，p41 写「橙子；柑橘」，附录 5（p90）也是「它是橙红色」。产品里的「橙红色」与教材一致，不要改；反而 `learn/pep/unit5.json` u5-a 等写「橙色」的地方应改成「橙红色」。
2. `What's your name?`（U1 sentence_tap u1-s1、read_along u1-r1、jp002）在 p4–5 里没有，教材是 My name is… / I'm…。建议换成 `Hi! I'm Sarah Miller.`（p5）或 `Nice to meet you.` 等教材句，题量不变。
3. U3 jp007 的说话人 Teacher 教材没有（已在 T5 行一并改成 Miss White）。
4. 教材的 Reading time 只有 p72–73（Six 与甲骨文那一篇），产品 `reading_time.json` 每单元一篇是自写的，不是教材里的 Reading time；按 0085 属「教材外的内容」，建议总监决定是否保留。本次未判。
