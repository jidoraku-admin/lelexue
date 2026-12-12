// MA-13 B6：角卡拼搭判定、数据与练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

AngleItem _item(AngleKind t, [List<String> c = const ['half', 'right']]) =>
    AngleItem(
      id: 't',
      knowledgePointId: 'math.g3.v1.u05.k007',
      prompt: 'p',
      target: t,
      allowedCards: c,
    );

void main() {
  late List<AngleItem> items;
  setUpAll(() {
    items = parseAngleItems(
      File('assets/data/math-g3-unit05-build-items.json').readAsStringSync(),
    );
  });

  test('数据：12 题可解析，覆盖三种目标，k006/k007 都有', () {
    expect(items.length, 12);
    expect(items.map((i) => i.target).toSet(), AngleKind.values.toSet());
    expect(items.map((i) => i.knowledgePointId).toSet().length, 2);
  });

  test('角类型：1 份锐、2 份直、3 份钝；空盘与 4 份（平角）不是本册的角', () {
    expect(angleKindOf(0), isNull);
    expect(angleKindOf(1), AngleKind.acute);
    expect(angleKindOf(2), AngleKind.right);
    expect(angleKindOf(3), AngleKind.obtuse);
    expect(angleKindOf(4), isNull);
  });

  test('判定：锐角、直角、钝角各自的对错，多解都对', () {
    expect(judgeAngle(_item(AngleKind.acute), ['half']).correct, isTrue);
    expect(judgeAngle(_item(AngleKind.acute), ['right']).correct, isFalse);
    expect(judgeAngle(_item(AngleKind.right), ['right']).correct, isTrue);
    expect(
      judgeAngle(_item(AngleKind.right), ['half', 'half']).correct,
      isTrue,
    );
    expect(
      judgeAngle(_item(AngleKind.obtuse), ['right', 'half']).correct,
      isTrue,
    );
    expect(
      judgeAngle(_item(AngleKind.obtuse), ['half', 'half', 'half']).correct,
      isTrue,
    );
    expect(
      judgeAngle(_item(AngleKind.obtuse), ['right', 'right']).correct,
      isFalse,
    );
    expect(judgeAngle(_item(AngleKind.right), []).correct, isFalse);
  });

  test('判定：用了不允许的卡判错', () {
    expect(
      judgeAngle(_item(AngleKind.right, ['half']), ['right']).correct,
      isFalse,
    );
  });

  test('解析：目标拼不出时抛错', () {
    const bad =
        '{"items":[{"id":"x","itemType":"math.build","variant":"B6",'
        '"knowledgePoint":"math.g3.v1.u05.k007","prompt":"p",'
        '"target":"acute","allowedCards":["right"]}]}';
    expect(() => parseAngleItems(bad), throwsFormatException);
  });

  test('反馈文案：小了、大了、空盘、用错卡，不含度数', () {
    final obtuse = _item(AngleKind.obtuse);
    expect(angleFeedback(obtuse, {'s0': 'right-0'}), contains('小'));
    expect(
      angleFeedback(_item(AngleKind.acute), {'s0': 'right-0'}),
      contains('大'),
    );
    expect(angleFeedback(obtuse, {}), contains('先放'));
    expect(
      angleFeedback(_item(AngleKind.right, ['half']), {'s0': 'right-0'}),
      contains('不能'),
    );
    expect(angleFeedback(obtuse, {'s0': 'right-0'}), isNot(contains('度')));
  });

  test('拖拽配置：4 个槽位，摆对判对，空盘判错', () {
    final c = angleConfigFor(
      _item(AngleKind.right, ['right']),
      onAnswer: (_) {},
    );
    expect(c.slots.length, 4);
    expect(c.parts.every((p) => p.id.startsWith('right-')), isTrue);
    expect(c.judge!({'s0': 'right-0'}).correct, isTrue);
    expect(c.judge!({}).correct, isFalse);
  });

  testWidgets('练习页：渲染题干与进度', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnglePracticePage(
            items: [items.first],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('angle-prompt')), findsOneWidget);
    expect(find.byKey(const Key('angle-progress')), findsOneWidget);
  });
}
