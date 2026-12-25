import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-458：U4–6 题目核对修复的数据防回归。
void main() {
  test('match_clear 每单元词对数不少于格数的一半（U5 曾只有 7 对打不开）', () {
    final d =
        jsonDecode(File('assets/data/pep/match_clear.json').readAsStringSync())
            as Map;
    for (final e in (d['units'] as Map).entries) {
      final u = e.value as Map;
      final g = u['grid'] as List;
      final n = (g[0] as int) * (g[1] as int) ~/ 2;
      expect((u['pairs'] as List).length >= n, isTrue, reason: e.key);
    }
  });

  test('U6 jp007 答案是 Chen Jie，对话里没有 Sarah', () {
    final d =
        jsonDecode(
              File(
                'assets/data/pep/question_bank/unit6_judge_passage.json',
              ).readAsStringSync(),
            )
            as Map;
    final q = (d['questions'] as List).cast<Map>().firstWhere(
      (q) => q['id'] == 'english.g3.pep.u06.jp007',
    );
    final opts = (q['options'] as List).map((o) => (o as Map)['text']).toList();
    final idx = (q['answer'] as Map)['index'] as int;
    expect(opts[idx], 'Chen Jie');
    expect(opts.contains('Sarah'), isFalse);
    expect(jsonEncode(q['explanation']).contains('Sarah'), isFalse);
  });
}
