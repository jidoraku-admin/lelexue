import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/ui/unit_explain_page.dart';
import 'package:lelexue_chinese/ui/unit_story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'volume_paths.dart';

/// CH-199：影片地址没配、地址有但加载失败时，本科放影片的页面都有退回，不留空白、不报红屏（360 宽）。

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw StateError('load failed');
  }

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
  void addListener(void Function() l) {}
  @override
  void removeListener(void Function() l) {}
  @override
  Future<void> dispose() async {}
}

void main() {
  late ExplainLesson lesson;
  setUpAll(() {
    final m = jsonDecode(
      File('$testVolumeDir/chinese-film-manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    lesson = parseUnitFilms(m)[1]!.first;
  });
  tearDown(() => StoryFilmConfig.baseUrl = '');

  Future<void> small(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  for (final c in [
    ('无地址', '', false),
    ('有地址但加载失败', 'https://films.example.com/v1', true),
  ]) {
    testWidgets('单元讲解片页（${c.$1}）：退回文字讲解，不空白', (tester) async {
      await small(tester);
      StoryFilmConfig.baseUrl = c.$2;
      await tester.pumpWidget(
        MaterialApp(
          home: UnitExplainPage(
            lesson: lesson,
            backendFactory: () => _Fake(failOpen: c.$3),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('单元看故事页（${c.$1}）：留在原页显示退回卡片，不卡空页', (tester) async {
      await small(tester);
      StoryFilmConfig.baseUrl = c.$2;
      var went = 0;
      final film = StoryFilm.tryFromJson(const {
        'id': 'cn-u1',
        'title': '大青树下的故事',
        'url': 'cn-u1.mp4',
        'durationSec': 60,
        'subtitles': [
          {'startMs': 0, 'endMs': 1000, 'text': '很久以前'},
        ],
      })!;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => TextButton(
              key: const Key('open'),
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => UnitStoryFilmPage(
                    film: film,
                    backendFactory: () => _Fake(failOpen: c.$3),
                    onGoLesson: () => went++,
                  ),
                ),
              ),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(went, 0);
      expect(find.byType(UnitStoryFilmPage), findsOneWidget);
      expect(find.byKey(const Key('unit-story-film-fallback')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('去学第一课'));
      await tester.pumpAndSettle();
      expect(went, 1);
      expect(find.byType(UnitStoryFilmPage), findsNothing);
    });
  }
}
