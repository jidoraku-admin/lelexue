// 概念动画 K6 斜面测速占位镜头表（PH-102-i，Refs #5 #1473）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k6.md（PH-116-b6）；不含停表读数细节、误差分析与图像。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k6InclineSegment = StorySegment('K6', '斜面测速', 'P2', [
  StoryShot('K6-S0', 6, '斜面、刻度尺、停表淡入；小车在顶端，停表 0.0 s', '小车从斜面滑下来，它的平均速度怎么测？', LampState.idle),
  StoryShot('K6-S1', 12, '刻度尺量出 1.60 m；停表标「测时间 t」；公式 v = s ÷ t', '用刻度尺量路程，用停表测时间，再用路程除以时间。', LampState.hint),
  StoryShot('K6-S2', 14, '全程 1.60 m、4.0 s；v = 1.60 m ÷ 4.0 s = 0.4 m/s；标注全程平均速度', '全程 1.6 米，用了 4 秒，平均速度是 0.4 米每秒。', LampState.hint),
  StoryShot('K6-S3', 16, '上半段 0.60 m、3.0 s → 0.2 m/s；下半段 1.00 m、1.0 s → 1.0 m/s；两张卡片并排', '分成上下两段：上半段 0.2 米每秒，下半段 1 米每秒，下半段更快。', LampState.hint),
  StoryShot('K6-S4', 6, '一张卡片被框出；提醒：算哪一段，用哪一段的路程和时间', '算哪一段，就用哪一段的路程和时间。', LampState.hint),
  StoryShot('K6-END', 4, '按钮：去测速', '路程除以时间，去试试吧。', LampState.cheer),
]);
