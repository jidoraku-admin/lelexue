// MA-47：登录后从服务端取回进度并合并（契约 hub-contract.md §10）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/sync/progress_pull.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

String _snaps(Map<String, Object?> progress, {String unit = 'math:all'}) =>
    jsonEncode([
      {'unit': unit, 'progress': progress, 'updatedAt': '2026-12-17T10:00:00Z'},
      {
        'unit': 'physics:all',
        'progress': {'xp': 999},
        'updatedAt': '2026-12-17T10:00:00Z',
      },
    ]);

MockClient _server(List<http.Request> log, String body, {int status = 200}) =>
    MockClient((req) async {
      log.add(req);
      if (req.method == 'POST') return http.Response('{}', 200);
      return http.Response(body, status);
    });

class _MemStorage implements ProgressStorage {
  final Map<String, String> data = {};
  @override
  Future<String?> read(ProgressKey key) async => data[key.value];
  @override
  Future<void> write(ProgressKey key, String value) async =>
      data[key.value] = value;
  @override
  Future<void> remove(ProgressKey key) async => data.remove(key.value);
}

Widget _host(MockClient c, _MemStorage st, {String? token = 'tok'}) =>
    MaterialApp(
      home: MathEntry(
        userId: UserId('stu-1'),
        onExit: () {},
        storage: st,
        sessionToken: () => token,
        dataPlatformBaseUrl: _base,
        httpClient: c,
        playIsland1Intro: false,
      ),
    );

void main() {
  test('合并：经验取较大值，已发放取并集，其他科快照被忽略', () async {
    final log = <http.Request>[];
    final client = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(
        log,
        _snaps({
          'version': 1,
          'xp': 50,
          'awarded': ['a', 'b'],
        }),
      ),
    );
    final r = await pullMathProgress(
      client,
      const MathProgress(xp: 80, awarded: {'b', 'c'}),
    );
    expect(r!.merged.xp, 80);
    expect(r.merged.awarded, {'a', 'b', 'c'});
    expect(r.serverChanged, isTrue);
    expect(log.single.url.path, '/api/data-platform/progress/snapshots');
    expect(log.single.headers['Authorization'], 'Bearer tok');
  });

  test('新设备空本地：取回后得到服务端进度，且无需再上传', () async {
    final client = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(
        [],
        _snaps({
          'version': 1,
          'xp': 50,
          'awarded': ['a'],
        }),
      ),
    );
    final r = await pullMathProgress(client, const MathProgress());
    expect(r!.merged.xp, 50);
    expect(r.merged.awarded, {'a'});
    expect(r.serverChanged, isFalse);
  });

  test('无令牌不发请求；401 后令牌不变不再重试', () async {
    final log = <http.Request>[];
    final none = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => null,
      client: _server(log, '[]'),
    );
    expect(await pullMathProgress(none, const MathProgress()), isNull);
    expect(log, isEmpty);

    final c401 = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'old',
      client: _server(log, '', status: 401),
    );
    expect(await pullMathProgress(c401, const MathProgress()), isNull);
    expect(await pullMathProgress(c401, const MathProgress()), isNull);
    expect(log, hasLength(1));
  });

  test('断网或响应损坏：返回 null，不抛错', () async {
    final down = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(await pullMathProgress(down, const MathProgress()), isNull);
    final bad = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server([], 'not json'),
    );
    expect(await pullMathProgress(bad, const MathProgress()), isNull);
  });

  testWidgets('从入口进入：空本地取回服务端进度并显示、写回本地', (tester) async {
    final log = <http.Request>[];
    final st = _MemStorage();
    final c = _server(
      log,
      _snaps({
        'version': 1,
        'xp': 40,
        'awarded': ['k1'],
      }),
    );
    await tester.pumpWidget(_host(c, st));
    await tester.pumpAndSettle();
    expect(log.where((r) => r.method == 'GET'), hasLength(1));
    final text = tester.widget<Text>(find.byKey(const Key('math-level'))).data!;
    expect(text, contains('经验 40'));
    final saved = MathProgress.tryParse(
      st.data.entries.firstWhere((e) => e.key.contains('.progress.pep.')).value,
    )!;
    expect(saved.xp, 40);
    expect(saved.awarded, {'k1'});
  });

  testWidgets('从入口进入：本地与服务端各有部分进度，合并不丢', (tester) async {
    final st = _MemStorage();
    final key = ProgressKey(
      subject: SubjectCode.math,
      userId: UserId('stu-1'),
      scope: 'progress',
    );
    await st.write(
      key,
      const MathProgress(xp: 90, awarded: {'local'}).toJson(),
    );
    final c = _server(
      [],
      _snaps({
        'version': 1,
        'xp': 40,
        'awarded': ['remote'],
      }),
    );
    await tester.pumpWidget(_host(c, st));
    await tester.pumpAndSettle();
    final saved = MathProgress.tryParse(
      st.data.entries.firstWhere((e) => e.key.contains('.progress.pep.')).value,
    )!;
    expect(saved.xp, 90);
    expect(saved.awarded, {'local', 'remote'});
  });

  testWidgets('从入口进入：未登录不发请求', (tester) async {
    final log = <http.Request>[];
    final st = _MemStorage();
    await tester.pumpWidget(_host(_server(log, '[]'), st, token: null));
    await tester.pumpAndSettle();
    expect(log, isEmpty);
  });

  test('已学/练/闯记录：压缩成每课一条，来回不丢；格式不对的条目跳过', () {
    final ids = {
      'math.g3.v1.u02.l01',
      'math.g3.v1.u02.l01#practice',
      'math.g3.v1.u02.l01#step-main',
      'math.g3.v1.u03.l02#dare',
    };
    final enc = encodeLearned(ids);
    expect(enc, [
      'math.g3.v1.u02.l01:L,practice,step-main',
      'math.g3.v1.u03.l02:dare',
    ]);
    expect(decodeLearned(enc), ids);
    expect(decodeLearned(['坏条目', 7, ':x', 'a:']), isEmpty);
    // 一整册 40 课、每课 5 条记录，压缩后仍远小于服务端 8 KB 上限。
    final big = {
      for (var u = 1; u <= 8; u++)
        for (var l = 1; l <= 5; l++)
          for (final suf in ['', '#practice', '#dare', '#step-a', '#step-b'])
            'math.g3.v1.u0$u.l0$l$suf',
    };
    expect(jsonEncode(encodeLearned(big)).length, lessThan(3000));
  });

  test('取回合并 learned：服务端有、本机没有的，合并后都在；旧快照没有 learned 不算损坏', () async {
    final log = <http.Request>[];
    final client = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(
        log,
        _snaps({
          'version': 1,
          'xp': 10,
          'awarded': ['a'],
          'learned': ['math.g3.v1.u02.l01:L,practice'],
        }),
      ),
    );
    final r = await pullMathProgress(
      client,
      const MathProgress(xp: 5, learned: {'math.g3.v1.u03.l01'}),
    );
    expect(r!.merged.learned, {
      'math.g3.v1.u02.l01',
      'math.g3.v1.u02.l01#practice',
      'math.g3.v1.u03.l01',
    });
    expect(r.serverChanged, isTrue); // 本机多出的要再传上去

    final old = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(log, _snaps({'version': 1, 'xp': 10, 'awarded': ['a']})),
    );
    final r2 = await pullMathProgress(old, const MathProgress(xp: 5));
    expect(r2!.merged.xp, 10);
    expect(r2.merged.learned, isEmpty);
  });

  test('服务端还没有数学进度：把本机的传上去；取回失败：不传，免得盖掉服务端的', () async {
    final log = <http.Request>[];
    final empty = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(log, '[]'),
    );
    final r = await pullMathProgress(empty, const MathProgress(xp: 5));
    expect(r!.merged.xp, 5);
    expect(r.serverChanged, isTrue);
    final bad = buildMathPullClient(
      baseUrl: _base,
      sessionToken: () => 'tok',
      client: _server(log, 'x', status: 500),
    );
    expect(await pullMathProgress(bad, const MathProgress(xp: 5)), isNull);
  });
}
