import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:material_ui/material_ui.dart';

StoryChapter ch1() => StoryChapter.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-story-ch1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('配音标记取自章数据：voiceStale 缺省 false；未通过核对的句号进 voicePending', () {
    final j = jsonDecode(
      File('$testVolumeDir/chinese-story-ch5.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final c = StoryChapter.fromJson(j);
    expect(c.voiceStale, isFalse);
    expect(c.voicePending, isEmpty); // 12-30 三句重配核对通过后已清空
    expect(
      StoryChapter.fromJson(Map.of(j)..['voicePending'] = [4]).voicePending,
      {4},
    );
    expect(
      StoryChapter.fromJson(Map.of(j)..['voiceStale'] = true).voiceStale,
      isTrue,
    );
    for (var ch = 1; ch <= 10; ch++) {
      final d = StoryChapter.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-story-ch$ch.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      for (var i = 1; i <= d.lines.length; i++) {
        if (d.voicePending.contains(i)) continue;
        expect(
          File(
            '$testVolumeDir/voice/ch$ch/ch$ch-${i.toString().padLeft(2, '0')}.mp3',
          ).existsSync(),
          isTrue,
          reason: 'ch$ch-$i',
        );
      }
    }
  });

  test('assets 剧情与 docs/data 同源', () {
    expect(
      File('$testVolumeDir/chinese-story-ch1.json').readAsStringSync(),
      File('../../docs/data/chinese-story-ch1.json').readAsStringSync(),
    );
  });

  test('第 2 章 assets 与 docs/data 同源', () {
    expect(
      File('$testVolumeDir/chinese-story-ch2.json').readAsStringSync(),
      File('../../docs/data/chinese-story-ch2.json').readAsStringSync(),
    );
  });

  testWidgets('第 2 章逐句读完', (tester) async {
    final c = StoryChapter.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-story-ch2.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    expect(c.chapter, 2);
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPage(chapter: c, playerName: '乐乐'),
      ),
    );
    for (var i = 1; i < c.lines.length; i++) {
      await tester.tap(find.byKey(const ValueKey('story-next')));
      await tester.pump();
    }
    expect(find.text('完成'), findsOneWidget);
    expect(find.textContaining('{玩家}'), findsNothing);
  });

  test('第 3 章 assets 与 docs/data 同源', () {
    expect(
      File('$testVolumeDir/chinese-story-ch3.json').readAsStringSync(),
      File('../../docs/data/chinese-story-ch3.json').readAsStringSync(),
    );
  });

  testWidgets('第 3 章逐句读完', (tester) async {
    final c = StoryChapter.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-story-ch3.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    expect(c.chapter, 3);
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPage(chapter: c, playerName: '乐乐'),
      ),
    );
    for (var i = 1; i < c.lines.length; i++) {
      await tester.tap(find.byKey(const ValueKey('story-next')));
      await tester.pump();
    }
    expect(find.text('完成'), findsOneWidget);
    expect(find.textContaining('{玩家}'), findsNothing);
  });

  test('资源键按章号生成', () {
    expect(storyAssetKeys(2), [
      'packages/lelexue_chinese/$testVolumeDir/chinese-story-ch2.json',
      '$testVolumeDir/chinese-story-ch2.json',
    ]);
  });

  testWidgets('逐句推进，{玩家} 被替换，读完触发完成', (tester) async {
    final c = ch1();
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPage(
          chapter: c,
          playerName: '乐乐',
          onFinished: () => done = true,
        ),
      ),
    );
    expect(find.text('第 1 / ${c.lines.length} 题'), findsOneWidget);
    for (var i = 1; i < c.lines.length; i++) {
      await tester.tap(find.byKey(const ValueKey('story-next')));
      await tester.pump();
    }
    expect(find.text('完成'), findsOneWidget);
    expect(find.textContaining('{玩家}'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('story-next')));
    await tester.pump();
    expect(done, isTrue);
  });
}
