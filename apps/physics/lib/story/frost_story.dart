// 第三章动画故事「雾凇工坊」占位数据（PH-306，Refs #5 #2859）。
// 分镜依据 docs/product/physics-ch3-new-gameplay-design.md 第 5.3 节；美术与配音待 S-41，现按 0050 用占位。
// 视觉健康（0043）：无闪烁；炉火与冰晶高亮缓入缓出 0.5 秒以上，单段高亮至多 3 次；播放经 StoryChain（可跳过、可重看）。
// 第 3 段只做动画，不给真实烹饪操作。
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

/// 4 段，分别前置于第 1–4 节；level 为所挂接的任务行。
const frostStory = <StorySegment>[
  StorySegment('F1', '温度计失灵', 'PH-301', [
    StoryShot('F1-S0', 8, '工坊里温度计读数乱跳', '工坊的温度计失灵了。', _h),
    StoryShot('F1-S1', 16, '液柱受热上升，受冷下降', '液体受热膨胀，受冷收缩。', _i),
    StoryShot('F1-S2', 18, '冰水混合物与沸水旁各标一条刻线', '标准气压下，冰水混合物是 0 ℃，沸水是 100 ℃。', _i),
    StoryShot('F1-S3', 8, '温度计读数恢复稳定', '校准之后，读数就稳了。', _c),
    StoryShot('F1-END', 4, '按钮：去认识温度', '去认识温度。', _c),
  ]),
  StorySegment('F2', '海波与石蜡', 'PH-303', [
    StoryShot('F2-S0', 8, '两块料放进模拟炉', '海波和石蜡，一起进炉。', _i),
    StoryShot('F2-S1', 16, '海波熔化时，温度停在一个数', '海波熔化时，温度停在熔点。', _h),
    StoryShot('F2-S2', 18, '石蜡边软边升温，没有固定温度', '晶体有固定熔点，非晶体没有。', _i),
    StoryShot('F2-S3', 10, '灯灯把海波放进熔炉', '要稳定的熔点，就选海波。', _c),
    StoryShot('F2-END', 4, '按钮：去画曲线', '去画熔化曲线。', _c),
  ]),
  StorySegment('F3', '水开了', 'PH-304', [
    StoryShot('F3-S0', 8, '一锅水加热，冒出小气泡', '水加热，开始冒泡。', _i),
    StoryShot('F3-S1', 16, '沸腾之后，温度计读数不再升', '水沸腾后，温度不再升高。', _h),
    StoryShot('F3-S2', 18, '撤去热源，气泡消失，沸腾停止', '撤去热源，沸腾就停了。', _i),
    StoryShot('F3-S3', 10, '炉温稳定在一条水平线上', '沸腾要持续吸热，温度保持不变。', _c),
    StoryShot('F3-END', 4, '按钮：去看沸腾', '去看沸腾曲线。', _c),
  ]),
  StorySegment('F4', '雾凇出现', 'PH-305', [
    StoryShot('F4-S0', 8, '夜里寒气逼人，空中有水蒸气', '夜里很冷，空中有水蒸气。', _i),
    StoryShot('F4-S1', 16, '水蒸气直接变成冰晶', '气态直接变成固态，叫凝华。', _h),
    StoryShot('F4-S2', 18, '冰晶附在枝头，对照冰晶变回水蒸气', '固态直接变成气态，叫升华。', _i),
    StoryShot('F4-S3', 12, '三态循环示意图', '固、液、气三态，可以循环变化。', _i),
    StoryShot('F4-END', 4, '按钮：去排一排', '去排三态循环。', _c),
  ]),
];

/// 第三章配音资源路径（PH-306，Piper 生成，决定 0068）：分镜号 F1-S1 → assets/voice/ch3/f1-s1.mp3。
String frostVoiceAsset(String shotState) => 'assets/voice/ch3/${shotState.toLowerCase()}.mp3';
