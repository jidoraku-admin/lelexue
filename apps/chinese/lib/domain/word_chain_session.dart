// CH-07-b：词语接龙的题目解析与一局会话（语文-22）。
//
// 题目来自 CH-11-b3 的契约 v1 数据（itemType chinese.word_chain）；
// 一局由框架 CardPlayEngine 判定，本文件只做数据解析与「本题是否结束」的学科判断。

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'textbook_point_adapter.dart' show shuffledById;
import 'word_chain_rule.dart';

/// 一道接龙题：起始词语与手牌（含接不上的干扰词）。
class WordChainRound {
  const WordChainRound({
    required this.id,
    required this.start,
    required this.hand,
    this.hint = '',
    this.explanation = '',
    this.lesson,
  });

  /// 所属课次（params.lesson，缺失为 null）。
  final int? lesson;

  final String id;
  final WordCard start;
  final List<WordCard> hand;
  final String hint;

  /// 题目解析（explanation.text，缺失为空），结算页点词时展示。
  final String explanation;

  /// 手牌中应当接上的牌数（与起始牌接龙字相同）。
  int get linkCount => hand.where((c) => c.key == start.key).length;
}

String _explanationText(Object? e) =>
    e is Map<String, dynamic> && e['text'] is String ? e['text'] as String : '';

/// 解析契约 v1 的接龙题文件。字段缺失或不合规时抛出 FormatException。
List<WordChainRound> parseWordChainRounds(Map<String, dynamic> json) {
  final items = json['items'];
  if (items is! List || items.isEmpty) {
    throw const FormatException('items 必须是非空列表');
  }
  return items.map((e) {
    final m = e as Map<String, dynamic>;
    final id = m['id'];
    final options = m['options'];
    final params = m['params'];
    final chain = params is Map<String, dynamic> ? params['chain'] : null;
    if (id is! String || options is! List || chain is! Map<String, dynamic>) {
      throw const FormatException('接龙题缺少 id、options 或 params.chain');
    }
    final keys = chain['keys'];
    final startWord = chain['startWord'];
    final startKey = chain['startKey'];
    if (keys is! List ||
        keys.length != options.length ||
        startWord is! String ||
        startKey is! String) {
      throw FormatException('接龙题 $id 的 chain 不合法');
    }
    // CH-124：按「单元号＋题 id」固定种子洗牌，key 与词随牌一起走，保持一一对应。
    final unit = m['unit'];
    final unitNo = unit is String
        ? (int.tryParse(unit.replaceAll(RegExp(r'\D'), '')) ?? 0)
        : 0;
    final shuffled = shuffledById('u$unitNo:$id', [
      for (var i = 0; i < options.length; i++)
        GameItem(
          id: '$i',
          prompt: (options[i] as Map<String, dynamic>)['text'] as String,
        ),
    ]);
    final hand = <WordCard>[
      for (final o in shuffled)
        WordCard(
          id: '$id-${o.id}',
          word: o.prompt,
          key: keys[int.parse(o.id)] as String,
        ),
    ];
    final hint = params['hint'];
    final round = WordChainRound(
      id: id,
      start: WordCard(id: '$id-start', word: startWord, key: startKey),
      hand: hand,
      hint: hint is String ? hint : '',
      explanation: _explanationText(m['explanation']),
      lesson: params['lesson'] is int ? params['lesson'] as int : null,
    );
    // 出题合规检查（无解、重复、非法词语都会抛出 ArgumentError）。
    buildWordChainConfig(
      start: round.start,
      hand: round.hand,
      onAnswer: (_) {},
    );
    return round;
  }).toList();
}

/// 一局接龙：框架出牌引擎 + 学科结束判断（没有可接的牌即结束）。
class WordChainSession {
  WordChainSession(this.round, AnswerReporter onAnswer) {
    _engine.start(
      buildWordChainConfig(
        start: round.start,
        hand: round.hand,
        onAnswer: onAnswer,
      ),
    );
  }

  final WordChainRound round;
  final CardPlayEngine _engine = CardPlayEngine();
  int _mistakes = 0;

  List<GameCard> get hand => _engine.hand;
  GameCard get top => _engine.topCard;
  int get mistakes => _mistakes;

  /// 本题结束：所有能接上的牌都已接完（剩下的都是干扰词）。
  bool get finished => !_engine.hasPlayable;

  /// 出手牌中的第 [index] 张，返回是否接上。已结束时不再响应。
  bool play(int index) {
    if (finished) return false;
    final ok = _engine.play(index);
    if (!ok) _mistakes++;
    return ok;
  }
}
