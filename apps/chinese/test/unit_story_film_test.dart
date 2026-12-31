import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/unit_story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'volume_paths.dart';

// CH-78：单元页最上方「看故事」卡片（S-59-f）。没有片子不显示；点开才播放；
// 看完/跳过进第一课；加载失败直接进入学习；十章剧情不动。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

const _film = {
  'id': 'cn-u1',
  'title': '大青树下的故事',
  'url': 'https://example.test/cn-u1.mp4',
  'durationSec': 60,
  'subtitles': [
    {'startMs': 0, 'endMs': 1000, 'text': '很久以前'},
  ],
};

TextbookToc _toc({bool withFilm = true}) {
  final j = _json('$testVolumeDir/toc.json');
  final first = (j['units'] as List).cast<Map<String, dynamic>>().first;
  // 第一单元（单元页默认打开的单元）：有片用测试片；没片就去掉 storyFilm，
  // 不依赖真实目录里哪几个单元已接片（以后接第 4～8 单元也不用改这里）。
  if (withFilm) {
    first['storyFilm'] = _film;
  } else {
    first.remove('storyFilm');
  }
  return TextbookToc.fromJson(j);
}

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  final _ls = <void Function()>[];
  bool played = false;
  bool opened = false;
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
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
    opened = true;
  }

  @override
  Future<void> play() async {
    played = true;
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

Widget _app(TextbookToc toc, _Fake fake) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('film-u'),
    tocLoader: () async => toc,
    onExit: () {},
    loader: () async =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit1.json')),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    wordChainLoader: () async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    ),
    masteryLoader: () async => ChineseMastery.fromJson(
      _json('mastery-rules/chinese.json'),
      _json('mastery-rules/chinese-xp.json'),
    ),
    unitLoader: (n) async =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json')),
    unitWordChainLoader: (n) async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
    ),
    storage: InMemoryProgressStorage(),
    storyFilmBackendFactory: () => fake,
  ),
);

void main() {
  test('目录解析：有 storyFilm 就有，没有或格式不对为 null', () {
    expect(_toc().units.first.storyFilm?.title, '大青树下的故事');
    expect(_toc(withFilm: false).units.first.storyFilm, isNull);
    final j = _json('$testVolumeDir/toc.json');
    (j['units'] as List).cast<Map<String, dynamic>>().first['storyFilm'] = {
      'id': 1,
    };
    expect(TextbookToc.fromJson(j).units.first.storyFilm, isNull);
  });

  testWidgets('没有片子：不显示卡片', (tester) async {
    await tester.pumpWidget(_app(_toc(withFilm: false), _Fake()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-story-film')), findsNothing);
    expect(find.text('看故事'), findsNothing);
  });

  testWidgets('有片子：点开不自动播放，看完进第一课', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fake = _Fake();
    await tester.pumpWidget(_app(_toc(), fake));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-story-film')), findsOneWidget);
    expect(fake.opened, isFalse);

    await tester.tap(find.byKey(const ValueKey('unit-story-film')));
    await tester.pumpAndSettle();
    expect(fake.opened, isTrue);
    expect(fake.played, isFalse, reason: '0043：点开也不自动播放');

    await tester.tap(find.text('播放'));
    await tester.pump();
    expect(fake.played, isTrue);

    fake.finish();
    await tester.pump();
    // 按钮写本单元第一课的实际课号，与片尾、课程列表一致（不写「去学第一课」）。
    expect(find.text('去学第一课'), findsNothing);
    await tester.tap(find.text('去学第 1 课'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
  });

  testWidgets('跳过：直接进第一课，不锁课', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(_toc(), _Fake()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('unit-story-film')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
  });

  Future<void> expectFallback(WidgetTester tester) async {
    expect(
      find.byKey(const ValueKey('unit-story-film-fallback')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('lesson-heading')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('去学第 1 课'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
  }

  testWidgets('加载失败（open 抛错）：留在原页显示退回卡片，点按钮才进课', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(_toc(), _Fake(failOpen: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('unit-story-film')));
    await tester.pumpAndSettle();
    await expectFallback(tester);
  });

  testWidgets('地址未配置：留在原页显示退回卡片，点按钮才进课', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final j = _json('$testVolumeDir/toc.json');
    (j['units'] as List).cast<Map<String, dynamic>>().first['storyFilm'] = {
      ..._film,
      'url': 'cn-u1.mp4', // 相对地址且未配置前缀
    };
    await tester.pumpWidget(_app(TextbookToc.fromJson(j), _Fake()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('unit-story-film')));
    await tester.pumpAndSettle();
    await expectFallback(tester);
  });

  testWidgets('按钮文字按单元第一课课号传入：看完与退回卡片都写「去学第 14 课」', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final film = StoryFilm.tryFromJson({..._film, 'id': 'cn-u5'})!;
    var went = 0;
    Future<void> open(_Fake fake) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              key: const Key('open'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => UnitStoryFilmPage(
                    film: film,
                    backendFactory: () => fake,
                    goLessonLabel: '去学第 14 课',
                    onGoLesson: () => went++,
                  ),
                ),
              ),
              child: const Text('开'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
    }

    final fake = _Fake();
    await open(fake);
    await tester.tap(find.text('播放'));
    await tester.pump();
    fake.finish();
    await tester.pump();
    expect(find.text('去学第一课'), findsNothing);
    await tester.tap(find.text('去学第 14 课'));
    await tester.pumpAndSettle();
    expect(went, 1);

    await open(_Fake(failOpen: true));
    expect(find.text('故事片暂时打不开，先去学第 14 课吧。'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, '去学第 14 课'));
    await tester.pumpAndSettle();
    expect(went, 2);
  });
}
