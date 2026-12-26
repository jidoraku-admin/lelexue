import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

/// CH-195：单元级讲解片（决定 0095）——导读、园地、习作等不属于某一课的整部片。
/// 清单 unitFilms 的读取、单元页入口、点开才播放；没有定稿的片不显示。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

class _Fake implements StoryFilmBackend {
  final _ls = <void Function()>[];
  bool played = false;
  bool opened = false;
  @override
  Future<void> open(Uri uri) async => opened = true;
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

Widget _app(
  Future<Map<int, List<ExplainLesson>>> Function() films,
  _Fake fake,
) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('unit-film-u'),
    tocLoader: testTocLoader,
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
    unitFilmLoader: films,
  ),
);

void main() {
  final manifest = _json('$testVolumeDir/chinese-film-manifest.json');

  test('清单登记 10 部单元级讲解片：第 1、2 单元导读和园地，第 3～8 单元各一部', () {
    final films = parseUnitFilms(manifest);
    expect(
      {for (final e in films.entries) e.key: e.value.length},
      {1: 2, 2: 2, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1},
    );
    for (final l in films.values.expand((e) => e)) {
      final c = l.playableClip;
      expect(c, isNotNull, reason: l.title);
      expect(c!.reviewedBy, chineseSelfCheckMark, reason: l.title);
      expect(c.videoPath, startsWith('ch/'), reason: l.title);
      expect(c.videoPath, endsWith('.mp4'), reason: l.title);
    }
    // 文件名与版本一致，字幕与片子同名。
    for (final f in (manifest['unitFilms'] as List).cast<Map>()) {
      final e = f['film'] as Map;
      final file = e['file'] as String;
      expect(file, endsWith('-v${e['version']}.mp4'), reason: '${f['title']}');
      expect(
        e['captions'],
        file.replaceFirst(RegExp(r'\.mp4$'), '.vtt'),
        reason: '${f['title']}',
      );
    }
  });

  test('待片、缺字段、审核人空白的单元片都不放行', () {
    Map<String, dynamic> m(Map<String, dynamic> film) => {
      'unitFilms': [
        {'unit': 1, 'title': '导读', 'film': film},
      ],
    };
    final ok = {
      'clipId': 'x',
      'version': 1,
      'file': 'ch/a-v1.mp4',
      'captions': 'ch/a-v1.vtt',
      'reviewedBy': chineseSelfCheckMark,
      'reviewedAt': chineseSelfCheckAt,
      'status': '已定稿',
    };
    expect(parseUnitFilms(m(ok))[1], hasLength(1));
    expect(parseUnitFilms(m({...ok, 'status': '待片'})), isEmpty);
    expect(parseUnitFilms(m({...ok, 'file': null})), isEmpty);
    expect(parseUnitFilms(m({...ok, 'captions': ''})), isEmpty);
    expect(parseUnitFilms(m({...ok, 'reviewedBy': '  '})), isEmpty);
    expect(parseUnitFilms(m({...ok, 'reviewedAt': null})), isEmpty);
    expect(parseUnitFilms(null), isEmpty);
  });

  testWidgets('单元页有「单元讲解片」栏：点开才播放，不自动播', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fake = _Fake();
    await tester.pumpWidget(_app(() async => parseUnitFilms(manifest), fake));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-films-title')), findsOneWidget);
    expect(find.text('第一单元导读'), findsOneWidget);
    expect(find.text('第一单元园地篇'), findsOneWidget);
    expect(fake.opened, isFalse);

    await tester.tap(find.text('第一单元导读'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-explain-player')), findsOneWidget);
    expect(fake.played, isFalse, reason: '0043：点开也不自动播放');
  });

  testWidgets('没有已定稿的单元片：不显示这一栏', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(() async => const {}, _Fake()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-films-title')), findsNothing);
    expect(find.text('第一单元导读'), findsNothing);
  });
}
