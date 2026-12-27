import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/unit_story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

/// CH-202：矮窗口（360×640、桌面宽高约 674）里画面不占满，播放按钮在屏内可点。

class _View extends VideoPlayerStoryFilmBackend {
  bool played = false;
  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async => played = true;
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isFinished => false;
  @override
  Future<void> dispose() async {}
  @override
  Widget buildView() => const AspectRatio(
    aspectRatio: 16 / 9,
    child: ColoredBox(color: Colors.black),
  );
}

void main() {
  tearDown(() => StoryFilmConfig.baseUrl = '');
  final film = StoryFilm.tryFromJson(const {
    'id': 'cn-u1',
    'title': '大青树下的故事',
    'url': 'cn-u1.mp4',
    'durationSec': 60,
    'subtitles': [
      {'startMs': 0, 'endMs': 1000, 'text': '很久以前'},
    ],
  })!;

  for (final size in const [Size(360, 640), Size(1280, 674)]) {
    testWidgets('${size.width}×${size.height}：画面受限，播放在屏内可点', (t) async {
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      StoryFilmConfig.baseUrl = 'https://films.example.com/v1';
      final be = _View();
      await t.pumpWidget(
        MaterialApp(
          home: UnitStoryFilmPage(
            film: film,
            backendFactory: () => be,
            onGoLesson: () {},
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      final view = t.getSize(find.byKey(const Key('unit-story-film-view-box')));
      expect(view.height, lessThanOrEqualTo(size.height / 2));
      final play = find.text('播放');
      expect(play, findsOneWidget);
      expect(t.getRect(play).bottom, lessThanOrEqualTo(size.height));
      await t.tap(play);
      await t.pump();
      expect(be.played, isTrue);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
