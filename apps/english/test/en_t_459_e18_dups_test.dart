import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459：审核报告 E18 近似重复题已改写，不再与对应题同题。
Map<String, dynamic> _q(String file, String id) {
  final d = jsonDecode(
    File('assets/data/pep/question_bank/$file.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return (d['questions'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((q) => (q['id'] as String).endsWith('.$id'));
}

String _key(Map<String, dynamic> q) {
  final s = q['stem'] as Map<String, dynamic>;
  return '${s['audio'] ?? ''}|${s['text']}';
}

void main() {
  test('E18 改写后的题与原对应题不同题', () {
    final pairs = <List<String>>[
      ['unit1_choose', 'ch025', 'unit1_choose', 'ch028'],
      ['unit3_choose', 'ch005', 'unit3_choose', 'ch012'],
      ['unit3_complete_dialogue', 'cd001', 'unit3_complete_dialogue', 'cd008'],
      ['unit3_listen_choose', 'lc006', 'unit3_listen_choose', 'lc016'],
      ['unit2_complete_dialogue', 'cd001', 'unit2_complete_dialogue', 'cd006'],
      ['unit2_complete_dialogue', 'cd003', 'unit2_complete_dialogue', 'cd007'],
    ];
    for (final p in pairs) {
      expect(_key(_q(p[0], p[1])), isNot(_key(_q(p[2], p[3]))),
          reason: '${p[1]} 与 ${p[3]}');
    }
  });
}
