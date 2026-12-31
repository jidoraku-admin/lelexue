// 第一屏有舞台图的课：舞台图下方要有「看讲解」入口（40 课都有），点开页内播放，看完回到这一屏。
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
    testWidgets('40 课第一屏都有讲解片入口，片名对应本课 $size', (t) async {
      expect(explain.lessons, hasLength(40));
      for (final l in explain.lessons) {
        await open(t, l.lessonId, size);
        final entry = find.byKey(const Key('learn-film-entry'));
        final inline = find.byType(ExplainPlayer);
        expect(
          entry.evaluate().isNotEmpty || inline.evaluate().isNotEmpty,
          isTrue,
          reason: '${l.lessonId} 第一屏没有讲解片入口',
        );
        if (entry.evaluate().isNotEmpty) {
          final name = l.title.replaceFirst('讲解：', '');
          expect(
            find.descendant(of: entry, matching: find.text('看讲解：$name')),
            findsOneWidget,
            reason: l.lessonId,
          );
          // 入口在屏内、没被「下一屏」挤掉。
          final r = t.getRect(entry);
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: l.lessonId);
          expect(r.top, greaterThanOrEqualTo(0), reason: l.lessonId);
          expect(find.text('下一屏'), findsOneWidget, reason: l.lessonId);
        }
        expect(t.takeException(), isNull, reason: '${l.lessonId} $size');
      }
    });

    testWidgets('点「看讲解」页内播放，回到这一屏，下一屏照常 $size', (t) async {
      await open(t, 'math.g3.v1.u02.l01', size);
      await t.tap(find.byKey(const Key('learn-film-entry')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('learn-film-back')), findsOneWidget);
      await t.tap(find.byKey(const Key('learn-film-back')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('learn-film-entry')), findsOneWidget);
      expect(find.byKey(const Key('learn-explain')), findsNothing);
      // 没看也能往下学。
      await t.tap(find.text('下一屏'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('第二屏'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('第 7 单元第 5 课两部片：看讲解后可切到「第二部：比赛场次」 $size', (t) async {
      await open(t, 'math.g3.v1.u07.l05', size);
      await t.tap(find.byKey(const Key('learn-film-entry')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('learn-film-tab-0')), findsOneWidget);
      expect(find.text('第二部：比赛场次'), findsOneWidget);
      await t.tap(find.byKey(const Key('learn-film-tab-1')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
