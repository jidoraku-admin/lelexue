import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-515：对话摆演六个单元的对话自洽。
/// ①台词与选项都有语音；②用到的词都属于本单元与前面各单元（没学过的词不出现）；
/// ③每步恰有一个正确回应；④同一单元里同一句台词最多出现 2 次、同一「台词+正确回应」不重复；
/// ⑤同一句正确回应最多出现 3 次（Yes/No/Me too/数字类）或 2 次（其他）；
/// ⑥「I'm N years old.」与场景身份（role）里的岁数一致；
/// ⑦每课（连同前面各课）至少 4 步，每课至少有本课场景。
void main() {
  final data =
      jsonDecode(File('assets/data/pep/dialogue_play.json').readAsStringSync())
          as Map<String, dynamic>;
  final audio =
      jsonDecode(File('assets/audio/audio_index.json').readAsStringSync())
          as Map<String, dynamic>;
  final units = data['units'] as Map<String, dynamic>;

  Set<String> tokens(String s) => RegExp(
    r"[A-Za-z']+",
  ).allMatches(s.toLowerCase()).map((m) => m.group(0)!).toSet();

  Set<String> learned(int n) {
    final out = <String>{
      'a', 'an', 'the', 'is', 'are', 'am', 'you', 'i', 'me', 'my', 'your', 'it',
      "it's", "i'm", "that's", 'what', 'how', 'do', "don't", 'yes', 'no', 'too',
      'and', 'this', 'that', 'have', 'like', 'please', 'old', 'years', 'year',
      'many', 'here', 'make', 'thank', 'happy', 'to', 'we', 'can', 'sarah',
      'mike', 'miss', 'oh', 'ok',
    };
    for (var k = 1; k <= n; k++) {
      final u =
          jsonDecode(File('assets/data/pep/unit$k.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final w in (u['words'] as List).cast<Map<String, dynamic>>()) {
        out.addAll(tokens(w['en'] as String));
      }
      for (final s in (u['sentences'] as List).cast<String>()) {
        out.addAll(tokens(s));
      }
    }
    return out;
  }

  // 复数（apples、grapes、cats）按单数算学过。
  Set<String> unknown(Set<String> toks, Set<String> ok) => {
    for (final t in toks)
      if (!ok.contains(t) &&
          !(t.endsWith('s') && ok.contains(t.substring(0, t.length - 1))))
        t,
  };

  final loose = RegExp(r'^(Yes|No|Me too|Thank you|Two|Three)');
  for (var n = 1; n <= 6; n++) {
    final scenes = ((units['unit$n'] as Map)['scenes'] as List)
        .cast<Map<String, dynamic>>();
    final ok = learned(n);
    test('Unit $n：台词有语音、词在范围内、每步一个正确回应、不重复', () {
      final lineCount = <String, int>{};
      final pairs = <String>{};
      final correctCount = <String, int>{};
      for (final s in scenes) {
        final role = s['role'] as String;
        for (final st in (s['steps'] as List).cast<Map<String, dynamic>>()) {
          final line = st['line'] as String;
          expect(audio.containsKey(line), isTrue, reason: '台词无语音：$line');
          expect(
            unknown(tokens(line), ok),
            isEmpty,
            reason: 'unit$n 台词「$line」含没学过的词',
          );
          lineCount[line] = (lineCount[line] ?? 0) + 1;
          final choices = (st['choices'] as List).cast<Map<String, dynamic>>();
          expect(choices.length, greaterThanOrEqualTo(2), reason: line);
          expect(
            choices.where((c) => c['correct'] == true).length,
            1,
            reason: '「$line」必须恰有一个正确回应',
          );
          expect(
            choices.map((c) => c['text']).toSet().length,
            choices.length,
            reason: '「$line」选项重复',
          );
          for (final c in choices) {
            final t = c['text'] as String;
            expect(audio.containsKey(t), isTrue, reason: '选项无语音：$t');
            expect(
              unknown(tokens(t), ok),
              isEmpty,
              reason: 'unit$n 选项「$t」含没学过的词',
            );
            expect(
              (c['result'] as String?)?.isNotEmpty ?? false,
              isTrue,
              reason: '「$t」没有结果文字',
            );
            if (c['correct'] == true) {
              expect(
                pairs.add('$line=>$t'),
                isTrue,
                reason: 'unit$n 重复的「台词+正确回应」：$line => $t',
              );
              correctCount[t] = (correctCount[t] ?? 0) + 1;
              final m = RegExp(r"I'm (\w+) years old").firstMatch(t);
              if (m != null) {
                const nums = {
                  'five': '五',
                  'six': '六',
                  'seven': '七',
                  'eight': '八',
                  'ten': '十',
                };
                final zh = nums[m.group(1)];
                if (zh != null) {
                  expect(role, contains('$zh岁'), reason: role);
                }
              }
            }
          }
        }
      }
      lineCount.forEach((line, c) {
        expect(c, lessThanOrEqualTo(2), reason: 'unit$n 台词「$line」出现 $c 次');
      });
      correctCount.forEach((t, c) {
        expect(
          c,
          lessThanOrEqualTo(loose.hasMatch(t) ? 3 : 2),
          reason: 'unit$n 正确回应「$t」出现 $c 次',
        );
      });
    });
    test('Unit $n：每课连同前面各课至少 4 步，且每课有本课场景', () {
      for (var lesson = 1; lesson <= 3; lesson++) {
        final own = scenes.where((s) => s['lesson'] == lesson).toList();
        expect(own, isNotEmpty, reason: 'unit$n 第 $lesson 课没有本课场景');
        var steps = 0;
        for (final s in scenes) {
          if ((s['lesson'] as int) <= lesson) {
            steps += (s['steps'] as List).length;
          }
        }
        expect(
          steps,
          greaterThanOrEqualTo(4),
          reason: 'unit$n 第 $lesson 课（含前面各课）不足 4 步',
        );
      }
    });
  }
}
