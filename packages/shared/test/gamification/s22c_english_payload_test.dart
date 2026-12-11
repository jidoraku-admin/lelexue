// S-22-c：英语 10.4 发布端 payload（EN-T-207 masteryChangedPayload）到共通 GM 的实发验证。
// payload 字段与 apps/english/lib/domain/mastery.dart 一致；eventId 由数据平台（D-08）生成。
// 共通只读取字段，不引用英语代码（范围隔离）。Refs #23 #1371。
import 'package:shared/core/core.dart';
import 'package:shared/gamification/gm_impl.dart';
import 'package:test/test.dart';

/// 数据平台把发布端 payload 加上 eventId 后投递给 GM 的转换（联调口径）。
MasteryChanged fromPayload(String eventId, Map<String, Object?> p) =>
    MasteryChanged(
      eventId: eventId,
      userId: UserId(p['userId']! as String),
      subject: SubjectCode.english,
      knowledgePointId: p['knowledgePointId']! as String,
      level: p['level']! as int,
      achievedAt: DateTime.parse(p['achievedAt']! as String),
    );

void main() {
  Map<String, Object?> payload(String kp, int level) => {
        'userId': 'stu-1',
        'subject': 'english',
        'knowledgePointId': kp,
        'level': level,
        'achievedAt': '2026-12-09T08:00:00.000Z',
      };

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

  test('发布端 payload 经 eventId 包装后实发徽章；重发同一事件被去重', () async {
    final g = gm();
    final r = await g.consume(fromPayload('ev-1', payload('unit1.kp1', 2)));
    expect(r.newBadges.map((b) => b.badgeCode), ['english.unit1_mastery']);
    // 发送失败重试：发布端重发，平台沿用同一 eventId。
    final dup = await g.consume(fromPayload('ev-1', payload('unit1.kp1', 2)));
    expect(dup.duplicate, isTrue);
    expect((await g.listBadges(UserId('stu-1'))).length, 1);
  });

  test('achievedAt 带 Z 的 UTC 串可解析，且 level 1 不触发徽章', () async {
    final g = gm();
    final r = await g.consume(fromPayload('ev-2', payload('unit1.kp2', 1)));
    expect(r.newBadges, isEmpty);
    expect((await g.getProgress(UserId('stu-1'))).badgeCount, 0);
  });
}
