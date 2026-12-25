import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/game_kit/engines.dart';

List<BuildQuestion> _load() => parseBuildQuestions(
  File('assets/rj/g9a/data/chemistry_unit2_build.json').readAsStringSync(),
);

void main() {
  test('X4-4、X5-1 搭建题通过校验且引擎可完成', () {
    final qs = parseBuildQuestions(
      File('assets/rj/g9a/data/chemistry_unit4_5_build.json')
          .readAsStringSync(),
    );
    expect(qs.length, 2);
    for (final q in qs) {
      expect(q.safety, isNotEmpty);
      final e = DragBuildEngine()..start(q.toConfig(onAnswer: (_) {}));
      for (final en in q.solution.entries) {
        e.place(en.key, en.value);
      }
      expect(e.submit().completed, isTrue);
    }
  });

  test('数据通过校验且两道题的引擎可启动', () {
    final qs = _load();
    expect(qs.length, 2);
    for (final q in qs) {
      expect(q.parts.length, greaterThanOrEqualTo(q.slots.length));
      final e = DragBuildEngine()..start(q.toConfig(onAnswer: (_) {}));
      expect(e.tray.length, q.parts.length);
    }
    expect(qs[1].safety, isNotEmpty);
  });

  test('放错关键槽位上报 wrongCritical，改正后完成', () {
    final q = _load()[0];
    final answers = <bool>[];
    final e = DragBuildEngine()
      ..start(q.toConfig(onAnswer: (a) => answers.add(a.correct)));
    e.place('sl1', 'p1');
    e.place('sl2', 'p4');
    e.place('sl3', 'p5');
    e.place('sl4', 'p6');
    final bad = e.submit();
    expect(bad.completed, isFalse);
    expect(bad.wrongCritical, ['sl2']);
    e.clear();
    e.place('sl1', 'p1');
    e.place('sl2', 'p3');
    e.place('sl3', 'p5');
    e.place('sl4', 'p6');
    expect(e.submit().completed, isTrue);
    expect(answers, [false, true]);
  });

  test('含剂量的标签被拒绝', () {
    final raw =
        '''{"builds":[{"id":"x","knowledgePointId":"chemistry.g9.v1.u02.k002","level":2,"title":"t","explain":"e","answer":{"placements":{"s":"p"}},"extra":{"critical":[]},"options":{"slots":[{"id":"s","acceptsKind":["a"],"x":0,"y":0}],"parts":[{"id":"p","kind":"a","label":"盐水 20 mL"}]}}]}''';
    expect(() => parseBuildQuestions(raw), throwsFormatException);
  });

  test('solution 引用不存在的部件、加热仪器无 safety 均被拒绝', () {
    String raw(String part, String kind, String safety) =>
        '{"builds":[{"id":"x","knowledgePointId":"k","level":2,"title":"t","explain":"e","safety":"$safety","answer":{"placements":{"s":"$part"}},"extra":{"critical":[]},"options":{"slots":[{"id":"s","acceptsKind":["a","heater"],"x":0,"y":0}],"parts":[{"id":"p","kind":"$kind","label":"仪器"}]}}]}';
    expect(
      () => parseBuildQuestions(raw('zz', 'a', '')),
      throwsFormatException,
    );
    expect(
      () => parseBuildQuestions(raw('p', 'heater', '')),
      throwsFormatException,
    );
    expect(parseBuildQuestions(raw('p', 'heater', '不触碰灯焰')).length, 1);
  });

  testWidgets('页面：先读安全提示，再显示拖拽区', (tester) async {
    final q = _load()[1];
    await tester.pumpWidget(
      MaterialApp(
        home: BuildPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    expect(find.textContaining('安全提示'), findsOneWidget);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
  });

  testWidgets('C-IN-85：拖错出提示，全放对槽变绿并进结算页', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final q = _load()[0];
    await tester.pumpWidget(
      MaterialApp(
        home: BuildPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    await tester.pump();
    if (q.safety.isNotEmpty) {
      await tester.tap(find.text('我读完了'));
      await tester.pump();
    }
    Future<void> put(String slot, String part) async {
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }

    // 先放错一个关键槽，检查后出提示。
    await put('sl1', 'p1');
    await put('sl2', 'p4');
    await put('sl3', 'p5');
    await put('sl4', 'p6');
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.textContaining('还有槽位不对'), findsOneWidget);
    expect(find.text('撤回'), findsOneWidget);
    expect(find.text('清空'), findsOneWidget);
    // 改正后全对：出「答对」与结算入口，点进统一结算页。
    await tester.tap(find.text('清空'));
    await tester.pump();
    await put('sl1', 'p1');
    await put('sl2', 'p3');
    await put('sl3', 'p5');
    await put('sl4', 'p6');
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.textContaining('装配正确'), findsOneWidget);
    // 槽全对时每个槽都是绿底，与「装配正确」一致，无红槽。
    for (final id in ['sl1', 'sl2', 'sl3', 'sl4']) {
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byKey(ValueKey('slot-$id')),
          matching: find.byType(Container),
        ),
      );
      expect(
        (box.decoration as BoxDecoration).color,
        const Color(0xFFDFF5E1),
        reason: '槽 $id 应为绿底',
      );
    }
    await tester.tap(find.byKey(const Key('build-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    // 决定 0094：拖拽搭建（BuildPage）结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/build_page_settlement.png'),
    );
  });
}
