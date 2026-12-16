import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_publisher.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:shared/core/core.dart';

MasteryDraft _d(int i) => MasteryDraft(
  knowledgePointId: 'math.g3.v1.u01.k00$i',
  level: 1,
  attempts: 3,
  correct: 3,
);

final _t = DateTime.utc(2026, 12, 12, 1);

void main() {
  test('payload 含 userId、subject=math，不含 eventId', () async {
    final sent = <Map<String, Object?>>[];
    final p = MasteryPublisher(
      userId: UserId('stu-001'),
      sender: (m) async => sent.add(m),
      now: () => _t,
    );
    p.enqueue([_d(1), _d(2)]);
    expect(await p.flush(), 2);
    expect(p.pendingCount, 0);
    expect(sent.first['userId'], 'stu-001');
    expect(sent.first['subject'], 'math');
    expect(sent.first['knowledgePointId'], 'math.g3.v1.u01.k001');
    expect(sent.first['level'], 1);
    expect(sent.first['achievedAt'], '2026-12-12T01:00:00.000Z');
    expect(sent.first.containsKey('eventId'), isFalse);
  });

  test('失败即停，保留后续，下次续发且不乱序', () async {
    var calls = 0;
    final sent = <String>[];
    final p = MasteryPublisher(
      userId: UserId('stu-001'),
      now: () => _t,
      sender: (m) async {
        calls++;
        if (calls == 2) throw Exception('offline');
        sent.add(m['knowledgePointId'] as String);
      },
    );
    p.enqueue([_d(1), _d(2), _d(3)]);
    expect(await p.flush(), 1);
    expect(p.pendingCount, 2);
    expect(await p.flush(), 2);
    expect(sent, [
      'math.g3.v1.u01.k001',
      'math.g3.v1.u01.k002',
      'math.g3.v1.u01.k003',
    ]);
  });

  test('同一知识点同一级别重复入队只发一次', () async {
    final sent = <Map<String, Object?>>[];
    final p = MasteryPublisher(
      userId: UserId('stu-001'),
      sender: (m) async => sent.add(m),
      now: () => _t,
    );
    p.enqueue([_d(1)]);
    p.enqueue([_d(1)]);
    await p.flush();
    p.enqueue([_d(1)]);
    expect(await p.flush(), 0);
    expect(sent.length, 1);
  });
}
