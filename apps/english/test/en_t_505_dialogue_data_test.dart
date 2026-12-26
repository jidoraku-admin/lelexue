import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-505：对话摆演数据——每课至少 4 步、第 2～6 单元步骤不重复、每步恰一个正确回应、
/// 第 2～6 单元干扰项不是「Bye!/Hello!/Hi!」这类一眼错的回应。
void main() {
  final data =
      jsonDecode(File('assets/data/pep/dialogue_play.json').readAsStringSync())
          as Map<String, dynamic>;
  final units = data['units'] as Map<String, dynamic>;

  for (var n = 1; n <= 6; n++) {
    final scenes = ((units['unit$n'] as Map)['scenes'] as List)
        .cast<Map<String, dynamic>>();
    test('Unit $n：每课 ≥4 步、步骤不重复、正确选项总在选项里', () {
      final lines = <String>[];
      for (final s in scenes) {
        for (final st in (s['steps'] as List).cast<Map<String, dynamic>>()) {
          lines.add(st['line'] as String);
          final choices = (st['choices'] as List).cast<Map<String, dynamic>>();
          expect(choices.where((c) => c['correct'] == true).length, 1,
              reason: 'unit$n ${st['line']} 必须恰有一个正确回应');
          expect(choices.length, greaterThanOrEqualTo(2));
          final texts = choices.map((c) => c['text']).toList();
          expect(texts.toSet().length, texts.length, reason: '选项不重复');
          if (n >= 2) {
            for (final c in choices.where((c) => c['correct'] != true)) {
              expect(['Bye!', 'Hello!', 'Hi!'].contains(c['text']), isFalse,
                  reason: 'unit$n ${st['line']} 干扰项「${c['text']}」太明显');
            }
          }
        }
      }
      // 第 1 单元第 1 课只有问好、道别、问名字，台词本来就少，允许重复。
      if (n >= 2) {
        expect(lines.toSet().length, lines.length, reason: 'unit$n 步骤有重复：$lines');
      }
      for (final lesson in [1, 2, 3]) {
        final count = scenes
            .where((s) => (s['lesson'] as int) <= lesson)
            .fold<int>(0, (a, s) => a + (s['steps'] as List).length);
        expect(count, greaterThanOrEqualTo(4), reason: 'unit$n 第$lesson课');
      }
    });
  }
}
