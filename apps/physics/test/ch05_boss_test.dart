import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_boss_logic.dart';
import 'package:lelexue_physics/data/ch05_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';

Ch05BossQuestions _load() {
  final text = File('assets/pep/g8a/data/ch05-boss.json').readAsStringSync();
  return Ch05BossQuestions.fromBank(const QuestionBankLoader().parse(text), knowledgeTable);
}

int _wrongOf(Ch05BossQuestion q) => (q.correctIndex + 1) % q.options.length;

void main() {
  final data = _load();

  test('正式题 9 题：第 2 节 3 题，其余各 2 题；备用题每节 1 题', () {
    expect(data.formal.length, ch05BossMaxHp);
    for (final p in Ch05BossPoint.values) {
      final n = data.formal.where((q) => q.point == p).length;
      expect(n, p == Ch05BossPoint.s2 ? 3 : 2);
      expect(data.reserve[p]!.point, p);
    }
    expect(data.reserve.length, 4);
  });

  test('答对 7 题即通过，答对 6 题未通过', () {
    Ch05BossAttempt run(int rights) {
      final a = Ch05BossAttempt(data.formal);
      for (var i = 0; i < data.formal.length; i++) {
        final q = data.formal[i];
        a.answer(i < rights ? q.correctIndex : _wrongOf(q));
      }
      return a;
    }

    expect(run(7).passed, isTrue);
    expect(run(6).passed, isFalse);
    expect(run(9).hp, 0);
  });

  test('薄弱知识点按错题数从多到少，相同按节序；补救取备用题', () {
    final a = Ch05BossAttempt(data.formal);
    for (final q in data.formal) {
      final wrong = q.point == Ch05BossPoint.s2 || q.point == Ch05BossPoint.s4;
      a.answer(wrong ? _wrongOf(q) : q.correctIndex);
    }
    expect(a.weakPoints, [Ch05BossPoint.s2, Ch05BossPoint.s4]);
    final rem = ch05RemediationFor(a.weakPoints, data.reserve);
    expect(rem.map((q) => q.point), a.weakPoints);
  });

  test('每题答案下标合法，选项互不相同', () {
    for (final q in [...data.formal, ...data.reserve.values]) {
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length);
    }
  });
}
