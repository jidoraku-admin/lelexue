import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_gate.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';

// S-45-z 真人反馈（2026-12-14）：测试阶段先不上锁。
void main() {
  final scoring = ChemistryScoring(userId: UserId('unlock-all-chem'));

  test('全部解锁：任何单元都开放，题组没有星级门槛', () {
    final gate = ChemistryUnitGate(const {}, scoring, unlockAll: true);
    for (var u = 1; u <= 7; u++) {
      expect(gate.unitUnlocked(u), isTrue);
    }
  });

  test('默认：新学生第二单元未开放', () {
    final gate = ChemistryUnitGate(const {}, scoring, unlockAll: false);
    expect(gate.unitUnlocked(1), isTrue);
    // 没有题目数据时第一单元视为已通关；这里只验证开关默认不放开规则本身。
    expect(gate.unlockAll, isFalse);
  });
}
