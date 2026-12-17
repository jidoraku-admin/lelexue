import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-29-e：化学第二单元导入核对（C2-01 至 C2-07、C2-08）。只读 apps/chemistry/assets/rj/g9a/data，
/// 验证「只导数据即可运行」：第二单元题组仅靠 chemistry_units.json 登记 + 数据文件，
/// 与第一单元同一数据结构，无需新增代码；不修改化学目录。
const dir = '../../apps/chemistry/assets/rj/g9a/data';

Map<String, dynamic> load(String name) =>
    jsonDecode(File('$dir/$name').readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> setsOf(String file) => [
      for (final s in load(file)['sets'] as List)
        Map<String, dynamic>.from(s as Map)
    ];

void main() {
  const files = [
    'chemistry_unit2_questions.json',
    'chemistry_unit2_e1_questions.json',
    'chemistry_unit2_e3_questions.json',
  ];
  final sets = <String, Map<String, dynamic>>{};
  for (final f in files) {
    for (final s in setsOf(f)) {
      sets[s['set'] as String] = s;
    }
  }

  test('第二单元已登记，登记的每个题组都有数据文件提供', () {
    final units = (load('chemistry_units.json')['units'] as List).cast<Map>();
    final u2 = units.firstWhere((u) => u['unit'] == 2);
    final registered = [
      for (final s in u2['questionSets'] as List) (s as Map)['set'] as String
    ];
    expect(registered, isNotEmpty);
    expect(registered.toSet().length, registered.length);
    for (final id in registered) {
      expect(sets.containsKey(id), isTrue, reason: '$id 无数据');
    }
  });

  test('题组与第一单元同结构：prompt、选项不重复、合法 answerIndex、题 id 唯一', () {
    final seen = <String>{};
    for (final entry in sets.entries) {
      final qs = entry.value['questions'] as List;
      expect(qs, isNotEmpty, reason: entry.key);
      for (final q in qs) {
        final m = q as Map;
        expect((m['prompt'] as String).trim(), isNotEmpty, reason: entry.key);
        final opts = (m['options'] as List).cast<String>();
        expect(opts.length, greaterThanOrEqualTo(2), reason: entry.key);
        expect(opts.toSet().length, opts.length, reason: '${entry.key} 选项重复');
        final a = m['answerIndex'];
        expect(a, isA<int>(), reason: entry.key);
        expect(a as int, inInclusiveRange(0, opts.length - 1),
            reason: entry.key);
        expect((m['explanation'] as String).trim(), isNotEmpty,
            reason: entry.key);
        final key = '${entry.key}/${m['id']}';
        expect(seen.add(key), isTrue, reason: '$key 重复');
      }
    }
  });

  test('搭建题（build）数据结构完整，id 唯一，归属第 2 单元', () {
    final builds =
        (load('chemistry_unit2_build.json')['builds'] as List).cast<Map>();
    expect(builds, isNotEmpty);
    final ids = builds.map((b) => b['id']).toList();
    expect(ids.toSet().length, ids.length);
    for (final b in builds) {
      expect(b['unit'], 2);
      expect((b['id'] as String).startsWith('chemistry.g9.v1.u02.'), isTrue);
      expect(b['itemType'], 'build');
      expect((b['options'] as Map)['slots'], isNotEmpty, reason: '${b['id']}');
    }
  });
}
