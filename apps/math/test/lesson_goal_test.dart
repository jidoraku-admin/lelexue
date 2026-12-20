import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:material_ui/material_ui.dart';

// MA-51：课页第一屏显示本课学习目标；目标来自目录数据，缺数据不报错。
void main() {
  Future<Widget> page(LessonSpec lesson) async {
    final catalog = await LessonCatalog.load(1, (u, k) async => null);
    return MaterialApp(
      home: LessonStepsPage(
        lesson: lesson,
        catalog: catalog,
        openStep: (a, b, c) {},
      ),
    );
  }

  testWidgets('第一单元每课都有「学完你能」开头的目标句', (t) async {
    for (final l in lessonsOfUnit(1)) {
      expect(l.goal, isNotNull, reason: '第 ${l.lessonNo} 课缺目标');
      final w = await t.runAsync(() => page(l));
      await t.pumpWidget(w!);
      final text = t.widget<Text>(find.byKey(const Key('lesson-goal'))).data!;
      expect(text.startsWith('学完你能'), isTrue);
      expect(text, l.goal);
    }
  });

  testWidgets('缺目标数据：不显示目标句，页面不报错', (t) async {
    final src = lessonsOfUnit(1).first;
    final l = LessonSpec(
      unitNo: src.unitNo,
      lessonNo: src.lessonNo,
      name: src.name,
      kps: src.kps,
      kpPrefix: src.kpPrefix,
    );
    final w = await t.runAsync(() => page(l));
    await t.pumpWidget(w!);
    expect(find.byKey(const Key('lesson-goal')), findsNothing);
    expect(t.takeException(), isNull);
  });
}
