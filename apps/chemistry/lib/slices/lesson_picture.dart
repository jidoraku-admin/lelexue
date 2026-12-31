import 'package:material_ui/material_ui.dart';

import 'chem_svg.dart';
import 'learn/lesson_stage.dart' show kStageScene;

/// 本课的情景图（课 id 如 u02.l3、u04.a2；图在 assets/rj/g9a/images/stage/，见 [kStageScene]）。
/// 没有这一课的图返回 null，由调用方退回单元场景图。
Widget? chemLessonPicture(
  BuildContext context,
  String lessonId, {
  Alignment alignment = const Alignment(0.6, 1),
  Key? key,
}) {
  final scene = kStageScene[lessonId];
  if (scene == null) return null;
  return Image(
    key: key,
    image: AssetImage(
      'assets/rj/g9a/images/stage/${scene.file}',
      bundle: ChemSvg.bundleFor(DefaultAssetBundle.of(context)),
    ),
    fit: BoxFit.cover,
    alignment: alignment,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
