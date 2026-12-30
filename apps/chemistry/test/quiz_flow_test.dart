import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/e1_collect_method/e1_page.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('E1 全部答对：显示结果并记录 1★ 掌握草稿', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: E1Page(scoring: scoring, questions: e1Questions),
      ),
    );

    // E1 每个知识点 6 题（第二单元 1★ 门槛至少 5 题），全部答对应产生一条 1★ 草稿。
    for (final q in e1Questions) {
      expect(find.text(q.prompt), findsOneWidget);
      await tester.tap(find.text(q.options[q.answerIndex]));
      await tester.pump();
      await tester.tap(find.text(q == e1Questions.last ? '查看结果' : '下一题'));
      await tester.pump();
    }

    expect(
      find.textContaining('一次答对 ${e1Questions.length} / ${e1Questions.length}'),
      findsOneWidget,
    );
    // C-IN-316：知识点细分后，这页的 6 题分属不同细点，单页不一定凑够门槛；
    // 草稿只给本页作答已达门槛的细点，其余细点的作答累计到各自的计数里，与别的玩法合起来再判掌握。
    final byKp = <String, int>{};
    for (final q in e1Questions) {
      byKp[q.knowledgePointId] = (byKp[q.knowledgePointId] ?? 0) + 1;
    }
    final expected = {
      for (final e in byKp.entries)
        if (e.value >= ChemistryScoring.minAttempts) e.key,
    };
    final drafts = scoring.drainPendingMastery();
    expect(drafts.map((d) => d.knowledgePointId).toSet(), expected);
    for (final d in drafts) {
      expect(d.level, 1);
    }
  });

  testWidgets('E1 选错后显示正确答案与原理解释，选项不可再选', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: E1Page(scoring: scoring, questions: e1Questions),
      ),
    );

    final first = e1Questions.first;
    final wrong = (first.answerIndex + 1) % first.options.length;
    await tester.tap(find.text(first.options[wrong]));
    await tester.pump();

    expect(
      find.textContaining('正确答案是：${first.options[first.answerIndex]}'),
      findsOneWidget,
    );
    expect(find.text(first.explanation), findsOneWidget);
  });

  testWidgets('E1 错一题：结算页显示乐乐、星级、下一步，且首次正确率少 1', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: E1Page(scoring: scoring, questions: e1Questions),
      ),
    );
    for (final q in e1Questions) {
      final wrong = q == e1Questions.first;
      final pick = wrong
          ? (q.answerIndex + 1) % q.options.length
          : q.answerIndex;
      await tester.tap(find.text(q.options[pick]));
      await tester.pump();
      await tester.tap(find.text(q == e1Questions.last ? '查看结果' : '下一题'));
      await tester.pump();
    }
    final n = e1Questions.length;
    expect(find.textContaining('一次答对 ${n - 1} / $n'), findsOneWidget);
    expect(find.byType(Mascot), findsWidgets);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('回到课程'), findsOneWidget);
    // 决定 0094 补充：E1 错一题的结算页 golden 图（乐乐、星级随首次正确率、回到课程）。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/e1_first_try_settlement.png'),
    );
  });
}
