import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/core/slice_progress.dart';
import 'package:lelexue_physics/data/progress_pull.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://example.test';

ProgressSnapshot _snap(ChapterProgress p) => ProgressSnapshot(
  unit: 'chapters',
  progress: Map<String, Object?>.from(jsonDecode(p.toJson()) as Map),
  updatedAt: DateTime.utc(2026, 12, 17, 10),
);

String _body(ChapterProgress p) => jsonEncode([
  {
    'unit': 'physics:chapters',
    'progress': jsonDecode(p.toJson()),
    'updatedAt': '2026-12-17T10:00:00Z',
  },
  {
    'unit': 'math:chapters',
    'progress': {'x': 1},
    'updatedAt': '2026-12-17T10:00:00Z',
  },
]);

void main() {
  test('合并：本地与服务端各有部分进度，并集不丢', () {
    final local = const ChapterProgress().withBoss(1).withLessonStep(1, 1, 'learn');
    final remote = const ChapterProgress().withBoss(2).withSlice(SliceLevel.p1);
    final m = mergeRemoteChapterProgress(local, [_snap(remote)]);
    expect(m.bosses, {1, 2});
    expect(m.slices, {SliceLevel.p1});
    expect(m.lessonSteps.contains(lessonStepKeyForTest), isTrue);
  });

  test('已通过的步骤不保留中途进度', () {
    final local = const ChapterProgress().withPartial('ch01-l1:a', 2);
    final remote = const ChapterProgress().withLessonStep(1, 1, 'a');
    final m = mergeRemoteChapterProgress(local, [_snap(remote)]);
    expect(m.partial, isEmpty);
    expect(m.lessonSteps.length, remote.lessonSteps.length);
  });

  test('无本科快照时保持本地', () {
    final local = const ChapterProgress().withBoss(1);
    expect(identical(mergeRemoteChapterProgress(local, const []), local), isTrue);
  });

  test('无令牌不发请求；有令牌只取本科快照', () async {
    var n = 0;
    final remote = const ChapterProgress().withBoss(3);
    final client = MockClient((_) async {
      n++;
      return http.Response(_body(remote), 200);
    });
    final none = createPhysicsProgressPull(
      sessionToken: () => null,
      baseUrl: _base,
      client: client,
    );
    expect((await none.pull()).status, ProgressPullStatus.skipped);
    expect(n, 0);
    final ok = createPhysicsProgressPull(
      sessionToken: () => 't',
      baseUrl: _base,
      client: client,
    );
    final r = await ok.pull();
    expect(r.snapshots.map((s) => s.unit), ['chapters']);
  });

  testWidgets('从 entry 进入会取回：新设备空本地显示服务端进度', (tester) async {
    final reqs = <http.Request>[];
    final remote = const ChapterProgress().withBoss(1);
    final client = MockClient((r) async {
      reqs.add(r);
      if (r.method == 'GET') return http.Response(_body(remote), 200);
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u1'),
          subject: SubjectCode.physics,
          onExit: () {},
          storage: InMemoryProgressStorage(),
          sessionToken: () => 'tok',
          httpClient: client,
          dataPlatformBaseUrl: _base,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final get = reqs.firstWhere((r) => r.method == 'GET');
    expect(get.url.path, '/api/data-platform/progress/snapshots');
    expect(get.headers['Authorization'], 'Bearer tok');
    expect(find.textContaining('已通过 1 /'), findsOneWidget);
  });
}

const lessonStepKeyForTest = 'ch01-l1:learn';
