// 手机 360×640：故事片播放页的进度条、播放键都能点到（不被固定按钮压住）。
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';

class _Fake implements StoryFilmBackend {
  final _ls = <void Function()>[];
  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

bool _hits(WidgetTester t, Finder f) {
  final res = HitTestResult();
  t.binding.hitTestInView(res, t.getCenter(f), t.view.viewId);
  return res.path.any((e) => e.target == t.renderObject(f));
}

void main() {
  testWidgets('360×640：进度条与「播放」按钮中心点得到', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MathStoryFilmPage(
          film: const StoryFilm(
            id: 'f',
            title: '故事',
            url: 'https://example.com/a.mp4',
            duration: Duration(seconds: 60),
            cues: [],
          ),
          backendFactory: _Fake.new,
          onFinishedGoLesson: () {},
          onFallback: () {},
          onSkip: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final f in [find.byKey(const Key('storyFilmSeek')), find.text('播放')]) {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      expect(_hits(t, f), isTrue, reason: f.toString());
    }
  });
}
