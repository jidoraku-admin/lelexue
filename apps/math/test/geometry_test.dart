// MA-61 R4a：线的延伸——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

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
{"id":"f3","itemType":"math.build","variant":"extend","knowledgePoint":"math.g3.v1.u05.k001","prompt":"另一课第三题","targetKind":"segment"},
{"id":"f4","itemType":"math.build","variant":"extend","knowledgePoint":"math.g3.v1.u05.k001","prompt":"另一课第四题","targetKind":"ray","rayDirection":"right"}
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
    final items = parseGeometryItems(_otherLesson);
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
    test("asset 能解析，id 不重复，每题可解，五题五种 mode，起始不等于目标", () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.map((i) => i.mode).toSet().length, 5);
      for (final i in items) {
        final solvable = [false, true].any(
          (l) => [false, true].any(
            (r) => judgeGeometry(i, leftExtended: l, rightExtended: r).correct,
          ),
        );
        expect(solvable, isTrue, reason: i.id);
        if (i.mode == GeometryMode.target ||
            i.mode == GeometryMode.measure ||
            i.mode == GeometryMode.reverse) {
          final st = i.startState;
          expect(
            judgeGeometry(
              i,
              leftExtended: st.left,
              rightExtended: st.right,
            ).correct,
            isFalse,
            reason: '${i.id} 起始不得等于目标',
          );
        }
      }
    });
    test('MA-197 数据校验：mode 种类不足、起始等于目标、非法 mode 都抛错', () {
      Map<String, Object?> it(String id, String mode, Map<String, Object?> o) =>
          {
            'id': id,
            'itemType': 'math.build',
            'variant': 'extend',
            'knowledgePoint': 'math.g3.v1.u05.k001',
            'prompt': 'p',
            'mode': mode,
            'targetKind': 'segment',
            ...o,
          };
      final three = [
        it('a', 'target', {
          'start': {'left': true, 'right': true},
        }),
        it('b', 'target', {
          'start': {'left': true, 'right': true},
        }),
        it('c', 'measure', {
          'start': {'left': true, 'right': true},
        }),
      ];
      expect(
        () => parseGeometryItems(jsonEncode({'groupSize': 3, 'items': three})),
        throwsFormatException,
        reason: '只有 2 种 mode',
      );
      expect(
        () => parseGeometryItems(
          jsonEncode({
            'items': [
              it('a', 'target', {
                'start': {'left': false, 'right': false},
              }),
            ],
          }),
        ),
        throwsFormatException,
        reason: '起始等于目标',
      );
      expect(
        () => parseGeometryItems(
          jsonEncode({
            'items': [it('a', 'zzz', {})],
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          jsonEncode({
            'items': [it('a', 'claim', {})],
          }),
        ),
        throwsFormatException,
        reason: 'claim 题要写说法',
      );
    });
    test('claimHolds 与 retractNote', () {
      final c = _all().last;
      expect(claimHolds(c), isFalse, reason: '直线不是射线');
      expect(
        retractNote(prevLeft: true, prevRight: true, left: false, right: true),
        '你收回了左端',
      );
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

  testWidgets('能进入；摆对后出现「下一题」，摆错只给方向', (t) async {
    final tr = MasteryTracker();
    await _pump(t, [_all()[2]], tracker: tr);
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
    await _pump(t, [_all()[2]], onBackToLearn: () => back++);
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
    final items = _all().where(
      (i) => i.targetKind == LineKind.segment && i.mode != GeometryMode.free,
    );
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

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets(
      'MA-197：五种操作走到结算页（${size.width.toInt()}×${size.height.toInt()}），含读屏语义',
      (t) async {
        final handle = t.ensureSemantics();
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final tr = MasteryTracker();
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GeometryPracticePage(items: _all(), tracker: tr),
            ),
          ),
        );
        Future<void> tap(String k) async {
          await t.ensureVisible(find.byKey(Key(k)));
          await t.tap(find.byKey(Key(k)));
          await t.pump();
        }

        // 读屏：画板有「现在摆出的是…」语义标签。
        expect(find.bySemanticsLabel(RegExp('现在摆出的是线段')), findsWidgets);
        // 1 free：未摆全三种，「我发现了」不可用。
        expect(
          t.widget<LxButton>(find.byKey(const Key('geometry-check'))).onPressed,
          isNull,
        );
        await tap('geometry-left'); // 射线
        expect(find.textContaining('量不完'), findsOneWidget);
        await tap('geometry-right'); // 直线：尺子变灰
        expect(find.byKey(const Key('geometry-ruler-grey')), findsOneWidget);
        await tap('geometry-check');
        await tap('geometry-next');
        // 2 target：先摆错（左端），再改对（右端）。
        await tap('geometry-left');
        await tap('geometry-check');
        expect(_feedbackText(t), contains('再想想'));
        await tap('geometry-left');
        await tap('geometry-right');
        await tap('geometry-check');
        expect(find.byKey(const Key('geometry-next')), findsOneWidget);
        await tap('geometry-next');
        // 3 measure：量一量前读数是问号。
        expect(find.textContaining('尺子：？'), findsOneWidget);
        await tap('geometry-measure');
        await tap('geometry-left');
        await tap('geometry-right');
        expect(find.textContaining('6 厘米'), findsOneWidget);
        await tap('geometry-check');
        await tap('geometry-next');
        // 4 reverse：收回右端（方向反了）再改。
        await tap('geometry-left');
        expect(find.text('你收回了左端'), findsOneWidget);
        await tap('geometry-check');
        expect(find.byKey(const Key('geometry-next')), findsNothing);
        await tap('geometry-left'); // 伸回去
        await tap('geometry-right');
        expect(find.text('你收回了右端'), findsOneWidget);
        await tap('geometry-check');
        await tap('geometry-next');
        // 5 claim：先说「对」（错），再说「不对」，把线改成射线（右）。
        await tap('geometry-claim-true');
        expect(find.byKey(const Key('geometry-next')), findsNothing);
        await tap('geometry-claim-false');
        await tap('geometry-left');
        await tap('geometry-check');
        expect(_feedbackText(t), contains('改对'));
        await tap('geometry-next');
        expect(find.byKey(const Key('geometry-rest')), findsOneWidget);
        expect(tr.totalAttempts, 5);
        expect(t.takeException(), isNull);
        handle.dispose();
      },
    );
  }
}
