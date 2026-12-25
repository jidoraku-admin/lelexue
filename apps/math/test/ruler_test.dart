// MA-61 R3a：刻度尺量长度——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit03-ruler-items.json';

List<RulerItem> _all() => parseRulerItems(File(_path).readAsStringSync());

String _one(Map<String, Object?> over) {
  final base = <String, Object?>{
    'id': 'x1',
    'itemType': 'math.build',
    'variant': 'measure_length',
    'knowledgePoint': 'math.g3.v1.u03.k005',
    'prompt': 'p',
    'objectName': 'o',
    'objectMm': 50,
    'rulerMm': 100,
    'allowedUnits': ['mm', 'cm'],
  }..addAll(over);
  return jsonEncode({
    'items': [base],
  });
}

// 另一课的 fixture：只换数据，同一份代码。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"measure_length","knowledgePoint":"math.g3.v1.u03.k005","prompt":"另一课第一题","objectName":"一枚硬币","objectMm":20,"rulerMm":50,"allowedUnits":["mm","cm"]},
{"id":"f2","itemType":"math.build","variant":"measure_length","knowledgePoint":"math.g3.v1.u03.k005","prompt":"另一课第二题","objectName":"一根火柴","objectMm":40,"rulerMm":50,"allowedUnits":["mm","cm"]},
{"id":"f3","itemType":"math.build","variant":"measure_length","knowledgePoint":"math.g3.v1.u03.k005","prompt":"另一课第三题","objectName":"一根火柴","objectMm":40,"rulerMm":50,"allowedUnits":["mm"]}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<RulerItem> items, {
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
        body: RulerPracticePage(
          items: items,
          groupSize: groupSize,
          tracker: tracker,
          onBackToLearn: onBackToLearn,
        ),
      ),
    ),
  );
}

Future<void> _tapKey(WidgetTester t, String key, {int times = 1}) async {
  for (var i = 0; i < times; i++) {
    await t.tap(find.byKey(Key(key)));
    await t.pump();
  }
}

String _feedbackText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('ruler-feedback'))).data!;

void main() {
  group('判定', () {
    final it = _all().firstWhere((i) => i.objectMm == 150);
    test('量对判对；偏长偏短、空尺、越界判错', () {
      expect(judgeRuler(it, 150).correct, isTrue);
      expect(judgeRuler(it, 160).mark, RulerMark.tooLong);
      expect(judgeRuler(it, 140).mark, RulerMark.tooShort);
      expect(judgeRuler(it, 160).correct, isFalse);
      expect(judgeRuler(it, 0).correct, isFalse);
      expect(judgeRuler(it, it.rulerMm + 10).correct, isFalse);
    });
    test('估测关：误差内判对，超出判错', () {
      final est = _all().firstWhere((i) => i.tolerance > 0);
      expect(judgeRuler(est, est.objectMm + est.tolerance).correct, isTrue);
      expect(judgeRuler(est, est.objectMm - est.tolerance).correct, isTrue);
      expect(judgeRuler(est, est.objectMm + est.tolerance + 1).correct, isFalse);
    });
    test('读数随单位换算：85 毫米＝8.5 厘米，换算靠常量表', () {
      expect(rulerReading(85, 'mm'), '85 毫米');
      expect(rulerReading(85, 'cm'), '8.5 厘米');
      expect(rulerReading(200, 'dm'), '2 分米');
      expect(rulerUnitMm['cm'], 10);
    });
  });

  group('数据', () {
    test('asset 能解析，id 不重复，每题可达（尺长不小于物长）', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      for (final i in items) {
        expect(i.rulerMm, greaterThanOrEqualTo(i.objectMm));
        expect(judgeRuler(i, i.objectMm).correct, isTrue, reason: i.id);
      }
    });
    test('非法数据抛 FormatException', () {
      expect(() => parseRulerItems('{}'), throwsFormatException);
      expect(() => parseRulerItems('{"items":[]}'), throwsFormatException);
      expect(() => parseRulerItems(_one({'variant': 'x'})), throwsFormatException);
      expect(() => parseRulerItems(_one({'objectMm': 0})), throwsFormatException);
      expect(
        () => parseRulerItems(_one({'objectMm': 150})),
        throwsFormatException,
        reason: '尺子比物体短，不可达',
      );
      expect(
        () => parseRulerItems(_one({'allowedUnits': ['km']})),
        throwsFormatException,
      );
      expect(
        () => parseRulerItems(_one({'knowledgePoint': 'bad'})),
        throwsFormatException,
      );
      expect(() => parseRulerItems(_one({'tolerance': -1})), throwsFormatException);
      final dup = jsonEncode({
        'items': [
          jsonDecode(_one({}))['items'][0],
          jsonDecode(_one({}))['items'][0],
        ],
      });
      expect(() => parseRulerItems(dup), throwsFormatException);
    });
    test('groupSize 缺省为 5，非法抛错', () {
      expect(parseRulerGroupSize(_one({})), 5);
      expect(parseRulerGroupSize(_otherLesson), 2);
      expect(
        () => parseRulerGroupSize('{"groupSize":0,"items":[]}'),
        throwsFormatException,
      );
    });
  });

  test('反馈文案：只说长了、短了，不含物体长度', () {
    final it = _all().firstWhere((i) => i.objectMm == 150);
    expect(rulerFeedback(it, 160), contains('长了'));
    expect(rulerFeedback(it, 140), contains('短了'));
    expect(rulerFeedback(it, 160), isNot(contains('150')));
    expect(rulerFeedback(it, 140), isNot(contains('150')));
    expect(rulerFeedback(it, 0), contains('先'));
    expect(rulerFeedback(it, 150), contains('对准'));
  });

  testWidgets('能进入；量对后出现「下一题」，量错只给方向', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr);
    expect(find.byKey(const Key('ruler-prompt')), findsOneWidget);
    expect(find.byKey(const Key('ruler-next')), findsNothing);
    // 第 1 题：150 毫米；先切到毫米，点 +1 毫米的次数不现实，改用滑块写值。
    t.widget<Slider>(find.byKey(const Key('ruler-slider'))).onChanged!(100);
    await t.pump();
    await _tapKey(t, 'ruler-check');
    expect(_feedbackText(t), contains('短了'));
    expect(find.byKey(const Key('ruler-next')), findsNothing);
    t.widget<Slider>(find.byKey(const Key('ruler-slider'))).onChanged!(150);
    await t.pump();
    await _tapKey(t, 'ruler-check');
    expect(_feedbackText(t), contains('对准'));
    expect(find.byKey(const Key('ruler-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0, reason: '只记第一次作答');
  });

  testWidgets('换单位：读数与刻度同步；厘米下 + 一次加 1 厘米', (t) async {
    await _pump(t, _all());
    await _tapKey(t, 'ruler-unit-cm');
    await _tapKey(t, 'ruler-plus', times: 2);
    expect(find.text('端点读数：2 厘米'), findsOneWidget);
    await _tapKey(t, 'ruler-unit-mm');
    expect(find.text('端点读数：20 毫米'), findsOneWidget);
    expect(find.byKey(const Key('ruler-tick-20')), findsOneWidget);
    expect(find.byKey(const Key('ruler-object-bar')), findsOneWidget);
    expect(find.byKey(const Key('ruler-tick-14')), findsNothing, reason: '尺长超过 150 毫米时只每 50 毫米标数字');
    expect(find.byKey(const Key('ruler-tick-200')), findsNothing, reason: '毫米尺只每 10 毫米标数字');
  });

  testWidgets('空尺点检查不记作答；答错有回去看讲解的入口', (t) async {
    var back = 0;
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr, onBackToLearn: () => back++);
    await _tapKey(t, 'ruler-check');
    expect(tr.totalAttempts, 0);
    await _tapKey(t, 'ruler-unit-cm');
    await _tapKey(t, 'ruler-plus');
    await _tapKey(t, 'ruler-check');
    await _tapKey(t, 'ruler-learn');
    expect(back, 1);
    expect(tr.totalAttempts, 1);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    final items = parseRulerItems(_otherLesson);
    await _pump(t, items, groupSize: 2);
    t.widget<Slider>(find.byKey(const Key('ruler-slider'))).onChanged!(20);
    await t.pump();
    await _tapKey(t, 'ruler-check');
    await _tapKey(t, 'ruler-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    t.widget<Slider>(find.byKey(const Key('ruler-slider'))).onChanged!(40);
    await t.pump();
    await _tapKey(t, 'ruler-check');
    await _tapKey(t, 'ruler-next');
    expect(find.byKey(const Key('ruler-rest')), findsOneWidget);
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
          body: RulerPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RulerPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('ruler-load-error')), findsOneWidget);
  });

  testWidgets('MA-107④ 刻度数字不超出尺子两端（右端数字不被截）', (t) async {
    await _pump(t, _all());
    final board = t.getRect(find.byKey(const Key('ruler-board')));
    for (final u in ['ruler-unit-mm', 'ruler-unit-cm']) {
      await _tapKey(t, u);
      for (final f in find.byWidgetPredicate(
        (w) => w.key is Key && '${w.key}'.contains('ruler-tick-'),
      ).evaluate()) {
        final r = t.getRect(find.byWidget(f.widget));
        expect(r.left, greaterThanOrEqualTo(board.left - 0.5));
        expect(r.right, lessThanOrEqualTo(board.right + 0.5));
      }
    }
  });
}
