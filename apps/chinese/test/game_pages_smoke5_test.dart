// CH-90 第五批：故事页、单元看故事页、概念动画页的冒烟测试（390、1280 宽）：能打开、不空白，并走到结尾。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/concept_animations.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/ui/concept_animation_page.dart';
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:lelexue_chinese/ui/unit_story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'volume_paths.dart';

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _size(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _expectNotBlank(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .where(
        (t) => (t.data ?? t.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
      );
  expect(texts, isNotEmpty, reason: '整屏没有任何文字');
  final taps = find.byWidgetPredicate(
    (w) => w is InkWell || w is GestureDetector || w is Draggable,
  );
  expect(taps, findsWidgets, reason: '没有任何可操作控件');
}

StoryChapter _chapter(int n) => StoryChapter.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-story-ch$n.json').readAsStringSync())
      as Map<String, dynamic>,
);

class _Fake implements StoryFilmBackend {
  final _ls = <void Function()>[];
  bool _playing = false;
  bool _fin = false;

  void _n() {
    for (final l in List.of(_ls)) {
      l();
    }
  }

  void finish() {
    _playing = false;
    _fin = true;
    _n();
  }

  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async {
    _playing = true;
    _n();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _n();
  }

  @override
  Future<void> seekTo(Duration p) async => _n();
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => _playing;
  @override
  bool get isFinished => _fin;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

const _film = StoryFilm(
  id: 'chinese-u1',
  title: '大青树下的故事',
  url: 'chinese/chinese-u1.mp4',
  duration: Duration(seconds: 60),
  cues: [StoryFilmCue(Duration.zero, Duration(seconds: 5), '从前有一棵大青树')],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => StoryFilmConfig.baseUrl = 'https://films.example.com/v1');

  late List<ConceptAnimation> anims;
  setUpAll(() async {
    anims = await loadConceptAnimations();
  });

  for (final e in _sizes.entries) {
    for (final n in [1, 2, 3]) {
      testWidgets('剧情第 $n 章 @${e.key} 能打开且读到完成', (tester) async {
        _size(tester, e.value);
        final c = _chapter(n);
        await tester.pumpWidget(
          MaterialApp(
            home: StoryPage(chapter: c, playerName: '乐乐'),
          ),
        );
        _expectNotBlank(tester);
        for (var i = 1; i < c.lines.length; i++) {
          await tester.tap(find.byKey(const ValueKey('story-next')));
          await tester.pump();
        }
        expect(find.text('完成'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('单元看故事 @${e.key} 能打开、播放并看完进学习', (tester) async {
      _size(tester, e.value);
      final fake = _Fake();
      var went = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => UnitStoryFilmPage(
                    film: _film,
                    backendFactory: () => fake,
                    onGoLesson: () => went = true,
                  ),
                ),
              ),
              child: const Text('开'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('开'));
      await tester.pumpAndSettle();
      _expectNotBlank(tester);
      expect(find.text('播放'), findsOneWidget);
      await tester.tap(find.text('播放'));
      await tester.pump();
      fake.finish();
      await tester.pump();
      expect(find.text('去学第一课'), findsOneWidget);
      await tester.tap(find.text('去学第一课'));
      await tester.pumpAndSettle();
      expect(went, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('概念动画（全部段）@${e.key} 能打开且跳到结尾', (tester) async {
      _size(tester, e.value);
      expect(anims, isNotEmpty);
      for (final a in anims) {
        await tester.pumpWidget(
          MaterialApp(home: ConceptAnimationPage(animation: a)),
        );
        expect(find.text(a.shots[0].caption), findsOneWidget, reason: a.step);
        _expectNotBlank(tester);
        await tester.tap(find.byKey(const ValueKey('anim-skip')));
        await tester.pump();
        expect(find.text(a.shots.last.caption), findsOneWidget, reason: a.step);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
