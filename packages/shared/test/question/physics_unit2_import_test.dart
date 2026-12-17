import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-29-d：物理第二单元（第二章）导入核对（PH-117）。只读 apps/physics/assets/pep/g8a/data，
/// 验证「只导数据即可运行」：第二章关卡仅靠 levels.json 登记 + 数据文件，
/// 与第一章同一数据结构，无需新增代码；不修改物理目录。
const dir = '../../apps/physics/assets/pep/g8a/data';

Map<String, dynamic> load(String name) =>
    jsonDecode(File('$dir/$name').readAsStringSync()) as Map<String, dynamic>;

void main() {
  final levels = [
    for (final e in load('levels.json')['levels'] as List)
      Map<String, dynamic>.from(e as Map)
  ];
  final ch02 = levels.where((e) => (e['id'] as String).startsWith('ch02-'));

  test('第二章已登记，且登记项指向存在的数据文件、id 与文件名一致', () {
    expect(ch02, isNotEmpty);
    for (final e in ch02) {
      final id = e['id'] as String;
      expect(e['asset'], 'assets/pep/g8a/data/$id.json');
      expect(File('$dir/$id.json').existsSync(), isTrue, reason: id);
      expect(load('$id.json')['id'], id);
    }
  });

  test('第二章关卡与第一章同结构：题目含 prompt、选项、合法答案下标', () {
    for (final e in ch02) {
      final id = e['id'] as String;
      final d = load('$id.json');
      expect(d['type'], 'choice', reason: id);
      final qs = d['questions'] as List;
      expect(qs, isNotEmpty, reason: id);
      for (final q in qs) {
        final m = q as Map;
        expect((m['prompt'] as String).trim(), isNotEmpty, reason: id);
        final opts = (m['options'] as List).cast<String>();
        expect(opts.length, greaterThanOrEqualTo(2), reason: id);
        expect(opts.toSet().length, opts.length, reason: '$id 选项重复');
        expect(m['answer'], isA<int>(), reason: id);
        expect(m['answer'] as int, inInclusiveRange(0, opts.length - 1),
            reason: id);
      }
    }
  });

  test('登记表 id 全局唯一', () {
    final ids = levels.map((e) => e['id']).toList();
    expect(ids.toSet().length, ids.length);
  });
}
