// 概念动画 K1 长度测量占位镜头表（PH-101-d，Refs #5 #1467）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k1.md（PH-116-b1）；数值与 P1 第一题一致（1.00–3.45 cm）。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k1RulerSegment = StorySegment('K1', '长度测量', 'P1', [
  StoryShot('K1-S0', 6, '桌面上一把刻度尺，赛车停在尺旁', '想知道赛车有多长？先认识手里的尺子。', LampState.idle),
  StoryShot('K1-S1', 10, '放大 1 cm：10 小格，一小格 = 1 mm = 0.1 cm', '相邻两条刻线之间的距离，叫分度值。这把尺的分度值是 1 mm。', LampState.hint),
  StoryShot('K1-S2', 10, '左端对准 1.00 cm，右端在 3.4 与 3.5 之间，视线正对刻线', '眼睛正对刻线。右端过了 3.4 cm，还没到 3.5 cm。', LampState.hint),
  StoryShot('K1-S3', 12, '放大一小格：准确值 3.4 cm + 估读值 0.05 cm = 3.45 cm', '读到分度值，还要再估一位。右端在小格中间，估读为 3.45 cm。', LampState.cheer),
  StoryShot('K1-S4', 8, '3.45 cm − 1.00 cm = 2.45 cm', '长度 = 右端读数 − 左端读数，别忘了单位：2.45 cm。', LampState.hint),
  StoryShot('K1-END', 4, '按钮：去量一量', '认分度值、读准确值、估读一位。', LampState.cheer),
]);
