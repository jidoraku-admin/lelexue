// MA-13 B6：角卡拼搭判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';

void main() {
  late List<AngleItem> items;
  setUpAll(() {
    items = parseAngleItems(
      File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
          .readAsStringSync(),
    );
  });

  AngleItem of(AngleTarget t) => items.firstWhere((i) => i.target == t);

  test('数据：18 题，id 不重复，三类目标都有，每个知识点至少 5 题', () {
    expect(items.length, 18);
    expect(items.map((i) => i.id).toSet().length, 18);
    for (final t in AngleTarget.values) {
      expect(items.any((i) => i.target == t), isTrue);
    }
    for (final k in ['k006', 'k007']) {
      expect(
        items.where((i) => i.knowledgePointId.endsWith(k)).length,
        greaterThanOrEqualTo(5),
      );
    }
  });

  test('锐角：一张半直角卡对；直角或空盘判错', () {
    final it = of(AngleTarget.acute);
    expect(judgeAngle(it, 0, 1).correct, isTrue);
    expect(judgeAngle(it, 1, 0).correct, isFalse);
    expect(judgeAngle(it, 0, 0).correct, isFalse);
  });

  test('直角：一张直角卡或两张半直角卡都对', () {
    final it = of(AngleTarget.right);
    expect(judgeAngle(it, 1, 0).correct, isTrue);
    expect(judgeAngle(it, 0, 2).correct, isTrue);
    expect(judgeAngle(it, 0, 1).correct, isFalse);
    expect(judgeAngle(it, 1, 1).correct, isFalse);
  });

  test('钝角：直角加半直角、三张半直角都对；平角及以上判错', () {
    final it = of(AngleTarget.obtuse);
    expect(judgeAngle(it, 1, 1).correct, isTrue);
    expect(judgeAngle(it, 0, 3).correct, isTrue);
    expect(judgeAngle(it, 2, 0).correct, isFalse);
    expect(judgeAngle(it, 0, 4).correct, isFalse);
    expect(judgeAngle(it, 2, 0).kind, isNull);
  });

  test('负数抛 ArgumentError；非法数据抛 FormatException', () {
    expect(() => judgeAngle(items.first, -1, 0), throwsArgumentError);
    expect(
      () => parseAngleItems(
        '{"items":[{"id":"a","itemType":"math.build","variant":"B6",'
        '"knowledgePoint":"math.g3.v1.u05.k006","prompt":"p","target":"x"}]}',
      ),
      throwsFormatException,
    );
  });
}
