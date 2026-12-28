// MA-43-b 收尾：基于 lessonManifest 的全单元校验（MA-43-a 定稿第 5、7 节）。
// 1) 每个知识点恰属一课；2) 每课观察选择、应用题 ≥5 题且每个知识点 ≥3 题；
// 3) 有搭建类题的课，搭建类合计 ≥3 题。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';

String _p(int u) => u.toString().padLeft(2, '0');

Map<String, int> _count(String path) {
  final f = File(path);
  if (!f.existsSync()) return {};
  final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  final m = <String, int>{};
  for (final i in json['items'] as List) {
    final kp = i.containsKey('knowledgePoint')
        ? i['knowledgePoint'] as String
        : (i['knowledgePoints'] as List).first as String;
    m[kp] = (m[kp] ?? 0) + 1;
  }
  return m;
}

void main() {
  test('课表共 7 单元 40 课', () {
    expect(mathLessonManifest.length, 40);
  });

  test('每个知识点恰属一课，且课表知识点都在清单中', () {
    for (var u = 1; u <= 7; u++) {
      final doc = jsonDecode(
        File('../../docs/data/math-g3-unit${_p(u)}-knowledge-points.json')
            .readAsStringSync(),
      );
      final ids = <String>{};
      void walk(dynamic n) {
        if (n is Map) {
          final id = n['id'];
          if (id is String && id.startsWith('math.g3.v1.u${_p(u)}.k')) {
            ids.add(id);
          }
          n.values.forEach(walk);
        } else if (n is List) {
          n.forEach(walk);
        }
      }

      walk(doc);
      expect(ids, isNotEmpty, reason: 'u$u');
      // MA-69：k002、k005 已移出本册（教材没有），编码保留在知识点清单中不复用，
      // 数据平台映射沿用；它们不属于任何一课。
      const removed = {'math.g3.v1.u01.k002', 'math.g3.v1.u01.k005'};
      for (final id in ids.where((id) => !removed.contains(id))) {
        final n = lessonsOfUnit(u).where((l) => l.kpIds.contains(id)).length;
        expect(n, 1, reason: '$id 应恰属一课');
      }
      for (final l in lessonsOfUnit(u)) {
        for (final id in l.kpIds) {
          expect(ids, contains(id), reason: '课表知识点 $id 不在知识点清单');
        }
      }
    }
  });

  for (final e in const {'观察选择': 'items', '应用题': 'apply-items'}.entries) {
    test('${e.key}：每课合计 ≥5 题，每个知识点 ≥3 题（全 7 单元）', () {
      for (var u = 1; u <= 7; u++) {
        final counts = _count(
          'assets/pep/g3a/data/math-g3-unit${_p(u)}-${e.value}.json',
        );
        for (final l in lessonsOfUnit(u)) {
          var total = 0;
          for (final id in l.kpIds) {
            final n = counts[id] ?? 0;
            expect(
              n,
              greaterThanOrEqualTo(3),
              reason: 'u$u 第 ${l.lessonNo} 课 $id ${e.key}',
            );
            total += n;
          }
          expect(
            total,
            greaterThanOrEqualTo(5),
            reason: 'u$u 第 ${l.lessonNo} 课 ${e.key}',
          );
        }
      }
    });
  }

  test('搭建类：该课有搭建题时合计 ≥3 题（全单元）', () {
    for (var u = 1; u <= 7; u++) {
      final counts = _count(
        'assets/pep/g3a/data/math-g3-unit${_p(u)}-build-items.json',
      );
      if (counts.isEmpty) continue;
      for (final l in lessonsOfUnit(u)) {
        final total = l.kpIds.fold<int>(0, (s, id) => s + (counts[id] ?? 0));
        if (total > 0) {
          // MA-198：第 3 单元条块搭长度改为「一组 5 题 5 种操作」，两课共用这一组，
          // 每课只要求 ≥1 题（两课合计由 lesson_min_items_test 把关）。
          expect(
            total,
            greaterThanOrEqualTo(u == 3 ? 1 : 3),
            reason: 'u$u 第 ${l.lessonNo} 课搭建类',
          );
        }
      }
    }
  });
}
