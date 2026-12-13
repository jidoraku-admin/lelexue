import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/read_along.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/read_along_page.dart';
import 'package:material_ui/material_ui.dart';

class _FakeRecorder implements Recorder {
  final discarded = <String>[];
  @override
  Future<MicPermission> requestPermission() async => MicPermission.granted;
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => '/tmp/a.m4a';
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> discard(String path) async => discarded.add(path);
}

Widget _host(ReadAlongSession s) => MaterialApp(
  home: Scaffold(body: ReadAlongPage(session: s)),
);

void main() {
  setUp(() => SpeechPlayer.enabled = false);

  testWidgets('跟读：录音、回放、自检后进入下一词并丢弃录音', (tester) async {
    final rec = _FakeRecorder();
    final session = ReadAlongSession(words: ['cat', 'dog'], recorder: rec);
    await tester.pumpWidget(_host(session));
    expect(find.text('cat'), findsOneWidget);
    for (final k in ['record', 'stop', 'play', 'ok']) {
      await tester.tap(find.byKey(Key('read-along-$k')));
      await tester.pump();
    }
    expect(find.text('dog'), findsOneWidget);
    expect(rec.discarded, ['/tmp/a.m4a']);
  });

  testWidgets('麦克风权限被拒：给出提示，留在示范阶段', (tester) async {
    final session = ReadAlongSession(
      words: ['cat'],
      recorder: const UnavailableRecorder(),
    );
    await tester.pumpWidget(_host(session));
    await tester.tap(find.byKey(const Key('read-along-record')));
    await tester.pump();
    expect(find.byKey(const Key('read-along-denied')), findsOneWidget);
    expect(find.byKey(const Key('read-along-record')), findsOneWidget);
  });

  testWidgets('游戏大厅有跟读入口，可进入', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GameHubPage(assetPath: 'assets/data/unit1.json')),
    );
    await tester.tap(find.text('跟读'));
    await tester.pumpAndSettle();
    expect(find.byType(ReadAlongGamePage), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('read-along-record')), findsOneWidget);
  });
}
