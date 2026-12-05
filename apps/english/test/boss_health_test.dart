import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/boss_health.dart';

void main() {
  test('初始生命值 100，阶段 1', () {
    const b = BossHealth(total: 10);
    expect(b.health, 100);
    expect(b.phase, 1);
    expect(b.defeated, isFalse);
  });

  test('10 题：4 对进入阶段 2，7 对进入阶段 3，9 对击败', () {
    BossHealth at(int c) => BossHealth(total: 10, correct: c);
    expect(at(3).phase, 1);
    expect(at(4).phase, 2);
    expect(at(4).health, 60);
    expect(at(6).phase, 2);
    expect(at(7).phase, 3);
    expect(at(7).health, 30);
    expect(at(8).defeated, isFalse);
    expect(at(9).defeated, isTrue);
  });

  test('答错不变，击败后不再变化', () {
    const b = BossHealth(total: 10, correct: 5);
    expect(b.miss().correct, 5);
    expect(b.hit().correct, 6);
    const d = BossHealth(total: 10, correct: 9);
    expect(d.hit().correct, 9);
  });

  test('与验收分数率口径一致：20 题 18 对击败，17 对不击败', () {
    expect(const BossHealth(total: 20, correct: 18).defeated, isTrue);
    expect(const BossHealth(total: 20, correct: 17).defeated, isFalse);
  });

  test('超出题数按满分计', () {
    expect(const BossHealth(total: 5, correct: 9).health, 0);
  });
}
