// S-64-a R1：数位竖式「十换一」判定与题目数据（要求页 r01 ⑦、README F.1–F.2）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/place_value_judge.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit04-place-value-items.json';

String _one(String fields) =>
    '{"items":[{"id":"x","itemType":"math.build","variant":"place_value",'
    '"knowledgePoint":"math.g3.v1.u04.k003","prompt":"p",$fields}]}';

void main() {
  late List<PlaceValueItem> items;
  late PlaceValueItem sixByThree;
  setUpAll(() {
    items = parsePlaceValueItems(File(_path).readAsStringSync());
    sixByThree = items.firstWhere((i) => i.multiplicand == 6 && i.multiplier == 3);
  });

  test('数据：能解析，id 不重复，groupSize 为 5', () {
    expect(items.length, greaterThanOrEqualTo(5));
    expect(items.map((i) => i.id).toSet().length, items.length);
    expect(parsePlaceValueGroupSize(File(_path).readAsStringSync()), 5);
  });

  test('数据：每题按竖式逐位摆、逐次合成都能做对', () {
    for (final it in items) {
      final placed = <int, int>{};
      final merged = <int>[];
      for (var i = 0; i < it.blocksPerPlace.length; i++) {
        placed[i] = (placed[i] ?? 0) + it.blocksPerPlace[i] * it.multiplier;
      }
      for (var i = 0; i < placeValueMaxPlaces - 1; i++) {
        while ((placed[i] ?? 0) >= 10) {
          placed[i] = placed[i]! - 10;
          placed[i + 1] = (placed[i + 1] ?? 0) + 1;
          merged.add(i);
        }
      }
      expect(judgePlaceValue(it, placed, merged).correct, isTrue, reason: it.id);
    }
  });

  test('数据：第 4 单元每个用到数位竖式的课（1、2、3、4、5、7）至少 3 题（MA-103 重玩）', () {
    const lessons = {
      1: ['k001', 'k002'],
      2: ['k003'],
      3: ['k004'],
      4: ['k005'],
      5: ['k006', 'k007'],
      7: ['k009', 'k010'],
    };
    lessons.forEach((no, kps) {
      final n = items
          .where((i) => kps.any((k) => i.knowledgePointId.endsWith('.$k')))
          .length;
      expect(n, greaterThanOrEqualTo(3), reason: '第 $no 课只有 $n 题');
    });
  });

  test('6×3：个位 18 块不合成判错，并提示该合成的位', () {
    final r = judgePlaceValue(sixByThree, {0: 18}, []);
    expect(r.correct, isFalse);
    expect(r.needMergeAt, [0]);
  });

  test('6×3：合成十块后个位 8、十位 1 判对', () {
    expect(judgePlaceValue(sixByThree, {0: 8, 1: 1}, [0]).correct, isTrue);
  });

  test('直接摆出个位 8、十位 1 而没合成：判错，提示个位', () {
    final r = judgePlaceValue(sixByThree, {0: 8, 1: 1}, []);
    expect(r.correct, isFalse);
    expect(r.needMergeAt, [0]);
  });

  test('过多、过少、空盘、非法数位判错', () {
    expect(judgePlaceValue(sixByThree, {0: 9, 1: 1}, [0]).correct, isFalse);
    expect(judgePlaceValue(sixByThree, {0: 8}, [0]).correct, isFalse);
    expect(judgePlaceValue(sixByThree, {}, []).correct, isFalse);
    expect(judgePlaceValue(sixByThree, {0: 8, 1: 1, 5: 0}, [0]).correct, isFalse);
    expect(judgePlaceValue(sixByThree, {0: 8, 1: 1, 2: -1}, [0]).correct, isFalse);
  });

  test('数位顺序无关：同样的块数换个插入顺序也对', () {
    expect(judgePlaceValue(sixByThree, {1: 1, 0: 8}, [0]).correct, isTrue);
  });

  test('连续进位题可解：36×7 个位、十位都要合成', () {
    final it = items.firstWhere((i) => i.carryPlaces.length >= 2 && i.multiplicand < 100);
    expect(it.carryPlaces.length, greaterThanOrEqualTo(2));
  });

  test('乘数或被乘数含 0：不出现多余合成，做了多余合成判错', () {
    final zero = items.firstWhere((i) => i.multiplicand == 0 || i.multiplier == 0);
    expect(zero.carryPlaces, isEmpty);
    expect(judgePlaceValue(zero, {0: 0}, []).correct, isTrue);
    expect(judgePlaceValue(zero, {0: 0}, [0]).correct, isFalse);
    final mid = items.firstWhere((i) => i.blocksPerPlace.length == 3 && i.blocksPerPlace[1] == 0);
    expect(mid.carryPlaces.contains(1), isFalse);
  });

  test('carryPlaces 与实际进位不一致：解析抛 FormatException', () {
    expect(
      () => parsePlaceValueItems(_one(
        '"multiplicand":6,"multiplier":3,"blocksPerPlace":[6],"carryPlaces":[1],"target":[8,1]',
      )),
      throwsFormatException,
    );
  });

  test('其他非法数据抛 FormatException', () {
    // 积写错
    expect(
      () => parsePlaceValueItems(_one(
        '"multiplicand":6,"multiplier":3,"blocksPerPlace":[6],"carryPlaces":[0],"target":[9,1]',
      )),
      throwsFormatException,
    );
    // 被乘数各位写错
    expect(
      () => parsePlaceValueItems(_one(
        '"multiplicand":36,"multiplier":2,"blocksPerPlace":[3,6],"carryPlaces":[0],"target":[2,7]',
      )),
      throwsFormatException,
    );
    // variant 不对、乘数超过一位、items 为空
    expect(
      () => parsePlaceValueItems(_one(
        '"multiplicand":6,"multiplier":13,"blocksPerPlace":[6],"carryPlaces":[0],"target":[8,7]',
      )),
      throwsFormatException,
    );
    expect(() => parsePlaceValueItems('{"items":[]}'), throwsFormatException);
    expect(
      () => parsePlaceValueItems(
        '{"items":[{"id":"x","itemType":"math.build","variant":"B4",'
        '"knowledgePoint":"math.g3.v1.u04.k003","prompt":"p"}]}',
      ),
      throwsFormatException,
    );
  });
}
