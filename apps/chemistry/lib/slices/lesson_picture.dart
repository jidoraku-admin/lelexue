import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show SceneAssets;

import '../content/lessons.dart';

/// 本课的情景图（课 id 如 u02.l3、u04.a2）。
/// 图登记在 shared 的 SceneAssets：scenes/chemistry/lesson_uNN_lM.webp，
/// M 为这一课在本单元课表（[lessonsOfUnit]，教材顺序）里的序号，从 1 起。
/// 没有本课图时退回本单元场景图；都没有返回 null。
Widget? chemLessonPicture(
  BuildContext context,
  String lessonId, {
  Alignment alignment = const Alignment(0.6, 1),
  Key? key,
}) {
  final um = RegExp(r'^u0?(\d+)\.').firstMatch(lessonId);
  if (um == null) return null;
  final unit = int.parse(um.group(1)!);
  final index = lessonsOfUnit(unit).indexWhere((l) => l.id == lessonId) + 1;
  final img = SceneAssets.lessonOrUnit(
    'chemistry',
    unit,
    index,
    alignment: alignment,
  );
  return img == null ? null : KeyedSubtree(key: key, child: img);
}
