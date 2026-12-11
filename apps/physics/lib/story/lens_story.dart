// 第五章动画故事「显微花园」占位数据（PH-504，Refs #5 #2411）。
// 分镜与台词依据 docs/product/physics-ch5-new-gameplay-design.md 第 3.3 节（PH-RV-69 定稿）；美术待 S-41，现按 0050 用占位。
// 视觉健康（0043）：本数据不含闪烁；播放经 StoryChain/ConceptPlayer（可跳过、可重看）。
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

/// 4 段，分别前置于 PH-501 至 PH-504；level 为所挂接的任务行。
const lensStory = <StorySegment>[
  StorySegment('L1', '露珠里的世界', 'PH-501', [
    StoryShot('L1-S0', 8, '清晨的观测站花园，叶片上挂着露珠', '花园里有好多小东西，我们看不清。', _i),
    StoryShot('L1-S1', 14, '透过露珠，叶脉被放大', '透过露珠看叶脉，叶脉变大了。', _h),
    StoryShot('L1-S2', 18, '中间厚的玻璃把平行光聚到一点；大字：凸透镜，会聚', '中间厚的玻璃叫凸透镜，能把光会聚到一点。', _i),
    StoryShot('L1-S3', 12, '凸透镜与凹透镜截面对比', '中间薄的凹透镜，会把光线散开。', _i),
    StoryShot('L1-END', 4, '按钮：去认识透镜', '去认识透镜。', _c),
  ]),
  StorySegment('L2', '三件小工具', 'PH-502', [
    StoryShot('L2-S0', 6, '花园石桌上摆着三件小工具', '三件小工具，都用到凸透镜。', _i),
    StoryShot('L2-S1', 16, '照相机：物体离镜头很远，底片上成小像', '照相机：物体离得远，成倒立缩小的像。', _i),
    StoryShot('L2-S2', 16, '投影仪：片子靠近镜头，幕布上成大像', '投影仪：片子离得近，成倒立放大的像。', _h),
    StoryShot('L2-S3', 14, '放大镜：贴近叶片，看到正立放大的像', '放大镜：贴得很近，成正立放大的虚像。', _i),
    StoryShot('L2-END', 4, '按钮：去用一用', '去用一用。', _c),
  ]),
  StorySegment('L3', '找到小虫', 'PH-503', [
    StoryShot('L3-S0', 6, '叶片后面藏着一只小虫，很小', '小虫太小了，怎么找到它？', _h),
    StoryShot('L3-S1', 18, '灯灯前后移动放大镜；像由小变大，物距在刻度上标出', '放大镜离叶片越近，像越大。', _i),
    StoryShot('L3-S2', 16, '物距过焦点，像由倒立变正立；大字：焦点，一倍焦距', '过了焦点，像由倒立变成正立。', _h),
    StoryShot('L3-S3', 12, '小虫出现在清晰的像里', '看清了，小虫在这里。', _c),
    StoryShot('L3-END', 4, '按钮：去观察', '去观察成像规律。', _c),
  ]),
  StorySegment('L4', '模糊的眼睛', 'PH-504', [
    StoryShot('L4-S0', 6, '小朋友望向远处，字迹模糊', '远处的字看不清了。', _h),
    StoryShot('L4-S1', 16, '眼睛里晶状体像凸透镜，像成在视网膜之前', '眼睛像照相机，像落在视网膜前面，就模糊了。', _i),
    StoryShot('L4-S2', 18, '换上凹透镜镜片，像后移到视网膜上', '戴上凹透镜，把光散开一点，就清楚了。', _i),
    StoryShot('L4-S3', 10, '远处的字变清晰；预告牌：第六章 称一称', '看清了。下一章，我们去称一称。', _c),
    StoryShot('L4-END', 4, '按钮：去挑战 Boss', '去挑战最后一关。', _c),
  ]),
];
