// 概念动画 K4 速度占位镜头表（PH-102-f，Refs #5 #1468）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k4.md（PH-116-b4）；不含平均/瞬时速度与单位换算。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k4SpeedSegment = StorySegment('K4', '速度', 'P2', [
  StoryShot('K4-S0', 6, '赛道起点，红车、蓝车并排', '红车和蓝车，谁跑得快？', LampState.idle),
  StoryShot('K4-S1', 12, '4 秒时红车 8 格、蓝车 6 格；结论卡：时间相同，路程长的快', '时间都是 4 秒，红车走得更远，红车快。', LampState.hint),
  StoryShot('K4-S2', 12, '两车各 6 格，红车 3 秒、蓝车 4 秒；结论卡：路程相同，用时短的快', '路程都是 6 格，红车用的时间短，红车快。', LampState.hint),
  StoryShot('K4-S3', 14, '红车 10 s 走 5 m；公式卡：v = s ÷ t，5 m ÷ 10 s = 0.5 m/s', '路程和时间都不同怎么比？用路程除以时间，就是速度。10 秒走 5 米，速度是 0.5 米每秒。', LampState.hint),
  StoryShot('K4-S4', 8, '大字：0.5 m/s，旁注每秒走 0.5 米', '0.5 米每秒，就是每秒走 0.5 米。速度越大，跑得越快。', LampState.idle),
  StoryShot('K4-END', 4, '按钮：去算速度', '速度等于路程除以时间。', LampState.cheer),
]);
