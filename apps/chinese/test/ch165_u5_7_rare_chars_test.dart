import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-165：第二轮结论 B 表「生僻字干扰项」换成教材字，防回归。
void main() {
  const bad = {
    5: ['葺', '埔', '仃', '呑', '晟', '吏'],
    6: ['馅', '戊', '宓', '檀', '傧', '矾'],
    7: ['亥', '咨', '荀', '苟', '迢', '泌', '邂', '毘', '骡', '搪'],
    8: ['啾'],
  };
  const answers = {
    5: {'sfx13': '茸', 'tr3': '捕', 'tr11': '停', 'tr16': '吞', 'tr19': '盛', 'tr21': '使'},
    6: {'sfx40': '焰', 'tr16': '茂', 'tr18': '密', 'tr28': '坛', 'tr36': '滨', 'tr37': '帆'},
    7: {'sfx5': '亦', 'sfx21': '姿', 'sfx22': '笋', 'sfx23': '超', 'sfx26': '秘',
        'sfx28': '蟹', 'tr22': '昆', 'tr28': '螺', 'tr29': '蟹', 'tr35': '螺', 'tr43': '池塘'},
    8: {'tr43': '瞅'},
  };

  bad.forEach((u, chars) {
    final d = jsonDecode(
      File('assets/tongbian/g3a/chinese-unit$u.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final all = <Map<String, dynamic>>[];
    void walk(dynamic o) {
      if (o is Map<String, dynamic>) {
        if (o.containsKey('options') && o.containsKey('id')) all.add(o);
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(d);

    test('CH-165 unit$u 选项不含生僻字', () {
      for (final m in all) {
        final opts = (m['options'] as List).cast<String>();
        for (final c in chars) {
          expect(opts.any((o) => o.contains(c)), isFalse,
              reason: '${m['id']} 仍含 $c');
        }
      }
    });

    answers[u]!.forEach((id, ans) {
      test('CH-165 unit$u $id 答案唯一且不变', () {
        final ms = all.where((m) => m['id'] == id).toList();
        expect(ms, isNotEmpty);
        for (final m in ms) {
          final opts = (m['options'] as List).cast<String>();
          expect(opts[m['answerIndex'] as int], ans);
          expect(opts.toSet().length, opts.length);
        }
      });
    });
  });
}
