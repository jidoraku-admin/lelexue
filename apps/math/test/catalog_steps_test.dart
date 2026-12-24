// MA-49-b：步骤、开岛动画、挑战入口、学习数据路径都来自目录数据，代码不按单元号判断。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';

void main() {
  final catalog = MathCatalog.parse(
    File('assets/pep/g3a/catalog.json').readAsStringSync(),
  );

  test('每个单元都有学习数据路径，且文件存在', () {
    for (final u in catalog.units) {
      expect(u.learnFile, isNotNull, reason: '单元 ${u.unitNo}');
      expect(File(u.learnFile!).existsSync(), isTrue, reason: u.learnFile);
    }
  });

  test('步骤数据文件都存在，步骤键只允许已知类型', () {
    const known = {
      'build',
      'occlusion',
      'net',
      'length',
      'ruler',
      'measure',
      'expr',
      'angle',
      'findAngle',
      'geometry',
      'fractionOps',
      'pairing',
      'fraction',
      'placeValue',
      'sumPick',
      'tilePlace',
      'lineClear',
    };
    for (final u in catalog.units) {
      for (final e in u.stepFiles.entries) {
        expect(known, contains(e.key));
        expect(File(e.value).existsSync(), isTrue, reason: e.value);
      }
    }
  });

  test('目录里没有声明的步骤、挑战与开岛动画，单元就没有', () {
    final u7 = catalog.units.firstWhere((u) => u.unitNo == 7);
    expect(u7.stepFiles.keys, [
      'pairing',
      'tilePlace',
      'lineClear',
      'sumPick',
    ]); // MA-72 搭配树、MA-104 方块拼放、MA-105 凑数框选
    expect(u7.hasChallenge, isFalse);
    expect(u7.intro, isNull);
    expect(u7.viewpointConcepts, isFalse);
  });

  test('三上快照：第 1 单元不再有搭建与遮挡（MA-69），长度第 3，角度第 5，分数第 6', () {
    Set<int> having(String k) => {
      for (final u in catalog.units)
        if (u.stepFiles.containsKey(k)) u.unitNo,
    };
    expect(having('build'), isEmpty);
    expect(having('occlusion'), isEmpty);
    expect(having('net'), {1});
    expect(having('length'), {3});
    expect(having('ruler'), {3}); // MA-72：刻度尺量一量接入第 3 单元
    expect(having('measure'), {3}); // MA-72：天平称一称接入第 3 单元
    expect(having('expr'), {2}); // MA-72：运算顺序排一排接入第 2 单元
    expect(having('angle'), {5});
    expect(having('findAngle'), {5}); // MA-72：生活里找角接入第 5 单元
    expect(having('geometry'), {5}); // MA-72：线的延伸接入第 5 单元
    expect(having('fraction'), {6});
    expect(having('fractionOps'), {6}); // MA-72：分数条拼板接入第 6 单元
    expect(having('pairing'), {7}); // MA-72：搭配树接入第 7 单元
    expect(having('placeValue'), {4});
    expect(having('sumPick'), {2, 3, 4, 6, 7}); // MA-105
    expect(having('tilePlace'), {
      4,
      6,
      7,
    }); // MA-104：第 4 单元乘法面积模型、第 6 单元分数、第 7 单元面积
    expect(having('lineClear'), {
      4,
      6,
      7,
    }); // MA-104：第 4 单元凑十、第 6 单元分数、第 7 单元分数复习
  });
}
