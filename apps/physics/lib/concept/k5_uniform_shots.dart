// 概念动画 K5 匀速与变速占位镜头表（PH-103-c，Refs #5 #1472）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k5.md（PH-116-b5）；不含平均速度、图像、加速度。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k5UniformSegment = StorySegment('K5', '匀速与变速', 'P3', [
  StoryShot('K5-S0', 6, '赛道、记录表，绿车与橙车停在起点线', '绿车和橙车，哪辆在匀速跑？', LampState.idle),
  StoryShot('K5-S1', 14, '绿车每秒记一行：累计 0、3、6、9、12 m；每秒路程 3、3、3、3 m', '每过 1 秒，绿车都走 3 米，相同时间走的路程相等。', LampState.hint),
  StoryShot('K5-S2', 14, '橙车每秒记一行：累计 0、1、4、9、16 m；每秒路程 1、3、5、7 m', '橙车每秒走的路程一次比一次多，相同时间走的路程不相等。', LampState.hint),
  StoryShot('K5-S3', 12, '两表并排；结论卡：相等 → 匀速直线运动，不等 → 变速直线运动', '判断的方法：先分成相同的时间，再比每段的路程。相等是匀速，不相等是变速。', LampState.hint),
  StoryShot('K5-S4', 6, '表中一行被框出，旁注时间间隔', '比的时候，每一段的时间要一样长。', LampState.hint),
  StoryShot('K5-END', 4, '按钮：去判断', '先看时间间隔，再比每段路程。', LampState.cheer),
]);
