// 语文词语接龙：链判定规则（CH-07-a，语文-22；0039 裁-3）。
//
// 接入框架出牌（CardPlayConfig）：框架只比较「属性是否相等」，不新增机制。
// 规则（同字接龙）：每张词语牌带一个「接龙字」，该字必须出现在词语中；
// 接龙字相同的两张牌可以相接。接龙字即框架的 attribute。
// 学科规则（词语是否合法、接龙字是否合规）全部留在本文件。

import 'package:shared/game_kit/game_kit.dart';

/// 一张词语牌。
class WordCard {
  const WordCard({required this.id, required this.word, required this.key});

  final String id;
  final String word;

  /// 接龙字：必须是 [word] 中的一个字。
  final String key;
}

final _han = RegExp(r'^[一-鿿]+$');

/// 校验词语牌：词语为 2~4 个汉字，接龙字为单字且出现在词语中。
/// 不合规时返回原因，合规返回 null。
String? validateWordCard(WordCard c) {
  if (c.id.isEmpty) return '缺少 id';
  final n = c.word.runes.length;
  if (!_han.hasMatch(c.word) || n < 2 || n > 4) {
    return '词语须为 2~4 个汉字：${c.id}';
  }
  if (c.key.runes.length != 1 || !c.word.contains(c.key)) {
    return '接龙字须为词语中的一个字：${c.id}';
  }
  return null;
}

/// 两张牌能否相接：接龙字相同，且不是同一个词语。
bool canLink(WordCard top, WordCard next) =>
    top.key == next.key && top.word != next.word;

/// 手牌中是否存在可以接在 [top] 后的牌。
bool hasLink(WordCard top, Iterable<WordCard> hand) =>
    hand.any((c) => canLink(top, c));

/// 构造框架出牌配置。任一牌不合规、词语重复、或手牌中没有任何一张能接上起始牌时抛出
/// ArgumentError，避免出题即无解。
CardPlayConfig buildWordChainConfig({
  required WordCard start,
  required List<WordCard> hand,
  required AnswerReporter onAnswer,
}) {
  final all = [start, ...hand];
  for (final c in all) {
    final err = validateWordCard(c);
    if (err != null) throw ArgumentError(err);
  }
  if (all.map((c) => c.word).toSet().length != all.length) {
    throw ArgumentError('词语重复');
  }
  if (!hasLink(start, hand)) throw ArgumentError('手牌中没有能接上起始牌的词语');
  GameCard toCard(WordCard c) => GameCard(
    item: GameItem(id: c.id, prompt: c.word),
    attribute: c.key,
  );
  return CardPlayConfig(
    onAnswer: onAnswer,
    startCard: toCard(start),
    hand: hand.map(toCard).toList(),
  );
}
