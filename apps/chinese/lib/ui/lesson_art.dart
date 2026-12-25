// 每课学习页配图（CH-71，视觉 v2 §4「学习内容图」）：每课 1 张原创扁平矢量图，
// 放在册目录 lesson/ 下；缺图时回退学科主插画，不显示占位字。
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/asset_paths.dart';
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
  Widget build(BuildContext context) => SizedBox(
    height: height,
    // 单独运行时资源在本包根下；被 hub 引用时在 packages/lelexue_chinese 下，
    // 先试原路径，读不到再试包路径，最后回退主插画，避免 hub 里顶部留白。
    child: SvgPicture.asset(
      lessonArtAsset(lesson),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SvgPicture.asset(
        lessonArtAsset(lesson),
        package: 'lelexue_chinese',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => SvgPicture.asset(
          unitThumbFallback,
          package: 'lelexue_chinese',
          errorBuilder: (_, _, _) => SvgPicture.asset(unitThumbFallback),
        ),
      ),
    ),
  );
}
