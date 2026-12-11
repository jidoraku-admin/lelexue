import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/mastery_publisher.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:shared/core/core.dart';

const _kp = 'chinese.g3.v1.u01.k001';
final _t = DateTime.utc(2026, 12, 17, 10);

ChineseMasteryPublisher _pub(MasteryPublisherSender s) =>
    ChineseMasteryPublisher(userId: UserId('stu-001'), sender: s, now: () => _t);

void main() {
  test('payload 含 userId、subject=chinese，不含 eventId', () async {
    final sent = <Map<String, Object?>>[];
    final p = _pub((m) async => sent.add(m));
    p.enqueue(_kp, [1]);
    expect(await p.flush(), 1);
    expect(sent.single, {
      'userId': 'stu-001',
      'subject': 'chinese',
      'knowledgePointId': _kp,
      'level': 1,
      'achievedAt': '2026-12-17T10:00:00.000Z',
    });
  });

  test('同一知识点同一星级只入队一次', () async {
    final p = _pub((m) async {});
    p.enqueue(_kp, [1]);
    p.enqueue(_kp, [1, 2]);
    expect(p.pendingCount, 2);
  });

  test('失败即停，保留后续，下次续发且不乱序', () async {
    var calls = 0;
    final sent = <int>[];
    final p = _pub((m) async {
      calls++;
      if (calls == 2) throw Exception('offline');
      sent.add(m['level'] as int);
    });
    p.enqueue(_kp, [1, 2, 3]);
    expect(await p.flush(), 1);
    expect(p.pendingCount, 2);
    expect(await p.flush(), 2);
    expect(sent, [1, 2, 3]);
  });

  test('真实 chinese.json 判定的新星级可直接上报', () async {
    final rules =
        jsonDecode(File('mastery-rules/chinese.json').readAsStringSync())
            as Map<String, dynamic>;
    final xp =
        jsonDecode(File('mastery-rules/chinese-xp.json').readAsStringSync())
            as Map<String, dynamic>;
    final m = ChineseMastery.fromJson(rules, xp);
    var s = const KnowledgeState();
    final sent = <Map<String, Object?>>[];
    final p = _pub((x) async => sent.add(x));
    for (var i = 0; i < 5; i++) {
      final u = m.recordAnswer(s, const AnswerRecord(correct: true));
      s = u.state;
      p.enqueue(_kp, u.newStars);
    }
    await p.flush();
    expect(sent.map((e) => e['level']), [1]);
  });
}
