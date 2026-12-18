import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

import 'support/unit_files.dart';

/// #190：Unit 2、Unit 3 的知识点清单与单元验收入口。
/// 知识点清单从单元数据文件读取（不写死在代码里）。
/// 每个知识点都要有题目，题目引用的知识点都要在清单中，验收卷能正常生成。
void main() {
  const acceptance = UnitAcceptance();

  for (final file in [
    'unit1.json',
    'unit2.json',
    'unit3.json',
    'unit4.json',
    'unit5.json',
    'unit6.json',
  ]) {
    final unit = loadUnitFile(file);
    final points = unit.knowledgePoints;

    group('${unit.code} 知识点', () {
      test('清单非空，编码唯一', () {
        expect(points, isNotEmpty);
        expect(points.map((p) => p.id).toSet().length, points.length);
      });

      test('每个知识点都有至少一道题', () {
        final referenced = _referencedIds(unit);
        for (final p in points) {
          expect(referenced, contains(p.id), reason: '${p.id} 没有题目');
        }
      });

      test('题目引用的知识点都在清单中', () {
        final known = points.map((p) => p.id).toSet();
        for (final id in _referencedIds(unit)) {
          expect(known, contains(id), reason: '$id 不在 ${unit.code} 清单中');
        }
      });

      test('验收卷可以生成，且每个知识点恰好一题', () {
        final paper = acceptance.generate(
          unit: unit,
          practicedQuestionIds: const {},
        );
        expect(paper.total, points.length);
        expect(
          paper.questions.map((q) => q.knowledgePointId).toSet(),
          points.map((p) => p.id).toSet(),
        );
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

Set<String> _referencedIds(Unit unit) => {
  for (final l in unit.levels)
    for (final q in l.questions)
      if (q.knowledgePointId != null) q.knowledgePointId!,
};
