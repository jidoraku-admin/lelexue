// 每课学习页配图（CH-71，视觉 v2 §4「学习内容图」）：每课 1 张原创扁平矢量图，
// 放在册目录 lesson/ 下；缺图时回退学科主插画，不显示占位字。
import 'package:flutter/widgets.dart';
import 'package:shared/widgets/scene_assets.dart';

import '../data/asset_paths.dart';
import 'resolved_svg.dart';
import 'unit_thumb.dart';

/// 课号 → 所在单元（统编版三年级上册）。
const lessonUnit = <int, int>{
  1: 1,
  2: 1,
  3: 1,
  4: 2,
  5: 2,
  6: 2,
  7: 2,
  8: 3,
  9: 3,
  10: 3,
  11: 4,
  12: 4,
  13: 4,
  14: 5,
  15: 5,
  16: 6,
  17: 6,
  18: 6,
  19: 6,
  20: 7,
  21: 7,
  22: 7,
  23: 8,
  24: 8,
  25: 8,
  26: 8,
};

/// 配图资源路径（不带包前缀）；未知课号返回回退图。
String lessonArtAsset(
  int lesson, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) {
  final u = lessonUnit[lesson];
  if (u == null) return unitThumbFallback;
  final dir = chineseVolumeDir(edition: edition, volume: volume);
  return '$dir/lesson/u$u-l$lesson.svg';
}

/// 学习页顶部配图。
class LessonArt extends StatelessWidget {
  const LessonArt({super.key, required this.lesson, this.height = 120});

  final int lesson;
  final double height;

  @override
  Widget build(BuildContext context) {
    // 登记了本课情景图（960×400）时按原比例完整显示，不裁主体；没有的课回退单元图（矢量）。
    final scene = lessonSceneArt(lesson);
    if (scene != null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            key: const ValueKey('lesson-scene-art'),
            aspectRatio: 960 / 400,
            child: ExcludeSemantics(child: scene),
          ),
        ),
      );
    }
    return SizedBox(
      height: height,
      // 单独运行时资源在本包根下；被 hub 引用时在 packages/lelexue_chinese 下，
      // 按 AssetManifest 一次选对键（CH-204），缺图回退主插画，不再先 404。
      child: ResolvedSvg(paths: [lessonArtAsset(lesson), unitThumbFallback]),
    );
  }
}

/// 本课情景图（SceneAssets 登记：scenes/chinese/lesson_uNN_lM.webp，M 为全册课号）；未登记返回 null。
Widget? lessonSceneArt(int lesson) {
  final u = lessonUnit[lesson];
  if (u == null) return null;
  return SceneAssets.lesson('chinese', u, lesson, fit: BoxFit.fill);
}
