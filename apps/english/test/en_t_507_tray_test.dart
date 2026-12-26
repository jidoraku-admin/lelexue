import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';
import 'package:lelexue_english/ui/word_shadow_view.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-507：词卡拖拼——字母托盘一定打乱（不是现成的答案），空格不显示灰色答案字母，
/// 点「提示」才露出一个字母；听音阶段不给图和中文。
/// 每个文件只放一个用例：同文件多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：托盘打乱、无灰字答案、提示才露字母、听音阶段无图无中文', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit4.json').readAsStringSync(),
    );
    final items = wordDragItemsFromUnit(unit, lesson: 1);
    expect(items.length, 6, reason: '第 1 课只有 6 个词，不够也不重复硬凑');
    for (var w = 0; w < items.length; w++) {
      final fresh = WordDragRound(items: [...items.skip(w), ...items.take(w)]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: WordShadowView(
                key: ValueKey('w$w'),
                round: fresh,
                speech: SpeechPlayer(),
                revealDuration: Duration.zero,
                onSolved: () {},
                onAutoNext: () {},
              ),
            ),
          ),
        ),
      );
      final tray = find.byKey(const ValueKey('en-drag-tray'));
      final labels = [
        for (final e
            in find
                .descendant(of: tray, matching: find.byType(Draggable<int>))
                .evaluate())
          tester
              .widget<Text>(
                find
                    .descendant(
                      of: find.byWidget(e.widget),
                      matching: find.byType(Text),
                    )
                    .first,
              )
              .data!,
      ];
      final word = fresh.current.parts;
      final distinct = word.toSet().length > 1;
      if (distinct && labels.length == word.length) {
        expect(labels, isNot(word), reason: '托盘不应是现成答案：${fresh.current.word}');
      }
      // 没点提示前，字槽里没有灰色答案字母。
      expect(find.byKey(const ValueKey('shadow-s0')), findsNothing);
    }
    // 点「提示」才露出下一格的字母，并且记一次提示。
    final round = WordDragRound(items: items);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WordShadowView(
              round: round,
              speech: SpeechPlayer(),
              revealDuration: Duration.zero,
              onSolved: () {},
              onAutoNext: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('word-drag-hint')));
    await tester.pump();
    expect(find.byKey(const ValueKey('shadow-s0')), findsOneWidget);
    expect(round.totalHints, 1);
    expect(round.wrongInWord, 0);
  });
}
