// MA-191：基础练习做完后课星级落库；用同一份存储重建入口（相当于刷新）后保持。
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

String _stars(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('lesson-stars-2-3'))).data!;

Future<void> _openIsland2(
  WidgetTester tester,
  InMemoryProgressStorage storage,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: mathEntryForTest(
        userId: UserId('ma191-refresh'),
        playIsland1Intro: false,
        storage: storage,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.byKey(const Key('math-island-2')), 100);
  await tester.tap(find.byKey(const Key('math-island-2')));
  await tester.pumpAndSettle();
}

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;
  testWidgets('2-3 基础练习做完后，重建入口星级仍是这一课最好的一次（全对＝★★★）', (tester) async {
    final basic = _answers('assets/pep/g3a/data/math-g3-unit02-items.json');
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('ma191-refresh'),
    ).save(const MathProgress(xp: 30).toLedger());
    await _openIsland2(tester, storage);
    expect(_stars(tester), '☆☆☆');
    await enterLessonStep(tester, 2, 3);
    var n = 0;
    while (n < 80 && find.byKey(const Key('prompt')).evaluate().isNotEmpty) {
      final p = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
      await tester.tap(find.byKey(Key('option-${basic[p]}')));
      await tester.pumpAndSettle();
      await tapNext(tester);
      await tester.pumpAndSettle();
      n++;
    }
    await goBack(tester);
    await tester.pumpAndSettle();
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(_stars(tester), '★★★');

    // 刷新：丢掉整棵树，用同一份存储重建。
    await tester.pumpWidget(const SizedBox());
    await _openIsland2(tester, storage);
    expect(_stars(tester), '★★★');
  });
}
