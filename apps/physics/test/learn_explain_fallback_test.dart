import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

// PH-IN-152：学页讲解片没配地址 / 打不开时，退回文字讲解，不空白、不红屏（360 宽）。
class _FailBackend implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async => throw Exception('打不开');
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => Duration.zero;
  @override
  bool get isPlaying => false;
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
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  ).first;

  Future<void> open(WidgetTester t, {StoryFilmBackendFactory? backend}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          title: 't',
          lesson: lesson,
          texts: texts,
          explain: scripts[lesson.lessonId],
          explainBackendFactory: backend,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('没配影片地址：学页显示文字讲解，不空白', (t) async {
    final old = StoryFilmConfig.baseUrl;
    StoryFilmConfig.baseUrl = '';
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    await open(t);
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('有地址但打不开：学页显示文字讲解，不空白', (t) async {
    final old = StoryFilmConfig.baseUrl;
    StoryFilmConfig.baseUrl = 'https://example.invalid/';
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    await open(t, backend: _FailBackend.new);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
