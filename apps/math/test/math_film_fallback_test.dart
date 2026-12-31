// MA-180：学页讲解影片没有地址或加载失败时，退回本科原来的文字讲解，不留空白也不红屏（360 宽）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/units/film_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';

class _FailBackend implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async => throw Exception('net');
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => Duration.zero;
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) {}
  @override
  void removeListener(void Function() l) {}
  @override
  Future<void> dispose() async {}
}

void main() {
  final explain = ExplainManifest.tryFromJson(
    jsonDecode(
      File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
    ),
  )!;
  final docs = parseFilmExplainEntries(
    jsonDecode(
      File('../../docs/data/math-film-manifest.json').readAsStringSync(),
    ),
  );
  // 取一节已定稿、带可播放片的课。
  final l = explain.lessons.firstWhere(
    (e) => applyFilmEntry(e, docs[e.lessonId]).playableClip != null,
  );

  Future<void> pump(WidgetTester t, StoryFilmBackendFactory f) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson(l.lessonId, const [
            LearnScreen(type: 'scene', text: '情境'),
          ]),
          onLearned: () {},
          explain: applyFilmEntry(l, docs[l.lessonId]),
          explainBackendFactory: f,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('没有影片地址：显示文字讲解兜底，页面不空白、不报错（360 宽）', (t) async {
    final old = StoryFilmConfig.baseUrl;
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    StoryFilmConfig.baseUrl = '';
    await pump(t, _FailBackend.new);
    // 第一屏是图下带「看讲解」入口的同屏版；点开后页内退回文字讲解。
    expect(find.text('情境'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-film-entry')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('有地址但加载失败：退回文字讲解，不转圈、不报错（360 宽）', (t) async {
    final old = StoryFilmConfig.baseUrl;
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    StoryFilmConfig.baseUrl = 'https://films.example.com';
    await pump(t, _FailBackend.new);
    await t.tap(find.byKey(const Key('learn-film-entry')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(t.takeException(), isNull);
  });
}
