import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-475：课内练「认读」「听选」按课取词，只出本课「学」页里教过的词（不够一局才用前面课的词）。
// 每个单元：课 N 的词必须出现在学习数据第 1～N 课的屏文字或 words 里。
void main() {
  Map<String, dynamic> load(String f) =>
      jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>;
  String norm(String s) => s.toLowerCase().replaceAll('’', "'");

  for (var u = 1; u <= 6; u++) {
    test('Unit $u：每课的词都在「学」里教过（本课或更早的课）', () {
      final unit = load('assets/data/pep/unit$u.json');
      final learn = (load('assets/learn/pep/unit$u.json')['lessons'] as List)
          .cast<Map<String, dynamic>>();
      final lessons = (unit['lessons'] as List).cast<Map<String, dynamic>>();
      String taughtUpTo(int n) => norm(
        [
          for (var i = 0; i < n; i++)
            for (final s in (learn[i]['screens'] as List).cast<Map>()) ...[
              s['text'] as String,
              ...((s['words'] as List?) ?? const []).cast<String>(),
            ],
        ].join(' '),
      );
      for (var n = 1; n <= lessons.length; n++) {
        final text = taughtUpTo(n);
        for (final w in (lessons[n - 1]['words'] as List).cast<String>()) {
          expect(
            RegExp("(^|[^a-z'])${RegExp.escape(norm(w))}(\$|[^a-z'])")
                .hasMatch(text),
            isTrue,
            reason: 'Unit $u 第$n课的词 $w 在「学」第 1～$n 课里没教过',
          );
        }
      }
    });
  }

  // EN-T-492：按教材归课后，只剩 U3 的 red（教材 U3 只在短语 red panda 里出现，red 本身是 U5 的词）不挂课。
  // U5 的 some 同理：教材里 some 是 U2 的词（B 部分 Start to read），U5 只在 draw some colours 里带到，不单独挂课。
  const unassigned = <int, Set<String>>{
    3: {'red'},
    5: {'some'},
  };

  test('三课合起来覆盖单元全部词（待核对归属的词除外，见 unassigned）', () {
    for (var u = 1; u <= 6; u++) {
      final unit = load('assets/data/pep/unit$u.json');
      final all = {
        for (final w in (unit['words'] as List)) (w as Map)['en'] as String,
      };
      final inLessons = {
        for (final l in (unit['lessons'] as List))
          ...((l as Map)['words'] as List).cast<String>(),
      };
      expect(
        all.difference(inLessons),
        unassigned[u] ?? <String>{},
        reason: 'Unit $u',
      );
    }
  });
}
