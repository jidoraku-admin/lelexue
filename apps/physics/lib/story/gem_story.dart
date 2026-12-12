// 第六章动画故事「宝石称重」占位数据（PH-605，Refs #5 #2824）。
// 分镜依据 docs/product/physics-ch6-new-gameplay-design.md 第 3.3 节；美术与配音待 S-41，现按 0050 用占位。
// 视觉健康（0043）：无闪烁；水面与宝石光泽缓入缓出 0.5 秒以上，单段高亮至多 3 次；播放经 StoryChain（可跳过、可重看）。
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

/// 4 段，分别前置于第 1 节、第 2 节、PH-603 之前与之后；level 为所挂接的任务行。
const gemStory = <StorySegment>[
  StorySegment('M1', '失准的天平', 'PH-601', [
    StoryShot('M1-S0', 8, '集市上宝石商人的天平指针歪斜', '商人的天平歪了，先调平。', _h),
    StoryShot('M1-S1', 16, '游码归零，调节平衡螺母，指针停在中央', '称量前先把天平调平。', _i),
    StoryShot('M1-S2', 18, '宝石从集市搬到山顶，示数不变', '宝石搬到别处，质量不变。', _i),
    StoryShot('M1-S3', 10, '指针稳稳停住，称出宝石质量', '调平之后，才能称准。', _c),
    StoryShot('M1-END', 4, '按钮：去称一称', '去练习称量。', _c),
  ]),
  StorySegment('M2', '一样大的两块', 'PH-602', [
    StoryShot('M2-S0', 6, '摊位上两块一样大的宝石', '两块宝石一样大。', _i),
    StoryShot('M2-S1', 16, '一块放上天平很沉，另一块很轻', '一样大，称出来却不一样重。', _h),
    StoryShot('M2-S2', 18, '单位体积的质量不同，大字：密度', '单位体积的质量，叫密度。', _i),
    StoryShot('M2-S3', 12, '同种宝石，大小不同，比值相同', '同种物质，密度一定。', _c),
    StoryShot('M2-END', 4, '按钮：去认识密度', '去认识密度。', _c),
  ]),
  StorySegment('M3', '水里的秘密', 'PH-603', [
    StoryShot('M3-S0', 6, '不规则的宝石，没法直接量体积', '形状不规则，怎么量体积？', _h),
    StoryShot('M3-S1', 18, '量筒先读出水的体积，记下水面位置', '先读出水的体积。', _i),
    StoryShot('M3-S2', 18, '宝石缓缓放入，水面缓缓升高', '放入宝石，水面升高了。', _h),
    StoryShot('M3-S3', 12, '两次读数相减，得到宝石体积', '两次读数相减，就是体积。', _c),
    StoryShot('M3-END', 4, '按钮：去测密度', '去测一测密度。', _c),
  ]),
  StorySegment('M4', '真假揭晓', 'PH-605', [
    StoryShot('M4-S0', 6, '灯灯拿出称好的质量和量好的体积', '质量有了，体积也有了。', _i),
    StoryShot('M4-S1', 16, '用质量除以体积，算出密度', '质量除以体积，得到密度。', _i),
    StoryShot('M4-S2', 16, '与商人手册上的密度对照', '对照手册，看哪块对得上。', _h),
    StoryShot('M4-S3', 12, '真宝石被找出，集市重回安宁；全书收尾', '找到真宝石了！我们学完啦。', _c),
    StoryShot('M4-END', 4, '按钮：去挑战 Boss', '去挑战最后一关。', _c),
  ]),
];
