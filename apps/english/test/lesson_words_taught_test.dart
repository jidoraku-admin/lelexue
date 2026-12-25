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
      String taughtUpTo(int n) => norm([
        for (var i = 0; i < n; i++)
          for (final s in (learn[i]['screens'] as List).cast<Map>()) ...[
            s['text'] as String,
            ...((s['words'] as List?) ?? const []).cast<String>(),
          ],
      ].join(' '));
      for (var n = 1; n <= lessons.length; n++) {
        final text = taughtUpTo(n);
        for (final w in (lessons[n - 1]['words'] as List).cast<String>()) {
          expect(
            RegExp(
              "(^|[^a-z'])${RegExp.escape(norm(w))}(\$|[^a-z'])",
            ).hasMatch(text),
            isTrue,
            reason: 'Unit $u 第$n课的词 $w 在「学」第 1～$n 课里没教过',
          );
        }
      }
    });
  }

  // 单元词表里没有挂到任何一课的词（教材归属待核对，不猜）：只允许下面这些，新增缺口会让测试失败。
  const unassigned = <int, Set<String>>{
    2: {'big', 'family', 'have', 'small'},
    3: {'Miss', 'animal', 'cute', 'fast', 'giraffe', 'go', 'like', 'red', 'tall', 'zoo'},
    4: {'garden', 'new', 'school', 'them', 'us'},
    5: {'bear', 'draw', 'duck', 'sea', 'some'},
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
