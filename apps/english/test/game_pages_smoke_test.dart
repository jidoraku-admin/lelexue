import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/cover_word_page.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';
import 'package:lelexue_english/ui/frog_pond_game_page.dart';
import 'package:lelexue_english/ui/guess_game_page.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:lelexue_english/ui/match_game_page.dart';
import 'package:lelexue_english/ui/recognize_game_page.dart';
import 'package:lelexue_english/ui/sentence_blocks_page.dart';
import 'package:lelexue_english/ui/shop_stall_page.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:lelexue_english/ui/word_uno_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：每个重做游戏页冒烟——390、1280 宽都能打开，不抛异常，
/// 屏上有文字或可操作控件（不得整屏空白）。
const _unit = 'assets/data/pep/unit1.json';

final Map<String, Widget Function()> _games = {
  '翻卡配对': () => const MatchGamePage(assetPath: _unit),
  '词卡拖拼': () => const WordDragPage(assetPath: _unit),
  '句子积木': () => const SentenceBlocksPage(assetPath: _unit),
  '听音摆放': () => const ListenPlacePage(assetPath: _unit),
  '摆摊找零': () => const ShopStallPage(assetPath: _unit),
  '对话摆演': () => const DialoguePlayPage(assetPath: _unit),
  '青蛙吃虫': () => const FrogPondGamePage(assetPath: _unit),
  '看图选词': () => const RecognizeGamePage(assetPath: _unit),
  '遮词自测': () => const CoverWordPage(assetPath: _unit),
  '20 个问题': () => const GuessGamePage(assetPath: _unit),
  '单词 UNO': () => const WordUnoPage(assetPath: _unit),
};

void main() {
  // 用例之间清掉资源缓存：上一个用例里创建的加载 Future 不能带进下一个用例。
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    for (final e in _games.entries) {
      testWidgets('${e.key}：${width.toInt()} 宽能打开且不空白', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(home: e.value()));
        // 资源异步加载：最多等 5 秒，直到出现内容。
        for (var i = 0; i < 25; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byType(Text).evaluate().length > 1) break;
        }
        expect(tester.takeException(), isNull, reason: e.key);
        final texts = find.byType(Text).evaluate().length;
        final actions = find
            .byWidgetPredicate(
              (w) =>
                  w is ButtonStyleButton ||
                  w is InkWell ||
                  w is GestureDetector ||
                  w is Draggable,
            )
            .evaluate()
            .length;
        expect(texts + actions, greaterThan(0), reason: '${e.key} 整屏空白');
      });
    }
  }
}
