// MA-13 B4：条块搭长度判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';

void main() {
  late List<LengthItem> items;
  setUpAll(() {
    items = parseLengthItems(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json')
          .readAsStringSync(),
    );
  });

  LengthItem byId(String n) => items.firstWhere((i) => i.id.endsWith(n));

  test('数据：id 不重复，每题都能在 10 槽内拼出（解析时已校验）', () {
    expect(items.length, 16);
    expect(items.map((i) => i.id).toSet().length, items.length);
  });

  test('3 厘米 5 毫米：多种摆法都对，顺序不限', () {
    final it = byId('.b002');
    expect(
      judgeLength(it, ['cm', 'cm', 'cm', 'mm', 'mm', 'mm', 'mm', 'mm']).correct,
      isTrue,
    );
    expect(
      judgeLength(it, ['mm', 'cm', 'mm', 'cm', 'mm', 'cm', 'mm', 'mm']).correct,
      isTrue,
    );
  });

  test('过长、过短、空盘判错，并给出当前总长', () {
    final it = byId('.b002');
    final longer = judgeLength(it, ['cm', 'cm', 'cm', 'cm']);
    expect(longer.correct, isFalse);
    expect(longer.totalMm, 40);
    expect(judgeLength(it, ['cm', 'cm']).correct, isFalse);
    expect(judgeLength(it, []).correct, isFalse);
  });

  test('只准用厘米条：混入毫米条或分米条判错', () {
    final it = byId('.b003');
    expect(judgeLength(it, List.filled(10, 'cm')).correct, isTrue);
    expect(judgeLength(it, ['dm']).correct, isFalse);
    expect(
      judgeLength(it, [
        'cm',
        'cm',
        'cm',
        'cm',
        'cm',
        'cm',
        'cm',
        'cm',
        'cm',
        'mm',
      ]).correct,
      isFalse,
    );
  });

  test('超过 10 个槽位判错', () {
    expect(judgeLength(byId('.b001'), List.filled(11, 'mm')).correct, isFalse);
  });

  test('解析：目标无法在 10 槽内拼出时报错', () {
    const bad = '''
{"items":[{"id":"x","itemType":"math.build","variant":"B4",
"knowledgePoint":"math.g3.v1.u03.k001","prompt":"p","targetMm":50,
"allowedUnits":["mm"]}]}
''';
    expect(() => parseLengthItems(bad), throwsFormatException);
  });
}
