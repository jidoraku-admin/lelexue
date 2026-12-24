import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_logic.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';

import 'support/knowledge_fixture.dart';

void main() {
  test('题干引用波形图的题都配有示意图，且疏密/振幅与题意一致', () {
    final text = File('assets/pep/g8a/data/ch02-boss.json').readAsStringSync();
    final qs = Ch02BossQuestions.fromBank(
      const QuestionBankLoader().parse(text),
      knowledgeTable,
    );
    final all = [...qs.formal, ...qs.reserve.values];
    final cited = all.where((q) => q.prompt.contains('波形图')).toList();
    expect(cited.length, greaterThanOrEqualTo(2));
    for (final q in cited) {
      expect(ch02WaveFigureFor(q.prompt), isNotNull, reason: q.prompt);
    }
    final dense = ch02WaveFigureFor(
      cited.firstWhere((q) => q.prompt.contains('更密')).prompt,
    )!;
    expect(dense[0].label, '甲');
    expect(dense[0].cycles, greaterThan(dense[1].cycles));
    final tall = ch02WaveFigureFor(
      cited.firstWhere((q) => q.prompt.contains('更高')).prompt,
    )!;
    expect(tall[0].label, '丙');
    expect(tall[0].cycles, tall[1].cycles);
    expect(tall[0].amp, greaterThan(tall[1].amp));
  });

  test('不含波形图的题干不配图', () {
    expect(ch02WaveFigureFor('声音在空气中的传播速度约为多少？'), isNull);
  });
}
