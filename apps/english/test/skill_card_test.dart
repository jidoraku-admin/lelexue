import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/skill_card.dart';

void main() {
  const none = <String>{};

  test('2★ 才发卡，1★ 不发', () {
    expect(
      grantSkillCard(knowledgePointId: 'kp1', stars: 1, owned: none),
      isNull,
    );
    expect(
      grantSkillCard(
        knowledgePointId: 'kp1',
        stars: 2,
        owned: none,
      )!.knowledgePointId,
      'kp1',
    );
    expect(
      grantSkillCard(knowledgePointId: 'kp1', stars: 3, owned: none),
      isNotNull,
    );
  });

  test('同一知识点只发一次', () {
    expect(
      grantSkillCard(knowledgePointId: 'kp1', stars: 3, owned: const {'kp1'}),
      isNull,
    );
  });

  test('练习与复习可用，Boss 不可用，未拥有不可用', () {
    bool can(SkillCardContext c, Set<String> owned) =>
        canUseSkillCard(context: c, knowledgePointId: 'kp1', owned: owned);
    expect(can(SkillCardContext.practice, const {'kp1'}), isTrue);
    expect(can(SkillCardContext.review, const {'kp1'}), isTrue);
    expect(can(SkillCardContext.boss, const {'kp1'}), isFalse);
    expect(can(SkillCardContext.practice, none), isFalse);
  });

  test('用卡的题目不计入 2★/3★，与提示一致', () {
    bool counts({bool correct = true, bool hint = false, bool card = false}) =>
        countsTowardStarWithCard(
          correct: correct,
          hintUsed: hint,
          cardUsed: card,
          targetStar: 2,
        );
    expect(counts(), isTrue);
    expect(counts(card: true), isFalse);
    expect(counts(hint: true), isFalse);
    expect(counts(correct: false), isFalse);
  });
}
