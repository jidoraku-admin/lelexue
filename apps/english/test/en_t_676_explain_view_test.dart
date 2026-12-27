import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/story_film/story_film_view.dart';

// EN-T-676：英语讲解页的包装层要把内层后端的画面透传出来，不能吞掉。
class _FakeBackend implements StoryFilmBackend, StoryFilmViewProvider {
  @override
  Widget buildView() =>
      const SizedBox(key: Key('fake-film-view'), width: 10, height: 10);

  _FakeBackend({this.failOpen = false});
  final bool failOpen;
  Uri? opened;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('打不开');
    opened = uri;
  }

  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 30);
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

Future<ExplainLesson> _withClip(WidgetTester tester) async {
  final base = (await tester.runAsync(() => loadExplainLesson('Unit 1', 1)))!;
  return ExplainLesson(
    lessonId: base.lessonId,
    title: base.title,
    script: base.script,
    demo: base.demo,
    clips: [
      ExplainClip(
        id: 'u1-a-v1',
        lessonId: base.lessonId,
        scriptPath: '',
        videoPath: 'u1a_v1.mp4',
        duration: const Duration(seconds: 30),
        reviewedBy: '成片清单（已定稿）',
        reviewedAt: DateTime(2026, 12, 26),
      ),
    ],
  );
}

void main() {
  tearDown(() => StoryFilmConfig.baseUrl = StoryFilmConfig.buildTimeBaseUrl);

  testWidgets('带画面的后端经 ExplainPage 画面出现', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1/';
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lesson = await _withClip(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ExplainPage(lesson: lesson, backendFactory: () => _FakeBackend()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ExplainPlayer), findsOneWidget);
    expect(find.byKey(const Key('fake-film-view')), findsOneWidget);
  });

  testWidgets('打开失败仍回落到图标卡片讲解', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1/';
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lesson = await _withClip(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ExplainPage(
          lesson: lesson,
          backendFactory: () => _FakeBackend(failOpen: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ExplainPlayer), findsNothing);
    expect(find.byKey(const Key('fake-film-view')), findsNothing);
    expect(find.text('学会了'), findsOneWidget);
  });
}
