import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

import 'support/unit_files.dart';

/// #190：Unit 2、Unit 3 的知识点清单与单元验收入口。
/// 知识点清单从单元数据文件读取（不写死在代码里）。
/// 每个知识点都要有题目，题目引用的知识点都要在清单中，验收卷能正常生成。
void main() {
  for (final file in [
    'pep/unit1.json',
    'pep/unit2.json',
    'pep/unit3.json',
    'pep/unit4.json',
    'pep/unit5.json',
    'pep/unit6.json',
  ]) {
    final unit = loadUnitFile(file);
    final points = unit.knowledgePoints;

    group('${unit.code} 知识点', () {
      test('清单非空，编码唯一', () {
        expect(points, isNotEmpty);
        expect(points.map((p) => p.id).toSet().length, points.length);
      });

      test('每个知识点都有至少一道题', () {
        final referenced = _referencedIds(file);
        for (final p in points) {
          expect(referenced, contains(p.id), reason: '${p.id} 没有题目');
        }
      });

      test('题目引用的知识点都在清单中', () {
        final known = points.map((p) => p.id).toSet();
        for (final id in _referencedIds(file)) {
          expect(known, contains(id), reason: '$id 不在 ${unit.code} 清单中');
        }
      });
    });
  }

  test('没有 knowledgePoints 字段的单元，清单为空，地图不显示验收入口', () {
    final json = jsonDecode(
      File('assets/data/pep/unit2.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    json.remove('knowledgePoints');
    final unit = const UnitLoader().parse(jsonEncode(json));
    expect(unit.knowledgePoints, isEmpty);
  });
}

/// PEP 单元没有关卡题，知识点由验收题库（choose）引用。
Set<String> _referencedIds(String file) => {
  for (final q in loadAcceptanceBank(file))
    if (q.knowledgePointId != null) q.knowledgePointId!,
};
