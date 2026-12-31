// MA-191：第 2 单元（非第 1 单元入口）基础练习 + 应用挑战做完，
// 回到课列表后课卡仍显示最好一次得星 ★★★；应用挑战单独做完只记 2★ 级别经验，不跳过 1★。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'back_helper.dart';
import 'lesson_nav.dart';

Map<String, String> _answers(String file) {
  final raw = jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
  final out = <String, String>{};
  for (final i in raw['items'] as List) {
    final opts = i['options'] as List;
    out[i['stem']['text'] as String] =
        opts[i['answer']['index'] as int]['text'] as String;
  }
  return out;
}

Future<void> _playAll(WidgetTester tester, Map<String, String> answers) async {
  var n = 0;
  while (n < 80) {
    // MA-302：应用挑战分局，局间点「下一局」继续。
    final next = find.byKey(const Key('apply-next-round'));
    if (next.evaluate().isNotEmpty) {
      await tester.tap(next);
      await tester.pumpAndSettle();
      continue;
    }
    if (find.byKey(const Key('prompt')).evaluate().isEmpty) break;
    final p = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
    await tester.tap(find.byKey(Key('option-${answers[p]}')));
    await tester.pumpAndSettle();
    await tapNext(tester);
    await tester.pumpAndSettle();
    n++;
  }
}

String _stars(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('lesson-stars-2-3'))).data!;

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;
  testWidgets('2-3 基础练习全对 ★★★（最好一次得星），再做应用挑战星数不降', (tester) async {
    final basic = _answers('assets/pep/g3a/data/math-g3-unit02-items.json');
    final apply = _answers(
      'assets/pep/g3a/data/math-g3-unit02-apply-items.json',
    );
    final storage = InMemoryProgressStorage();
    // 第 2 岛 2 级开放：先放入 30 点经验。
    await MathProgressRepository(
      storage,
      userId: UserId('ma191-test'),
    ).save(const MathProgress(xp: 30).toLedger());
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('ma191-test'),
          playIsland1Intro: false,
          storage: storage,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('math-island-2')),
      100,
    );
    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(_stars(tester), '☆☆☆');

    await enterLessonStep(tester, 2, 3);
    await _playAll(tester, basic);
    await goBack(tester);
    await tester.pumpAndSettle();
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(_stars(tester), '★★★');

    await enterLessonStep(tester, 2, 3, step: 'apply');
    // 应用挑战已分局：每局做完点「下一局」，直到总结页。
    await _playAll(tester, apply);
    var rounds = 0;
    while (find.byKey(const Key('apply-next-round')).evaluate().isNotEmpty &&
        rounds < 20) {
      await tester.tap(find.byKey(const Key('apply-next-round')));
      await tester.pumpAndSettle();
      await _playAll(tester, apply);
      rounds++;
    }
    expect(find.byKey(const Key('apply-summary')), findsOneWidget);
    await goBack(tester);
    await tester.pumpAndSettle();
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(_stars(tester), '★★★');

    // 刷新：丢掉整棵树，用同一份存储重建；星级保持。
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('ma191-test'),
          playIsland1Intro: false,
          storage: storage,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('math-island-2')),
      100,
    );
    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(_stars(tester), '★★★');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma191_unit2_refresh_stars.png'),
    );
  });
}
