import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';

// EN-T-554：英语学页接影片地址入口。没有地址或打开失败，显示原来的图标卡片讲解；有地址且能打开，放片。
class _FakeBackend implements StoryFilmBackend {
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

  testWidgets('没配影片地址：显示图标卡片讲解，不放片', (tester) async {
    StoryFilmConfig.baseUrl = '';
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
    expect(find.byType(ExplainPlayer), findsNothing);
    expect(find.text('学会了'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('配了地址但打开失败：退回图标卡片讲解', (tester) async {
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
    expect(find.text('学会了'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('配了地址且能打开：放片', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1/';
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lesson = await _withClip(tester);
    final fake = _FakeBackend();
    await tester.pumpWidget(
      MaterialApp(
        home: ExplainPage(lesson: lesson, backendFactory: () => fake),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ExplainPlayer), findsOneWidget);
    expect(fake.opened.toString(), 'https://films.example.com/v1/u1a_v1.mp4');
  });
}
