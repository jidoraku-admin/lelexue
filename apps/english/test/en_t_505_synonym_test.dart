import 'dart:io';

import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:flutter_test/flutter_test.dart';

/// EN-T-505：认词关选项里不能同时出现同义的释义（妈妈=母亲、奶奶=祖母……）。
void main() {
  test('六个单元的认词关：干扰项与正确答案不同义', () {
    for (var n = 1; n <= 6; n++) {
      final src = File('assets/data/pep/unit$n.json').readAsStringSync();
      final unit = const UnitLoader().parse(src);
      for (final level in unit.levels) {
        for (final q in level.questions.where((q) => q.id.startsWith('w'))) {
          final ans = q.options[q.answer];
          final ansGroups = _groups(ans);
          for (var i = 0; i < q.options.length; i++) {
            if (i == q.answer) continue;
            final g = _groups(q.options[i]);
            expect(
              g.intersection(ansGroups),
              isEmpty,
              reason: 'unit$n ${q.id}: ${q.options} 答案「$ans」与「${q.options[i]}」同义',
            );
          }
        }
      }
    }
  });
}

Set<String> _groups(String zh) => {
  for (final t in zh.split(RegExp(r'[；;，,（）()\s]+')))
    if (t.isNotEmpty && synonymGroupOf(t) != null) synonymGroupOf(t)!,
};
