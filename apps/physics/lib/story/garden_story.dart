// 第五章动画故事「显微花园」占位数据（PH-504，Refs #5）。
// 分镜依据 docs/product/physics-ch5-new-gameplay-design.md 第 3.3 节；美术与配音待 S-41，现按 0050 用占位。
// 视觉健康（0043）：本数据不含闪烁；光斑与焦点高亮缓入缓出 0.5 秒以上、单段至多 3 次；
// 播放经 StoryChain/ConceptPlayer（可跳过、可重看）。
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

/// 4 段，分别前置于 PH-501 至 PH-504；level 为所挂接的任务行。
const gardenStory = <StorySegment>[
  StorySegment('G1', '露珠里的世界', 'PH-501', [
    StoryShot('G1-S0', 8, '观测站花园，小虫太小看不清', '花园里有只小虫，看不清它。', _i),
    StoryShot('G1-S1', 14, '露珠让叶脉变大；慢速缓入的光斑', '透过露珠，叶脉变大了。', _h),
    StoryShot('G1-S2', 16, '中间厚的玻璃把平行光聚到一点；大字：凸透镜，会聚', '中间厚的玻璃能把光聚到一点，叫凸透镜。', _i),
    StoryShot('G1-S3', 12, '中间薄的玻璃让光散开；大字：凹透镜，发散', '中间薄的玻璃让光散开，叫凹透镜。', _i),
    StoryShot('G1-END', 4, '按钮：去认识透镜', '去认识透镜。', _c),
  ]),
  StorySegment('G2', '三件小工具', 'PH-502', [
    StoryShot('G2-S0', 8, '灯灯摆出三件工具', '灯灯带来三件小工具。', _i),
    StoryShot('G2-S1', 14, '照相机：物体离得远，成缩小的像', '照相机：物体离得远，像缩小。', _i),
    StoryShot('G2-S2', 16, '投影仪：物体离得近些，成放大的像', '投影仪：物体靠近些，像放大。', _h),
    StoryShot('G2-S3', 12, '放大镜：物体很近，成正立放大的虚像', '放大镜：物体很近，像正立放大。', _i),
    StoryShot('G2-END', 4, '按钮：去看应用', '去看透镜的应用。', _c),
  ]),
  StorySegment('G3', '找到小虫', 'PH-503', [
    StoryShot('G3-S0', 8, '灯灯拿起放大镜', '灯灯拿起放大镜找小虫。', _i),
    StoryShot('G3-S1', 14, '放大镜前后移动，像由小变大', '放大镜离得越近，像越大。', _h),
    StoryShot('G3-S2', 16, '越过焦点，像由倒立变为正立；焦点缓入缓出高亮一次', '过了焦点，倒立的像变成正立的像。', _h),
    StoryShot('G3-S3', 12, '看清小虫，画面定格', '终于看清了小虫。', _c),
    StoryShot('G3-END', 4, '按钮：去观测', '去自己试一试。', _c),
  ]),
  StorySegment('G4', '模糊的眼睛', 'PH-504', [
    StoryShot('G4-S0', 8, '小朋友看远处模糊', '小朋友看远处，模模糊糊。', _h),
    StoryShot('G4-S1', 14, '光线聚在视网膜前；大字：近视', '像成在视网膜前，是近视。', _i),
    StoryShot('G4-S2', 16, '换上凹透镜镜片，像落回视网膜，恢复清晰', '戴上凹透镜，像回到视网膜上。', _h),
    StoryShot('G4-S3', 12, '预告：天平与小球，第六章「称一称」', '下一站：称一称。', _c),
    StoryShot('G4-END', 4, '按钮：去挑战 Boss', '去挑战最后一关。', _c),
  ]),
];
