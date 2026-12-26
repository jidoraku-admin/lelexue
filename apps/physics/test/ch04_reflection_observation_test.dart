import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/ch04_reflection_observation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/settlement_expect.dart';

void main() {
  final data = parseReflectionData(
    File('assets/pep/g8a/data/ch04-observation-reflection.json').readAsStringSync(),
  );

  test('关系由读数推出', () {
    expect(data.angles, [20, 30, 45, 60]);
    expect(data.overallRelation, AngleRelation.equal);
    expect(const ReflectionReading(30, 40).relation, AngleRelation.greater);
    expect(const ReflectionReading(30, 20).relation, AngleRelation.less);
    expect(isRelationCorrect(AngleRelation.equal, data), isTrue);
    expect(isRelationCorrect(AngleRelation.less, data), isFalse);
    expect(isDegreeCorrect(20, data.readingFor(20)), isTrue);
    expect(isDegreeCorrect(30, data.readingFor(20)), isFalse);
  });

  test('观测页文案来自数据，缺键解析即报错', () {
    expect(data.text('adjustHint'), '调节入射角（至少试 2 档）：');
    expect(data.relationLabel(AngleRelation.equal), '反射角等于入射角');
    expect(reflectionConclusion(AngleRelation.equal, data), startsWith('预测正确。'));
    expect(reflectionConclusion(AngleRelation.less, data), contains('想一想'));
    final j = jsonDecode(
      File('assets/pep/g8a/data/ch04-observation-reflection.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (j['texts'] as Map<String, dynamic>).remove('compare');
    expect(() => parseReflectionData(jsonEncode(j)), throwsFormatException);
  });

  test('至少调 2 档才可对照', () {
    expect(canCompare({20}), isFalse);
    expect(canCompare({20, 45}), isTrue);
  });

  test('5 道小题，4 个互不相同选项，答案下标在范围内', () {
    expect(data.questions.length, 5);
    for (final q in data.questions) {
      expect(q.options.toSet().length, 4);
      expect(q.answer, inInclusiveRange(0, 3));
      expect(q.isCorrect(q.answer), isTrue);
      expect(q.isCorrect((q.answer + 1) % 4), isFalse);
    }
  });

  testWidgets('先预测、调 2 档后才能对照', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch04ReflectionObservationPage(data: data)),
    );
    expect(find.byKey(const Key('refl-compare')), findsNothing);
    // 走查：预测前就要有图（镜面、法线、入射光线），题面说「图中灰线是法线」。
    expect(find.byKey(const Key('refl-diagram')), findsOneWidget);
    await tester.tap(find.byKey(const Key('refl-rel-equal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-deg-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-set-30')));
    await tester.pump();
    var btn = tester.widget<LxButton>(
      find.byKey(const Key('refl-compare')),
    );
    expect(btn.onPressed, isNull);
    await tester.tap(find.byKey(const Key('refl-set-45')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确。反射角'), findsOneWidget);
    expect(find.text('度数预测正确。'), findsOneWidget);
  });

  testWidgets('PH-IN-83：对照后走到结算页能看到乐乐、星级、下一步', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch04ReflectionObservationPage(data: data)),
    );
    await tester.tap(find.byKey(const Key('refl-rel-equal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-deg-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-set-30')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-set-45')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-compare')));
    await tester.pump();
    expectSettlementShown();
  });
}
