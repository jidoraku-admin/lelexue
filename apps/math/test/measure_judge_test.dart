// MA-61 R3b：天平称重判定与数据。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit03-measure-items.json';

String _one(Map<String, dynamic> over) {
  final base = <String, dynamic>{
    'id': 'x1',
    'itemType': 'math.build',
    'variant': 'measure_mass',
    'knowledgePoint': 'math.g3.v1.u03.k008',
    'prompt': 'p',
    'objectName': '物体',
    'objectG': 1000,
    'weightSteps': [100, 1000],
  };
  base.addAll(over);
  return jsonEncode({
    'items': [base],
  });
}

void main() {
  late List<MassItem> items;
  setUpAll(() => items = parseMassItems(File(_path).readAsStringSync()));

  test('数据：能解析，id 不重复，每题可解', () {
    expect(items.map((i) => i.id).toSet().length, items.length);
    expect(items.length, greaterThanOrEqualTo(5));
  });

  test('1 千克：1000 克砝码、十个 100 克、五百加五百都判对', () {
    final it = items.firstWhere((i) => i.objectG == 1000);
    expect(judgeMass(it, [1000]).correct, isTrue);
    expect(judgeMass(it, List.filled(10, 100)).correct, isTrue);
    expect(judgeMass(it, [500, 500]).correct, isTrue);
    expect(judgeMass(it, [500, 100, 100, 100, 100, 100]).correct, isTrue);
  });

  test('顺序无关：换顺序仍判对', () {
    final it = items.firstWhere((i) => i.objectG == 2500);
    expect(judgeMass(it, [2000, 500]).correct, isTrue);
    expect(judgeMass(it, [500, 2000]).correct, isTrue);
  });

  test('过多、过少、空盘、非法砝码、超个数都判错，方向正确', () {
    final it = items.firstWhere((i) => i.objectG == 500);
    expect(judgeMass(it, [500, 100]).correct, isFalse);
    expect(judgeMass(it, [500, 100]).tilt, BalanceTilt.weightsHeavier);
    expect(judgeMass(it, [200]).correct, isFalse);
    expect(judgeMass(it, [200]).tilt, BalanceTilt.objectHeavier);
    expect(judgeMass(it, const []).correct, isFalse);
    expect(judgeMass(it, [300, 200]).correct, isFalse);
    const many = MassItem(
      id: 'm',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: 'p',
      objectName: 'o',
      objectG: 13,
      weightSteps: [1],
    );
    expect(judgeMass(many, List.filled(13, 1)).correct, isFalse);
  });

  test('估测题：误差内判对，超出判错', () {
    final it = items.firstWhere((i) => i.tolerance > 0);
    // MA-308：苹果约 200 克，容差 50——两块 100 克判对，一块 100 克（差 100）不算平衡。
    expect(judgeMass(it, [100, 100]).correct, isTrue);
    expect(judgeMass(it, [100, 100, 100]).correct, isFalse);
    expect(judgeMass(it, [100]).correct, isFalse);
    expect(judgeMass(it, [500]).correct, isFalse);
  });

  test('换算表与显示：1 千克 = 1000 克，大数不溢出', () {
    expect(massUnitG['kg'], 1000);
    expect(massUnitG['t']! * 3000, 3000000000);
    expect(massLabel(2000), '2 千克');
    expect(massLabel(350), '350 克');
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseMassItems('[]'), throwsFormatException);
    expect(() => parseMassItems('{"items":[]}'), throwsFormatException);
    expect(
      () => parseMassItems(_one({'variant': 'B4'})),
      throwsFormatException,
    );
    expect(() => parseMassItems(_one({'objectG': 0})), throwsFormatException);
    expect(
      () => parseMassItems(_one({'weightSteps': []})),
      throwsFormatException,
    );
    expect(
      () => parseMassItems(
        _one({
          'weightSteps': [100, 100],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseMassItems(_one({'knowledgePoint': 'bad'})),
      throwsFormatException,
    );
    expect(
      () => parseMassItems(
        _one({
          'objectG': 150,
          'weightSteps': [100],
        }),
      ),
      throwsFormatException,
      reason: '档位凑不出',
    );
    expect(
      () => parseMassItems(
        _one({
          'objectG': 150,
          'weightSteps': [100],
          'tolerance': 50,
        }),
      ),
      returnsNormally,
    );
    final one = (jsonDecode(_one({})) as Map<String, dynamic>)['items'][0];
    final dup = jsonEncode({
      'items': [one, one],
    });
    expect(() => parseMassItems(dup), throwsFormatException);
  });

  test('groupSize：缺省 5，非法抛错', () {
    expect(parseMassGroupSize(_one({})), 5);
    expect(parseMassGroupSize('{"groupSize":3,"items":[]}'), 3);
    expect(() => parseMassGroupSize('{"groupSize":0}'), throwsFormatException);
  });
}
