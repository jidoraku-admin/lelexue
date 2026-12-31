import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/read_along.dart';
import 'package:lelexue_english/ui/read_along_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：跟读（游戏大厅入口）冒烟——390、1280 宽能打开、不空白，
/// 用单元词表逐词录音、回放、自检，玩到完成页并显示结果。
const _unit = 'assets/data/pep/unit1.json';

class _FakeRecorder implements Recorder {
  @override
  Future<MicPermission> requestPermission() async => MicPermission.granted;
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => '/tmp/a.m4a';
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> discard(String path) async {}
}

void main() {
  setUp(() {
    SpeechPlayer.enabled = false;
    (rootBundle as CachingAssetBundle).clear();
  });
  for (final width in [390.0, 1280.0]) {
    testWidgets('跟读：${width.toInt()} 宽能打开、玩到完成页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ReadAlongGamePage(
            assetPath: _unit,
            recorder: _FakeRecorder(),
            maxWords: 3,
          ),
        ),
      );
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byKey(const Key('read-along-word')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('read-along-word')),
        findsOneWidget,
        reason: '整屏空白：没有跟读单词',
      );
      expect(find.byKey(const Key('read-along-record')), findsOneWidget);

      final done = find.byKey(const Key('read-along-done'));
      var guard = 0;
      while (done.evaluate().isEmpty && guard++ < 30) {
        for (final k in ['record', 'stop', 'playback', 'ok']) {
          await tester.tap(find.byKey(Key('read-along-$k')));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      }
      expect(done, findsOneWidget, reason: '没有玩到完成页');
      expect(find.textContaining('一组'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
