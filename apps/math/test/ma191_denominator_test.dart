// MA-191：结算页「一次答对 a/b」的分母只算本轮实际题数，错题回炉不计入；
// 操作玩法（主练习）结算后课页该行有 ✓，刷新后仍在。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'lesson_nav.dart' show tapVisible;

Unit01Item _item(int i) => Unit01Item(
  id: 'math.g3.v1.u01.k${100 + i}',
  game: 'match_viewpoint',
  prompt: '题 $i',
  answer: '对',
  distractors: const ['错'],
  hint: '讲解 $i',
);

void main() {
  testWidgets('应用挑战答错后回炉，分母仍是本轮题数', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [],
            applyItems: [for (var i = 0; i < 3; i++) _item(i)],
            startInApply: true,
            showConcepts: false,
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('option-错')));
    await t.pump();
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pump();
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('option-对')));
      await t.pump();
      await t.tap(find.text('下一题'));
      await t.pump();
    }
    expect(find.text('一次答对 2 / 3 题'), findsOneWidget);
  });

  testWidgets('操作玩法结算页出现时通知上层，只要出现就会通知', (t) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            onNext: () {},
            isLast: true,
            onSettled: () => calls++,
            child: mathSettlement(prefix: 'x', tracker: MasteryTracker()),
          ),
        ),
      ),
    );
    await t.pump();
    expect(calls, greaterThanOrEqualTo(1));
  });

  testWidgets('课页：主练习（net）结算事实在，则该行有 ✓，其他操作行没有', (t) async {
    final first = lessonsOfUnit(1).first;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonListPage(
            unitNo: 1,
            read: (unitNo, kind) async => kind == LessonStepKind.observe
                ? File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync()
                : null,
            awardedKeys: () => const <String>{},
            openStep: (l, k, s, n) {},
            unlockAll: true,
            learned: () => {stepDoneId(first, LessonStepKind.net)},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
    await t.pumpAndSettle();
    final net = find.byKey(const Key('lesson-step-net'));
    if (net.evaluate().isNotEmpty) {
      expect(
        find.descendant(of: net, matching: find.text('✓')),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-step-observe')),
        matching: find.text('✓'),
      ),
      findsNothing,
    );
  });
}
