// MA-43-b：按课补题后的题量校验（依据 MA-43-a 定稿第 7 节验收线）。
// 课表 lessonManifest 由 MA-43-c 落地；这里先按设计稿第 2 节的映射自带一份“课 → 知识点”表，
// 校验：观察选择 ≥5 且每知识点 ≥3；应用题 ≥5 且每知识点 ≥3；有搭建类的课搭建类 ≥3。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 单元号 → 课 → 知识点序号（设计稿第 2 节，曹冲称象按第 7 节归第 3 单元第 6 课）。
const _lessons = <int, List<List<int>>>{
  1: [
    [1, 2],
    [3, 4, 5],
    [6],
  ],
  3: [
    [1],
    [2, 3, 4, 5],
    [6],
    [7],
    [8, 9, 10],
    [11],
  ],
};

/// 有搭建类步骤的课：单元号 → 课序号（从 0 起）→ 搭建数据文件与知识点字段。
const _buildLessons = <int, Map<int, String>>{
  3: {1: 'assets/data/math-g3-unit03-build-items.json'},
};

String _kp(int u, int k) =>
    'math.g3.v1.u${u.toString().padLeft(2, '0')}.k${k.toString().padLeft(3, '0')}';

Map<String, int> _countByKp(String path) {
  final json = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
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
  for (final entry in const {
    '观察选择': ['items', 1],
    '应用题': ['apply-items', 3],
  }.entries) {
    test('${entry.key}：每课 ≥5 题，每个知识点 ≥3 题（第 1、3 单元）', () {
      final file = entry.value[0] as String;
      for (final e in _lessons.entries) {
        final u = e.key;
        final path =
            'assets/data/math-g3-unit${u.toString().padLeft(2, '0')}-$file.json';
        final counts = _countByKp(path);
        for (final (idx, kps) in e.value.indexed) {
          var total = 0;
          for (final k in kps) {
            final n = counts[_kp(u, k)] ?? 0;
            expect(n, greaterThanOrEqualTo(3), reason: 'u$u 第 ${idx + 1} 课 k$k');
            total += n;
          }
          expect(total, greaterThanOrEqualTo(5), reason: 'u$u 第 ${idx + 1} 课');
        }
      }
    });
  }

  test('第 3 单元条块搭长度：长度换算与选单位一课（k003–k005）补到每点 ≥1，课合计 ≥3', () {
    final counts = _countByKp('assets/data/math-g3-unit03-build-items.json');
    for (final k in [3, 4, 5]) {
      expect(counts[_kp(3, k)] ?? 0, greaterThanOrEqualTo(1), reason: 'k$k');
    }
    final lesson = [2, 3, 4, 5].fold<int>(0, (s, k) => s + (counts[_kp(3, k)] ?? 0));
    expect(lesson, greaterThanOrEqualTo(3));
    expect(_buildLessons[3], isNotEmpty);
  });

  test('第 5 单元第 3 课角卡拼搭（k005）与第 6 单元第 4 课分块拼分数（k006、k007）各 ≥3 题', () {
    final u5 = _countByKp('assets/data/math-g3-unit05-build-items.json');
    expect(u5[_kp(5, 5)] ?? 0, greaterThanOrEqualTo(3));
    final u6 = _countByKp('assets/data/math-g3-unit06-build-items.json');
    expect((u6[_kp(6, 6)] ?? 0) + (u6[_kp(6, 7)] ?? 0), greaterThanOrEqualTo(3));
  });

  test('新增第 3 单元 k011（曹冲称象）观察选择与应用题各 6 题，并录入知识点清单', () {
    expect(_countByKp('assets/data/math-g3-unit03-items.json')[_kp(3, 11)], 6);
    expect(
        _countByKp('assets/data/math-g3-unit03-apply-items.json')[_kp(3, 11)], 6);
    final kps = File('../../docs/data/math-g3-unit03-knowledge-points.json')
        .readAsStringSync();
    expect(kps, contains(_kp(3, 11)));
  });
}
