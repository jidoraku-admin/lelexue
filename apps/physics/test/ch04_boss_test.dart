import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_boss_logic.dart';
import 'package:lelexue_physics/data/ch04_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';

Ch04BossQuestions _load() {
  final text = File('assets/pep/g8a/data/ch04-boss.json').readAsStringSync();
  return Ch04BossQuestions.fromBank(const QuestionBankLoader().parse(text), knowledgeTable);
}

int _wrongOf(Ch04BossQuestion q) => (q.correctIndex + 1) % q.options.length;

void main() {
  final data = _load();

  // PH-IN-24：页面固定文案来自 ch04-boss-page.json。
  test('Boss 页面文案齐全并代入占位符', () {
    final t = Ch04BossTexts.parse(
        File('assets/pep/g8a/data/ch04-boss-page.json').readAsStringSync());
    expect(t.text('progress', {'i': 2, 'n': 9}), '第 2 / 9 题');
    expect(t.text('miss', {'explanation': 'X'}), '未命中。X');
  });

  test('缺少文案键时报错', () {
    expect(() => Ch04BossTexts.parse('{"texts":{}}'), throwsFormatException);
  });

  test('正式题 9 题：第 1–4 节各 2 题，第 5 节 1 题；备用题每节 1 题', () {
    expect(data.formal.length, ch04BossMaxHp);
    for (final p in Ch04BossPoint.values) {
      final n = data.formal.where((q) => q.point == p).length;
      expect(n, p == Ch04BossPoint.s5 ? 1 : 2);
      expect(data.reserve[p]!.point, p);
    }
    expect(data.reserve.length, 5);
  });

  test('答对 7 题即通过，答对 6 题未通过', () {
    Ch04BossAttempt run(int rights) {
      final a = Ch04BossAttempt(data.formal);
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
    final a = Ch04BossAttempt(data.formal);
    for (final q in data.formal) {
      final wrong = q.point == Ch04BossPoint.s2 || q.point == Ch04BossPoint.s4;
      a.answer(wrong ? _wrongOf(q) : q.correctIndex);
    }
    expect(a.weakPoints, [Ch04BossPoint.s2, Ch04BossPoint.s4]);
    final rem = ch04RemediationFor(a.weakPoints, data.reserve);
    expect(rem.map((q) => q.point), a.weakPoints);
  });

  test('每题答案下标合法，选项互不相同', () {
    for (final q in [...data.formal, ...data.reserve.values]) {
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length);
    }
  });
}
