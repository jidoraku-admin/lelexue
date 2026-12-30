import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/progress_sync.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/http_minor_state_transport.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-65：会话令牌与进度上传（hub-contract.md 第 9 节）。
void main() {
  const base = 'https://dp.example.com/';

  test('带令牌：Bearer 头、路径、载荷（unit 带 chinese: 前缀）', () async {
    final got = <http.Request>[];
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok-1',
      baseUrl: base,
      client: MockClient((r) async {
        got.add(r);
        return http.Response('{}', 200);
      }),
    );
    await s.sync(2, {'match', 'radical'});
    expect(got, hasLength(1));
    expect(
      got.single.url.toString(),
      'https://dp.example.com/api/data-platform/progress/sync',
    );
    expect(got.single.headers['Authorization'], 'Bearer tok-1');
    expect(got.single.headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    final b = jsonDecode(got.single.body) as Map<String, dynamic>;
    expect(b['userId'], 'u1');
    expect(b['unit'], 'chinese:tongbian:g3a:u2');
    expect((b['unit'] as String).length, lessThanOrEqualTo(32));
    expect((b['progress'] as Map)['completedSteps'], ['match', 'radical']);
    expect(s.pendingCount, 0);
  });

  test('无令牌 / 未传函数 / 地址未配置：不发请求', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('{}', 200);
    });
    await ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => null,
      baseUrl: base,
      client: client,
    ).sync(1, {'match'});
    await ChineseProgressSync(
      userId: 'u1',
      sessionToken: null,
      baseUrl: base,
      client: client,
    ).sync(1, {'match'});
    await ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok',
      baseUrl: '',
      client: client,
    ).sync(1, {'match'});
    expect(calls, 0);
  });

  test('非 2xx 保留待同步，下次 flush 重试成功', () async {
    var status = 500;
    var calls = 0;
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok-1',
      baseUrl: base,
      client: MockClient((_) async {
        calls++;
        return http.Response('', status);
      }),
    );
    await s.sync(1, {'match'});
    expect(s.pendingCount, 1);
    status = 200;
    await s.flush();
    expect(calls, 2);
    expect(s.pendingCount, 0);
  });

  test('401 后令牌不变不再重试；令牌变化后再试', () async {
    var token = 'old';
    var calls = 0;
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => token,
      baseUrl: base,
      client: MockClient((_) async {
        calls++;
        return http.Response('', calls == 1 ? 401 : 200);
      }),
    );
    await s.sync(1, {'match'});
    await s.flush();
    expect(calls, 1);
    token = 'new';
    await s.flush();
    expect(calls, 2);
    expect(s.pendingCount, 0);
  });

  test('minor-state 请求带 X-Lelexue-Session-Token，无令牌不发', () async {
    final got = <http.Request>[];
    final client = MockClient((r) async {
      got.add(r);
      return http.Response('{}', 200);
    });
    final t = httpMinorStateTransport(
      baseUrl: Uri.parse('https://id.example.com'),
      client: client,
      sessionToken: () => 'tok-2',
    );
    await t('u1');
    expect(got.single.headers['X-Lelexue-Session-Token'], 'tok-2');
    expect(got.single.headers.containsKey('Authorization'), isFalse);
    final none = httpMinorStateTransport(
      baseUrl: Uri.parse('https://id.example.com'),
      client: client,
    );
    expect(() => none('u1'), throwsStateError);
    expect(got, hasLength(1));
  });

  testWidgets('从 entry.dart 进入会发送已有进度（带令牌）', (tester) async {
    final uid = UserId('u-sync-1');
    final storage = InMemoryProgressStorage();
    await ChineseProgressRepository(
      storage,
      userId: uid,
    ).completeStep(1, 'match');
    final got = <http.Request>[];
    final sync = ChineseProgressSync(
      userId: uid.value,
      sessionToken: () => 'tok-e',
      baseUrl: base,
      client: MockClient((r) async {
        got.add(r);
        // 先取回再上传：取回接口返回空列表（服务端还没有进度）。
        return http.Response(r.method == 'GET' ? '[]' : '{}', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
          storage: storage,
          sessionToken: () => 'tok-e',
          progressSync: sync,
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    final posts = got.where((r) => r.method == 'POST').toList();
    expect(posts, isNotEmpty);
    expect(got.first.method, 'GET'); // 先取回，后上传
    expect(posts.first.headers['Authorization'], 'Bearer tok-e');
    expect(jsonDecode(posts.first.body)['unit'], 'chinese:tongbian:g3a:u1');
  });

  testWidgets('取回失败：不上传，免得整份替换盖掉服务端另一台设备的进度', (tester) async {
    final uid = UserId('u-sync-2');
    final storage = InMemoryProgressStorage();
    await ChineseProgressRepository(
      storage,
      userId: uid,
    ).completeStep(1, 'match');
    final got = <http.Request>[];
    final sync = ChineseProgressSync(
      userId: uid.value,
      sessionToken: () => 'tok-e',
      baseUrl: base,
      client: MockClient((r) async {
        got.add(r);
        return http.Response('boom', r.method == 'GET' ? 500 : 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
          storage: storage,
          sessionToken: () => 'tok-e',
          progressSync: sync,
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(got.where((r) => r.method == 'POST'), isEmpty);
  });
}
