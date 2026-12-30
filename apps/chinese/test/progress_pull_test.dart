import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/progress_sync.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'toc_fixture.dart';

// CH-67：登录后从服务端取回进度（S-53-a，hub-contract.md「进度取回」）。
void main() {
  const base = 'https://dp.example.com/';

  String body(Map<String, List<String>> units) => jsonEncode([
    for (final e in units.entries)
      {
        'unit': e.key,
        'progress': {'version': 1, 'completedSteps': e.value},
        'updatedAt': '2026-12-17T08:00:00Z',
      },
  ]);

  ChineseProgressSync syncWith(
    String? Function()? token,
    Future<http.Response> Function(http.Request) h,
  ) => ChineseProgressSync(
    userId: 'u1',
    sessionToken: token,
    baseUrl: base,
    client: MockClient(h),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  test('取回：新码、旧码并存取并集，只含目标单元', () async {
    final s = syncWith(
      () => 'tok',
      (r) async => http.Response(
        body({
          'chinese:tongbian:g3a:u1': ['match'],
          'chinese:u1': ['radical'],
          'chinese:tongbian:g3a:u2': ['story'],
          'english:u1': ['x'],
        }),
        200,
      ),
    );
    final r = await s.pull([1, 2]);
    expect(r![1], {'match', 'radical'});
    expect(r[2], {'story'});
  });

  test('无令牌不发请求；断网、401 返回 null（取回失败，调用方不上传）', () async {
    var calls = 0;
    final none = syncWith(() => null, (_) async {
      calls++;
      return http.Response('[]', 200);
    });
    expect(await none.pull([1]), isNull);
    expect(calls, 0);
    final down = syncWith(() => 't', (_) async => throw Exception('offline'));
    expect(await down.pull([1]), isNull);
    final unauth = syncWith(() => 't', (_) async => http.Response('', 401));
    expect(await unauth.pull([1]), isNull);
  });

  testWidgets('从 entry.dart 进入：本地与服务端各有部分进度，合并不丢并写回本地', (tester) async {
    final uid = UserId('u-pull-1');
    final storage = InMemoryProgressStorage();
    final repo = ChineseProgressRepository(storage, userId: uid);
    await repo.completeStep(1, 'match');
    final got = <http.Request>[];
    final sync = syncWith(() => 'tok-p', (r) async {
      got.add(r);
      if (r.method == 'GET') {
        return http.Response(
          body({
            'chinese:tongbian:g3a:u1': ['radical'],
            'chinese:tongbian:g3a:u2': ['story'],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
          storage: storage,
          sessionToken: () => 'tok-p',
          progressSync: sync,
        ),
      ),
    );
    await settle(tester);
    final gets = got.where((r) => r.method == 'GET').toList();
    expect(gets, hasLength(1));
    expect(gets.single.headers['Authorization'], 'Bearer tok-p');
    expect((await repo.load(1)).completedSteps, {'match', 'radical'});
    expect((await repo.load(2)).completedSteps, {'story'});
  });

  testWidgets('无令牌：从 entry.dart 进入不发请求', (tester) async {
    final uid = UserId('u-pull-2');
    final storage = InMemoryProgressStorage();
    final got = <http.Request>[];
    final sync = syncWith(() => null, (r) async {
      got.add(r);
      return http.Response('[]', 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
          storage: storage,
          sessionToken: () => null,
          progressSync: sync,
        ),
      ),
    );
    await settle(tester);
    expect(got, isEmpty);
  });
}
