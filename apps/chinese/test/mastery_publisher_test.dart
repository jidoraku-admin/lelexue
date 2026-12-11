import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/mastery_publisher.dart';
import 'package:shared/core/user_id.dart';

/// CH-15-e：掌握事件发布端，使用真实规则文件判定。
void main() {
  Map<String, dynamic> load(String n) =>
      jsonDecode(File('mastery-rules/$n').readAsStringSync())
          as Map<String, dynamic>;
  final m =
      ChineseMastery.fromJson(load('chinese.json'), load('chinese-xp.json'));
  const kp = 'chinese.g3.v1.u01.k001';
  final t = DateTime.utc(2026, 12, 17, 10);

  MasteryUpdate fiveCorrect() {
    var s = const KnowledgeState();
    late MasteryUpdate u;
    for (var i = 0; i < 5; i++) {
      u = m.recordAnswer(s, const AnswerRecord(correct: true));
      s = u.state;
    }
    return u;
  }

  ChineseMasteryPublisher make(List<Map<String, Object?>> sent,
          {bool Function()? failing}) =>
      ChineseMasteryPublisher(
          userId: UserId('s1'),
          sender: (p) async {
            if (failing != null && failing()) throw StateError('offline');
            sent.add(p);
          },
          now: () => t);

  test('第 5 次答对达到 1★：payload 字段与 D-18b 约定一致，不含 eventId',
      () async {
    final sent = <Map<String, Object?>>[];
    final p = make(sent);
    p.enqueueUpdate(kp, fiveCorrect());
    expect(p.pendingCount, 1);
    expect(await p.flush(), 1);
    expect(sent.single, <String, Object?>{
      'userId': 's1',
      'subject': 'chinese',
      'knowledgePointId': kp,
      'level': 1,
      'achievedAt': '2026-12-17T10:00:00.000Z',
    });
  });

  test('没有新星级不入队；同知识点同级别只入队一次', () {
    final p = make([]);
    p.enqueueUpdate(
        kp,
        m.recordAnswer(
            const KnowledgeState(), const AnswerRecord(correct: true)));
    expect(p.pendingCount, 0);
    final u = fiveCorrect();
    p.enqueueUpdate(kp, u);
    p.enqueueUpdate(kp, u);
    expect(p.pendingCount, 1);
  });

  test('发送失败保留队列，恢复后重发', () async {
    var down = true;
    final sent = <Map<String, Object?>>[];
    final p = make(sent, failing: () => down);
    p.enqueueUpdate(kp, fiveCorrect());
    expect(await p.flush(), 0);
    expect(p.pendingCount, 1);
    down = false;
    expect(await p.flush(), 1);
    expect(p.pendingCount, 0);
    expect(sent.length, 1);
  });

  test('知识点编号不合法时报错', () {
    final p = make([]);
    expect(() => p.enqueueUpdate('math.g3.v1.u01.k001', fiveCorrect()),
        throwsArgumentError);
    expect(isValidChineseKnowledgePointId(kp), isTrue);
  });
}
