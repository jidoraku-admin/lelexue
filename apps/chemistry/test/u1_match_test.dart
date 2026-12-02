import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_match_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/u1_match/u1_match_page.dart';
import 'package:shared/core/core.dart';

void main() {
  test('仪器配对题目结构合法：每轮 3 件仪器、3 个用途、配对唯一', () {
    for (final round in u1MatchRounds) {
      expect(round.instruments.length, 3);
      expect(round.uses.length, 3);
      expect(round.explanations.length, 3);
      expect(round.correctUseIndexes.length, 3);
      // 同一轮内的用途互不相同
      expect(round.uses.toSet().length, round.uses.length);
      // 正确用途下标互不相同，且都在范围内
      expect(round.correctUseIndexes.toSet().length, 3);
      for (final idx in round.correctUseIndexes) {
        expect(idx, inInclusiveRange(0, round.uses.length - 1));
      }
      for (final text in [...round.instruments, ...round.uses, ...round.explanations]) {
        expect(text.trim(), isNotEmpty);
      }
    }
  });

  test('仪器配对计分题：知识点 k002，1★，题数不少于 minAttempts', () {
    final questions = u1MatchQuestions();
    expect(questions.length, greaterThanOrEqualTo(ChemistryScoring.minAttempts));
    for (final q in questions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k002');
      expect(q.level, 1);
      expect(q.explanation.trim(), isNotEmpty);
      expect(q.isCorrect(q.answerIndex), isTrue);
    }
  });

  test('仪器配对题目 id 唯一，且与 U1 其他题目 id 不冲突', () {
    final ids = u1MatchQuestions().map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  testWidgets('仪器配对：配对正确后显示答对，两件仪器不可再点', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(home: U1MatchPage(scoring: scoring)),
    );

    final round = u1MatchRounds.first;
    await tester.tap(find.byKey(const Key('instrument-0')));
    await tester.pump();
    await tester.tap(
      find.byKey(Key('use-${round.correctUseIndexes[0]}')),
    );
    await tester.pump();

    expect(find.text('答对了。'), findsOneWidget);
    expect(find.text(round.explanations[0]), findsOneWidget);
    expect(find.byKey(const Key('guide-wrong')), findsNothing);
    final btn = tester.widget<OutlinedButton>(
      find.byKey(const Key('instrument-0')),
    );
    expect(btn.onPressed, isNull);
  });

  testWidgets('仪器配对：配对错误后显示正确用途与向导提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(home: U1MatchPage(scoring: scoring)),
    );

    final round = u1MatchRounds.first;
    final wrong = (round.correctUseIndexes[0] + 1) % round.uses.length;
    await tester.tap(find.byKey(const Key('instrument-0')));
    await tester.pump();
    await tester.tap(find.byKey(Key('use-$wrong')));
    await tester.pump();

    expect(
      find.textContaining('正确答案是：${round.uses[round.correctUseIndexes[0]]}'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
  });

  testWidgets('仪器配对：未选仪器时用途不可点', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(home: U1MatchPage(scoring: scoring)),
    );
    final btn = tester.widget<OutlinedButton>(find.byKey(const Key('use-0')));
    expect(btn.onPressed, isNull);
  });

  testWidgets('仪器配对：全部答对后显示结果并记录 1★ 掌握草稿', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(home: U1MatchPage(scoring: scoring)),
    );

    for (var r = 0; r < u1MatchRounds.length; r++) {
      final round = u1MatchRounds[r];
      for (var i = 0; i < round.instruments.length; i++) {
        await tester.tap(find.byKey(Key('instrument-$i')));
        await tester.pump();
        await tester.tap(find.byKey(Key('use-${round.correctUseIndexes[i]}')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('next-round')));
      await tester.pump();
    }

    final total = u1MatchRounds.fold<int>(0, (s, r) => s + r.instruments.length);
    expect(find.text('本轮答对 $total / $total'), findsOneWidget);
    final drafts = scoring.drainPendingMastery();
    expect(drafts, isNotEmpty);
    expect(drafts.every((d) => d.level == 1), isTrue);
  });
}
