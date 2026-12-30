// C-IN-284：答错后回来出的是同知识点的另一道题（twin），不是原题；找不到才重出原题。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _k1 = 'chemistry.g9.v1.u01.k001';
const _k2 = 'chemistry.g9.v1.u01.k002';

Question _q(String id, {String kp = _k1, int level = 1}) => Question(
  id: id,
  knowledgePointId: kp,
  level: level,
  prompt: '题$id',
  options: const ['甲', '乙'],
  answerIndex: 0,
  explanation: '解释$id',
);

Future<void> _pump(
  WidgetTester t,
  List<Question> qs, {
  List<Question> pool = const [],
}) async {
  await t.pumpWidget(
    MaterialApp(
      home: QuizPage(
        title: 't',
        questions: qs,
        twinPool: pool,
        scoring: ChemistryScoring(userId: UserId('u-twin')),
        onBackToLearn: (_) async {},
      ),
    ),
  );
}

Future<void> _wrongThenNext(WidgetTester t) async {
  await t.tap(find.text('乙'));
  await t.pump();
  await t.tap(find.byKey(const Key('quiz-next')));
  await t.pump();
}

void main() {
  testWidgets('备用题池里有同点同星级的题：答错后重做出备用题，不是原题', (t) async {
    await _pump(
      t,
      [_q('a'), _q('b', kp: _k2)],
      pool: [
        _q('a'),
        _q('b', kp: _k2),
        _q('a2'),
        _q('b2', kp: _k2, level: 2),
      ],
    );
    await _wrongThenNext(t); // a 答错 → 到 b
    await t.tap(find.text('甲'));
    await t.pump();
    expect(find.text('第 3 / 3 题'), findsOneWidget);
    expect(find.text('题a2'), findsOneWidget, reason: '同点同星级的备用题');
    expect(find.text('题a'), findsNothing);
  });

  testWidgets('池里没有，就把后面同点的题挪到末尾当重做，总题数不变', (t) async {
    await _pump(t, [_q('a'), _q('b', kp: _k2), _q('c')]);
    await _wrongThenNext(t); // a 答错 → 到 b
    await t.tap(find.text('甲'));
    await t.pump();
    expect(find.text('第 3 / 3 题'), findsOneWidget);
    expect(find.text('题c'), findsOneWidget);
  });

  testWidgets('同点只有这一道题：只好重出原题', (t) async {
    await _pump(t, [_q('a'), _q('b', kp: _k2)]);
    await _wrongThenNext(t);
    await t.tap(find.text('甲'));
    await t.pump();
    expect(find.text('第 3 / 3 题'), findsOneWidget);
    expect(find.text('题a'), findsOneWidget);
  });

  testWidgets('备用题也答错：再换下一道，不回头出已答过的题', (t) async {
    await _pump(t, [_q('a')], pool: [_q('a'), _q('a2'), _q('a3')]);
    await _wrongThenNext(t); // a 错 → a2
    expect(find.text('题a2'), findsOneWidget);
    await _wrongThenNext(t); // a2 错 → a3
    expect(find.text('题a3'), findsOneWidget);
  });
}
