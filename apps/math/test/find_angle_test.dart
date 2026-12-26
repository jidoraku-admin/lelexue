// MA-61 R4b：生活里找角——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart' show AngleTarget;
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

import 'support/find_angle_tool.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit05-find-angle-items.json';

List<FindAngleItem> _all() =>
    parseFindAngleItems(File(_path).readAsStringSync());

Map<String, Object?> _base([Map<String, Object?> over = const {}]) =>
    <String, Object?>{
      'id': 'x1',
      'itemType': 'math.build',
      'variant': 'find_angle',
      'knowledgePoint': 'math.g3.v1.u05.k006',
      'prompt': 'p',
      'target': 'right',
      'corners': [
        {'id': 'a', 'label': 'A', 'degrees': 90},
        {'id': 'b', 'label': 'B', 'degrees': 40},
      ],
    }..addAll(over);

String _one([Map<String, Object?> over = const {}]) => jsonEncode({
  'items': [_base(over)],
});

const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"find_angle","knowledgePoint":"math.g3.v1.u05.k006","prompt":"另一课第一题","target":"acute","corners":[{"id":"a","label":"甲","degrees":30},{"id":"b","label":"乙","degrees":120}]},
{"id":"f2","itemType":"math.build","variant":"find_angle","knowledgePoint":"math.g3.v1.u05.k007","prompt":"另一课第二题","target":"obtuse","corners":[{"id":"a","label":"甲","degrees":100},{"id":"b","label":"乙","degrees":90},{"id":"c","label":"丙","degrees":20}]},
{"id":"f3","itemType":"math.build","variant":"find_angle","knowledgePoint":"math.g3.v1.u05.k007","prompt":"另一课第三题","target":"right","corners":[{"id":"a","label":"甲","degrees":90},{"id":"b","label":"乙","degrees":20}]}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<FindAngleItem> items, {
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
        body: FindAnglePracticePage(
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
    t.widget<Text>(find.byKey(const Key('find-angle-feedback'))).data!;

void main() {
  group('判定', () {
    final first = _all().first; // 直角题：a、d 为直角
    test('找全判对，顺序无关', () {
      expect(first.answerIds, {'a', 'd'});
      expect(judgeFindAngle(first, {'a', 'd'}).correct, isTrue);
      expect(judgeFindAngle(first, {'d', 'a'}).correct, isTrue);
    });
    test('漏选、多选、空盘、未知 id 判错', () {
      final miss = judgeFindAngle(first, {'a'});
      expect(miss.correct, isFalse);
      expect(miss.missing, 1);
      final extra = judgeFindAngle(first, {'a', 'd', 'b'});
      expect(extra.correct, isFalse);
      expect(extra.extra, 1);
      expect(judgeFindAngle(first, {}).correct, isFalse);
      expect(judgeFindAngle(first, {'a', 'd', 'zz'}).correct, isFalse);
    });
    test('直角容差边界：89°、90°、91° 由数据给的容差决定', () {
      expect(classifyAngle(89, 1), AngleTarget.right);
      expect(classifyAngle(90, 1), AngleTarget.right);
      expect(classifyAngle(91, 1), AngleTarget.right);
      expect(classifyAngle(89, 0), AngleTarget.acute);
      expect(classifyAngle(90, 0), AngleTarget.right);
      expect(classifyAngle(91, 0), AngleTarget.obtuse);
      expect(classifyAngle(86, 3), AngleTarget.acute);
      expect(classifyAngle(94, 3), AngleTarget.obtuse);
    });
  });

  group('数据', () {
    test('asset 能解析，id 不重复，每题可解，三种目标都有', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.map((i) => i.target).toSet().length, 3);
      for (final i in items) {
        expect(i.answerIds, isNotEmpty, reason: i.id);
        expect(judgeFindAngle(i, i.answerIds).correct, isTrue, reason: i.id);
      }
    });
    test('非法数据抛 FormatException', () {
      expect(() => parseFindAngleItems('{}'), throwsFormatException);
      expect(() => parseFindAngleItems('{"items":[]}'), throwsFormatException);
      expect(
        () => parseFindAngleItems(_one({'variant': 'x'})),
        throwsFormatException,
      );
      expect(
        () => parseFindAngleItems(_one({'target': 'flat'})),
        throwsFormatException,
      );
      expect(
        () => parseFindAngleItems(_one({'knowledgePoint': 'bad'})),
        throwsFormatException,
      );
      expect(
        () => parseFindAngleItems(_one({'toleranceDeg': 20})),
        throwsFormatException,
      );
      expect(
        () => parseFindAngleItems(
          _one({
            'corners': [
              {'id': 'a', 'label': 'A', 'degrees': 90},
            ],
          }),
        ),
        throwsFormatException,
        reason: '角太少',
      );
      expect(
        () => parseFindAngleItems(
          _one({
            'corners': [
              {'id': 'a', 'label': 'A', 'degrees': 90},
              {'id': 'b', 'label': 'B', 'degrees': 180},
            ],
          }),
        ),
        throwsFormatException,
        reason: '平角不在本册范围',
      );
      expect(
        () => parseFindAngleItems(
          _one({
            'corners': [
              {'id': 'a', 'label': 'A', 'degrees': 90},
              {'id': 'a', 'label': 'B', 'degrees': 40},
            ],
          }),
        ),
        throwsFormatException,
        reason: 'corner id 重复',
      );
      expect(
        () => parseFindAngleItems(_one({'target': 'obtuse'})),
        throwsFormatException,
        reason: '没有钝角，题目无解',
      );
      final dup = jsonEncode({
        'items': [_base(), _base()],
      });
      expect(() => parseFindAngleItems(dup), throwsFormatException);
    });
    test('groupSize 缺省为 5，非法抛错', () {
      expect(parseFindAngleGroupSize(_one()), 5);
      expect(parseFindAngleGroupSize(_otherLesson), 2);
      expect(
        () => parseFindAngleGroupSize('{"groupSize":0,"items":[]}'),
        throwsFormatException,
      );
    });
  });

  test('反馈文案：只说漏了还是多了，不给度数与答案', () {
    final it = _all().first;
    expect(findAngleFeedback(it, {'a'}), contains('没找到'));
    expect(findAngleFeedback(it, {'a', 'd', 'b'}), contains('不太符合'));
    expect(findAngleFeedback(it, {'a', 'd'}), contains('找全'));
    expect(findAngleFeedback(it, {'a'}), isNot(contains('90')));
  });

  testWidgets('能进入；找全后出现「下一题」，找错只给方向，只记第一次作答', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr);
    expect(find.byKey(const Key('find-angle-next')), findsNothing);
    await _tapKey(t, 'find-angle-corner-a');
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    expect(_feedbackText(t), contains('没找到'));
    expect(find.byKey(const Key('find-angle-next')), findsNothing);
    await _tapKey(t, 'find-angle-corner-d');
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    expect(_feedbackText(t), contains('找全'));
    expect(find.byKey(const Key('find-angle-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0);
  });

  testWidgets('每个选项配生活物品小图；选错的角检查后圈出', (t) async {
    await _pump(t, _all());
    final item = _all().first;
    for (final c in item.corners) {
      expect(find.byKey(Key('find-angle-icon-${c.id}')), findsOneWidget);
    }
    final wrongId = item.corners
        .firstWhere((c) => !item.answerIds.contains(c.id))
        .id;
    await _tapKey(t, 'find-angle-corner-$wrongId');
    expect(find.byKey(Key('find-angle-wrong-$wrongId')), findsNothing);
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    expect(find.byKey(Key('find-angle-wrong-$wrongId')), findsOneWidget);
  });

  testWidgets('再点一次可取消选择；答错有回去看讲解入口', (t) async {
    var back = 0;
    await _pump(t, _all(), onBackToLearn: () => back++);
    await _tapKey(t, 'find-angle-corner-b');
    expect(find.text('已选'), findsOneWidget);
    await _tapKey(t, 'find-angle-corner-b');
    expect(find.text('已选'), findsNothing);
    await _tapKey(t, 'find-angle-corner-b');
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    await _tapKey(t, 'find-angle-learn');
    expect(back, 1);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    await _pump(t, parseFindAngleItems(_otherLesson), groupSize: 2);
    await _tapKey(t, 'find-angle-corner-a');
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    await _tapKey(t, 'find-angle-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'find-angle-corner-a');
    await doFindAngleTool(t);
    await _tapKey(t, 'find-angle-check');
    await _tapKey(t, 'find-angle-next');
    expect(find.byKey(const Key('find-angle-rest')), findsOneWidget);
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
          body: FindAnglePracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindAnglePracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('find-angle-load-error')), findsOneWidget);
  });
}
