import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/story_film/story_film_all.dart';

class _Boom implements StoryFilmBackend {
  static int opens = 0;
  @override
  Future<void> open(Uri uri) async {
    opens++;
    throw StateError('404');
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
  testWidgets('打不开时收起成一行提示加重试，点重试会再开一次', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/f/';
    var fallback = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StoryFilmPlayer(
          film: const StoryFilm(
              id: 'x', title: 'x', url: 'a/b.mp4', duration: Duration(seconds: 5)),
          backendFactory: _Boom.new,
          onFinishedGoLesson: () {},
          onFallback: () => fallback++,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('storyFilmOpenFailed')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(fallback, 1);
    final before = _Boom.opens;
    await tester.tap(find.byKey(const Key('storyFilmRetry')));
    await tester.pumpAndSettle();
    expect(_Boom.opens, before + 1);
  });
}
