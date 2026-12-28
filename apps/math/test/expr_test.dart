// MA-61 R2：算式拆解台练习页。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit02-expr-items.json';

List<ExprItem> _all() => parseExprItems(File(_path).readAsStringSync());

// 另一课的 fixture：只换数据，同一份代码。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"expr_order","knowledgePoint":"math.g3.v1.u02.k002","prompt":"另一课第一题","tokens":["9","+","4","×","2"],"order":[1,0],"steps":[8,17]},
{"id":"f2","itemType":"math.build","variant":"expr_order","knowledgePoint":"math.g3.v1.u02.k003","prompt":"另一课第二题","tokens":["30","-","6","÷","3"],"order":[1,0],"steps":[2,28]},
{"id":"f3","itemType":"math.build","variant":"expr_order","knowledgePoint":"math.g3.v1.u02.k003","prompt":"另一课第三题","tokens":["30","-","6","÷","3"],"order":[1,0],"steps":[2,28]}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<ExprItem> items, {
  int groupSize = 5,
  MasteryTracker? tracker,
  VoidCallback? onBackToLearn,
}) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ExprPracticePage(
          items: items,
          groupSize: groupSize,
          tracker: tracker,
          onBackToLearn: onBackToLearn,
        ),
      ),
    ),
  );
}

Future<void> _tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _feedbackText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('expr-feedback'))).data!;

void main() {
  test('反馈文案：先加只说自己算出 30，不给 14；括号错、没排完分别提示', () {
    final it = _all().first;
    final wrong = exprFeedback(it, [0, 1], null);
    expect(wrong, contains('30'));
    expect(wrong, isNot(contains('14')));
    expect(exprFeedback(it, [0], null), contains('还没排完'));
    final paren = _all().firstWhere((i) => i.parens != null);
    expect(exprFeedback(paren, paren.order, null), contains('括号'));
  });

  test('括号选项：不含整式，每项至少两个数', () {
    final it = _all().firstWhere((i) => i.operandCount == 3);
    final c = exprParenChoices(it);
    expect(c.length, 2);
    expect(c.contains(const ParenSpan(0, 2)), isFalse);
  });

  testWidgets('能进入；摆对后出现「下一题」，并亮出每一步结果', (t) async {
    await _pump(t, _all());
    expect(find.byKey(const Key('expr-prompt')), findsOneWidget);
    expect(find.byKey(const Key('expr-next')), findsNothing);
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-run');
    expect(find.byKey(const Key('expr-trace-0')), findsOneWidget);
    expect(find.text('第 2 步：8 + 6 = 14'), findsOneWidget);
    expect(find.byKey(const Key('expr-next')), findsOneWidget);
  });

  testWidgets('摆错只出再试试方向提示，不泄露答案，可回去看讲解', (t) async {
    var learn = 0;
    await _pump(t, _all(), onBackToLearn: () => learn++);
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-run');
    expect(find.byKey(const Key('expr-next')), findsNothing);
    final fb = _feedbackText(t);
    expect(fb, contains('30'));
    expect(fb, isNot(contains('14')));
    await _tapKey(t, 'expr-learn');
    expect(learn, 1);
    await _tapKey(t, 'expr-reset');
    expect(find.byKey(const Key('expr-feedback')), findsNothing);
  });

  testWidgets('括号题：选对括号并排对次序才通过', (t) async {
    final paren = _all().where((i) => i.parens != null).toList();
    await _pump(t, [paren.first]);
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-run');
    expect(find.byKey(const Key('expr-next')), findsNothing);
    expect(_feedbackText(t), contains('括号'));
    await _tapKey(t, 'expr-paren-0-1');
    await _tapKey(t, 'expr-run');
    expect(find.byKey(const Key('expr-next')), findsOneWidget);
  });

  testWidgets('点已放的槽可撤回；没排完点执行只提示不记作答', (t) async {
    final tracker = MasteryTracker();
    await _pump(t, _all(), tracker: tracker);
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-run');
    expect(_feedbackText(t), contains('还没排完'));
    expect(tracker.totalAttempts, 0);
    await _tapKey(t, 'expr-slot-0');
    expect(find.text('先后 1：空'), findsOneWidget);
  });

  testWidgets('一组做完出休息提示，掌握度只记第一次', (t) async {
    final tracker = MasteryTracker();
    final drafts = <MasteryDraft>[];
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExprPracticePage(
            items: parseExprItems(_otherLesson),
            groupSize: 2,
            tracker: tracker,
            onMasteryDrafts: drafts.addAll,
          ),
        ),
      ),
    );
    // 第 1 题先错后对。
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-run');
    await _tapKey(t, 'expr-reset');
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-run');
    expect(tracker.totalAttempts, 1);
    expect(tracker.totalCorrect, 0);
    await _tapKey(t, 'expr-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'expr-card-1');
    await _tapKey(t, 'expr-card-0');
    await _tapKey(t, 'expr-run');
    await _tapKey(t, 'expr-next');
    expect(find.byKey(const Key('expr-rest')), findsOneWidget);
    expect(find.textContaining('休息一下'), findsOneWidget);
    expect(find.text('另一课第三题'), findsNothing);
  });

  testWidgets('不累：页面树里没有倒计时、排名、连击、扣分组件', (t) async {
    await _pump(t, _all());
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    for (final w in ['排名', '倒计时', '快点', '连击', '扣分', '剩余时间']) {
      expect(find.textContaining(w), findsNothing, reason: w);
    }
  });

  testWidgets('加载器：读到数据能进入，读不到出错提示', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExprPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExprPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('expr-load-error')), findsOneWidget);
    expect(jsonDecode(_otherLesson)['items'].length, 3);
  });

  test('MA-192：运算牌摆放次序固定打乱，所有题都不等于正确次序', () {
    final items = [..._all(), ...parseExprItems(_otherLesson)];
    for (final it in items) {
      final d = exprCardDisplayOrder(it);
      // 两张牌且两种摆法都算对（同级运算），无法避开，只要求是全排列。
      final allOk = it.opCount == 2 && it.equivalentOrders.isNotEmpty;
      expect([...d]..sort(), [for (var k = 0; k < it.opCount; k++) k]);
      for (final o in [it.order, ...it.equivalentOrders]) {
        if (!allOk) expect(d, isNot(o), reason: it.id);
      }
      expect(exprCardDisplayOrder(it), d);
    }
  });

  test('MA-192：错序执行文案用学生实际放的牌，不把 14−4 说成 6−4', () {
    final it = parseExprItems(
      '{"items":[{"id":"x","itemType":"math.build","variant":"expr_order",'
      '"knowledgePoint":"math.g3.v1.u02.k002","prompt":"p",'
      '"tokens":["14","-","2","×","3"],"order":[1,0],"steps":[6,8]}]}',
    ).first;
    final t = traceSteps(it, [0, 1])!;
    final text = exprTraceText(it, 0, t[0], 0, null);
    expect(text, contains('你放的牌'));
    expect(text, contains('14 和 2'));
    expect(text, contains('14 − 2 = 12'));
    final ok = traceSteps(it, [1, 0])!;
    expect(exprTraceText(it, 0, ok[0], 1, null), '第 1 步：2 × 3 = 6');
  });
}
