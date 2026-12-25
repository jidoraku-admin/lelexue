// CH-170：剧情读完后接一局词卡拖拼（不再只是翻页没有结算）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/domain/word_tile_data.dart';
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:lelexue_chinese/ui/word_tile_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

void main() {
  testWidgets('读完最后一句，按钮写「去用一用」，点后进词卡拖拼', (tester) async {
    StoryPage.artPackage = null;
    StoryVoice.enabled = false;
    final ch = StoryChapter.fromJson(
      jsonDecode(
            File('$testVolumeDir/chinese-story-ch1.json').readAsStringSync(),
          )
          as Map<String, dynamic>,
    );
    final items = [
      WordTileItem(
        id: 'a',
        sentence: '风___得很急',
        candidates: ['吹', '喝'],
        answers: ['吹'],
      ),
      WordTileItem(
        id: 'b',
        sentence: '我们___了球',
        candidates: ['踢', '吃'],
        answers: ['踢'],
      ),
    ];
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: StoryPage(
          chapter: ch,
          then: () => WordTilePage(items: items, onAnswer: (_) {}),
        ),
      ),
    );
    for (var i = 0; i < ch.lines.length - 1; i++) {
      await tester.tap(find.byKey(const ValueKey('story-next')));
      await tester.pump();
    }
    expect(find.text('去用一用：词卡拖拼'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('story-next')));
    await tester.pumpAndSettle();
    expect(find.byType(WordTilePage), findsOneWidget);
  });
}
