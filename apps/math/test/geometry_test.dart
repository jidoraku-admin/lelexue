// MA-61 R4a：线的延伸——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit05-geometry-items.json';

List<GeometryItem> _all() => parseGeometryItems(File(_path).readAsStringSync());

GeometryItem _g(
  String id,
  LineKind k, {
  LineEnd? dir,
  GeometryMode mode = GeometryMode.target,
}) => GeometryItem(
  id: id,
  knowledgePointId: 'math.g3.v1.u05.k001',
  prompt: '题 $id',
  targetKind: k,
  rayDirection: dir,
  hint: '提示 $id',
  mode: mode,
);

// 旧式（MA-61）目标题：线段、右射线、直线、左射线、线段。
List<GeometryItem> _legacy() => [
  _g('a1', LineKind.segment),
  _g('a2', LineKind.ray, dir: LineEnd.right),
  _g('a3', LineKind.line),
  _g('a4', LineKind.ray, dir: LineEnd.left),
  _g('a5', LineKind.segment),
];

String _one(Map<String, Object?> over) {
  final base = <String, Object?>{
    'id': 'x1',
    'itemType': 'math.build',
    'variant': 'extend',
    'knowledgePoint': 'math.g3.v1.u05.k001',
    'prompt': 'p',
    'targetKind': 'segment',
  }..addAll(over);
  return jsonEncode({
    'items': [base],
  });
}

// 另一课的 fixture：只换数据，同一份代码。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"extend","knowledgePoint":"math.g3.v1.u05.k001","prompt":"另一课第一题","targetKind":"line"},
{"id":"f2","itemType":"math.build","variant":"extend","knowledgePoint":"math.g3.v1.u05.k001","prompt":"另一课第二题","targetKind":"ray","rayDirection":"left"},
{"id":"f3","itemType":"math.build","variant":"extend","knowledgePoint":"math.g3.v1.u05.k001","prompt":"另一课第三题","targetKind":"segment"}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<GeometryItem> items, {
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
        body: GeometryPracticePage(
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
    t.widget<Text>(find.byKey(const Key('geometry-feedback'))).data!;

void main() {
  group('判定', () {
    final items = _legacy();
    GeometryItem kind(LineKind k, [LineEnd? d]) =>
        items.firstWhere((i) => i.targetKind == k && i.rayDirection == d);
    test('线段：两端都停住才对，任一端延伸判错', () {
      final it = kind(LineKind.segment);
      expect(
        judgeGeometry(it, leftExtended: false, rightExtended: false).correct,
        isTrue,
      );
      expect(
        judgeGeometry(it, leftExtended: true, rightExtended: false).correct,
        isFalse,
      );
      expect(
        judgeGeometry(it, leftExtended: true, rightExtended: true).correct,
        isFalse,
      );
    });
    test('射线：仅指定一端延伸；方向反了、两端都延伸、都不延伸判错', () {
      final it = kind(LineKind.ray, LineEnd.right);
      expect(
        judgeGeometry(it, leftExtended: false, rightExtended: true).correct,
        isTrue,
      );
      expect(
        judgeGeometry(it, leftExtended: true, rightExtended: false).correct,
        isFalse,
      );
      expect(
        judgeGeometry(it, leftExtended: true, rightExtended: true).correct,
        isFalse,
      );
      expect(
        judgeGeometry(it, leftExtended: false, rightExtended: false).correct,
        isFalse,
      );
      final l = kind(LineKind.ray, LineEnd.left);
      expect(
        judgeGeometry(l, leftExtended: true, rightExtended: false).correct,
        isTrue,
      );
    });
    test('直线：两端都延伸；操作顺序无关', () {
      final it = kind(LineKind.line);
      expect(
        judgeGeometry(it, leftExtended: true, rightExtended: true).correct,
        isTrue,
      );
      final r = judgeGeometry(it, leftExtended: true, rightExtended: false);
      expect(r.correct, isFalse);
      expect(r.rightWrong, isTrue);
      expect(r.leftWrong, isFalse);
    });
    test('当前线型名称随两端变化', () {
      expect(
        currentLineKind(leftExtended: false, rightExtended: false),
        LineKind.segment,
      );
      expect(
        currentLineKind(leftExtended: true, rightExtended: false),
        LineKind.ray,
      );
      expect(
        currentLineKind(leftExtended: true, rightExtended: true),
        LineKind.line,
      );
    });
  });

  group('数据', () {
    test('asset 能解析，id 不重复，每题可解，一组 5 题五种玩法各一', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.map((i) => i.mode).toSet(), GeometryMode.values.toSet());
      for (final i in items.where((i) => i.mode != GeometryMode.free)) {
        final solvable = [false, true].any(
          (l) => [false, true].any(
            (r) => judgeGeometry(i, leftExtended: l, rightExtended: r).correct,
          ),
        );
        expect(solvable, isTrue, reason: i.id);
      }
    });
    test('非法数据抛 FormatException', () {
      expect(() => parseGeometryItems('{}'), throwsFormatException);
      expect(() => parseGeometryItems('{"items":[]}'), throwsFormatException);
      expect(
        () => parseGeometryItems(_one({'variant': 'x'})),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(_one({'targetKind': 'curve'})),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(_one({'targetKind': 'ray'})),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _one({'targetKind': 'ray', 'rayDirection': 'up'}),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(_one({'rayDirection': 'left'})),
        throwsFormatException,
        reason: '线段不该写射线方向',
      );
      expect(
        () => parseGeometryItems(_one({'knowledgePoint': 'bad'})),
        throwsFormatException,
      );
      final dup = jsonEncode({
        'items': [
          jsonDecode(_one({}))['items'][0],
          jsonDecode(_one({}))['items'][0],
        ],
      });
      expect(() => parseGeometryItems(dup), throwsFormatException);
    });
    test('groupSize 缺省为 5，非法抛错', () {
      expect(parseGeometryGroupSize(_one({})), 5);
      expect(parseGeometryGroupSize(_otherLesson), 2);
      expect(
        () => parseGeometryGroupSize('{"groupSize":0,"items":[]}'),
        throwsFormatException,
      );
    });
  });

  test('反馈文案：只说哪一端再想想，不说答案线型', () {
    final it = _legacy().firstWhere((i) => i.targetKind == LineKind.line);
    final f = geometryFeedback(it, leftExtended: true, rightExtended: false);
    expect(f, contains('右边'));
    for (final w in ['直线', '射线', '线段']) {
      expect(f, isNot(contains(w)));
    }
    expect(
      geometryFeedback(it, leftExtended: false, rightExtended: false),
      contains('两端'),
    );
    expect(
      geometryFeedback(it, leftExtended: true, rightExtended: true),
      contains('对'),
    );
  });

  testWidgets('能进入；摆对后出现「下一题」，摆错只给方向', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _legacy(), tracker: tr);
    expect(find.byKey(const Key('geometry-prompt')), findsOneWidget);
    expect(find.byKey(const Key('geometry-next')), findsNothing);
    // 第 1 题：线段。起始是两端都延伸（直线），先只收回右端，左端还伸着。
    expect(find.byKey(const Key('geometry-left-arrow')), findsOneWidget);
    expect(find.byKey(const Key('geometry-right-arrow')), findsOneWidget);
    await _tapKey(t, 'geometry-right');
    expect(find.byKey(const Key('geometry-left-arrow')), findsOneWidget);
    await _tapKey(t, 'geometry-check');
    expect(_feedbackText(t), contains('左边'));
    expect(find.byKey(const Key('geometry-next')), findsNothing);
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-check');
    expect(_feedbackText(t), contains('对'));
    expect(find.byKey(const Key('geometry-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0, reason: '只记第一次作答');
  });

  testWidgets('答错有回去看讲解的入口', (t) async {
    var back = 0;
    await _pump(t, _legacy(), onBackToLearn: () => back++);
    await _tapKey(t, 'geometry-right');
    await _tapKey(t, 'geometry-check');
    await _tapKey(t, 'geometry-learn');
    expect(back, 1);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    final items = parseGeometryItems(_otherLesson);
    await _pump(t, items, groupSize: 2);
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-right');
    await _tapKey(t, 'geometry-check');
    await _tapKey(t, 'geometry-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-check');
    await _tapKey(t, 'geometry-next');
    expect(find.byKey(const Key('geometry-rest')), findsOneWidget);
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
          body: GeometryPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GeometryPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('geometry-load-error')), findsOneWidget);
  });

  testWidgets('MA-192：起始摆法不是答案——线段题一进来就点「摆好了」是错的', (t) async {
    final items = _legacy().where((i) => i.targetKind == LineKind.segment);
    expect(items, isNotEmpty);
    for (final it in items) {
      await _pump(t, [it]);
      await _tapKey(t, 'geometry-check');
      expect(
        find.byKey(const Key('geometry-next')),
        findsNothing,
        reason: it.id,
      );
    }
  });
}
