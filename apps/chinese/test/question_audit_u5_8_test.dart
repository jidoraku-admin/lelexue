import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-165：题目核对「确认错误」修复防回归（依据 docs/planning/question-audit-2026-12-25）。
/// 每题恰有一个正确选项，且填入答案后整句固定。
void main() {
  Map<String, dynamic> find(int u, String id) {
    final d = jsonDecode(
      File('assets/tongbian/g3a/chinese-unit$u.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    Map<String, dynamic>? hit;
    void walk(Object? o) {
      if (o is Map<String, dynamic>) {
        if (o['id'] == id && o.containsKey('options')) hit = o;
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(d);
    return hit!;
  }

  const fixed = <(int, String, String)>[
    (5, 'tr22', '大家齐心协力，一起使劲，终于把大石头推开了。'),
    (6, 'sfx31', '冬天到了，小熊躲进洞里冬眠。'),
    (6, 'tr9', '傍晚的湖面很美，四周的景物倒映在水里。'),
    (6, 'tr17', '做蛋糕的原料有面粉、鸡蛋和糖。'),
    (6, 'tr29', '这种药的效果很明显，病人好得很快。'),
    (7, 'tr9', '他太专心了，甚至连饭也忘了吃。'),
    (7, 'tr18', '我们要充分利用课余时间读书。'),
    (8, 'tr1', '他不小心跌倒了，膝盖破了皮。'),
    (8, 'tr26', '坐了一夜的船，我们终于回到了陆地上。'),
  ];

  for (final (u, id, full) in fixed) {
    test('unit$u $id 恰有一个正确选项且整句成立', () {
      final q = find(u, id);
      final opts = (q['options'] as List).cast<String>();
      expect(opts.toSet().length, opts.length);
      final ans = opts[q['answerIndex'] as int];
      expect((q['sentence'] as String).replaceFirst('___', ans), full);
    });
  }
}
