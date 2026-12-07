// S-22-c：英语第一单元事件回放下的徽章实发验证（共通侧，Refs #23 #1371）。
// 事件形态与 D-13 联调测试一致（subject=english，level 1..N）。
// 英语 10.4 实机联调待英语构建，本测试只覆盖共通消费侧。
import 'package:shared/core/core.dart';
import 'package:shared/gamification/gm_impl.dart';
import 'package:test/test.dart';

void main() {
  final user = UserId('u1');
  MasteryChanged ev(String id, String kp, int level, {UserId? who}) =>
      MasteryChanged(
        eventId: id,
        userId: who ?? user,
        subject: SubjectCode.english,
        knowledgePointId: kp,
        level: level,
        achievedAt: DateTime.utc(2026, 12, 10, 8),
      );

  InMemoryGM gm() => InMemoryGM(
        pointRules: [PointRule(scope: SubjectCode.english, amount: 3)],
        badgeRules: [
          BadgeRule(
            badgeCode: 'english.unit1_mastery',
            scope: SubjectCode.english,
            displayName: '第一单元掌握',
            description: '掌握第一单元的知识点',
            condition: (e) =>
                e.knowledgePointId.startsWith('unit1.') && e.level >= 2,
          ),
        ],
        xpProvider: (e) => 10 * e.level,
      );

  test('第一单元事件序列只实发一枚徽章，重复事件不重复发', () async {
    final g = gm();
    final r1 = await g.consume(ev('e1', 'unit1.kp1', 1));
    expect(r1.newBadges, isEmpty);
    final r2 = await g.consume(ev('e2', 'unit1.kp1', 2));
    expect(r2.newBadges.map((b) => b.badgeCode), ['english.unit1_mastery']);
    final dup = await g.consume(ev('e2', 'unit1.kp1', 2));
    expect(dup.duplicate, isTrue);
    final r3 = await g.consume(ev('e3', 'unit1.kp2', 2));
    expect(r3.newBadges, isEmpty);
    expect((await g.listBadges(user)).length, 1);
    expect((await g.getProgress(user)).badgeCount, 1);
  });

  test('徽章按用户隔离', () async {
    final g = gm();
    await g.consume(ev('e1', 'unit1.kp1', 2));
    await g.consume(ev('e2', 'unit1.kp1', 2, who: UserId('u2')));
    expect((await g.listBadges(user)).length, 1);
    expect((await g.listBadges(UserId('u2'))).length, 1);
  });
}
