import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/mastery_publisher.dart';
import 'package:lelexue_english/domain/mastery.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/student_identity.dart';

MasteryAchievement _a(int i) => MasteryAchievement(
      knowledgePointId: 'english.g3.v1.u01.k00$i',
      level: 2,
      achievedAt: DateTime.utc(2026, 12, 8, 1, i),
    );

void main() {
  test('没有 UserId 时不发送，队列保留', () async {
    final sent = <Map<String, Object?>>[];
    final p = Progress(pendingAchievements: [_a(1)]);
    final n = await MasteryPublisher(
      identity: const NoStudentIdentity(),
      sender: (m) async => sent.add(m),
    ).flush(p);
    expect(n, 0);
    expect(sent, isEmpty);
    expect(p.pendingAchievements.length, 1);
  });

  test('有 UserId 时全部发出并清空队列，payload 含 userId 且无 eventId', () async {
    final sent = <Map<String, Object?>>[];
    final p = Progress(pendingAchievements: [_a(1), _a(2)]);
    final n = await MasteryPublisher(
      identity: HubStudentIdentity('stu-001'),
      sender: (m) async => sent.add(m),
    ).flush(p);
    expect(n, 2);
    expect(p.pendingAchievements, isEmpty);
    expect(sent.first['userId'], 'stu-001');
    expect(sent.first.containsKey('eventId'), isFalse);
    expect(sent.map((m) => m['knowledgePointId']),
        ['english.g3.v1.u01.k001', 'english.g3.v1.u01.k002']);
  });

  test('发送失败即停，失败及之后的保留，下次可续发', () async {
    var calls = 0;
    final p = Progress(pendingAchievements: [_a(1), _a(2), _a(3)]);
    final pub = MasteryPublisher(
      identity: HubStudentIdentity('stu-001'),
      sender: (m) async {
        calls++;
        if (calls == 2) throw Exception('offline');
      },
    );
    expect(await pub.flush(p), 1);
    expect(p.pendingAchievements.length, 2);
    expect(p.pendingAchievements.first.knowledgePointId, endsWith('k002'));
    expect(await pub.flush(p), 2);
    expect(p.pendingAchievements, isEmpty);
  });

  test('队列清空后再次 flush 不重复发送', () async {
    final p = Progress(pendingAchievements: [_a(1)]);
    final sent = <Map<String, Object?>>[];
    final pub = MasteryPublisher(
      identity: HubStudentIdentity('stu-001'),
      sender: (m) async => sent.add(m),
    );
    await pub.flush(p);
    await pub.flush(p);
    expect(sent.length, 1);
  });
}
