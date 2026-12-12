// MA-13 B6：角卡拼搭判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';

void main() {
  late List<AngleItem> items;
  setUpAll(() {
    items = parseAngleItems(
      File('assets/data/math-g3-unit05-build-items.json').readAsStringSync(),
    );
  });

  AngleItem byTarget(AngleTarget t) => items.firstWhere((i) => i.target == t);

  test('数据：6 题，id 不重复，三类目标都有，知识点为 k006/k007', () {
    expect(items.length, 6);
    expect(items.map((i) => i.id).toSet().length, 6);
    expect(items.map((i) => i.target).toSet().length, 3);
    expect(
      items.every(
        (i) =>
            i.knowledgePointId.endsWith('k006') ||
            i.knowledgePointId.endsWith('k007'),
      ),
      isTrue,
    );
  });

  test('classifyAngle：各区间与边界', () {
    expect(classifyAngle(rightCards: 0, halfCards: 0), AngleKind.empty);
    expect(classifyAngle(rightCards: 0, halfCards: 1), AngleKind.acute);
    expect(classifyAngle(rightCards: 1, halfCards: 0), AngleKind.right);
    expect(classifyAngle(rightCards: 0, halfCards: 2), AngleKind.right);
    expect(classifyAngle(rightCards: 1, halfCards: 1), AngleKind.obtuse);
    expect(classifyAngle(rightCards: 0, halfCards: 3), AngleKind.obtuse);
    expect(classifyAngle(rightCards: 2, halfCards: 0), AngleKind.other);
    expect(classifyAngle(rightCards: 0, halfCards: 4), AngleKind.other);
    expect(
      () => classifyAngle(rightCards: -1, halfCards: 0),
      throwsArgumentError,
    );
  });

  test('judgeAngle：多种摆法都对，其余判错，空盘与平角判错', () {
    final right = byTarget(AngleTarget.right);
    expect(judgeAngle(right, rightCards: 1, halfCards: 0).correct, isTrue);
    expect(judgeAngle(right, rightCards: 0, halfCards: 2).correct, isTrue);
    expect(judgeAngle(right, rightCards: 0, halfCards: 1).correct, isFalse);
    expect(judgeAngle(right, rightCards: 0, halfCards: 0).correct, isFalse);
    final acute = byTarget(AngleTarget.acute);
    expect(judgeAngle(acute, rightCards: 0, halfCards: 1).correct, isTrue);
    expect(judgeAngle(acute, rightCards: 1, halfCards: 0).correct, isFalse);
    final obtuse = byTarget(AngleTarget.obtuse);
    expect(judgeAngle(obtuse, rightCards: 1, halfCards: 1).correct, isTrue);
    expect(judgeAngle(obtuse, rightCards: 0, halfCards: 3).correct, isTrue);
    expect(judgeAngle(obtuse, rightCards: 2, halfCards: 0).correct, isFalse);
    expect(
      judgeAngle(obtuse, rightCards: 1, halfCards: 0).kind,
      AngleKind.right,
    );
  });

  test('题面与提示不出现具体度数', () {
    final re = RegExp(r'\d\s*[°度]');
    for (final i in items) {
      expect(re.hasMatch(i.prompt), isFalse, reason: i.id);
      expect(re.hasMatch(i.hint ?? ''), isFalse, reason: i.id);
    }
  });

  test('非法数据抛 FormatException', () {
    String one(String prompt, String extra) =>
        '{"items":[{"id":"a","itemType":"math.build","variant":"B6",'
        '"knowledgePoint":"math.g3.v1.u05.k006","prompt":"$prompt",$extra}]}';
    expect(
      () => parseAngleItems(one('p', '"target":"x"')),
      throwsFormatException,
    );
    expect(
      () => parseAngleItems(one('搭出 90 度的角', '"target":"right"')),
      throwsFormatException,
    );
    expect(() => parseAngleItems('{"items":[]}'), throwsFormatException);
  });
}
