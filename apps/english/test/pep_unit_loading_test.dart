import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_index.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-280：应用单元加载读 PEP 数据（assets/data/pep），缺字段时容错。
void main() {
  test('PEP 索引：六个单元名取 PEP 目录，文件均存在', () {
    expect(UnitIndex.defaultIndexPath, UnitIndex.pepIndexPath);
    final raw = File(UnitIndex.pepIndexPath).readAsStringSync();
    expect(raw, contains('Making friends'));
    expect(raw, isNot(contains('Greetings')));
    for (var i = 1; i <= 6; i++) {
      expect(File('assets/data/pep/unit$i.json').existsSync(), isTrue);
    }
  });

  for (var i = 1; i <= 6; i++) {
    test('PEP unit$i.json 可被 UnitLoader 解析，关卡题目非空', () {
      final unit = const UnitLoader().parse(
        File('assets/data/pep/unit$i.json').readAsStringSync(),
      );
      expect(unit.code, 'Unit $i');
      expect(unit.words, isNotEmpty);
      expect(unit.levels, isNotEmpty);
      for (final level in unit.levels) {
        expect(level.questions, isNotEmpty, reason: level.id);
      }
    });
  }
}
