import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_logic.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';

Ch03BossQuestions _load() {
  final text = File('assets/pep/g8a/data/ch03-boss.json').readAsStringSync();
  return Ch03BossQuestions.fromBank(const QuestionBankLoader().parse(text), knowledgeTable);
}

int _wrongOf(Ch03BossQuestion q) => (q.correctIndex + 1) % q.options.length;

void main() {
  final data = _load();

  test('正式题 8 题：每节 2 题；备用题每节 1 题', () {
    expect(data.formal.length, ch03BossMaxHp);
    for (final p in Ch03BossPoint.values) {
      expect(data.formal.where((q) => q.point == p).length, 2);
      expect(data.reserve[p]!.point, p);
    }
    expect(data.reserve.length, 4);
  });

  test('答对 6 题即通过，答对 5 题未通过', () {
    Ch03BossAttempt run(int rights) {
      final a = Ch03BossAttempt(data.formal);
      for (var i = 0; i < data.formal.length; i++) {
        final q = data.formal[i];
        a.answer(i < rights ? q.correctIndex : _wrongOf(q));
      }
      return a;
    }

    expect(run(6).passed, isTrue);
    expect(run(5).passed, isFalse);
    expect(run(8).hp, 0);
  });

  test('薄弱知识点按错题数从多到少，相同按节序；补救取备用题', () {
    final a = Ch03BossAttempt(data.formal);
    for (final q in data.formal) {
      final wrong = q.point == Ch03BossPoint.s2 || q.point == Ch03BossPoint.s4;
      a.answer(wrong ? _wrongOf(q) : q.correctIndex);
    }
    expect(a.weakPoints, [Ch03BossPoint.s2, Ch03BossPoint.s4]);
    final rem = ch03RemediationFor(a.weakPoints, data.reserve);
    expect(rem.map((q) => q.point), a.weakPoints);
  });

  test('每题答案下标合法，选项互不相同', () {
    for (final q in [...data.formal, ...data.reserve.values]) {
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length);
    }
  });

  test('计算题答案与算式一致', () {
    final ice = data.formal.firstWhere((q) => q.prompt.contains('冰水混合物'));
    expect(ice.options[ice.correctIndex], '0 ℃');
    final boil = data.formal.firstWhere((q) => q.prompt.contains('一直是 98 ℃'));
    expect(boil.options[boil.correctIndex], '温度保持不变，仍需吸热');
  });
}
