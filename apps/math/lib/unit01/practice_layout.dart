// 练习答题页的数学接线：版面件已抽到 packages/shared/lib/widgets/practice_templates.dart，
// 这里只留数学自己的取图与取课名。
// 宽屏（≥900）：左边一张题卡（题干+选项），右栏放「本课进度」和「本题考的知识点」；
// 窄屏：单列，进度与考点缩成一行小字。插画只用淡色横幅，不抢题目。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../catalog/math_catalog.dart';
import '../units/lesson_manifest.dart';

// 旧测试和页面仍从本文件取这两个名字。
export 'package:shared/widgets/practice_templates.dart'
    show PracticeOption, PracticeOptionState;

/// 本课场景图（没有本课图时退回单元图），没有就返回 null。
Widget? practiceSceneImage(int unitNo, int? lessonNo) =>
    (lessonNo == null ? null : SceneAssets.lesson('math', unitNo, lessonNo)) ??
    SceneAssets.unit('math', unitNo, alignment: const Alignment(0.7, 0));

/// 本课名与学习目标（目录里没有就为 null；目录未安装时也不报错）。
({String? name, String? goal}) practiceLessonInfo(int unitNo, int? lessonNo) {
  if (lessonNo == null || !MathCatalogRegistry.isInstalled) {
    return (name: null, goal: null);
  }
  String? name;
  for (final l in MathCatalogRegistry.current.lessons) {
    if (l.unitNo == unitNo && l.lessonNo == lessonNo) {
      name = l.name;
      break;
    }
  }
  return (name: name, goal: lessonGoal(unitNo, lessonNo));
}

