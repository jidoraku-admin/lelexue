// 换设备取回「学完的课」：单独一份快照 chemistry:learn，并集合并；取回失败不上传。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chemistry/data/platform_sync.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

final _base = Uri.parse('https://dp.example.com');

ChemistryProgressPull _pull(String body, {int status = 200}) =>
    ChemistryProgressPull(
      sessionToken: () => 'tok',
      baseUrl: _base,
      client: MockClient((_) async => http.Response(body, status)),
    );

String _snaps(List<Map<String, Object?>> l) => jsonEncode(l);

void main() {
  test('取回：学完的课单独取出，不混进得分合并', () async {
    final p = _pull(
      _snaps([
        {
          'unit': 'chemistry:learn',
          'progress': {
            'version': 1,
            'learned': ['u01.l1', 'u01.l2'],
          },
          'updatedAt': '2026-12-30T10:00:00Z',
        },
      ]),
    );
    final merged = await p.pullAndMerge({'version': 1});
    expect(p.lastPullOk, isTrue);
    expect(p.remoteLearned, {'u01.l1', 'u01.l2'});
    expect(merged, isNull); // 没有得分快照，不用合并
  });

  test('取回失败：lastPullOk 为 false，调用方不上传', () async {
    final p = _pull('x', status: 500);
    await p.pullAndMerge({'version': 1});
    expect(p.lastPullOk, isFalse);
    expect(p.remoteLearned, isEmpty);
  });

  test('学完的课：并入别的设备的，有新增才保存并回调；本机学完也回调', () async {
    final storage = InMemoryProgressStorage();
    final lp = LearnProgress(storage: storage, userId: UserId('u1'));
    final calls = <Set<String>>[];
    lp.onLearnedChanged = calls.add;
    await lp.markLearned('u01.l1');
    expect(calls.last, {'u01.l1'});
    await lp.mergeLearned({'u01.l1'}); // 没有新增：不回调
    expect(calls, hasLength(1));
    await lp.mergeLearned({'u01.l1', 'u02.l1'});
    expect(calls.last, {'u01.l1', 'u02.l1'});
    // 重开后还在
    final again = LearnProgress(storage: storage, userId: UserId('u1'));
    await again.load();
    expect(again.learnedLessons, {'u01.l1', 'u02.l1'});
  });

  test('上传：学完的课入队后以 chemistry:learn 发出', () async {
    final log = <http.Request>[];
    final s = ChemistryPlatformSync(
      userId: UserId('u1'),
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: MockClient((r) async {
        log.add(r);
        return http.Response('{}', 200);
      }),
    );
    await s.enqueueLearned({'u02.l1', 'u01.l1'});
    final body = jsonDecode(log.single.body) as Map;
    expect(body['unit'], 'chemistry:learn');
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
    expect((body['progress'] as Map)['learned'], ['u01.l1', 'u02.l1']);
  });

  test('取回：「闯」进度快照单独取出', () async {
    final p = _pull(
      _snaps([
        {
          'unit': 'chemistry:dare',
          'progress': {
            'version': 1,
            'cleared': ['u01.l1'],
            'tier': {'u01.l1': 'hard'},
            'wrong': <String, Object?>{},
            'at': '2026-12-30T10:00:00Z',
          },
          'updatedAt': '2026-12-30T10:00:00Z',
        },
      ]),
    );
    await p.pullAndMerge({'version': 1});
    expect(p.remoteDare!['cleared'], ['u01.l1']);
  });

  test('「闯」进度：通关取并集；错步以改动更晚的一边为准（清掉的不会被带回）', () async {
    final a = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u1'),
    );
    await a.markCleared('u01.l1', 'easy');
    await a.addWrong('u01.l1', 's1');
    // 另一台设备较晚改动：通关了 u02.l1，并清掉了 s1
    final later = DateTime.now().toUtc().add(const Duration(minutes: 5));
    final calls = <Map<String, Object?>>[];
    a.onChanged = calls.add;
    await a.mergeRemote({
      'version': 1,
      'cleared': ['u01.l1', 'u02.l1'],
      'tier': {'u01.l1': 'easy', 'u02.l1': 'hard'},
      'wrong': <String, Object?>{},
      'at': later.toIso8601String(),
    });
    expect(a.isCleared('u02.l1'), isTrue);
    expect(a.tierOf('u02.l1'), 'hard');
    expect(a.wrongSteps('u01.l1'), isEmpty); // 清掉的没有被本机旧数据带回
    expect(calls, hasLength(1));
    // 较早的远端快照：错步以本机为准，不回退；通关仍并集
    await a.addWrong('u02.l1', 's9');
    await a.mergeRemote({
      'version': 1,
      'cleared': ['u03.l1'],
      'tier': <String, Object?>{},
      'wrong': <String, Object?>{},
      'at': '2020-01-01T00:00:00Z',
    });
    expect(a.isCleared('u03.l1'), isTrue);
    expect(a.wrongSteps('u02.l1'), {'s9'});
    // 重开后还在（含 at）
    final again = ChallengeProgress(
      storage: a.storage,
      userId: UserId('u1'),
    );
    await again.load();
    expect(again.isCleared('u02.l1'), isTrue);
    expect(again.wrongSteps('u02.l1'), {'s9'});
  });

  test('上传：「闯」进度入队后以 chemistry:dare 发出', () async {
    final log = <http.Request>[];
    final s = ChemistryPlatformSync(
      userId: UserId('u1'),
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: MockClient((r) async {
        log.add(r);
        return http.Response('{}', 200);
      }),
    );
    await s.enqueueDare({'version': 1, 'cleared': ['u01.l1']});
    final body = jsonDecode(log.single.body) as Map;
    expect(body['unit'], 'chemistry:dare');
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
  });
}
