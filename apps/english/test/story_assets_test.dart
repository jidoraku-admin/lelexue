import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/story_repository.dart';
import 'package:lelexue_english/domain/story_hook.dart';
import 'package:lelexue_english/ui/story_player_page.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  final segs = StoryRepository.parse(
    File(StoryRepository.u1Path).readAsStringSync(),
  );
  final shots = [for (final s in segs) ...s.cues];

  test('故事数据：5 段 29 镜，总时长 4–5 分钟', () {
    expect(segs.length, 5);
    expect(shots.length, 29);
    final total = segs.fold(Duration.zero, (a, s) => a + s.total);
    expect(total.inSeconds, inInclusiveRange(240, 300));
  });

  test('每镜都有镜头图；已入库的配音文件非空', () {
    for (final c in shots) {
      expect(
        File(StoryRepository.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
      final v = StoryRepository.voiceName(c.shot);
      // 有配音的镜头文件必须在（点「看故事」不发 404）；没有配音的返回 null，只出字幕。
      if (v != null) {
        final f = File('assets/$v');
        expect(f.existsSync(), isTrue, reason: '${c.shot} 登记了配音但文件不在');
        expect(f.lengthSync(), greaterThan(0), reason: c.shot);
      }
    }
    // 12 条配音（见 assets/voice/u1/SOURCES.md）；第 4 段与 5-3 待新配音（EN-T-271）。
    final voiced = shots
        .where((c) => StoryRepository.voiceName(c.shot) != null)
        .length;
    expect(voiced, 12);
    // 目录里的配音都已登记，不会漏掉。
    final onDisk = {
      for (final f in Directory('assets/voice/u1').listSync().whereType<File>())
        if (f.path.endsWith('.mp3')) f.uri.pathSegments.last.split('.').first,
    };
    expect(StoryRepository.u1VoicedShots, onDisk);
  });

  test('玩家名替换：2-5 的 ___ 换成玩家名', () {
    final c = shots.firstWhere((c) => c.shot == '2-5').withPlayerName('Amy');
    expect(c.en, "I'm Amy.");
    expect(c.zh, '我是Amy。');
  });

  test('没有玩家名时不露出 {name} 占位（EN-T-580）', () {
    const cue = SubtitleCue(
      shot: 'x',
      duration: Duration(seconds: 1),
      en: 'Can you help me, {name}?',
      zh: '{name}，你能帮帮我吗？',
    );
    final c = cue.withPlayerName('');
    expect(c.en, 'Can you help me, friend?');
    expect(c.zh, '小朋友，你能帮帮我吗？');
    expect(c.en + c.zh, isNot(contains('{name}')));
  });

  test('PEP 主题：故事不再含精通版的一天问候，含 Nice to meet you', () {
    final all = shots.map((c) => c.en).join(' ');
    expect(all, isNot(contains('Good morning')));
    expect(all, isNot(contains('Good night')));
    expect(all, contains('Nice to meet you'));
    expect(segs[3].title, '交个朋友');
  });

  testWidgets('播放器：显示字幕，可跳过本段、跳过全部并重看', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPlayerPage(segments: segs, playerName: 'Amy'),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('story-subtitle')));
    await tester.pump();
    expect(find.text('门好像在等什么。'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-segment')));
    await tester.pump();
    expect(find.text('阿圆的名牌'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.byKey(const Key('story-replay-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-replay-0')));
    await tester.pump();
    expect(find.text('镇口的门'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('断点：跳过本段到断点段末停下，提示去练习，不计分', (tester) async {
    SpeechPlayer.enabled = false;
    final hs = StoryHookState(StoryHook.unit1);
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPlayerPage(segments: segs, hookState: hs),
      ),
    );
    await tester.pump();
    for (var i = 0; i <= StoryHook.unit1.breakSegment; i++) {
      await tester.tap(find.byKey(const Key('story-skip-segment')));
      await tester.pump();
    }
    expect(hs.blocksStory, isTrue);
    expect(find.byKey(const Key('story-break')), findsOneWidget);
    expect(find.textContaining('这下只能靠你了'), findsOneWidget);
    expect(hs.score, 0);
    await tester.pumpWidget(const SizedBox());
  });
}
