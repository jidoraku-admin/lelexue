// MA-61 R5：分数条拼板——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit06-fraction-ops-items.json';

List<FractionOpsItem> _all() =>
    parseFractionOpsItems(File(_path).readAsStringSync());

String _one(Map<String, Object?> over) {
  final base = <String, Object?>{
    'id': 'x1',
    'itemType': 'math.build',
    'variant': 'fraction_add_same',
    'knowledgePoint': 'math.g3.v1.u06.k006',
    'prompt': 'p',
    'denominator': 8,
    'a': 3,
    'b': 2,
  }..addAll(over);
  return jsonEncode({
    'items': [base],
  });
}

FractionOpsItem _item(Map<String, Object?> over) =>
    parseFractionOpsItems(_one(over)).single;

// 另一课的 fixture：只换数据，同一份代码。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"fraction_add_same","knowledgePoint":"math.g3.v1.u06.k006","prompt":"另一课第一题","denominator":4,"a":1,"b":2},
{"id":"f2","itemType":"math.build","variant":"fraction_compare","knowledgePoint":"math.g3.v1.u06.k005","prompt":"另一课第二题","denominator":9,"a":2,"b":7},
{"id":"f3","itemType":"math.build","variant":"fraction_sub_same","knowledgePoint":"math.g3.v1.u06.k006","prompt":"另一课第三题","denominator":9,"a":6,"b":1}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<FractionOpsItem> items, {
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
        body: FractionOpsPracticePage(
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
    t.widget<Text>(find.byKey(const Key('fops-feedback'))).data!;

void main() {
  group('判定', () {
    test('加法 3/8 + 2/8：涂 5 份判对；多、少、空盘、超整条判错', () {
      final it = _item({});
      expect(it.targetShaded, 5);
      expect(judgeFractionShade(it, 5).correct, isTrue);
      expect(judgeFractionShade(it, 4).correct, isFalse);
      expect(judgeFractionShade(it, 4).tooMany, isFalse);
      expect(judgeFractionShade(it, 6).tooMany, isTrue);
      expect(judgeFractionShade(it, 0).correct, isFalse);
      expect(judgeFractionShade(it, 9).correct, isFalse);
    });
    test('减法 5/8 − 2/8：剩 3 份判对', () {
      final it = _item({'variant': 'fraction_sub_same', 'a': 5, 'b': 2});
      expect(it.startShaded, 5);
      expect(it.targetShaded, 3);
      expect(judgeFractionShade(it, 3).correct, isTrue);
      expect(judgeFractionShade(it, 5).correct, isFalse);
      expect(judgeFractionShade(it, 0).correct, isFalse);
    });
    test('比较：结论由份数推出，未选判错', () {
      final it = _item({
        'variant': 'fraction_compare',
        'a': 3,
        'b': 2,
        'denominator': 5,
      });
      expect(compareFractions(it), FractionCompare.greater);
      expect(judgeFractionCompare(it, FractionCompare.greater), isTrue);
      expect(judgeFractionCompare(it, FractionCompare.less), isFalse);
      expect(judgeFractionCompare(it, null), isFalse);
      final lt = _item({
        'variant': 'fraction_compare',
        'a': 1,
        'b': 4,
        'denominator': 5,
      });
      expect(compareFractions(lt), FractionCompare.less);
      final eq = _item({
        'variant': 'fraction_compare',
        'a': 4,
        'b': 4,
        'denominator': 6,
      });
      expect(judgeFractionCompare(eq, FractionCompare.equal), isTrue);
    });
  });

  group('数据', () {
    test('asset 能解析，id 不重复，每题可解，全是点涂题（MA-107③ 不再 3 选 1）', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(
        items.where((i) => i.mode == FractionOpsMode.compare),
        isEmpty,
      );
      for (final i in items) {
        if (i.mode == FractionOpsMode.compare) {
          expect(
            judgeFractionCompare(i, compareFractions(i)),
            isTrue,
            reason: i.id,
          );
        } else {
          expect(
            judgeFractionShade(i, i.targetShaded).correct,
            isTrue,
            reason: i.id,
          );
        }
      }
    });
    test('非法数据抛 FormatException', () {
      expect(() => parseFractionOpsItems('{}'), throwsFormatException);
      expect(
        () => parseFractionOpsItems('{"items":[]}'),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'variant': 'x'})),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'knowledgePoint': 'bad'})),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'denominator': 1})),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'a': 0})),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'a': 9})),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(_one({'a': 5, 'b': 4})),
        throwsFormatException,
        reason: '5/8+4/8 超过一整条',
      );
      expect(
        () => parseFractionOpsItems(
          _one({'variant': 'fraction_sub_same', 'a': 2, 'b': 3}),
        ),
        throwsFormatException,
      );
      expect(
        () => parseFractionOpsItems(
          _one({'variant': 'fraction_compare', 'denominatorB': 6}),
        ),
        throwsFormatException,
        reason: '不同分母',
      );
      final dup = jsonEncode({
        'items': [
          jsonDecode(_one({}))['items'][0],
          jsonDecode(_one({}))['items'][0],
        ],
      });
      expect(() => parseFractionOpsItems(dup), throwsFormatException);
    });
    test('groupSize 缺省为 5，非法抛错', () {
      expect(parseFractionOpsGroupSize(_one({})), 5);
      expect(parseFractionOpsGroupSize(_otherLesson), 2);
      expect(
        () => parseFractionOpsGroupSize('{"groupSize":0,"items":[]}'),
        throwsFormatException,
      );
    });
  });

  test('反馈文案：只说多了/少了，不泄露份数', () {
    final it = _item({});
    expect(fractionOpsFeedback(it, shaded: 6), contains('多'));
    expect(fractionOpsFeedback(it, shaded: 3), contains('少'));
    expect(fractionOpsFeedback(it, shaded: 5), contains('对'));
    expect(fractionOpsFeedback(it, shaded: 3), isNot(contains('5')));
  });

  testWidgets('加法：摆错只给方向，摆对后出现「下一题」，只记第一次作答', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr);
    expect(find.byKey(const Key('fops-next')), findsNothing);
    // 第 1 题：3/8 + 2/8，先涂 4 份。
    for (var i = 0; i < 4; i++) {
      await _tapKey(t, 'fops-result-cell-$i');
    }
    await _tapKey(t, 'fops-check');
    expect(_feedbackText(t), contains('少'));
    expect(find.byKey(const Key('fops-next')), findsNothing);
    // 换个顺序补到 5 份（顺序无关）。
    await _tapKey(t, 'fops-result-cell-7');
    await _tapKey(t, 'fops-check');
    expect(_feedbackText(t), contains('对'));
    expect(find.byKey(const Key('fops-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0);
  });

  testWidgets('减法：点已涂格子拿走；加法：点格子涂', (t) async {
    final items = _all();
    await _pump(t, items);
    // 跳过第 1 题。
    for (var i = 0; i < 5; i++) {
      await _tapKey(t, 'fops-result-cell-$i');
    }
    await _tapKey(t, 'fops-check');
    await _tapKey(t, 'fops-next');
    // 第 2 题：5/8 − 2/8，开局已涂 5 份。
    expect(find.text('现在涂了 5 份'), findsOneWidget);
    await _tapKey(t, 'fops-result-cell-0');
    await _tapKey(t, 'fops-result-cell-1');
    await _tapKey(t, 'fops-check');
    expect(_feedbackText(t), contains('对'));
    await _tapKey(t, 'fops-next');
    // 第 3 题：2/5 + 3/5，先涂错再改对，全程点格子。
    await _tapKey(t, 'fops-result-cell-0');
    await _tapKey(t, 'fops-check');
    expect(_feedbackText(t), contains('少'));
    for (var i = 1; i < 5; i++) {
      await _tapKey(t, 'fops-result-cell-$i');
    }
    await _tapKey(t, 'fops-check');
    expect(find.byKey(const Key('fops-next')), findsOneWidget);
  });

  testWidgets('答错有回去看讲解的入口', (t) async {
    var back = 0;
    await _pump(t, _all(), onBackToLearn: () => back++);
    await _tapKey(t, 'fops-result-cell-0');
    await _tapKey(t, 'fops-check');
    await _tapKey(t, 'fops-learn');
    expect(back, 1);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    final items = parseFractionOpsItems(_otherLesson);
    await _pump(t, items, groupSize: 2);
    for (var i = 0; i < 3; i++) {
      await _tapKey(t, 'fops-result-cell-$i');
    }
    await _tapKey(t, 'fops-check');
    await _tapKey(t, 'fops-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'fops-choice-less');
    await _tapKey(t, 'fops-check');
    await _tapKey(t, 'fops-next');
    expect(find.byKey(const Key('fops-rest')), findsOneWidget);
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
          body: FractionOpsPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FractionOpsPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('fops-load-error')), findsOneWidget);
  });
}
