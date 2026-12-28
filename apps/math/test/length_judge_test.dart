// MA-13 B4 / MA-198：条块搭长度判定与题目数据（#3、#8438）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';

const _t35 = LengthItem(
  id: 'a',
  knowledgePointId: 'math.g3.v1.u03.k001',
  prompt: 'p',
  targetMm: 35,
  allowedUnits: ['mm', 'cm'],
);
const _cm100 = LengthItem(
  id: 'b',
  knowledgePointId: 'math.g3.v1.u03.k002',
  prompt: 'p',
  targetMm: 100,
  allowedUnits: ['cm'],
);

void main() {
  late List<LengthItem> items;
  setUpAll(() {
    items = parseLengthItems(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json').readAsStringSync(),
    );
  });

  test('数据：一组 5 题 5 种 mode，id 不重复', () {
    expect(items.length, 5);
    expect(items.map((i) => i.id).toSet().length, 5);
    expect(items.map((i) => i.mode).toSet().length, 5);
  });

  test('3 厘米 5 毫米：多种摆法都对，顺序不限', () {
    expect(
      judgeLength(_t35, ['cm', 'cm', 'cm', 'mm', 'mm', 'mm', 'mm', 'mm']).correct,
      isTrue,
    );
    expect(
      judgeLength(_t35, ['mm', 'cm', 'mm', 'cm', 'mm', 'cm', 'mm', 'mm']).correct,
      isTrue,
    );
  });

  test('过长、过短、空盘判错，并给出当前总长', () {
    final longer = judgeLength(_t35, ['cm', 'cm', 'cm', 'cm']);
    expect(longer.correct, isFalse);
    expect(longer.totalMm, 40);
    expect(judgeLength(_t35, ['cm', 'cm']).correct, isFalse);
    expect(judgeLength(_t35, []).correct, isFalse);
  });

  test('只准用厘米条：混入毫米条或分米条判错', () {
    expect(judgeLength(_cm100, List.filled(10, 'cm')).correct, isTrue);
    expect(judgeLength(_cm100, ['dm']).correct, isFalse);
    expect(
      judgeLength(_cm100, [...List.filled(9, 'cm'), 'mm']).correct,
      isFalse,
    );
  });

  test('超过 10 个槽位判错', () {
    expect(judgeLength(_t35, List.filled(11, 'mm')).correct, isFalse);
  });

  test('解析：目标无法在 10 槽内拼出时报错', () {
    const bad = '{"items":[{"id":"x","itemType":"math.build","variant":"B4",'
        '"knowledgePoint":"math.g3.v1.u03.k001","prompt":"p","targetMm":50,'
        '"allowedUnits":["mm"]}]}';
    expect(() => parseLengthItems(bad), throwsFormatException);
  });

  test('limit：长度对但块数超限判错；上限内拼不出的题解析报错', () {
    final it = items.firstWhere((i) => i.mode == LengthMode.limit);
    expect(
      judgeLength(it, ['dm', 'cm', 'cm', 'mm', 'mm', 'mm', 'mm', 'mm']).correct,
      isTrue,
    );
    final over = judgeLength(it, [
      'cm', 'cm', 'cm', 'cm', 'cm', 'cm', 'cm', 'cm', 'cm', 'cm',
    ]);
    expect(over.correct, isFalse);
    expect(over.overPieces, isTrue);
    const bad = '{"items":[{"id":"x","itemType":"math.build","variant":"B4",'
        '"mode":"limit","knowledgePoint":"math.g3.v1.u03.k003","prompt":"p",'
        '"targetMm":125,"allowedUnits":["mm","cm","dm"],"maxPieces":7,'
        '"object":{"name":"带"}}]}';
    expect(() => parseLengthItems(bad), throwsFormatException);
  });

  test('exchange：并成 1 块分米条才对，10 块厘米条不算', () {
    final it = items.firstWhere((i) => i.mode == LengthMode.exchange);
    expect(judgeLength(it, ['dm']).correct, isTrue);
    final r = judgeLength(it, List.filled(10, 'cm'));
    expect(r.correct, isFalse);
    expect(r.overPieces, isTrue);
  });

  test('数据校验：一组 5 题 mode 不足 4 种报错', () {
    final five = [for (var i = 0; i < 5; i++) _t35];
    expect(() => validateLengthSet(five), throwsFormatException);
    expect(() => validateLengthSet(items), returnsNormally);
  });

  test('compare：两件长度必须不同', () {
    const bad = '{"items":[{"id":"x","itemType":"math.build","variant":"B4",'
        '"mode":"compare","knowledgePoint":"math.g3.v1.u03.k005","prompt":"p",'
        '"targetMm":120,"compareTarget":120,"compareObject":{"name":"书"},'
        '"object":{"name":"笔"},"allowedUnits":["cm","dm"],'
        '"estimateOptions":["a","b","c"],"optionAnswer":0}]}';
    expect(() => parseLengthItems(bad), throwsFormatException);
  });
}
