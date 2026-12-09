# PH-101-b 首关音效与触发表（Refs #5）

音效由物理对话自制（0026，不走 S-41）。纯正弦合成，无第三方素材；生成：`python3 tool/gen_sfx.py`。
代码：`lib/lamp/sfx.dart`；播放经 `SfxPlayer` 注入（平台播放实现由接入层提供，默认不出声）。

| 触发 | 音效文件 | 时长 | 同时的灯灯反馈 |
|---|---|---|---|
| 首次正确读数（§7.1 第 3 条） | assets/audio/sfx_first_correct.wav（上行四音） | 0.6 s | onCorrect 鼓励 +「赛道的计时器亮起来了」 |
| 之后的正确读数 | assets/audio/sfx_correct.wav（两音） | 0.3 s | onCorrect 鼓励 |
| 答错 | assets/audio/sfx_wrong.wav（低而短） | 0.18 s | onWrong：先问再讲，不给答案 |

规则：音效只在提交作答时触发一次；不阻塞作答；音量偏低，答错音不刺耳、不惩罚。
