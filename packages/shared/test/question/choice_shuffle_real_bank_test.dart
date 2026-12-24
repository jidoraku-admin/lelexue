// S-69-c：洗牌读真实题库，不只用合成题 id。
// 浏览器无 dart:io，读文件只能在 VM 跑；Web 一致性由 choice_shuffle_test 的固定序列覆盖。
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/choice_shuffle.dart';

const _subjects = ['english', 'math', 'chinese', 'physics', 'chemistry'];

void _collect(Object? node, List<Map<String, dynamic>> out) {
  if (node is Map<String, dynamic>) {
    final answer = node['answer'];
    final options = node['options'];
    if (node['id'] is String &&
        answer is Map &&
        answer['kind'] == 'choice' &&
        answer['index'] is int &&
        options is List &&
        options.length >= 2 &&
        options.length <= 6) {
      out.add(node);
    }
    for (final v in node.values) {
      _collect(v, out);
    }
  } else if (node is List) {
    for (final v in node) {
      _collect(v, out);
    }
  }
}

List<Map<String, dynamic>> _bank(String subject) {
  final dir = Directory('../../apps/$subject/assets');
  final out = <Map<String, dynamic>>[];
  if (!dir.existsSync()) return out;
  for (final f in dir.listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.json')) continue;
    try {
      _collect(jsonDecode(f.readAsStringSync()), out);
    } on FormatException {
      continue;
    }
  }
  return out;
}

void main() {
  for (final subject in _subjects) {
    test('$subject 真实题库：洗牌后答案不变，正确项位置占比不超 50%', () {
      final items = _bank(subject);
      if (items.length < 30) {
        // 该科暂无足量带 answer.kind=choice 的题：不判定占比。
        // ignore: avoid_print
        print('$subject：单选题 ${items.length} 道，不足 30，跳过占比判定');
        return;
      }
      final counts = <int, int>{};
      for (final q in items) {
        final options = [
          for (final o in q['options'] as List)
            o is Map && o['text'] is String ? o['text'] as String : jsonEncode(o)
        ];
        final idx = (q['answer'] as Map)['index'] as int;
        if (idx < 0 || idx >= options.length) continue;
        final r = shuffleChoiceOptions(
            questionId: q['id'] as String,
            options: options,
            answerIndexes: [idx]);
        expect(r.options[r.answerIndex], options[idx], reason: '${q['id']}');
        counts[r.answerIndex] = (counts[r.answerIndex] ?? 0) + 1;
      }
      final total = counts.values.fold<int>(0, (a, b) => a + b);
      for (final e in counts.entries) {
        expect(e.value / total, lessThanOrEqualTo(0.5),
            reason: '$subject：第 ${e.key + 1} 项占 ${e.value}/$total');
      }
    });
  }
}
