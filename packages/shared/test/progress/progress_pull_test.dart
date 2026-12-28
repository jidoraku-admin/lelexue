import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

void main() {
  final t1 = DateTime.utc(2026, 12, 1);
  final t2 = DateTime.utc(2026, 12, 2);
  const rules = {
    'completed': MergeKind.union,
    'stars': MergeKind.maxValue,
    'note': MergeKind.newer,
  };

  group('unitOfSubject', () {
    test('英语不含冒号，其余按前缀', () {
      expect(unitOfSubject(SubjectCode.english, 'Unit 1'), 'Unit 1');
      expect(unitOfSubject(SubjectCode.english, 'math:u1'), isNull);
      expect(unitOfSubject(SubjectCode.math, 'math:u1'), 'u1');
      expect(unitOfSubject(SubjectCode.math, 'chinese:u1'), isNull);
      expect(unitOfSubject(SubjectCode.chemistry, 'chemistry:'), isNull);
    });
  });

  group('mergeProgress', () {
    test('并集、较大值、较新，本地独有字段保留', () {
      final m = mergeProgress(
        local: {'completed': ['a', 'b'], 'stars': 3, 'note': 'L', 'localOnly': 1},
        remote: {'completed': ['b', 'c'], 'stars': 2, 'note': 'R', 'remoteOnly': 2},
        rules: rules,
        localUpdatedAt: t1,
        remoteUpdatedAt: t2,
      );
      expect(m['completed'], ['a', 'b', 'c']);
      expect(m['stars'], 3);
      expect(m['note'], 'R');
      expect(m['localOnly'], 1);
      expect(m['remoteOnly'], 2);
    });

    test('本地较新时其余字段取本地；本地无时间视为最旧', () {
      final base = {'note': 'L'};
      expect(
        mergeProgress(local: base, remote: {'note': 'R'}, rules: rules, localUpdatedAt: t2, remoteUpdatedAt: t1)['note'],
        'L',
      );
      expect(
        mergeProgress(local: base, remote: {'note': 'R'}, rules: rules, remoteUpdatedAt: t1)['note'],
        'R',
      );
    });

    test('映射并集：布尔取或、数值取大', () {
      final m = mergeProgress(
        local: {'completed': {'x': false, 'y': 1}},
        remote: {'completed': {'x': true, 'y': 5, 'z': true}},
        rules: rules,
        remoteUpdatedAt: t1,
      );
      expect(m['completed'], {'x': true, 'y': 5, 'z': true});
    });
  });

  group('ProgressPullClient', () {
    final body = jsonEncode([
      {'unit': 'math:u1', 'progress': {'stars': 2}, 'updatedAt': '2026-12-02T00:00:00Z'},
      {'unit': 'chinese:u1', 'progress': {}, 'updatedAt': '2026-12-02T00:00:00Z'},
      {'unit': 'bad'},
    ]);
    ProgressPullClient make(String? Function() tok, ProgressPullHttpGet get) => ProgressPullClient(
          subject: SubjectCode.math,
          baseUrl: Uri.parse('https://example.test'),
          httpGet: get,
          tokenOf: tok,
        );

    test('取回本科快照并带 Bearer', () async {
      Map<String, String>? seen;
      Uri? seenUri;
      final c = make(() => 'tk', (u, h) async {
        seen = h;
        seenUri = u;
        return (status: 200, body: body);
      });
      final r = await c.pull();
      expect(r.status, ProgressPullStatus.ok);
      expect(r.snapshots.single.unit, 'u1');
      expect(seen, {'Authorization': 'Bearer tk'});
      expect(seenUri!.path, '/api/data-platform/progress/snapshots');
    });

    test('无令牌或无地址不发请求', () async {
      var n = 0;
      Future<({int status, String body})> get(Uri u, Map<String, String> h) async {
        n++;
        return (status: 200, body: '[]');
      }

      expect((await make(() => null, get).pull()).status, ProgressPullStatus.skipped);
      final noBase = ProgressPullClient(
          subject: SubjectCode.math, baseUrl: null, httpGet: get, tokenOf: () => 'tk');
      expect((await noBase.pull()).status, ProgressPullStatus.skipped);
      expect(n, 0);
    });

    test('401 不重试，令牌变化后再试', () async {
      var n = 0;
      var token = 'a';
      final c = make(() => token, (u, h) async {
        n++;
        return (status: n == 1 ? 401 : 200, body: '[]');
      });
      expect((await c.pull()).status, ProgressPullStatus.unauthorized);
      expect((await c.pull()).status, ProgressPullStatus.unauthorized);
      expect(n, 1);
      token = 'b';
      expect((await c.pull()).status, ProgressPullStatus.ok);
      expect(n, 2);
    });

    test('断网、5xx、坏响应为 failed，不抛', () async {
      expect((await make(() => 't', (u, h) async => throw Exception('x')).pull()).status,
          ProgressPullStatus.failed);
      expect((await make(() => 't', (u, h) async => (status: 503, body: '')).pull()).status,
          ProgressPullStatus.failed);
      expect((await make(() => 't', (u, h) async => (status: 200, body: '{')).pull()).status,
          ProgressPullStatus.failed);
    });

    test('S-81-k：401 后 renewToken 给出新令牌，重发一次成功；同一令牌不重发', () async {
      final seen = <String>[];
      ProgressPullClient mk(Future<String?> Function(String?) renew) => ProgressPullClient(
            subject: SubjectCode.math,
            baseUrl: Uri.parse('https://example.test'),
            httpGet: (u, h) async {
              seen.add(h['Authorization']!);
              return (status: h['Authorization'] == 'Bearer new' ? 200 : 401, body: '[]');
            },
            tokenOf: () => 'old',
            renewToken: renew,
          );
      expect((await mk((f) async => 'new').pull()).status, ProgressPullStatus.ok);
      expect(seen, ['Bearer old', 'Bearer new']);
      seen.clear();
      expect((await mk((f) async => 'old').pull()).status, ProgressPullStatus.unauthorized);
      expect(seen, ['Bearer old']);
    });
  });
}
