import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/story_loader.dart';
import 'package:lelexue_english/ui/story_page.dart';
import 'package:material_ui/material_ui.dart';

StoryData load() {
  final json = jsonDecode(
    File('assets/data/story_u1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return StoryData.fromJson(json);
}

void main() {
  test('U1 故事 5 段 29 镜，素材文件齐全', () {
    final d = load();
    expect(d.segments.length, 5);
    expect(d.assets.length, 29);
    for (final a in d.assets.values) {
      expect(
        File('assets/${a.art.substring(7)}').existsSync(),
        isTrue,
        reason: a.art,
      );
      if (a.voice != null) {
        expect(File('assets/${a.voice}').existsSync(), isTrue, reason: a.voice);
      }
    }
  });

  test('玩家名镜头与无台词镜头不挂配音', () {
    final d = load();
    expect(d.assets['2-5']!.voice, isNull);
    expect(d.assets['3-5']!.voice, isNull);
    expect(d.assets['1-1']!.voice, isNull);
    expect(d.assets['1-3']!.voice, 'voice/u1/1-3.mp3');
  });

  test('玩家名字幕被替换', () {
    final d = load();
    final cue = d.segments[1].cues.firstWhere((c) => c.shot == '2-5');
    expect(cue.withPlayerName('Amy').en, "I'm Amy.");
  });

  testWidgets('字幕双语显示，可跳过本段，不出现题目', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      MaterialApp(home: StoryPage(loader: () async => load())),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('门好像在等什么。'), findsNothing);
    await tester.tap(find.text('跳过本段'));
    await tester.pump();
    expect(find.text('你叫什么名字？'), findsNothing); // 第 2 段第 1 镜是 Hi!
    expect(find.text('嗨！'), findsOneWidget);
    await tester.tap(find.text('跳过全部'));
    await tester.pump();
    expect(find.text('故事看完了'), findsOneWidget);
    expect(find.text('重看第 1 段'), findsOneWidget);
  });
}
