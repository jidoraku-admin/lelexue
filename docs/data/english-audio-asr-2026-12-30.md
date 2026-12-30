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
a/an：`It's a elephant` 是故意放的错误选项（gate_doors、unit3 选择与改错题），不是文案错；识别器把它「纠正」成 an（语言模型偏好），所以不算读音问题。全部英语文案扫描 a/an，没有教学内容写错，只有这几处故意的错误选项。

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
