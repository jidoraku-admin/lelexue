// 赛道测速动画故事占位素材（PH-114-b，Refs #5 #1416）；脚本已移到 assets/pep/g8a/data/story-ch01-race.json（PH-IN-24）。
// 占位（决定 0052）：矩形、圆形加文字标注，不含插画、Lottie、Rive。
// 分镜与台词依据 docs/product/physics-ch1-story-race-timing.md（PH-114-a）。
// 视觉健康（0043）：仅静态画面；缓入缓出由 PH-114-c 接入时处理。
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../lamp/lamp_mascot.dart';

class StoryShot {
  const StoryShot(this.state, this.seconds, this.scene, this.subtitle, this.lamp, {this.art, this.texts});
  final String state; // 如 A1-S0、A1-END
  final int seconds;
  final String scene; // 画面占位文字
  final String subtitle;
  final LampState lamp;

  /// 分镜静帧：`<目录>/<文件名>`（assets/art/story 下的 SVG，不含扩展名）；无则显示占位画面（数据文件 `art` 字段）。
  final String? art;

  /// 画面标注模板（数据文件 `shotTexts`：artLabel、placeholderLabel、placeholderTag；占位符 {state}、{scene}）；缺省时只用 id 与画面描述。
  final Map<String, String>? texts;

  String _fill(String key, String fallback) => (texts?[key] ?? fallback)
      .replaceAll('{state}', state)
      .replaceAll('{scene}', scene);

  String get artLabel => _fill('artLabel', '{state} {scene}');
  String get placeholderLabel => _fill('placeholderLabel', '{state} {scene}');
  String get placeholderTag => _fill('placeholderTag', '{state}');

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

/// 单镜头画面：数据带 `art` 时显示插画，否则显示占位（暖白底、深灰字，标注「占位」）。
class StoryShotView extends StatelessWidget {
  const StoryShotView({super.key, required this.shot});
  final StoryShot shot;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF333333);
    final art = shot.art;
    if (art != null) {
      // 0043 视觉健康：镜头切换用 0.6 秒渐变（≥0.5 秒），系统减少动画时直接切换。
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      return Semantics(
        label: shot.artLabel,
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 600),
          child: Container(
            key: ValueKey(art),
            color: const Color(0xFFFFF8EE),
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Expanded(child: SvgPicture.asset('assets/art/story/$art.svg', fit: BoxFit.contain)),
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
      label: shot.placeholderLabel,
      child: Container(
        color: const Color(0xFFFFF8EE),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(shot.placeholderTag, style: const TextStyle(color: ink, fontSize: 12)),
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
