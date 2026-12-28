// MA-61 R4a：线的延伸——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit05-geometry-items.json';

List<GeometryItem> _all() => parseGeometryItems(File(_path).readAsStringSync());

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
  _goldenGroup();
  group('判定', () {
    final items = [..._all(), ...parseGeometryItems(_otherLesson)];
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
    test('asset 能解析，id 不重复，每题可解，一组至少 4 种 mode，起始不等于目标', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(geometryModesCovered(items.take(5).toList()), isTrue);
      expect(items.map((i) => i.mode).toSet(), GeometryMode.values.toSet());
      for (final i in items) {
        if (i.mode == GeometryMode.free || i.mode == GeometryMode.claim) {
          continue;
        }
        expect(
          judgeGeometry(
            i,
            leftExtended: i.start.left,
            rightExtended: i.start.right,
          ).correct,
          isFalse,
          reason: '${i.id} 起始不得等于目标',
        );
      }
      for (final i in items) {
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
    test('MA-197 新字段校验：mode、start、claim、起始等于目标', () {
      expect(
        () => parseGeometryItems(_one({'mode': 'swim'})),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _one({
            'mode': 'target',
            'start': {'left': false, 'right': false},
          }),
        ),
        throwsA(isA<FormatException>()),
        reason: '线段目标 + 两端停住 = 起始就是答案',
      );
      expect(
        () => parseGeometryItems(_one({'mode': 'claim'})),
        throwsFormatException,
        reason: 'claim 题须有说法',
      );
      expect(
        () => parseGeometryItems(_one({'start': 'x'})),
        throwsFormatException,
      );
      expect(geometryModesCovered(parseGeometryItems(_otherLesson)), isFalse);
      expect(rulerReading(LineKind.segment, 6), '6 厘米');
      expect(rulerReading(LineKind.ray, 6), '量不完');
      expect(rulerReading(LineKind.line, 6), '量不了');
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
    final it = parseGeometryItems(_otherLesson)
        .firstWhere((i) => i.targetKind == LineKind.line);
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

  testWidgets('能进入；摆错只给方向，只记第一次作答', (t) async {
    final tr = MasteryTracker();
    final items = _all();
    await _pump(t, [items[1], items[2]], tracker: tr);
    // 第 1 题（情景）：光向右射出，射线。先只伸出左端，方向错。
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-check');
    expect(_feedbackText(t), contains('再想想'));
    expect(find.byKey(const Key('geometry-next')), findsNothing);
    expect(find.byKey(const Key('geometry-hint')), findsNothing);
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-right');
    await _tapKey(t, 'geometry-check');
    expect(_feedbackText(t), contains('对'));
    expect(find.byKey(const Key('geometry-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0, reason: '只记第一次');
  });

  testWidgets('错 3 次出现视视提示', (t) async {
    await _pump(t, [_all()[1]]);
    for (var i = 0; i < 3; i++) {
      await _tapKey(t, 'geometry-check');
    }
    expect(find.byKey(const Key('geometry-hint')), findsOneWidget);
  });

  testWidgets('拖手柄：往外拖伸出去，往里拖收回来', (t) async {
    await _pump(t, [_all()[1]]);
    expect(find.byKey(const Key('geometry-right-dot')), findsOneWidget);
    await t.drag(
      find.byKey(const Key('geometry-handle-right')),
      const Offset(40, 0),
    );
    await t.pump();
    expect(find.byKey(const Key('geometry-right-arrow')), findsOneWidget);
    await t.drag(
      find.byKey(const Key('geometry-handle-right')),
      const Offset(-40, 0),
    );
    await t.pump();
    expect(find.byKey(const Key('geometry-right-dot')), findsOneWidget);
  });

  testWidgets('尺子：线段有读数，射线量不完，直线变灰', (t) async {
    await _pump(t, [_all()[1]]);
    expect(find.text('尺子：6 厘米'), findsOneWidget);
    await _tapKey(t, 'geometry-right');
    expect(find.text('尺子：量不完'), findsOneWidget);
    await _tapKey(t, 'geometry-left');
    expect(find.text('尺子：量不了'), findsOneWidget);
    expect(find.byKey(const Key('geometry-ruler-line')), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('五种操作整组走到结算页（${size.width.toInt()}×${size.height.toInt()}）', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GeometryPracticePage(items: _all())),
        ),
      );
      Future<void> tap(String k) async {
        // 底栏按钮必须在屏内、不被遮挡。
        final r = t.getRect(find.byKey(Key(k)));
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
        await _tapKey(t, k);
      }

      // 1 自由试：没摆全就点「我发现了」不算；三种线各摆一次才行。
      await tap('geometry-check');
      expect(find.byKey(const Key('geometry-next')), findsNothing);
      await tap('geometry-left'); // 射线
      await tap('geometry-right'); // 直线
      await tap('geometry-left'); // 射线
      await tap('geometry-right'); // 线段
      await tap('geometry-check');
      expect(find.byKey(const Key('geometry-next')), findsOneWidget);
      await tap('geometry-next');
      // 2 情景：射线向右。
      await tap('geometry-right');
      await tap('geometry-check');
      await tap('geometry-next');
      // 3 量一量：没量先摆，被拦；量了再摆线段。
      expect(find.byKey(const Key('geometry-ruler-hidden')), findsOneWidget);
      await tap('geometry-left');
      await tap('geometry-right');
      await tap('geometry-check');
      expect(find.byKey(const Key('geometry-next')), findsNothing);
      expect(_feedbackText(t), contains('量一量'));
      await tap('geometry-measure');
      expect(find.text('尺子：6 厘米'), findsOneWidget);
      await tap('geometry-check');
      await tap('geometry-next');
      // 4 逆向：直线收回右端变向左射线，页面复述收回了哪一端。
      await tap('geometry-right');
      expect(find.text('你收回了右端。'), findsOneWidget);
      await tap('geometry-check');
      await tap('geometry-next');
      // 5 判断并改正：先错判「对」，再判「不对」，再改线。
      expect(find.byKey(const Key('geometry-left')), findsNothing);
      await tap('geometry-claim-true');
      expect(find.byKey(const Key('geometry-next')), findsNothing);
      await tap('geometry-claim-false');
      await tap('geometry-right');
      await tap('geometry-check');
      expect(find.byKey(const Key('geometry-next')), findsOneWidget);
      await tap('geometry-next');
      expect(find.byKey(const Key('geometry-rest')), findsOneWidget);
    });
  }

  testWidgets('读屏：端点按钮有语义标签，可语义点按', (t) async {
    final handle = t.ensureSemantics();
    await _pump(t, [_all()[1]]);
    expect(find.bySemanticsLabel('右端：伸出去'), findsOneWidget);
    final n = t.getSemantics(find.byKey(const Key('geometry-right')));
    expect(n.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    t.semantics.performAction(
      find.semantics.byPredicate((x) => x.id == n.id),
      SemanticsAction.tap,
    );
    await t.pump();
    expect(find.bySemanticsLabel('右端：收回来'), findsOneWidget);
    expect(find.bySemanticsLabel('尺子：量不完'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('答错有回去看讲解的入口', (t) async {
    var back = 0;
    await _pump(t, _all(), onBackToLearn: () => back++);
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
    final items = _all().where((i) => i.targetKind == LineKind.segment);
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

// 决定 0094 补充：修好那一处的 golden 图（量一量后的尺子读数、判断说法阶段）。
void _goldenGroup() {
  testWidgets('golden：量一量后尺子读数（360×640）', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GeometryPracticePage(items: [_all()[2]])),
      ),
    );
    await _tapKey(t, 'geometry-measure');
    await _tapKey(t, 'geometry-left');
    await _tapKey(t, 'geometry-right');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/geometry_measure_360x640.png'),
    );
  });
  testWidgets('golden：判断说法阶段（390×844）', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GeometryPracticePage(items: [_all()[4]])),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/geometry_claim_390x844.png'),
    );
  });
}
