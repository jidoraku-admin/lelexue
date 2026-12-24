import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_edition.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-280：应用默认读 assets/*/pep（版本→册→单元→课）。
void main() {
  test('默认读 PEP 目录，学习数据路径带版本目录', () {
    expect(englishEditionDir, 'pep');
    expect(learnScriptAsset('Unit 3'), 'assets/learn/pep/unit3.json');
  });

  test('PEP 索引六个单元，文件都存在，单元名取自 PEP 数据', () {
    final index = jsonDecode(
      File('assets/data/pep/index.json').readAsStringSync(),
    );
    final units = index['units'] as List;
    expect(units.length, 6);
    for (final u in units) {
      final f = File('assets/data/pep/${u['file']}');
      expect(f.existsSync(), isTrue);
      final data = jsonDecode(f.readAsStringSync());
      expect(u['code'], data['unit']);
      expect(u['title'], data['title']);
    }
  });

  for (var n = 1; n <= 6; n++) {
    test('PEP unit$n：缺 scenario、句型题、运用题时仍能组装，认词关每词一题', () {
      final unit = const UnitLoader().parse(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      );
      final wordQs = unit.levels
          .where((l) => l.stage == Stage.word)
          .expand((l) => l.questions);
      expect(wordQs.length, unit.words.length);
      expect(unit.levels.any((l) => l.stage == Stage.boss), isTrue);
      expect(unit.levels.every((l) => l.questions.isNotEmpty), isTrue);
    });

    test('PEP learn/unit$n：按 -a、-b 课号解析出各课脚本', () {
      final scripts = parseLearnScripts(
        File('assets/learn/pep/unit$n.json').readAsStringSync(),
      );
      expect(
        scripts.keys.toList()..sort(),
        n == 1
            ? [1, 2, 3, 4, 5]
            : n == 2 || n == 3 || n == 4 || n == 5 || n == 6
            ? [1, 2, 3, 4]
            : [1, 2, 3],
      );
      for (final s in scripts.values) {
        expect(s.screens, isNotEmpty);
      }
    });
  }
}
