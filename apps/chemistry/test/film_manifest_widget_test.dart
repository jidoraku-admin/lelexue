import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:lelexue_chemistry/slices/unit_story_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/story_film/story_film.dart';

// C-IN-89 组件测试：清单驱动，随机（固定种子）三课——
// 已定稿课有播放入口（点击才播），待片课出文字兜底，加载失败也退回文字兜底。
class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  bool played = false;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('load failed');
  }

  @override
  Future<void> play() async => played = true;
  @override
  Future<void> pause() async => played = false;
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => played;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() listener) {}
  @override
  void removeListener(void Function() listener) {}
  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = jsonDecode(
    File('../../docs/data/chemistry-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final entries = (manifest['lessons'] as List).cast<Map<String, dynamic>>();
  final lib = parseExplainScripts(
    File('assets/rj/g9a/learn/explain_scripts.json').readAsStringSync(),
    chemistryCatalog.shortId,
  );
  final picks = (List<Map<String, dynamic>>.of(
    entries,
  )..shuffle(Random(89))).take(3).toList();

  tearDown(() => chemistryStoryFilmBackendOverride = null);

  Future<void> open(
    WidgetTester tester,
    String lessonId,
    ExplainLesson explain,
  ) async {
    final short = chemistryCatalog.shortId(lessonId);
    final unit = short.substring(0, 3).replaceFirst('u', 'unit');
    final lesson = parseLearnUnit(
      File('assets/rj/g9a/learn/$unit.json').readAsStringSync(),
    )[short]!;
    // 讲解卡折在舞台下面，视口给高一点才会建出来。
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          title: '课',
          progress: LearnProgress(
            storage: InMemoryProgressStorage(),
            userId: UserId('u-film'),
          ),
          explain: explain,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('learn-explain-toggle')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  for (final e in picks) {
    final id = e['lessonId'] as String;
    final status = (e['explainFilm'] as Map)['status'];
    testWidgets('$id（$status）按清单状态出入口或兜底', (tester) async {
      final base = lib[chemistryCatalog.shortId(id)]!;
      if (status == '已定稿') {
        final clip = ExplainClip(
          id: id,
          lessonId: id,
          scriptPath: '',
          videoPath: 'https://x.test/${(e['explainFilm'] as Map)['fileName']}',
          duration: const Duration(seconds: 60),
          reviewedBy: chemistrySelfCheckMark,
          reviewedAt: DateTime(2026, 12, 25),
        );
        final fake = _Fake();
        chemistryStoryFilmBackendOverride = () => fake;
        await open(
          tester,
          id,
          ExplainLesson(
            lessonId: id,
            title: base.title,
            script: base.script,
            clips: [clip],
          ),
        );
        expect(find.text('播放'), findsOneWidget);
        expect(fake.played, isFalse, reason: '点击才播');
        await tester.tap(find.text('播放'));
        await tester.pump();
        expect(fake.played, isTrue);
      } else {
        await open(tester, id, base);
        expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
        expect(find.text('播放'), findsNothing);
      }
    });
  }

  testWidgets('已定稿但加载失败退回文字兜底', (tester) async {
    final id = entries.first['lessonId'] as String;
    final base = lib[chemistryCatalog.shortId(id)]!;
    chemistryStoryFilmBackendOverride = () => _Fake(failOpen: true);
    await open(
      tester,
      id,
      ExplainLesson(
        lessonId: id,
        title: base.title,
        script: base.script,
        clips: [
          ExplainClip(
            id: id,
            lessonId: id,
            scriptPath: '',
            videoPath: 'https://x.test/v2.mp4',
            duration: const Duration(seconds: 60),
            reviewedBy: chemistrySelfCheckMark,
            reviewedAt: DateTime(2026, 12, 25),
          ),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
  });
}
