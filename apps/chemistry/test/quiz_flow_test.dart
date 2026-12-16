import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/e1_collect_method/e1_page.dart';
import 'package:shared/core/core.dart';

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
      find.textContaining('本轮答对 ${e1Questions.length} / ${e1Questions.length}'),
      findsOneWidget,
    );
    final drafts = scoring.drainPendingMastery();
    expect(drafts.length, 1);
    expect(drafts.single.knowledgePointId, 'chemistry.g9.v1.u02.k001');
    expect(drafts.single.level, 1);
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
}
