import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-29-c：语文第二单元导入核对（CH-22）。只读 docs/data 下的第 2 单元题库，
/// 验证「只导数据即可运行」：同一登记表与校验器，无需新增代码；不改语文目录。
const registry = <String, String>{
  'chinese.match_char_pinyin': 'pairs',
  'chinese.pick_by_radical': 'choice',
  'chinese.word_chain': 'multi',
  'chinese.timed_choice': 'choice',
  'chinese.fill_word': 'choice',
  'chinese.reading_choice': 'choice',
};

const dir = '../../docs/data';

List<Map<String, dynamic>> load(String name) {
  final d = jsonDecode(File('$dir/$name').readAsStringSync());
  final list = d is Map ? d['items'] as List : d as List;
  return [for (final e in list) Map<String, dynamic>.from(e as Map)];
}

List<Map<String, dynamic>> loadUnit(String prefix) {
  final files = Directory(dir)
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.startsWith(prefix) && n.endsWith('-items.json'))
      .toList()
    ..sort();
  return [for (final f in files) ...load(f)];
}

void main() {
  final u1 = loadUnit('chinese-g3a-unit1-');
  final u2 = loadUnit('chinese-g3a-unit2-');

  test('第 2 单元题库非空，且均属 u02', () {
    expect(u2, isNotEmpty);
    for (final q in u2) {
      expect(q['unit'], 'u02', reason: q['id'] as String);
      expect(q['subject'], 'chinese');
    }
  });

  test('第 2 单元每题通过单题校验（沿用第 1 单元登记表，无需新代码）', () {
    for (final q in u2) {
      expect(validateQuestion(q, registry: registry), isEmpty,
          reason: q['id'] as String);
    }
  });

  test('第 1+2 单元合并后 id 与题干唯一', () {
    expect(validateUniqueness([...u1, ...u2]), isEmpty);
  });

  test('第 2 单元题型均已在第 1 单元出现过登记', () {
    final known = {for (final q in u1) q['itemType']};
    for (final q in u2) {
      expect(known, contains(q['itemType']), reason: q['id'] as String);
    }
  });
}
