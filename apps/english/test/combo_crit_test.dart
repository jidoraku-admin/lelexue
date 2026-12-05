import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/combo_crit.dart';

void main() {
  test('连续答对累计连击，达 2 次起显示，答错归零', () {
    final t = ComboCritTracker();
    expect(t.record(correct: true).showCombo, false);
    final f = t.record(correct: true);
    expect(f.streak, 2);
    expect(f.showCombo, true);
    t.record(correct: false);
    expect(t.streak, 0);
    expect(t.bestStreak, 2);
  });
  test('暴击只在迁移题答对时触发', () {
    final t = ComboCritTracker();
    expect(t.record(correct: true).isCrit, false);
    expect(t.record(correct: false, isTransfer: true).isCrit, false);
    expect(t.record(correct: true, isTransfer: true).isCrit, true);
    expect(t.critCount, 1);
    expect(t.showKnowledgeUsed, true);
  });
  test('无暴击时结算不显示新知识提示；reset 清零', () {
    final t = ComboCritTracker();
    t.record(correct: true);
    expect(t.showKnowledgeUsed, false);
    t.record(correct: true, isTransfer: true);
    t.reset();
    expect(t.bestStreak, 0);
    expect(t.critCount, 0);
  });
}
