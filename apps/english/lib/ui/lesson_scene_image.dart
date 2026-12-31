import 'package:material_ui/material_ui.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../domain/learn_pictures.dart';

/// 课图（960×400）：整张按原比例显示，窄屏和宽屏都不裁，人物的头和脚都在画面里。
/// 没有这一课的图、或不是缺省册时不占位。
class LessonSceneImage extends StatelessWidget {
  const LessonSceneImage({
    super.key,
    required this.lessonId,
    this.learn = false,
    this.radius = 12,
    this.maxHeight,
  });

  final String lessonId;
  final bool learn;
  final double radius;

  /// 图的最大高度；比整宽矮时按比例收窄并居中，不裁切。
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final asset = englishVolume.isDefault
        ? lessonSceneAsset(lessonId, learn: learn)
        : null;
    if (asset == null) return const SizedBox.shrink();
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: 960 / 400,
        child: Image.asset(
          asset,
          bundle: englishBundle,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    final h = maxHeight;
    if (h == null) return image;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: h * 960 / 400),
        child: image,
      ),
    );
  }
}
