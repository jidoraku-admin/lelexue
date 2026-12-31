import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/ui/reading_page.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show ChoiceTile, FeedbackSheet, LessonScaffold, SettlementPanel;

ReadingData loadReading() => ReadingData.fromJson(
  (jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>)['stepD_reading']
      as Map<String, dynamic>,
);

void main() {
  test('CH-263：八个单元的阅读题每题都有讲解，且讲解不是空话', () {
    var total = 0;
    for (var u = 1; u <= 8; u++) {
      final data = ReadingData.fromJson(
        (jsonDecode(
              File('$testVolumeDir/chinese-unit$u.json').readAsStringSync(),
            ) as Map<String, dynamic>)['stepD_reading']
            as Map<String, dynamic>,
        unit: u,
      );
      for (final q in data.questions) {
        total++;
        expect(q.why, isNotNull, reason: 'u$u ${q.id} 缺讲解');
        expect(q.why!.length, greaterThanOrEqualTo(12), reason: 'u$u ${q.id}');
        expect(q.why!.endsWith('。'), isTrue, reason: 'u$u ${q.id} 应以句号结尾');
      }
    }
    expect(total, 45);
  });

  testWidgets('阅读选择：先选错、再选对，进度加一并上报', (tester) async {
    final data = loadReading();
    final answers = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ReadingPage(data: data, onAnswer: answers.add),
      ),
    );

    final q = data.questions.first;
    final wrong = (q.answerIndex + 1) % q.options.length;
    await tester.tap(find.byKey(ValueKey('reading-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('点「我知道了」'), findsOneWidget);
    // CH-262：答错要告诉学生答案。
    expect(
      find.textContaining('这题的答案是「${q.options[q.answerIndex]}」'),
      findsOneWidget,
    );
    // CH-263：再给一句讲解：为什么是这个答案、依据在短文哪一句。
    expect(q.why, isNotNull);
    expect(find.textContaining(q.why!), findsOneWidget);
    expect(answers.single.correct, isFalse);
    expect(answers.single.itemId, q.id);

    // 讲解框现在在题卡下面随内容滚动：先滚到可见再点。
    await tester.ensureVisible(find.byKey(const Key('feedback-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feedback-continue')));
    await tester.pump();
    expect(find.byKey(const Key('feedback-continue')), findsNothing);
    final q2 = data.questions[1];
    await tester.tap(find.byKey(ValueKey('reading-option-${q2.answerIndex}')));
    await tester.pump();
    expect(find.text('对了！'), findsOneWidget);
    expect(answers.last.correct, isTrue);
    expect(answers.last.itemId, q2.id);
    expect(find.text('已完成 1 / ${data.questions.length}'), findsOneWidget);
    expect(find.byType(LessonScaffold), findsOneWidget);
    expect(find.byType(ChoiceTile), findsWidgets);
    expect(find.byType(FeedbackSheet), findsOneWidget);
  });

  testWidgets('阅读选择：答完走到共通结算页（CH-139）', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = loadReading();
    await tester.pumpWidget(
      MaterialApp(
        home: ReadingPage(data: data, onAnswer: (_) {}),
      ),
    );
    for (final q in data.questions) {
      final f = find.byKey(ValueKey('reading-option-${q.answerIndex}'));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
    }
    expect(find.byType(SettlementPanel), findsOneWidget);
    // CH-182③：结算页不再叠底部绿条。
    expect(find.byType(FeedbackSheet), findsNothing);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_reading_settlement.png'),
    );
    expect(find.byKey(const ValueKey('restart')), findsNothing);
    // CH-140：统一结算页有「下一步」，学到内容可点开。
    expect(find.text('下一步'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    final first = data.questions.first;
    // 题目和答案分两行写在同一条里：「题目\n答案：xxx」。
    final item = find.text(
      '${first.question}\n答案：${first.options[first.answerIndex]}',
    );
    await tester.ensureVisible(item);
    expect(item, findsOneWidget);
    await tester.tap(item);
    await tester.pump();
    final why = (first.why?.isNotEmpty ?? false) ? first.why! : '再读一读短文，找找依据。';
    expect(find.text(why), findsOneWidget);
  });
}
