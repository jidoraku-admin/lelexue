// MA-13 B6：角卡拼搭判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';

AngleItem _item(AngleTarget t) => AngleItem(
  id: 'x',
  knowledgePointId: 'math.g3.v1.u05.k006',
  prompt: 'p',
  target: t,
);

void main() {
  late List<AngleItem> items;
  setUpAll(() {
    items = parseAngleItems(
      File('assets/data/math-g3-unit05-build-items.json').readAsStringSync(),
    );
  });

  test('数据：10 题，id 不重复，三类目标都有', () {
    expect(items.length, 10);
    expect(items.map((i) => i.id).toSet().length, 10);
    expect(items.map((i) => i.target).toSet().length, 3);
  });

  test('锐角：只有一张半直角卡才对', () {
    final it = _item(AngleTarget.acute);
    expect(judgeAngle(it, rights: 0, halves: 1).correct, isTrue);
    expect(judgeAngle(it, rights: 0, halves: 2).correct, isFalse);
    expect(judgeAngle(it, rights: 1, halves: 0).correct, isFalse);
    expect(judgeAngle(it, rights: 0, halves: 0).correct, isFalse);
  });

  test('直角：一张直角卡或两张半直角卡都对（多种摆法）', () {
    final it = _item(AngleTarget.right);
    expect(judgeAngle(it, rights: 1, halves: 0).correct, isTrue);
    expect(judgeAngle(it, rights: 0, halves: 2).correct, isTrue);
    expect(judgeAngle(it, rights: 0, halves: 1).correct, isFalse);
    expect(judgeAngle(it, rights: 1, halves: 1).correct, isFalse);
  });

  test('钝角：比直角大且不到平角；平角与空盘判错', () {
    final it = _item(AngleTarget.obtuse);
    expect(judgeAngle(it, rights: 1, halves: 1).correct, isTrue);
    expect(judgeAngle(it, rights: 0, halves: 3).correct, isTrue);
    expect(judgeAngle(it, rights: 2, halves: 0).correct, isFalse);
    expect(judgeAngle(it, rights: 1, halves: 0).correct, isFalse);
    expect(judgeAngle(it, rights: 0, halves: 0).correct, isFalse);
  });

  test('非法数据抛 FormatException', () {
    String one(String extra) =>
        '{"items":[{"id":"a","itemType":"math.build","variant":"B6",'
        '"knowledgePoint":"math.g3.v1.u05.k006","prompt":"p",$extra}]}';
    expect(() => parseAngleItems(one('"target":"x"')), throwsFormatException);
    expect(
      () => parseAngleItems(one('"target":"acute","hint":"30度"')),
      throwsFormatException,
    );
    expect(() => parseAngleItems('{"items":[]}'), throwsFormatException);
  });
}
