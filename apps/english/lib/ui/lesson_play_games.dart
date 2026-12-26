import 'package:material_ui/material_ui.dart';

import 'crossword_page.dart';
import 'dialogue_play_page.dart';
import 'english_settlement.dart';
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
import 'textbook_activity_page.dart';
import 'triple_clear_page.dart';
import 'word_drag_page.dart';

/// 课内可玩的游戏：编号 → （按钮文字，页面构造）。新增课只改 lesson_play.json。
class LessonPlayGame {
  const LessonPlayGame(this.title, this.build);
  final String title;
  final Widget Function(String assetPath, int lesson) build;
}

final Map<String, LessonPlayGame> lessonPlayGames = {
  'word_drag': LessonPlayGame(
    '词卡拖拼',
    (p, n) => WordDragPage(assetPath: p, lesson: n),
  ),
  'match_clear': LessonPlayGame(
    '消除配对',
    (p, n) => MatchClearPage(assetPath: p, lesson: n),
  ),
  'fragment_word': LessonPlayGame(
    '碎片拼词',
    (p, n) => FragmentWordPage(assetPath: p, lesson: n),
  ),
  'crossword': LessonPlayGame(
    '交叉填字',
    (p, n) => CrosswordPage(assetPath: p, lesson: n),
  ),
  'sort_basket': LessonPlayGame('分拣篮', (p, n) => GuessSortPage(assetPath: p)),
  'sentence_blocks': LessonPlayGame(
    '句子积木',
    (p, n) => SentenceBlocksPage(assetPath: p),
  ),
  'sentence_tap': LessonPlayGame(
    '点词成句',
    (p, n) => SentenceTapPage(assetPath: p, lesson: n),
  ),
  'listen_place': LessonPlayGame(
    '听音摆放',
    (p, n) => ListenPlacePage(assetPath: p),
  ),
  'shop_stall': LessonPlayGame('摆摊找零', (p, n) => ShopStallPage(assetPath: p)),
  'dialogue_play': LessonPlayGame(
    '对话摆演',
    (p, n) => DialoguePlayPage(assetPath: p, lesson: n),
  ),
  'ruin_puzzle': LessonPlayGame('拼修复', (p, n) => RuinPuzzlePage(assetPath: p)),
  'exam_hall': LessonPlayGame('考场切磋', (p, n) => ExamHallPage(assetPath: p)),
  'triple_clear': LessonPlayGame(
    '三合一消除',
    (p, n) => TripleClearPage(assetPath: p, lesson: n),
  ),
  'sort_box': LessonPlayGame('听词收盒', (p, n) => SortBoxPage(assetPath: p)),
  'fish_food': LessonPlayGame('捞食材', (p, n) => FishFoodPage(assetPath: p)),
  'spell_spot': LessonPlayGame('找拼写错', (p, n) => SpellSpotPage(assetPath: p)),
  // 课本小活动（EN-T-511）：不要求掌握，不考拼写。
  'listen_do': LessonPlayGame(
    '听做小活动',
    (p, n) => TextbookActivityPage(assetPath: p, activity: 'listen_do'),
  ),
  'count_parts': LessonPlayGame(
    '数一数',
    (p, n) => TextbookActivityPage(assetPath: p, activity: 'count_parts'),
  ),
  'odd_even': LessonPlayGame(
    '单数与双数',
    (p, n) => TextbookActivityPage(assetPath: p, activity: 'odd_even'),
  ),
};

/// 可当课内练步骤的玩法：结算页出现时回传（首次答对数，总数），由课页回写步骤星级。
final Map<
  String,
  Widget Function(String assetPath, int lesson, void Function(int, int))
>
lessonStepGameBuilders = {
  'word_drag': (p, n, f) => WordDragPage(assetPath: p, lesson: n, onResult: f),
  'sentence_tap': (p, n, f) =>
      SentenceTapPage(assetPath: p, lesson: n, onResult: f),
  'dialogue_play': (p, n, f) =>
      DialoguePlayPage(assetPath: p, lesson: n, onResult: f),
  'match_clear': (p, n, f) =>
      MatchClearPage(assetPath: p, lesson: n, onResult: f),
};

/// 练一练（EN-T-494）：把课内练的玩法嵌套播放，每局结束只回传成绩，由练一练统一结算。
final Map<
  String,
  Widget Function(String assetPath, int lesson, void Function(GameOutcome))
>
lessonEmbeddedBuilders = {
  'word_drag': (p, n, f) =>
      WordDragPage(assetPath: p, lesson: n, onFinished: f),
  'sentence_tap': (p, n, f) =>
      SentenceTapPage(assetPath: p, lesson: n, onFinished: f),
  'dialogue_play': (p, n, f) =>
      DialoguePlayPage(assetPath: p, lesson: n, onFinished: f),
  'match_clear': (p, n, f) =>
      MatchClearPage(assetPath: p, lesson: n, onFinished: f),
};
