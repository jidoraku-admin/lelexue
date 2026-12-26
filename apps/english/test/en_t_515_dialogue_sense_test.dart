import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-515：对话摆演第 5、6 单元的对话上下文自洽。
/// ①台词与选项都有语音；②同一单元正确回应的文字不重复（「Me too.」这类套路不连用）；
/// ③「I'm N years old.」类回应的数字与场景身份（role）一致；
/// ④台词里的词都属于本单元与前面各单元的词表/句型，或常用功能词（没学过的词不出现）。
void main() {
  final data =
      jsonDecode(File('assets/data/pep/dialogue_play.json').readAsStringSync())
          as Map<String, dynamic>;
  final audio =
      jsonDecode(File('assets/audio/audio_index.json').readAsStringSync())
          as Map<String, dynamic>;
  final units = data['units'] as Map<String, dynamic>;

  Set<String> tokens(String s) => RegExp(r"[A-Za-z']+")
      .allMatches(s.toLowerCase())
      .map((m) => m.group(0)!)
      .toSet();

  Set<String> learned(int n) {
    final out = <String>{
      'a', 'an', 'the', 'is', 'are', 'am', 'you', 'i', 'me', 'my', 'your', 'it',
      'it\'s', 'i\'m', 'that\'s', 'what', 'how', 'do', 'don\'t', 'yes', 'no',
      'too', 'and', 'this', 'that', 'have', 'like', 'please', 'old', 'years',
      'year', 'many', 'here', 'make', 'thank', 'happy', 'to', 'we', 'can',
    };
    for (var k = 1; k <= n; k++) {
      final u = jsonDecode(
        File('assets/data/pep/unit$k.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final w in (u['words'] as List).cast<Map<String, dynamic>>()) {
        out.addAll(tokens(w['en'] as String));
      }
      for (final s in (u['sentences'] as List).cast<String>()) {
        out.addAll(tokens(s));
      }
    }
    return out;
  }

  // 先管第 5、6 单元（重玩线程发现的硬伤）；第 2～4 单元另有数据问题，见 PR 说明。
  for (var n = 5; n <= 6; n++) {
    final scenes = ((units['unit$n'] as Map)['scenes'] as List)
        .cast<Map<String, dynamic>>();
    final ok = learned(n);
    test('Unit $n：台词有语音、正确回应不重复、数字与身份一致、不出现没学过的词', () {
      final correct = <String>[];
      for (final s in scenes) {
        final role = s['role'] as String;
        for (final st in (s['steps'] as List).cast<Map<String, dynamic>>()) {
          final line = st['line'] as String;
          expect(audio.containsKey(line), isTrue, reason: '台词无语音：$line');
          expect(tokens(line).difference(ok), isEmpty,
              reason: 'unit$n 台词「$line」含没学过的词');
          for (final c in (st['choices'] as List).cast<Map<String, dynamic>>()) {
            final t = c['text'] as String;
            expect(audio.containsKey(t), isTrue, reason: '选项无语音：$t');
            expect(tokens(t).difference(ok), isEmpty,
                reason: 'unit$n 选项「$t」含没学过的词');
            if (c['correct'] == true) {
              correct.add(t);
              final m = RegExp(r"I'm (\w+) years old").firstMatch(t);
              if (m != null) {
                // 场景身份写了年龄时，回答必须一致（如「你是七岁的小客人」）。
                const nums = {'five': '五', 'six': '六', 'seven': '七', 'eight': '八', 'ten': '十'};
                final zh = nums[m.group(1)];
                if (zh != null) expect(role, contains('$zh岁'), reason: role);
              }
            }
          }
        }
      }
      expect(correct.toSet().length, correct.length,
          reason: 'unit$n 正确回应重复：$correct');
    });
  }
}
