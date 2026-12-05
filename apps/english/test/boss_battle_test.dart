import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/boss_battle.dart';

void main() {
  test('攻击间隔：小学 5，其他 4', () {
    expect(bossAttackInterval('primary'), 5);
    expect(bossAttackInterval('middle'), 4);
    expect(bossAttackInterval('high'), 4);
  });

  test('每 N 题攻击一次，攻击前一题蓄力，攻击不影响伤害', () {
    var b = BossBattle.start(total: 20, level: 'middle');
    for (var i = 0; i < 3; i++) {
      b = b.answer(correct: false).state;
    }
    expect(b.charging, isTrue);
    final s = b.answer(correct: false);
    expect(s.attacked, isTrue);
    expect(s.state.attacks, 1);
    expect(s.state.health.health, 100);
  });

  test('进入阶段 2 升起护盾，关键题答错护盾保留，答对破盾', () {
    var b = BossBattle.start(total: 10, level: 'primary');
    for (var i = 0; i < 3; i++) {
      b = b.answer(correct: true).state;
    }
    expect(b.shielded, isFalse);
    final raise = b.answer(correct: true);
    expect(raise.shieldRaised, isTrue);
    b = raise.state;
    expect(b.health.phase, 2);
    expect(b.isKeyQuestion, isTrue);
    final miss = b.answer(correct: false);
    expect(miss.state.shielded, isTrue);
    expect(miss.shieldBroken, isFalse);
    final brk = miss.state.answer(correct: true);
    expect(brk.shieldBroken, isTrue);
    expect(brk.state.shielded, isFalse);
    expect(brk.state.shieldsBroken, 1);
  });

  test('击败后无护盾、状态不再变化', () {
    var b = BossBattle.start(total: 10, level: 'middle');
    for (var i = 0; i < 9; i++) {
      b = b.answer(correct: true).state;
    }
    expect(b.defeated, isTrue);
    expect(b.shielded, isFalse);
    expect(b.health.correct, 9);
    final again = b.answer(correct: true);
    expect(again.state.answered, b.answered);
    expect(again.attacked, isFalse);
  });

  test('阶段 2、3 各升起一次护盾', () {
    var b = BossBattle.start(total: 10, level: 'middle');
    var raised = 0;
    for (var i = 0; i < 9; i++) {
      final s = b.answer(correct: true);
      if (s.shieldRaised) raised++;
      b = s.state;
    }
    expect(raised, 2);
  });
}
