# 英语配音语音识别核对（2026-12-30，第一批：单词/句子/慢速）

方法：assets/audio 下 audio_index.json 登记的全部 949 个 wav（含 slow/ 慢速档 430 个）逐个转成文字，用两个不同来源的识别模型（OpenAI Whisper base.en；Zipformer gigaspeech）各识别一次，与应读文字比对（忽略大小写、标点；colour/color、mum/mom、数字写法、同音词 bye/by、two/to/too、yuan 等视为一致，Whisper 的重复幻觉按去重后比）。

结果：**确认对 852**（两个模型都读成应读文字）；**两模型一致读成别的词 25**；**拿不准 72**（两个模型不一致，或只对一个）。

诚实说明：①这只是「识别得出」的证据，不是人耳听过；单个词的识别本身不稳（如 am→M、an→and 常见于识别器对孤立短词的偏好），所以「一致读成别的词」是**待重生成并复测**，不是已证实错误；②重音、慢速是否变形，识别文字看不出，仍只有时长/人耳可判，本批未做；③云端访问不了 Hugging Face，当前不能重新生成 Piper 声线，需走 english-concept-voice 工作流或在有声线的机器上生成。

## 两模型一致读成别的词（25）
| 文件 | 应读 | Whisper base.en | Zipformer(gigaspeech) |
|---|---|---|---|
| am.wav | am | M | m |
| an-apples.wav | an apples | and apples | and apples |
| an.wav | an | and | and |
| aunt.wav | aunt | and | and |
| bag.wav | bag | Back. | back |
| cab.wav | cab | cap cap cap cap cap cap cap | cap |
| chen-jie.wav | Chen Jie | Chen Jai | chen jai |
| dig.wav | dig | Take | take |
| gab.wav | gab | gap gap gap gap gap gap gap gap | gap |
| hello-miss-zoo.wav | Hello, Miss Zoo! | Hello, Miss Sue? | hello miss sue |
| i-m-chen-jie.wav | I'm Chen Jie. | I'm Chen Jai. | i'm chen jai |
| i-m.wav | I'm | and | and |
| is-this-your.wav | Is this your | Is this year? | is this year |
| it-s-a-elephant.wav | It's a elephant. | It's an elephant | it's an elephant |
| led.wav | led | Lead | lead |
| slow/am.wav | am | M | m |
| slow/an-apples.wav | an apples | and apples | and apples |
| slow/an.wav | an | and | and |
| slow/aunt.wav | aunt | and and and and and and and and and and | and |
| slow/hello-miss-zoo.wav | Hello, Miss Zoo! | Hello, Miss Sue. | hello miss sue |
| slow/i-m-chen-jie.wav | I'm Chen Jie. | I'm Chen Jai. | i'm chen jai |
| slow/is-this-your.wav | Is this your | Is this year? | is this year |
| slow/lion.wav | lion | line | line |
| slow/o-clock.wav | o'clock | A clock. | a clock |
| van.wav | van | Fan | fan |

重点（识别的是完全不同的单词或名字，最可能是真的读错）：bag→back、cab→cap、gab→gap、dig→take、van→fan、led→lead、lion(慢)→line、is-this-your→「this year」、hello-miss-zoo→「Miss Sue」、Chen Jie→「Chen Jai」。
文字问题（不是读音）：audio_index 里 `It's a elephant` 的音频读的是 `It's an elephant`，应读文字应改为 an。

## 拿不准（72）
| 文件 | 应读 | Whisper base.en | Zipformer(gigaspeech) |
|---|---|---|---|
| and.wav | and | End. | and |
| are.wav | are | R. | are |
| bear.wav | bear | There. | bear |
| bye-mike.wav | Bye, Mike! | Bye, Mike. | bye mike thank |
| cup.wav | cup | Cup. | cup cup |
| egg.wav | egg | egg | egg e |
| eight-eyes.wav | eight eyes | 8 eyes | eight eyes one |
| fast.wav | fast | First | fast |
| flower.wav | flower | flour | flower |
| for.wav | for | FER | fur |
| goodbye.wav | Goodbye | Goodbye | good-bye |
| grandpa.wav | grandpa | Grandpa | grand bah |
| had.wav | had | Head | had |
| have.wav | have | has | half |
| hello-miss-cat.wav | Hello, Miss Cat! | Hello, Miss Cat | hello miss kat |
| hi-what-s-sarah.wav | Hi, What's Sarah? | Hi, what's Sarah? | hi what sarah |
| i-am.wav | I am | and | i am |
| i-like-blue.wav | I like blue. | I like I like blue | i like blue |
| i-m-black.wav | I'm black. | I I I I I I I I I I | i'm black |
| i.wav | I | Bye Bye Bye Bye Bye Bye Bye | i |
| it-s-a.wav | It's a | it it it it it | it's a |
| it-s-eight-o-clock.wav | It's eight o'clock. | it it it it it it it it it it it it | it's eight o'clock |
| it-s.wav | It's | It's a | it's |
| it.wav | it | 8 | it |
| job.wav | job | Jop | job |
| lab.wav | lab | lab | lap |
| look.wav | Look | "Bluck" | look |
| men.wav | men | Man | men |
| nest.wav | nest | Nast | nest |
| o-clock.wav | o'clock | A clock. | o'clock |
| ruler.wav | ruler | Rulo | ruler |
| sad.wav | sad | said | sad |
| sit.wav | sit | Sit | sit down |
| six.wav | six | 6 | sex |
| slow/are.wav | are | R | are |
| slow/bear.wav | bear | There | bear |
| slow/boy.wav | boy | Bye | boy |
| slow/chen-jie.wav | Chen Jie | Chen Jai | chenji |
| slow/eight-eyes.wav | eight eyes | eight | eight eyes |
| slow/eight-legs.wav | eight legs | eight eight eight eight eight eight eight eight eight eight eight eight eight | eight legs |
| slow/eight-wings.wav | eight wings | eight eight eight eight | eight wings |
| slow/fish.wav | fish | Face | fish |
| slow/grandpa.wav | grandpa | Grandpa | grand bah |
| slow/happy-birthday.wav | Happy birthday! | Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy Happy | happy birthday |
| slow/have.wav | have | has | half |
| slow/hello-miss-cat.wav | Hello, Miss Cat! | Hello, Miss Cat. | hullo miss kat |
| slow/hi-what-s-sarah.wav | Hi, What's Sarah? | Hi, what's Sarah? | hi what sarah |
| slow/i-like-a-zoo.wav | I like a zoo. | I I I I I I I I I I I I I I I | i like a zoo |
| slow/i-like-red-and-pink.wav | I like red and pink. | I like red and pink. | i alike red and pink |
| slow/i-m.wav | I'm | Fine | and |
| slow/is-that-your-aunt.wav | Is that your aunt? | Is that is that is that is that is that is that is that is that | is that your aunt |
| slow/is-that-your-brother.wav | Is that your brother? | Is that is that is that is that is that is that is that is that | is that your brother |
| slow/it-s-a-cat.wav | It's a cat. | It it it it it it it it it it it it it it | it's a cat |
| slow/it-s-a-elephant.wav | It's a elephant. | It it it it it it it it it it it it it it it it | it's an elephant |
| slow/the.wav | the | There | the |
| slow/up.wav | up | Uh | ah |
| slow/wu-binbin.wav | Wu Binbin | Woo-bin-bin | wu bin vin |
| slow/your.wav | your | You're | your |
| slow/zoo.wav | zoo | Sue | zoo |
| tap.wav | tap | Tap Tap Tap Tap Tap Tap Tap | tap b |
| that-s-ten-yuan-please.wav | That's ten yuan, please. | That's 10-U-N, please. | that's ten ewen please |
| the.wav | the | there | the |
| tub.wav | tub | tab | to |
| two.wav | two | Two | two two |
| up.wav | up | [buzzer] | at the |
| vet.wav | vet | vet vet | vet |
| win.wav | win | win | when |
| wu-binbin.wav | Wu Binbin | Woo-bin, then. | wu binvin |
| yo-yo.wav | yo-yo | You will. | you go |
| your.wav | your | You're... | your |
| zip.wav | Zip | Sit | zip |
| zoo.wav | zoo | Sue? | zoo |

## 还没做
assets/voice 下 story / concept / opening / u1 的 mp3（约 57 个）与课文故事长句：需要先从各自的 json 取出应读文字再比对。


# 附：故事、开场、概念、第一单元 mp3 识别核对（49 个）

方法同上，应读文字取各 manifest 的 lines.text。OK 12，一个模型对 10，两模型都不一致 25。
**不一致的主要原因（人名按拼音读）**：Xiaoli、Tuantuan、Ayuan、Xiaole 等英语声线读不出拼音，识别器当成别的词，这类转中文配音或做片线程出，不用英语声线硬读（协调者 12-30 决定）。
**真问题**：
- concept/001 的 c1-2、c1-3、c1-4：manifest 写「Nice to meet you!」，实际音频是「Good morning / Good afternoon / Good evening」，是旧稿音频（manifest 备注「重生成前仍是旧稿」）。c1-5、c1-6 在 manifest 里没有对应行。需要用 english-concept-voice 工作流按 manifest 重生成 001。
- u1/2-2、u1/2-4（What's your name?）、u1/5-2（Hello! Hi!）、u1/5-4（Goodbye! Bye!）、concept/004 c4-3/5/7、concept/003 c3-5：音频里同一句读了两遍或多遍，应读只有一遍，需核对是否是设计（小乐带读）还是重复生成。
- opening/open-2：Lele 读成「Leel/Leal」（岛名，按拼音 Lele 读），归人名一类。

| 文件 | 应读 | Whisper | Zipformer | 判定 |
|---|---|---|---|---|
| opening/open-1.mp3 | Hi, I'm Xiaole! | Hi, I'm Say-ul | hi i'm sao hi | BAD |
| opening/open-2.mp3 | Welcome to Lele Island. | Welcome to Leel Island. | welcome to leal island | BAD |
| opening/open-3.mp3 | Oh no! The word tails are gone! | Oh no, the word "tails" are gone. | oh no the word tales are gone | ?? |
| opening/open-4.mp3 | Can you help me? | Can you help me? | can you help me | OK |
| opening/open-5.mp3 | Let's go! | Let's go! | let's go | OK |
| story/o2-2.mp3 | This is my family. | This is my family. | this is my family | OK |
| story/o3-2.mp3 | Hello, rabbit! | Hello Hello Hello Hello Hello Hello Hello Hello Hello Hello  | hello rabbit | ?? |
| story/o4-2.mp3 | Plants need air, water and sun. | Plants need air, water and sun. | plants need air water and sun | OK |
| story/o4-3.mp3 | How can we help? | How can we help? | how can we help | OK |
| story/o5-2.mp3 | It's red. | It's red | it's red | OK |
| story/o6-2.mp3 | How old are you? | How old are you? | how old are you | OK |
| story/o6-3.mp3 | Happy birthday! | Happy birthday! | happy birthday | OK |
| u1/1-3.mp3 | Hello! | Hello | hello hello | ?? |
| u1/1-4.mp3 | Say hello to the door. | Say hello to the door. | say hello to the door | OK |
| u1/1-5.mp3 | Hello! Hi! | Hello, hi | hello hillo hi hi | ?? |
| u1/2-1.mp3 | Hi! | Hi. Hi. | i too | BAD |
| u1/2-2.mp3 | What's your name? | What's your name? What's your name? | what's your name what's your name is | BAD |
| u1/2-3.mp3 | I'm Xiaoli. | I'm Sayali. | i'm say ali i'm say ali | BAD |
| u1/2-4.mp3 | What's your name? | What's your name? What's your name? | what's your name what's your name okay | BAD |
| u1/3-2.mp3 | Hi, Xiaoli! I'm Tuantuan. | Hi, Sireali and To Antuan. | hi sire ali and tuantuan hi sire ali and tuantuan | BAD |
| u1/3-3.mp3 | Hi, Tuantuan! | Hi, Chuan Tuwan. Hi, Chuan Tuwan. | hi chuin tuan hi chuin tuan hi | BAD |
| u1/3-4.mp3 | Hi, Tuantuan! I'm Ayuan. | Hi, Chuan Tuan, I'm Aiyuan. Hi, Chuan Tuan, I'm Aiyuan. | hi chuan tuan i'm ayyuan hi chuan tuan i'm ayyuan hi | BAD |
| u1/5-2.mp3 | Hello! Hi! | Hello Hi Hi Hello Hi Hi | hello hi hillo hello hi hi hi | BAD |
| u1/5-4.mp3 | Goodbye! Bye! | Bye bye bye bye bye bye bye bye bye bye bye bye bye bye bye  | goodbye bye bye goodbye bye bye bye | BAD |
| concept/001/c1-2.mp3 | Nice to meet you! | Good morning. Good morning. | good morning good morning | BAD |
| concept/001/c1-3.mp3 | Nice to meet you too! | Good afternoon. | good afternoon good afternoon | BAD |
| concept/001/c1-4.mp3 | Nice to meet you! Nice to meet you too! | Who would evening? | good evening good evening | BAD |
| concept/003/c3-2.mp3 | Hello! | Hello | hello hello | ?? |
| concept/003/c3-3.mp3 | Hello, Xiaoli. | Hello, Si Ollie. | hello sai ali hi | BAD |
| concept/003/c3-4.mp3 | Hi! | Hi | hi hi | ?? |
| concept/003/c3-5.mp3 | Hello! Hi! | Hello, hi, goodbye, bye. | hello hi good bye | BAD |
| concept/003/c3-6.mp3 | Hello! Hi! | Hello. Hi. | hello hi hi | ?? |
| concept/004/c4-2.mp3 | Hello! Hi! | Hello, Hi | hello hi | OK |
| concept/004/c4-3.mp3 | What's your name? | What's your name? | what's your name what's your name | ?? |
| concept/004/c4-4.mp3 | I'm Tuantuan. | and to Antoine. | and to antuan | BAD |
| concept/004/c4-5.mp3 | What's your name? | What's your name? | what's your name he | ?? |
| concept/004/c4-7.mp3 | What's your name? | What's your name? | what's your name okay | ?? |
| concept/005/c5-2.mp3 | I'm Xiaoli. | I'm Sayali. | i'm sai ali i'm sai ali | BAD |
| concept/005/c5-3.mp3 | I'm Tuantuan. | and to Antuan | and to antuan and tuan tuan | BAD |
| concept/005/c5-4.mp3 | I'm Ayuan. | I'll I'll I'll I'll I'll I'll I'll I'll I'll | i lie you in i lie you un | BAD |
| concept/005/c5-5.mp3 | I'm ___. | I'm... | i'm | OK |
| concept/005/c5-7.mp3 | I'm Xiaoli. I'm Tuantuan. I'm Ayuan. | I'm Zai Ali, I'm Chuan Tuwan, I'm Aya Nguyen | i'm zaiale i'm chuin tuan i'm ayyuan | BAD |
| concept/006/c6-2.mp3 | Hi, Tuantuan. | Hi, Chuan Tuwan | hi chuintuin hi chuintuan | BAD |
| concept/006/c6-3.mp3 | I'm Xiaoli. | I'm Sayali. I'm Sayali. | i'm say ali i'm say ali | BAD |
| concept/006/c6-4.mp3 | Hi, Xiaoli. I'm Tuantuan. | Hi, Zairali and Twantuan. | hi zayor ali and tuan tuan | BAD |
| concept/006/c6-5.mp3 | Hi, ___. I'm ___. | Hi, I'm | hi i'm | OK |
| concept/006/c6-6.mp3 | Hi, Tuantuan. I'm Ayuan. | Hi, Chuan Tuwan, I'm Ayoan. Hi, Chuan Tuwan, I'm Ayoan. | hi chuin tuan i'm ayyuan hiu hi chu-win tuan i'm ayoun hi | BAD |
