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

// 赛道测速故事脚本在 assets/data/story-ch01-race.json（PH-IN-24），由 story_data.dart 的 loadRaceStory 读取。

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
