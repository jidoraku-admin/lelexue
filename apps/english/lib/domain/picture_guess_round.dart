import 'dart:math';

/// 20 个问题（EN-T-618 重做）：系统在一排图片卡里藏了一张，
/// 玩家用「是/否」问题（最多 [maxQuestions] 个）排除卡片，再点图猜；
/// 猜错的卡片会被排除，猜错 [maxWrong] 次这一局结束。
class GuessClue {
  const GuessClue(this.text, this.yes);

  final String text;

  /// 答案为「是」的卡片（英文词）。
  final Set<String> yes;
}

/// 解析 guess_clues.json 某个单元；结构不合格返回空。
({List<String> cards, List<GuessClue> questions}) guessCluesFromJson(
  Map<String, dynamic> json,
  String unitKey,
) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  final cards = [for (final c in (u?['cards'] as List? ?? const [])) '$c'];
  final qs = <GuessClue>[];
  for (final q in (u?['questions'] as List? ?? const [])) {
    if (q is! Map || q['text'] is! String || q['yes'] is! List) continue;
    qs.add(
      GuessClue(q['text'] as String, {for (final w in q['yes'] as List) '$w'}),
    );
  }
  return (cards: cards, questions: qs);
}

class PictureGuessRound {
  PictureGuessRound({
    required this.cards,
    required this.questions,
    int seed = 0,
    int? secretIndex,
    this.maxQuestions = 4,
    this.maxWrong = 2,
  }) : secret =
           cards[(secretIndex ?? Random(seed).nextInt(cards.length)) %
               cards.length] {
    _alive = {...cards};
  }

  final List<String> cards;
  final List<GuessClue> questions;
  final int maxQuestions;
  final int maxWrong;
  final String secret;
  late Set<String> _alive;
  final Set<int> _asked = {};
  int asked = 0;
  int wrong = 0;
  bool won = false;

  Set<String> get alive => Set.unmodifiable(_alive);
  bool isAlive(String w) => _alive.contains(w);
  bool wasAsked(int i) => _asked.contains(i);
  bool get over => won || wrong >= maxWrong;
  bool get canAsk => !over && asked < maxQuestions;

  /// 问第 [i] 个问题，返回答案；答案会排除不符合的卡片。
  bool? ask(int i) {
    if (!canAsk || _asked.contains(i) || i < 0 || i >= questions.length) {
      return null;
    }
    _asked.add(i);
    asked++;
    final answer = questions[i].yes.contains(secret);
    _alive = {
      for (final c in _alive)
        if (questions[i].yes.contains(c) == answer) c,
    };
    return answer;
  }

  /// 提示：还没问过、能把剩下的卡片分得最均匀的问题；没有就返回 null。
  int? hint() {
    int? best;
    var bestGap = 1 << 30;
    for (var i = 0; i < questions.length; i++) {
      if (_asked.contains(i)) continue;
      final yes = _alive.where(questions[i].yes.contains).length;
      if (yes == 0 || yes == _alive.length) continue;
      final gap = (_alive.length - 2 * yes).abs();
      if (gap < bestGap) {
        bestGap = gap;
        best = i;
      }
    }
    return best;
  }

  /// 点图猜。猜中返回 true；猜错的卡片被排除。
  bool guess(String word) {
    if (over || !_alive.contains(word)) return false;
    if (word == secret) {
      won = true;
      return true;
    }
    wrong++;
    _alive = {..._alive}..remove(word);
    return false;
  }
}
