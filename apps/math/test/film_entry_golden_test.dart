// MA-316：「看讲解」入口的 golden 图（决定 0094：截图 = golden）：第一屏带入口，以及点开后的页内播放视图。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';

class _FailBackend implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async => throw Exception('net');
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => Duration.zero;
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
  final explain = ExplainManifest.tryFromJson(
    jsonDecode(
      File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
    ),
  )!;

  setUp(rootBundle.clear);

  Future<void> open(WidgetTester t, String id, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          key: ValueKey('$id-${size.width}'),
          title: '学',
          lesson: LearnLesson(id, const [
            LearnScreen(type: 'scene', text: '情境'),
            LearnScreen(type: 'concept', text: '第二屏'),
          ]),
          onLearned: () {},
          explainBackendFactory: _FailBackend.new,
        ),
      ),
    );
    // 讲解清单从资源包异步读取（真实 IO），轮询到入口或内嵌播放器出现（最多 6 秒）。
    for (var i = 0; i < 60; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 50));
      if (find.byKey(const Key('learn-film-entry')).evaluate().isNotEmpty ||
          find.byType(ExplainPlayer).evaluate().isNotEmpty) {
        break;
      }
    }
  }

  for (final size in const [Size(1905, 840), Size(360, 640)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('第一屏带「看讲解」入口，点开后页内播放视图 $tag', (t) async {
      await open(t, 'math.g3.v1.u02.l01', size);
      // 课图从资源包异步解码，多等一会儿再截图。
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('learn-film-entry')), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma316_film_entry_$tag.png'),
      );
      await t.tap(find.byKey(const Key('learn-film-entry')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('learn-film-back')), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma316_film_inline_$tag.png'),
      );
    });
  }
}
