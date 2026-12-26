import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/concept_animations.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/ui/concept_animation_page.dart';
import 'package:lelexue_chinese/ui/film_or_animation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'volume_paths.dart';

/// CH-196：课内「看动画」优先看本课讲解片；片子地址没配好、没定稿或打开失败时退回概念动画。

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  bool opened = false;
  bool played = false;
  final _ls = <void Function()>[];
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw StateError('load failed');
    opened = true;
  }

  @override
  Future<void> play() async => played = true;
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

void main() {
  late ConceptAnimation anim;
  late ExplainLesson film;
  setUpAll(() async {
    anim = (await loadConceptAnimations()).firstWhere((a) => a.step == 'match');
    final m = jsonDecode(
      File('$testVolumeDir/chinese-film-manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    film = parseUnitFilms(m)[1]!.first; // 用已定稿的成片条目当本课片
  });
  tearDown(() => StoryFilmConfig.baseUrl = '');

  Widget app(_Fake fake, {ExplainLesson? lesson}) => MaterialApp(
    home: FilmOrAnimationPage(
      film: lesson ?? film,
      animation: anim,
      backendFactory: () => fake,
      onTryIt: () {},
    ),
  );

  testWidgets('地址配好、片子能打开：放本课讲解片，不自动播放', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1';
    final fake = _Fake();
    await tester.pumpWidget(app(fake));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-film-player')), findsOneWidget);
    expect(find.byType(ConceptAnimationPage), findsNothing);
    expect(fake.played, isFalse);
  });

  testWidgets('地址没配好：退回概念动画，不是空页', (tester) async {
    StoryFilmConfig.baseUrl = '';
    final fake = _Fake();
    await tester.pumpWidget(app(fake));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ConceptAnimationPage), findsOneWidget);
    expect(find.byKey(const ValueKey('lesson-film-player')), findsNothing);
    expect(fake.opened, isFalse);
    expect(find.text(anim.shots[0].caption), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('片子加载失败：退回概念动画', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1';
    await tester.pumpWidget(app(_Fake(failOpen: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ConceptAnimationPage), findsOneWidget);
    expect(find.byKey(const ValueKey('lesson-film-player')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('本课没有定稿片：退回概念动画', (tester) async {
    StoryFilmConfig.baseUrl = 'https://films.example.com/v1';
    await tester.pumpWidget(
      MaterialApp(
        home: FilmOrAnimationPage(
          film: null,
          animation: anim,
          backendFactory: () => _Fake(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ConceptAnimationPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final c in [
    ('无地址', '', false),
    ('有地址但加载失败', 'https://films.example.com/v1', true),
  ]) {
    testWidgets('CH-199 360 宽 ${c.$1}：退回概念动画，不空白', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      StoryFilmConfig.baseUrl = c.$2;
      await tester.pumpWidget(app(_Fake(failOpen: c.$3)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(ConceptAnimationPage), findsOneWidget);
      expect(find.text(anim.shots[0].caption), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
