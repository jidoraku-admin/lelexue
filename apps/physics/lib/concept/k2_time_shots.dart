// 概念动画 K2 时间测量占位镜头表（PH-102-c，Refs #5 #1462）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k2.md（PH-116-b2）；只示范计时步骤，不出读数题（#5 决定）。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k2TimeSegment = StorySegment('K2', '时间测量', 'P2', [
  StoryShot('K2-S0', 6, '斜面顶端小车，停表显示 0.0', '想知道小车滑下来用了多久？先认识计时的工具。', LampState.idle),
  StoryShot('K2-S1', 10, '标注：秒（s）；1 min = 60 s', '时间的单位是秒，符号是 s。1 分钟等于 60 秒。', LampState.hint),
  StoryShot('K2-S2', 8, '停表归零，小车在起点', '第一步：先归零，把小车放在起点。', LampState.hint),
  StoryShot('K2-S3', 14, '松手同时开始，到底端同时停止，显示 3.0 s', '第二步：松手的同时开始。第三步：到底端的同时停止。用时 3.0 秒。', LampState.idle),
  StoryShot('K2-S4', 6, '记录板：t = 3.0 s', '记下时间别忘了单位：t = 3.0 s。', LampState.hint),
  StoryShot('K2-END', 4, '按钮：去测速', '归零、同时开始、同时停止。', LampState.cheer),
]);
