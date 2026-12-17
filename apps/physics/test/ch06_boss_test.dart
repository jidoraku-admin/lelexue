import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch06_boss_logic.dart';
import 'package:lelexue_physics/data/ch06_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';

Ch06BossQuestions _load() {
  final text = File('assets/pep/g8a/data/ch06-boss.json').readAsStringSync();
  return Ch06BossQuestions.fromBank(const QuestionBankLoader().parse(text), knowledgeTable);
}

int _wrongOf(Ch06BossQuestion q) => (q.correctIndex + 1) % q.options.length;

void main() {
  final data = _load();

  // PH-IN-24：页面固定文案来自 ch06-boss-page.json。
  test('Boss 页面文案齐全并代入占位符', () {
    final t = Ch06BossTexts.parse(
        File('assets/pep/g8a/data/ch06-boss-page.json').readAsStringSync());
    expect(t.text('progress', {'i': 2, 'n': 8}), '第 2 / 8 题');
    expect(t.text('miss', {'explanation': 'X'}), '未命中。X');
  });

  test('缺少文案键时报错', () {
    expect(() => Ch06BossTexts.parse('{"texts":{}}'), throwsFormatException);
  });

  test('正式题 8 题：每节 2 题；备用题每节 1 题', () {
    expect(data.formal.length, ch06BossMaxHp);
    for (final p in Ch06BossPoint.values) {
      final n = data.formal.where((q) => q.point == p).length;
      expect(n, 2);
      expect(data.reserve[p]!.point, p);
    }
    expect(data.reserve.length, 4);
  });

  test('答对 6 题即通过，答对 5 题未通过', () {
    Ch06BossAttempt run(int rights) {
      final a = Ch06BossAttempt(data.formal);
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
    final a = Ch06BossAttempt(data.formal);
    for (final q in data.formal) {
      final wrong = q.point == Ch06BossPoint.s2 || q.point == Ch06BossPoint.s4;
      a.answer(wrong ? _wrongOf(q) : q.correctIndex);
    }
    expect(a.weakPoints, [Ch06BossPoint.s2, Ch06BossPoint.s4]);
    final rem = ch06RemediationFor(a.weakPoints, data.reserve);
    expect(rem.map((q) => q.point), a.weakPoints);
  });

  test('每题答案下标合法，选项互不相同', () {
    for (final q in [...data.formal, ...data.reserve.values]) {
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length);
    }
  });
}
