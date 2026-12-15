import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-232：按课补题数据校验（设计见 docs/product/english-lesson-structure-design.md §3、§5）。
/// 每题带 lesson 字段，且与 assets/data/lesson_map.json 的知识点挂课一致；
/// 每课每个掌握步骤达到最少题量。
void main() {
  const dir = 'assets/data/';
  const units = ['u01', 'u02', 'u03', 'u04', 'u05', 'u06'];
  final map = jsonDecode(
    File('${dir}lesson_map.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final mapUnits = map['units'] as Map<String, dynamic>;

  List<Map<String, dynamic>> bank(String unit, String kind) {
    final f = File(
      '${dir}question_bank/unit${int.parse(unit.substring(1))}_$kind.json',
    );
    if (!f.existsSync()) return const [];
    final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    return (d['questions'] as List).cast<Map<String, dynamic>>();
  }

  const kinds = ['choose', 'listen_choose', 'complete_dialogue'];
  const allKinds = [...kinds, 'judge_passage', 'transform'];

  String kpOf(Map<String, dynamic> q) =>
      (q['knowledgePoints'] as List).first as String;

  Map<String, int> lessonOfKp(String unit) {
    final lessons = mapUnits[unit] as Map<String, dynamic>;
    return {
      for (final e in lessons.entries)
        for (final k in e.value as List)
          k as String: int.parse(e.key.substring(6)),
    };
  }

  test('课映射覆盖每个单元的全部知识点且不重复', () {
    for (final u in units) {
      final unit = jsonDecode(
        File('$dir${'unit${int.parse(u.substring(1))}'}.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final ids = [
        for (final k in unit['knowledgePoints'] as List)
          (k as Map)['id'] as String,
      ];
      final mapped = [
        for (final e in (mapUnits[u] as Map<String, dynamic>).values)
          ...(e as List),
      ];
      expect(mapped.toSet(), ids.toSet(), reason: u);
      expect(mapped.length, ids.length, reason: '$u 知识点重复挂课');
    }
  });

  test('每道题都有 lesson 字段，且与知识点挂课一致，题目 id 唯一', () {
    for (final u in units) {
      final m = lessonOfKp(u);
      final seen = <String>{};
      for (final kind in kinds) {
        for (final q in bank(u, kind)) {
          expect(seen.add(q['id'] as String), isTrue, reason: '${q['id']} 重复');
          expect(q['lesson'], m[kpOf(q)], reason: '${q['id']} lesson');
        }
      }
    }
  });

  test('每课每个掌握步骤达到最少题量', () {
    for (final u in units) {
      final m = lessonOfKp(u);
      for (final lesson in {...m.values}) {
        final kps = [
          for (final e in m.entries)
            if (e.value == lesson) e.key,
        ];
        int count(String kind) =>
            bank(u, kind).where((q) => q['lesson'] == lesson).length;
        // 步骤 2 听选 ≥6，步骤 4 对话 ≥4。
        expect(
          count('listen_choose'),
          greaterThanOrEqualTo(6),
          reason: '$u L$lesson 听选',
        );
        expect(
          count('complete_dialogue'),
          greaterThanOrEqualTo(4),
          reason: '$u L$lesson 对话',
        );
        // 步骤 3 句型：每知识点 ≥3 题。
        for (final kp in kps) {
          final n = bank(u, 'choose').where((q) => kpOf(q) == kp).length;
          expect(n, greaterThanOrEqualTo(3), reason: '$kp 选择题');
        }
        // 步骤 5 本课小测：本课题目总数 ≥ 4 步最低量之和 + 8 备用题。
        final total = allKinds.fold<int>(0, (a, k) => a + count(k));
        expect(
          total,
          greaterThanOrEqualTo(6 + 4 + 8 + 8),
          reason: '$u L$lesson 总量',
        );
      }
    }
  });

  test('Lesson 3 内容薄的单元（U2、U4、U6）有 ≥8 道情境题（对话＋听选）', () {
    for (final u in ['u02', 'u04', 'u06']) {
      final n = [
        'listen_choose',
        'complete_dialogue',
      ].expand((k) => bank(u, k)).where((q) => q['lesson'] == 3).length;
      expect(n, greaterThanOrEqualTo(8), reason: u);
    }
  });

  test('新增对话与听选题结构合格：原创、单一空位、答案下标合法、状态 draft', () {
    for (final u in units) {
      for (final kind in ['listen_choose', 'complete_dialogue']) {
        for (final q in bank(u, kind)) {
          final opts = q['options'] as List;
          final idx = (q['answer'] as Map)['index'] as int;
          expect(
            idx,
            inInclusiveRange(0, opts.length - 1),
            reason: '${q['id']}',
          );
          expect(
            opts.map((o) => (o as Map)['text']).toSet().length,
            opts.length,
            reason: '${q['id']} 选项重复',
          );
          expect(
            (q['source'] as Map)['origin'],
            'original',
            reason: '${q['id']}',
          );
          expect(q['status'], 'draft', reason: '${q['id']}');
          final stem = q['stem'] as Map;
          if (kind == 'complete_dialogue') {
            expect(
              '____'.allMatches(stem['text'] as String).length,
              1,
              reason: '${q['id']} 空位',
            );
          } else {
            expect((stem['audio'] as String).trim(), isNotEmpty);
          }
        }
      }
    }
  });
}
