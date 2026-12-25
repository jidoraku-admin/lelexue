import 'package:material_ui/material_ui.dart';

import 'crossword_page.dart';
import 'dialogue_play_page.dart';
import 'exam_hall_page.dart';
import 'fish_food_page.dart';
import 'fragment_word_page.dart';
import 'guess_sort_page.dart';
import 'listen_place_page.dart';
import 'match_clear_page.dart';
import 'ruin_puzzle_page.dart';
import 'sentence_blocks_page.dart';
import 'sentence_tap_page.dart';
import 'shop_stall_page.dart';
import 'sort_box_page.dart';
import 'spell_spot_page.dart';
import 'triple_clear_page.dart';
import 'word_drag_page.dart';

/// 课内可玩的游戏：编号 → （按钮文字，页面构造）。新增课只改 lesson_play.json。
class LessonPlayGame {
  const LessonPlayGame(this.title, this.build);
  final String title;
  final Widget Function(String assetPath) build;
}

final Map<String, LessonPlayGame> lessonPlayGames = {
  'word_drag': LessonPlayGame('词卡拖拼', (p) => WordDragPage(assetPath: p)),
  'match_clear': LessonPlayGame('消除配对', (p) => MatchClearPage(assetPath: p)),
  'fragment_word': LessonPlayGame(
    '碎片拼词',
    (p) => FragmentWordPage(assetPath: p),
  ),
  'crossword': LessonPlayGame('交叉填字', (p) => CrosswordPage(assetPath: p)),
  'sort_basket': LessonPlayGame('分拣篮', (p) => GuessSortPage(assetPath: p)),
  'sentence_blocks': LessonPlayGame(
    '句子积木',
    (p) => SentenceBlocksPage(assetPath: p),
  ),
  'sentence_tap': LessonPlayGame('点词成句', (p) => SentenceTapPage(assetPath: p)),
  'listen_place': LessonPlayGame('听音摆放', (p) => ListenPlacePage(assetPath: p)),
  'shop_stall': LessonPlayGame('摆摊找零', (p) => ShopStallPage(assetPath: p)),
  'dialogue_play': LessonPlayGame(
    '对话摆演',
    (p) => DialoguePlayPage(assetPath: p),
  ),
  'ruin_puzzle': LessonPlayGame('拼修复', (p) => RuinPuzzlePage(assetPath: p)),
  'exam_hall': LessonPlayGame('考场切磋', (p) => ExamHallPage(assetPath: p)),
  'triple_clear': LessonPlayGame('三合一消除', (p) => TripleClearPage(assetPath: p)),
  'sort_box': LessonPlayGame('听词收盒', (p) => SortBoxPage(assetPath: p)),
  'fish_food': LessonPlayGame('捞食材', (p) => FishFoodPage(assetPath: p)),
  'spell_spot': LessonPlayGame('找拼写错', (p) => SpellSpotPage(assetPath: p)),
};

/// 可当课内练步骤的玩法：结算页出现时回传（首次答对数，总数），由课页回写步骤星级。
final Map<
  String,
  Widget Function(String assetPath, int lesson, void Function(int, int))
>
lessonStepGameBuilders = {
  'word_drag': (p, n, f) => WordDragPage(assetPath: p, lesson: n, onResult: f),
  'sentence_tap': (p, n, f) => SentenceTapPage(assetPath: p, onResult: f),
  'dialogue_play': (p, n, f) => DialoguePlayPage(assetPath: p, onResult: f),
  'match_clear': (p, n, f) => MatchClearPage(assetPath: p, onResult: f),
};
