import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kitm;

import 'game_item.dart';
import 'game_kit_bridge.dart';
import 'word_uno.dart';

/// 单词 UNO 的一局，普通牌的“能不能出”由共通 game kit 的 CardPlayEngine 裁判
/// （WBS 8.8，EN-T-049）。对外接口与 [WordUno] 一致，页面只需换类型。
///
/// kit 的出牌引擎手牌固定、按属性（颜色）匹配，没有万能牌与摸牌。
/// 所以万能牌、摸牌、洗牌由英语层的 [WordUno] 处理；每次判定普通牌时，
/// 用当前手牌与顶牌建一个引擎交给它。同一个词的英文与中文同色，
/// 所以“同色或是一对”在 kit 里就是“属性相同”。
class KitUnoRound {
  KitUnoRound._(this._game);

  factory KitUnoRound.fromItems(
    List<GameItem> items, {
    int pairs = 6,
    int wilds = 2,
    int seed = 0,
    bool opponent = false,
  }) => KitUnoRound._(
    WordUno.fromItems(
      items,
      pairs: pairs,
      wilds: wilds,
      seed: seed,
      opponent: opponent,
    ),
  );

  final WordUno _game;

  /// 英语侧计分与记录，接收 kit 上报的每次出牌结果。
  final EnglishKitScorer scorer = EnglishKitScorer();

  List<UnoCard> get hand => _game.hand;
  List<UnoCard> get drawPile => _game.drawPile;
  UnoCard get top => _game.top;
  int get draws => _game.draws;
  bool get isWon => _game.isWon;
  bool get opponentWon => _game.opponentWon;
  int get opponentCards => _game.opponentHand.length;
  String opponentTurn() => _game.opponentTurn();
  bool get isStuck => _game.isStuck;
  bool get canDraw => _game.canDraw;
  bool draw() => _game.draw();
  int bestColorForHand() => _game.bestColorForHand();

  /// 能否出这张牌（只看，不上报）。
  bool canPlay(UnoCard card) => card.isWild || _kitPlay(card, (_) {}) == true;

  kitm.GameCard _toCard(UnoCard c, int index) => kitm.GameCard(
    item: kitm.GameItem(
      id: '${c.pairId}-${c.isEnglish ? 'en' : 'zh'}-$index',
      prompt: c.text,
    ),
    // 选过色的万能牌（作顶牌）按所选颜色算；手里没选色的万能牌属性为 wild。
    attribute: c.color < 0 ? 'wild' : 'color${c.color}',
  );

  /// 用当前手牌与顶牌建引擎，试出 [card]；不改动牌局。手里没有该牌返回 null。
  bool? _kitPlay(UnoCard card, kitm.AnswerReporter onAnswer) {
    final index = _game.hand.indexOf(card);
    if (index < 0) return null;
    final engine = kit.CardPlayEngine()
      ..start(
        kitm.CardPlayConfig(
          onAnswer: onAnswer,
          hand: [
            for (var i = 0; i < _game.hand.length; i++)
              _toCard(_game.hand[i], i),
          ],
          startCard: _toCard(_game.top, -1),
        ),
      );
    return engine.play(index);
  }

  /// 出牌。万能牌必须指定颜色 [chosenColor]。返回是否成功。
  bool play(UnoCard card, {int? chosenColor}) {
    if (card.isWild) return _game.play(card, chosenColor: chosenColor);
    final ok = _kitPlay(card, scorer.call);
    return ok == true && _game.play(card);
  }
}
