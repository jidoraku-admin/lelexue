import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

// EN-T-570：Boss 里的词题换成与认词关相反的问法，不再与认词关原题一模一样。
void main() {
  final unit = const UnitLoader().parse(
    File('assets/data/pep/unit1.json').readAsStringSync(),
  );

  test('Boss 的词题与认词关没有同一道题', () {
    final wordIds = {
      for (final l in unit.levels.where((l) => l.stage == Stage.word))
        for (final q in l.questions) q.id,
    };
    final boss = unit.levels.firstWhere((l) => l.stage == Stage.boss);
    final bossWord = boss.questions.where(
      (q) => q.id.startsWith('w-') || q.id.startsWith('wz-'),
    );
    expect(bossWord, isNotEmpty);
    for (final q in bossWord) {
      expect(wordIds, isNot(contains(q.id)), reason: 'Boss 题 ${q.id} 与认词关重复');
    }
  });

  test('Boss 词题仍是合法单选（答案在选项里）', () {
    final boss = unit.levels.firstWhere((l) => l.stage == Stage.boss);
    for (final q in boss.questions) {
      expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length);
    }
  });
}
