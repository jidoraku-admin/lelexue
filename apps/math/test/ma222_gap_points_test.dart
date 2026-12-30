// MA-222：第 6、7 单元补点 k011（分数表示长度和时间）、k014（用 2、5、7 组两位数）、
// k015（搭配两种方式对比）：每点 6 题（≥3 道常规 + ≥2 道备用）、学页有讲解屏与要点。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _j(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  const base = 'assets/pep/g3a';
  final cases = {
    6: ['math.g3.v1.u06.k011'],
    7: ['math.g3.v1.u07.k014', 'math.g3.v1.u07.k015'],
  };
  for (final e in cases.entries) {
    for (final kp in e.value) {
      test('$kp 题数≥5、题干互不相同、正确答案在选项内', () {
        // 观察题 3 + 应用题 3：共 6 题（≥3 道常规 + ≥2 道备用）。
        final items = [
          for (final f in ['items', 'apply-items'])
            ...(_j('$base/data/math-g3-unit0${e.key}-$f.json')['items'] as List)
                .where((i) => (i['knowledgePoints'] as List).contains(kp)),
        ];
        expect(items.length, 6);
        expect(items.map((i) => i['stem']['text']).toSet().length, items.length);
        for (final i in items) {
          final idx = i['answer']['index'] as int;
          expect(idx >= 0 && idx < (i['options'] as List).length, true);
          expect((i['options'] as List).length, 3);
        }
      });
    }
  }

  test('7.13：2、5、7 组没有重复数字的两位数共 6 个，答案与穷举一致', () {
    final nums = <int>[
      for (final a in [2, 5, 7])
        for (final b in [2, 5, 7])
          if (a != b) a * 10 + b,
    ];
    expect(nums.length, 6);
    final items = [
      for (final f in ['items', 'apply-items'])
        ...(_j('$base/data/math-g3-unit07-$f.json')['items'] as List).where(
          (i) => (i['knowledgePoints'] as List).contains('math.g3.v1.u07.k014'),
        ),
    ];
    String ans(Map i) => i['options'][i['answer']['index']]['text'] as String;
    final byStem = {for (final i in items) i['stem']['text'] as String: ans(i)};
    expect(byStem.values.contains('6 个'), true);
    expect(byStem.values.contains('75'), true);
    expect(byStem.values.contains('25'), true);
    expect(byStem.values.contains('52、57'), true);
    expect(byStem.values.contains('55'), true);
    expect(nums.reduce((a, b) => a > b ? a : b), 75);
    expect(nums.reduce((a, b) => a < b ? a : b), 25);
  });

  test('学页：新点有讲解屏（steps 演示）和本课要点', () {
    final u6 = _j('$base/learn/unit06.json')['lessons'][1];
    final u7 = _j('$base/learn/unit07.json')['lessons'][4];
    int steps(Map l) => (l['screens'] as List)
        .where((s) => s['demoKind'] == 'steps')
        .length;
    expect(steps(u6), 1);
    expect(steps(u7), 2);
    for (final l in [u6, u7]) {
      for (final s in l['screens'] as List) {
        expect((s['text'] as String).length <= 120, true, reason: s['text']);
      }
    }
    final kp6 = (u6['screens'] as List).firstWhere((s) => s['type'] == 'keypoints');
    final kp7 = (u7['screens'] as List).firstWhere((s) => s['type'] == 'keypoints');
    expect((kp6['keyPoints'] as List).length, 4);
    expect((kp7['keyPoints'] as List).length, 5);
  });
}
