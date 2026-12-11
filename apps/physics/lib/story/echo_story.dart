// 第二章动画故事「回声山谷」占位数据（PH-206，Refs #5）。
// 分镜与台词依据 docs/product/physics-ch2-story-design.md（定稿）；美术与配音待 S-41-a，现按 0050 用占位。
// 视觉健康（0043）：本数据不含闪烁；播放经 StoryChain/ConceptPlayer（可跳过、可重看）。
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

/// 4 段，分别前置于 PH-201 至 PH-204；level 为所挂接的任务行。
const echoStory = <StorySegment>[
  StorySegment('E1', '山谷无声', 'PH-201', [
    StoryShot('E1-S0', 8, '灯灯带探索员走到谷口，谷里静得出奇', '山谷里的声音出了问题，我们去看看。', _i),
    StoryShot('E1-S1', 14, '琴弦振动慢放，大字：发声的物体在振动', '声音由物体振动产生。弦停了，声音也停了。', _h),
    StoryShot('E1-S2', 16, '玻璃罩里的铃，抽走空气后越来越静', '声音传播需要介质。没有空气，铃在动，却听不到。', _i),
    StoryShot('E1-S3', 12, '空气、水、固体三条路径的同心圆', '空气、水、固体都能传声。', _i),
    StoryShot('E1-END', 4, '按钮：去观察', '先看看声音是怎么传的。', _c),
  ]),
  StorySegment('E2', '高低不齐', 'PH-202', [
    StoryShot('E2-S0', 6, '山谷里的音全走调', '这里的声音高低不对。', _h),
    StoryShot('E2-S1', 16, '粗细不同的弦；大字：频率，每秒振动的次数，单位 Hz', '振动越快，频率越高。', _i),
    StoryShot('E2-S2', 18, '弦拉紧，频率升高；慢放波形曲线', '频率越高，音调越高。', _h),
    StoryShot('E2-S3', 10, '小结画面', '音调由频率决定。', _i),
    StoryShot('E2-END', 4, '按钮：去调音', '去把音调准。', _c),
  ]),
  StorySegment('E3', '回声迷路', 'PH-203', [
    StoryShot('E3-S0', 6, '探索员喊一声，没听到回声', '喊一声，回声去哪了？', _i),
    StoryShot('E3-S1', 16, '声波碰山壁折回；大字：回声，声音遇到障碍物反射回来', '声音遇到山壁会反射，传回来就是回声。', _i),
    StoryShot('E3-S2', 16, '间隔太短时回声与原声混在一起', '间隔太短，回声和原声会混在一起。', _h),
    StoryShot('E3-S3', 14, '蝙蝠与测距仪回声定位；超声与次声的应用', '蝙蝠和测距仪都靠回声定位。', _i),
    StoryShot('E3-END', 4, '按钮：去找回声', '去把回声找回来。', _c),
  ]),
  StorySegment('E4', '安静下来', 'PH-204', [
    StoryShot('E4-S0', 6, '回声乱成一团，山谷很吵', '太吵了，怎么让它安静？', _i),
    StoryShot('E4-S1', 14, '分贝计指针匀速摆动；大字：分贝（dB）描述声音强弱', '分贝用来描述声音的强弱。', _i),
    StoryShot('E4-S2', 18, '声源处、传播中、人耳处三个降噪小场景依次出现', '可以在声源处、传播中、人耳处减弱噪声。', _h),
    StoryShot('E4-S3', 12, '回声回到正确时间，山谷恢复安静', '回声回来了，山谷安静了。', _c),
    StoryShot('E4-END', 4, '按钮：去挑战 Boss', '去挑战最后一关。', _c),
  ]),
];
