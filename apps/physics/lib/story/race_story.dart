// 赛道测速动画故事占位素材（PH-114-b，Refs #5 #1416）。
// 占位（决定 0052）：矩形、圆形加文字标注，不含插画、Lottie、Rive。
// 分镜与台词依据 docs/product/physics-ch1-story-race-timing.md（PH-114-a）。
// 视觉健康（0043）：仅静态画面；缓入缓出由 PH-114-c 接入时处理。
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../lamp/lamp_mascot.dart';

class StoryShot {
  const StoryShot(this.state, this.seconds, this.scene, this.subtitle, this.lamp);
  final String state; // 如 A1-S0、A1-END
  final int seconds;
  final String scene; // 画面占位文字
  final String subtitle;
  final LampState lamp;

  /// 字幕最短停留（0043）：字数 ÷ 4 秒且不少于 2 秒。
  double get minSubtitleSeconds {
    final t = subtitle.length / 4;
    return t < 2 ? 2 : t;
  }
}

class StorySegment {
  const StorySegment(this.id, this.title, this.level, this.shots);
  final String id;
  final String title;
  final String level;
  final List<StoryShot> shots;
  int get totalSeconds => shots.fold(0, (a, s) => a + s.seconds);
}

const _i = LampState.idle;
const _h = LampState.hint;
const _c = LampState.cheer;

const raceStory = <StorySegment>[
  StorySegment('A1', '计时器坏了', 'P1', [
    StoryShot('A1-S0', 8, '观测站赛道全景，计时器灰暗', '欢迎来到赛道观测站。', _i),
    StoryShot('A1-S1', 14, '小火花冲线，计时器显示 --.--', '计时器坏了，小火花跑得多快，没人知道。', _h),
    StoryShot('A1-S2', 18, '路程、时间、速度三词依次浮现', '想知道快慢，先量路程，再量时间。我们一步一步来。', _i),
    StoryShot('A1-S3', 12, '灯灯递出刻度尺', '先从最常用的尺子开始吧。', _c),
    StoryShot('A1-END', 6, '按钮：去量一量', '出发！', _c),
  ]),
  StorySegment('A2', '量一量跑道', 'P1', [
    StoryShot('A2-S0', 6, '跑道起点线与终点线', '你读准了尺子。现在量跑道。', _c),
    StoryShot('A2-S1', 16, '刻度尺读数 1.20 m（120 cm = 1.20 m）', '读数要带单位。1.20 m 和 120 cm 是同一个长度。', _i),
    StoryShot('A2-S2', 18, '斜面小车，路程 s = 0.90 m', '小车从斜面顶端到底端，这段长度叫路程。', _i),
    StoryShot('A2-S3', 12, '记录板：s = 0.90 m', '先把路程记下来，下一步量时间。', _h),
    StoryShot('A2-END', 6, '按钮：下一关', '走，去看小车。', _c),
  ]),
  StorySegment('A3', '小车下斜面', 'P2', [
    StoryShot('A3-S0', 6, '斜面顶端小车，停表归零', '现在量时间。', _i),
    StoryShot('A3-S1', 16, '小车下滑，停表读数 3.0 s', '松手时开始计时，到底端停止。用时 3.0 秒。', _i),
    StoryShot('A3-S2', 20, 'v = s ÷ t；0.90 m ÷ 3.0 s = 0.30 m/s', '速度等于路程除以时间：0.90 米除以 3.0 秒，等于 0.30 米每秒。', _i),
    StoryShot('A3-S3', 12, '斜面每秒前进约 0.3 m 的刻线', '0.30 米每秒，表示平均每秒前进 0.30 米。', _h),
    StoryShot('A3-END', 6, '按钮：去测速', '去测一测！', _c),
  ]),
  StorySegment('A4', '快慢变不变', 'P3', [
    StoryShot('A4-S0', 6, '直线赛道，时间标记 0、10、20、30 s', '小火花一路都一样快吗？', _i),
    StoryShot('A4-S1', 20, '表：每 10 s 都是 150 m；等长色带', '每 10 秒都走 150 米，相同时间走的路程相等，这是匀速。', _i),
    StoryShot('A4-S2', 20, '表：150 m、190 m、260 m；长短不一色带', '如果相同时间里走的路程不一样，就是变速。', _i),
    StoryShot('A4-S3', 8, '灯灯指向两张表', '先看每一段的路程，再下结论。', _h),
    StoryShot('A4-END', 6, '按钮：去判断', '轮到你了。', _c),
  ]),
  StorySegment('A5', '谁在动', 'P4', [
    StoryShot('A5-S0', 6, '慢速观光车，车内乘客，窗外有树', '同一辆车，谁在动？', _i),
    StoryShot('A5-S1', 16, '车内视角：乘客不动，树向后移', '以座位为参照物，乘客是静止的。', _i),
    StoryShot('A5-S2', 16, '站台视角：乘客前移，树不动', '以地面上的树为参照物，乘客是运动的。', _i),
    StoryShot('A5-S3', 12, '文字卡：参照物不同，结论可以不同', '运动和静止是相对的，要先说清楚以谁为参照物。', _h),
    StoryShot('A5-END', 12, '计时器亮起，显示小火花成绩', '计时器修好啦！最后一个挑战在等你。', _c),
  ]),
];

/// 单镜头占位画面：暖白底、深灰字，标注「占位」。
/// 第二章分镜静帧（PH-206）：分镜号 → 插画文件；无对应项的镜头仍用占位。
const echoShotArt = <String, String>{
  'E1-S1': 'e1-s1-string', 'E1-S2': 'e1-s2-vacuum-bell', 'E1-S3': 'e1-s3-media',
  'E2-S1': 'e2-s1-strings', 'E2-S2': 'e2-s2-tension', 'E2-S3': 'e2-s3-summary',
  'E3-S1': 'e3-s1-reflect', 'E3-S2': 'e3-s2-overlap', 'E3-S3': 'e3-s3-sonar',
  'E4-S1': 'e4-s1-decibel', 'E4-S2': 'e4-s2-three-places', 'E4-S3': 'e4-s3-quiet-valley',
  // 开场（S0）与收束（END）镜头共用场景底图（PH-U2-A-009）。
  'E1-S0': 'valley-bg', 'E1-END': 'valley-bg', 'E2-S0': 'valley-bg', 'E2-END': 'valley-bg',
  'E3-S0': 'valley-bg', 'E3-END': 'valley-bg', 'E4-S0': 'valley-bg', 'E4-END': 'valley-bg',
};

/// 第三章分镜静帧（PH-306）：分镜号 → 插画文件（F{段}-S1/S2/S3 → f{段}-s{n}）。
const frostShotArt = <String, String>{
  'F1-S1': 'f1-s1', 'F1-S2': 'f1-s2', 'F1-S3': 'f1-s3',
  'F2-S1': 'f2-s1', 'F2-S2': 'f2-s2', 'F2-S3': 'f2-s3',
  'F3-S1': 'f3-s1', 'F3-S2': 'f3-s2', 'F3-S3': 'f3-s3',
  'F4-S1': 'f4-s1', 'F4-S2': 'f4-s2', 'F4-S3': 'f4-s3',
  // 开场（S0）与收束（END）镜头共用场景底图（PH-U3-A-009）。
  'F1-S0': 'frost-bg', 'F1-END': 'frost-bg', 'F2-S0': 'frost-bg', 'F2-END': 'frost-bg',
  'F3-S0': 'frost-bg', 'F3-END': 'frost-bg', 'F4-S0': 'frost-bg', 'F4-END': 'frost-bg',
};

class StoryShotView extends StatelessWidget {
  const StoryShotView({super.key, required this.shot});
  final StoryShot shot;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF333333);
    final echo = echoShotArt[shot.state];
    final frost = frostShotArt[shot.state];
    final art = echo ?? frost;
    if (art != null) {
      final dir = echo != null ? 'ch2' : 'ch3';
      // 0043 视觉健康：镜头切换用 0.6 秒渐变（≥0.5 秒），系统减少动画时直接切换。
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      return Semantics(
        label: '${shot.state} 画面：${shot.scene}',
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 600),
          child: Container(
            key: ValueKey('$dir/$art'),
            color: const Color(0xFFFFF8EE),
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Expanded(child: SvgPicture.asset('assets/art/story/$dir/$art.svg', fit: BoxFit.contain)),
                const SizedBox(height: 4),
                Text(shot.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: ink, fontSize: 18)),
              ],
            ),
          ),
        ),
      );
    }
    return Semantics(
      label: '${shot.state} 占位画面：${shot.scene}',
      child: Container(
        color: const Color(0xFFFFF8EE),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('占位 ${shot.state}', style: const TextStyle(color: ink, fontSize: 12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LampMascot(state: shot.lamp, size: 72),
                const SizedBox(width: 16),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(border: Border.all(color: ink)),
                    child: Text(shot.scene, style: const TextStyle(color: ink, fontSize: 16)),
                  ),
                ),
              ],
            ),
            Text(shot.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: ink, fontSize: 18)),
          ],
        ),
      ),
    );
  }
}
