// MA-13 B5：分块拼分数判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_judge.dart';

void main() {
  late List<FractionItem> items;
  setUpAll(() {
    items = parseFractionItems(
      File('assets/pep/g3a/data/math-g3-unit06-build-items.json').readAsStringSync(),
    );
  });

  test('数据：18 题，id 不重复，份数在 2–8', () {
    expect(items.length, 18);
    expect(items.map((i) => i.id).toSet().length, 18);
    expect(items.every((i) => i.parts >= 2 && i.parts <= 8), isTrue);
  });

  test('exact：恰好摆出目标份数才对，多或少判错，空盘判错', () {
    final it = items[1]; // 3/4
    expect(judgeFraction(it, 3).correct, isTrue);
    expect(judgeFraction(it, 2).correct, isFalse);
    expect(judgeFraction(it, 4).correct, isFalse);
    expect(judgeFraction(it, 0).correct, isFalse);
    expect(judgeFraction(it, 2).placed, 2);
  });

  test('greater：比 3/8 大的多种摆法都对，等于或更少判错', () {
    final it = items.firstWhere((i) => i.id.endsWith('.b015')); // 8 份里比 3 份多
    for (final n in [4, 5, 6, 7, 8]) {
      expect(judgeFraction(it, n).correct, isTrue, reason: '$n 份');
    }
    expect(judgeFraction(it, 3).correct, isFalse);
    expect(judgeFraction(it, 1).correct, isFalse);
    expect(judgeFraction(it, 9).correct, isFalse);
  });

  test('非法数据抛 FormatException', () {
    String one(String extra) =>
        '{"items":[{"id":"a","itemType":"math.build","variant":"B5",'
        '"knowledgePoint":"math.g3.v1.u06.k001","prompt":"p",$extra}]}';
    expect(
      () => parseFractionItems(one('"parts":9,"mode":"exact","count":1')),
      throwsFormatException,
    );
    expect(
      () => parseFractionItems(one('"parts":4,"mode":"greater","count":4')),
      throwsFormatException,
    );
    expect(
      () => parseFractionItems(one('"parts":4,"mode":"exact","count":5')),
      throwsFormatException,
    );
    expect(
      () => parseFractionItems(one('"parts":4,"mode":"x","count":1')),
      throwsFormatException,
    );
  });
}
