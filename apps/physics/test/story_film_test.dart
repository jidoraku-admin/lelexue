import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/story/story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

// PH-IN-31：章页「看故事」。目录有 storyFilm 才有片子；没有或字段不全则为 null（不显示卡片）。
class _FailBackend implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async => throw Exception('打不开');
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
  final base =
      jsonDecode(File('assets/pep/g8a/data/catalog.json').readAsStringSync())
          as Map<String, dynamic>;

  PhysicsCatalog parseWith(Object? film) {
    final m = jsonDecode(jsonEncode(base)) as Map<String, dynamic>;
    final u = (m['units'] as List).first as Map<String, dynamic>;
    // 目录里第一章已接定稿故事片，先去掉再按用例放入。
    u.remove('storyFilm');
    if (film != null) u['storyFilm'] = film;
    return PhysicsCatalog.parse(jsonEncode(m));
  }

  test('目录没有 storyFilm：不显示', () {
    expect(parseWith(null).units.first.storyFilm, isNull);
  });

  test('字段不全：不抛错，当作没有', () {
    expect(parseWith({'id': 'x'}).units.first.storyFilm, isNull);
  });

  test('字段齐全：读到片名与时长', () {
    final f = parseWith({
      'id': 'ph-ch01',
      'title': '赛道的秘密',
      'url': 'ph/ch01.mp4',
      'durationSec': 90,
    }).units.first.storyFilm;
    expect(f?.title, '赛道的秘密');
    expect(f?.duration, const Duration(seconds: 90));
  });

  testWidgets('加载失败：退回章页（返回 false）', (tester) async {
    Object? result = 'none';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => result = await Navigator.of(c).push<bool>(
              MaterialPageRoute(
                builder: (_) => PhysicsStoryFilmPage(
                  film: const StoryFilm(
                    id: 'a',
                    title: '片',
                    url: 'https://example.invalid/a.mp4',
                    duration: Duration(seconds: 5),
                  ),
                  backendFactory: _FailBackend.new,
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(result, false);
  });
}
