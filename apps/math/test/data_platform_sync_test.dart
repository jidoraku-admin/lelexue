import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/sync/data_platform_sync.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

class _Rec {
  final reqs = <http.Request>[];
  int status = 200;
  http.Client get client => MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', status);
      });
}

void main() {
  test('带令牌：进度上传请求头与载荷符合契约', () async {
    final rec = _Rec();
    final up = ProgressUploader(
        userId: 'stu-1',
        sessionToken: () => 'tok-1',
        baseUrl: _base,
        client: rec.client);
    final json = const MathProgress(xp: 30, awarded: {'a'}).toJson();
    expect(await up.upload(json), isTrue);
    final r = rec.reqs.single;
    expect(r.url.toString(), '$_base/api/data-platform/progress/sync');
    expect(r.headers['authorization'], 'Bearer tok-1');
    expect(r.headers.containsKey('x-lelexue-session-token'), isFalse);
    final body = jsonDecode(r.body) as Map;
    expect(body['userId'], 'stu-1');
    expect(body['unit'], 'math:all');
    expect((body['unit'] as String).length <= 32, isTrue);
    expect((body['progress'] as Map)['xp'], 30);
    expect(r.body.contains('tok-1'), isFalse);
    expect(up.hasPending, isFalse);
  });

  test('无令牌：不发请求，只保留待同步', () async {
    final rec = _Rec();
    final up = ProgressUploader(
        userId: 'stu-1',
        sessionToken: () => null,
        baseUrl: _base,
        client: rec.client);
    expect(await up.upload('{"xp":1}'), isFalse);
    expect(rec.reqs, isEmpty);
    expect(up.hasPending, isTrue);
    final none = ProgressUploader(
        userId: 'stu-1', sessionToken: null, baseUrl: _base, client: rec.client);
    await none.upload('{"xp":1}');
    expect(rec.reqs, isEmpty);
  });

  test('非 2xx 保留重试；401 后令牌不变不再试，令牌变化再试', () async {
    final rec = _Rec()..status = 500;
    var tok = 'a';
    final up = ProgressUploader(
        userId: 'u', sessionToken: () => tok, baseUrl: _base, client: rec.client);
    expect(await up.upload('{"xp":1}'), isFalse);
    expect(up.hasPending, isTrue);
    rec.status = 401;
    await up.retry();
    final n = rec.reqs.length;
    await up.retry();
    expect(rec.reqs.length, n, reason: '401 后同一令牌不重试');
    tok = 'b';
    rec.status = 200;
    expect(await up.retry(), isTrue);
    expect(rec.reqs.last.headers['authorization'], 'Bearer b');
    expect(up.hasPending, isFalse);
  });

  test('掌握事件发送器：带 Bearer，无令牌不发', () async {
    final rec = _Rec();
    String? tok = 'tok-2';
    final send = createMasterySender(
        sessionToken: () => tok, baseUrl: _base, client: rec.client)!;
    await send({'userId': 'u', 'subject': 'math'});
    final r = rec.reqs.single;
    expect(r.url.path, '/api/data-platform/mastery/events');
    expect(r.headers['authorization'], 'Bearer tok-2');
    tok = null;
    await expectLater(send({'userId': 'u'}), throwsStateError);
    expect(rec.reqs.length, 1);
    expect(createMasterySender(sessionToken: null, baseUrl: _base), isNull);
    expect(createMasterySender(sessionToken: () => 'x', baseUrl: ''), isNull);
  });

  testWidgets('从 entry.dart 进入：有令牌上传已存进度，无令牌不发', (tester) async {
    final storage = InMemoryProgressStorage();
    final key = ProgressKey(
        subject: SubjectCode.math, userId: UserId('stu-9'), scope: 'progress');
    await storage.write(
        key, const MathProgress(xp: 40, awarded: {'k'}).toJson());

    Future<_Rec> run(String? Function()? token) async {
      final rec = _Rec();
      await tester.pumpWidget(MaterialApp(
        home: MathEntry(
          userId: UserId('stu-9'),
          onExit: () {},
          storage: storage,
          sessionToken: token,
          dataPlatformBaseUrl: _base,
          httpClient: rec.client,
          playIsland1Intro: false,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      return rec;
    }

    final withTok = await run(() => 'tok-9');
    final r = withTok.reqs.single;
    expect(r.headers['authorization'], 'Bearer tok-9');
    expect((jsonDecode(r.body) as Map)['unit'], 'math:all');

    expect((await run(() => null)).reqs, isEmpty);
    expect((await run(null)).reqs, isEmpty);
  });

  testWidgets('buildSubjectEntry 接受 sessionToken 参数', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('dev-test'),
        subject: SubjectCode.math,
        onExit: () {},
        sessionToken: () => null,
      ),
    ));
    expect(find.text('乐乐学·数学'), findsOneWidget);
  });
}
