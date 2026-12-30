import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_sublimation_page.dart';
import 'package:lelexue_physics/ch03_sublimation_questions.dart';
import 'package:lelexue_physics/mastery/mastery_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

final level = parseSublimationLevel(
  File('assets/pep/g8a/data/ch03-sublimation-concept.json').readAsStringSync(),
);
final ch03SublimationSortQuestions = level.sorts;
final ch03SublimationChoice = level.choice;

void main() {
  test('4 道排序题映射为 cyclic SortConfig，数据自洽', () {
    expect(ch03SublimationSortQuestions.length, 4);
    for (final q in ch03SublimationSortQuestions) {
      final c = q.toConfig(onAnswer: (_) {});
      expect(c.mode, SortMode.cyclic);
      expect(c.lockCorrect, isFalse);
      expect(c.critical, isEmpty);
      expect(c.groups, isEmpty);
      expect(c.items.every((i) => i.hint != null), isTrue, reason: q.id);
      final e = SortEngine()..start(c);
      expect(e.order.toSet(), q.ring.toSet());
    }
  });

  test('任意旋转算对，反向不算对', () {
    final q = ch03SublimationSortQuestions[0];
    final e = SortEngine()..start(q.toConfig(onAnswer: (_) {}));
    final rot = [...q.ring.sublist(2), ...q.ring.sublist(0, 2)];
    for (var i = 0; i < rot.length; i++) {
      e.move(e.order.indexOf(rot[i]), i);
    }
    expect(e.submit().completed, isTrue);

    final e2 = SortEngine()..start(q.toConfig(onAnswer: (_) {}));
    final rev = q.ring.reversed.toList();
    for (var i = 0; i < rev.length; i++) {
      e2.move(e2.order.indexOf(rev[i]), i);
    }
    expect(e2.submit().completed, isFalse);
  });

  test('数据格式：缺字段或下标越界时抛出异常', () {
    expect(
      () => parseSublimationLevel('{"id":"x"}'),
      throwsA(isA<Exception>()),
    );
    expect(
      () => parseSublimationLevel(
        File('assets/pep/g8a/data/ch03-sublimation-concept.json')
            .readAsStringSync()
            .replaceFirst('"answer": 3', '"answer": 9'),
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('选择题只有凝华判对', () {
    final q = ch03SublimationChoice;
    expect(q.options[q.correctIndex], '凝华');
    expect(q.judge(q.correctIndex), isTrue);
    expect(q.judge((q.correctIndex + 1) % q.options.length), isFalse);
  });

  testWidgets('页面：第一题摆好后可进入下一题', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch03SublimationPage(level: level)),
    );
    expect(find.text('第 1 / 5 题'), findsOneWidget);
    expect(find.byKey(const Key('ch3s5-next')), findsNothing);
    final q = ch03SublimationSortQuestions[0];
    for (var pos = 0; pos < q.ring.length; pos++) {
      final labels = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          if (q.ring.contains(t.data)) t.data!,
      ];
      if (labels[pos] != q.ring[pos]) {
        await tester.tap(find.text(labels[pos]));
        await tester.pump();
        await tester.tap(find.text(q.ring[pos]));
        await tester.pump();
      }
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.byKey(const Key('ch3s5-next')), findsOneWidget);
  });

  test('星级结算：5 题全对判 2★，答错 2 题不足 2★（PH-305）', () {
    expect(
      starsEarned(
        kind: MasteryKind.application,
        results: [true, true, true, true, true],
      ),
      2,
    );
    expect(
      starsEarned(
        kind: MasteryKind.application,
        results: [true, true, true, false, false],
      ),
      0,
    );
  });

  testWidgets('页面：排序题先答错一次再答对，错误计入作答（PH-305）', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch03SublimationPage(level: level)),
    );

    Future<void> solve(dynamic q) async {
      for (var pos = 0; pos < q.ring.length; pos++) {
        final labels = [
          for (final t in tester.widgetList<Text>(find.byType(Text)))
            if (q.ring.contains(t.data)) t.data!,
        ];
        if (labels[pos] != q.ring[pos]) {
          await tester.tap(find.text(labels[pos]));
          await tester.pump();
          await tester.tap(find.text(q.ring[pos] as String));
          await tester.pump();
        }
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
    }

    // 第 1 题先直接检查（乱序，判错），再摆对。
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.byKey(const Key('ch3s5-next')), findsNothing);
    for (final q in ch03SublimationSortQuestions) {
      await solve(q);
      await tester.tap(find.byKey(const Key('ch3s5-next')));
      await tester.pump();
    }
    await tester.tap(
      find.byKey(Key('ch3s5-option-${ch03SublimationChoice.correctIndex}')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('ch3s5-next')));
    await tester.pump();
    // 每题只记第一次：5 题 4 对 1 错（80%）→ 过关；结算不再出现「4/6」（PH-IN-173）。
    expect(find.textContaining('应用关已通过'), findsOneWidget);
    expect(find.textContaining('/ 6'), findsNothing);
    expect(find.textContaining('/6'), findsNothing);
    expect(find.textContaining('4 / 5'), findsWidgets);
  });
}
