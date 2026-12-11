import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';

MasteryDraft _draft(String id, {int level = 1}) => MasteryDraft(
      knowledgePointId: id,
      level: level,
      attempts: 5,
      correct: 4,
    );

void main() {
  const kp1 = 'math.g3.v1.u01.k001';
  const kp2 = 'math.g3.v1.u01.k002';

  test('新掌握发放经验，同一知识点同一级别只给一次', () {
    final ledger = XpLedger();
    expect(ledger.award([_draft(kp1)]), 10);
    expect(ledger.award([_draft(kp1)]), 0);
    expect(ledger.xp, 10);
  });

  test('不同知识点各自发放', () {
    final ledger = XpLedger();
    expect(ledger.award([_draft(kp1), _draft(kp2)]), 20);
    expect(ledger.xp, 20);
  });

  test('2★ 经验为 1★ 的 1.5 倍，且与 1★ 各发一次', () {
    final ledger = XpLedger();
    expect(ledger.award([_draft(kp1, level: 2)]), 15);
    expect(ledger.award([_draft(kp1, level: 2)]), 0);
    expect(ledger.award([_draft(kp1)]), 10);
    expect(ledger.xp, 25);
  });

  test('3★ 经验为 1★ 的 2 倍，只发一次', () {
    final ledger = XpLedger();
    expect(ledger.award([_draft(kp1, level: 3)]), 20);
    expect(ledger.award([_draft(kp1, level: 3)]), 0);
    expect(ledger.xp, 20);
  });

  test('未声明的级别（4★）不计经验', () {
    final ledger = XpLedger();
    expect(ledger.award([_draft(kp1, level: 4)]), 0);
  });

  test('等级按占位曲线增长，从 1 级开始', () {
    final ledger = XpLedger(config: const XpConfig(xpPerMastery: 10, xpPerLevel: 20));
    expect(ledger.level, 1);
    ledger.award([_draft(kp1), _draft(kp2)]);
    expect(ledger.level, 2);
  });
}
