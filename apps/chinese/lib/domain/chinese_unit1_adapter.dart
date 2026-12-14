// 语文第 1 单元首切片：学科适配层。
//
// 把 docs/data/chinese-unit1.json 的内容映射为共通玩法框架（game kit）的配置。
// 框架不认识学科：这里只负责题目来源、字与题的映射、以及学科规则。
// 计分与记录由调用方通过 onAnswer 回调处理。

import 'package:shared/game_kit/game_kit.dart';

import 'reading_session.dart';

/// 单元数据（当前为第 1 单元首切片）。解析自 chinese-unit{n}.json。
class ChineseUnitData {
  const ChineseUnitData({
    required this.matchPairs,
    required this.cardStart,
    required this.cardHand,
    required this.fallingTargets,
    required this.fallingDistractors,
    required this.fallingQuestion,
    required this.reading,
    this.sentenceFills = const [],
    this.transferFills = const [],
    this.unit = 1,
    this.lessonOf = const {},
  });

  /// 题目 id → 课次（取自各题的 lesson 字段；按课组织，CH-63-c）。无 lesson 的题不在表中。
  final Map<String, int> lessonOf;

  /// 只保留第 [lesson] 课的题；阅读为单元级，保持不变。
  /// 偏旁选字的干扰项仍需本单元其他课的字，由 [buildRadicalPickQuestions] 的 lesson 参数处理。
  ChineseUnitData forLesson(int lesson) {
    bool inL(String id) => lessonOf[id] == lesson;
    final cards = [cardStart, ...cardHand].where((c) => inL(c.id)).toList();
    return ChineseUnitData(
      unit: unit,
      lessonOf: lessonOf,
      matchPairs: matchPairs.where((p) => inL(p.id)).toList(),
      cardStart: cards.isNotEmpty ? cards.first : cardStart,
      cardHand: cards.length > 1 ? cards.sublist(1) : const [],
      fallingTargets: fallingTargets.where((c) => inL(c.id)).toList(),
      fallingDistractors: fallingDistractors,
      fallingQuestion: fallingQuestion,
      reading: reading,
      sentenceFills: sentenceFills.where((q) => inL(q.id)).toList(),
      transferFills: transferFills.where((q) => inL(q.id)).toList(),
    );
  }

  /// 第 [lesson] 课各步骤的题量（偏旁选字按卡片数）。
  Map<String, int> lessonCounts(int lesson) {
    bool inL(String id) => lessonOf[id] == lesson;
    return {
      'match': matchPairs.where((p) => inL(p.id)).length,
      'radical': [cardStart, ...cardHand].where((c) => inL(c.id)).length,
      'sentence': sentenceFills.where((q) => inL(q.id)).length,
      'falling': fallingTargets.where((c) => inL(c.id)).length,
      'transfer': transferFills.where((q) => inL(q.id)).length,
    };
  }

  /// 单元编号，取自 JSON 的 unit 字段（缺失时按 1）。入口据此显示单元名，不写死。
  final int unit;

  final List<({String id, String char, String pinyin})> matchPairs;
  final ({String id, String char, String radical}) cardStart;
  final List<({String id, String char, String radical})> cardHand;
  final List<({String id, String char, String radical})> fallingTargets;
  final List<({String id, String char, String radical})> fallingDistractors;
  final String fallingQuestion;
  final ReadingData reading;

  /// 句中选词填空（§6B 第 2 步）。数据缺失时为空列表。
  final List<
    ({String id, String sentence, List<String> options, int answerIndex})
  >
  sentenceFills;

  /// 举一反三的变体选词题（§6B 第 3 步）。数据缺失时为空列表。
  final List<
    ({String id, String sentence, List<String> options, int answerIndex})
  >
  transferFills;

  /// 从解析后的 JSON（Map）构造。字段缺失或类型不符时抛出 FormatException。
  factory ChineseUnitData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(Object? v, String name) {
      if (v is! List) throw FormatException('$name 必须是列表');
      return v.cast<Map<String, dynamic>>();
    }

    String str(Map<String, dynamic> m, String key) {
      final v = m[key];
      if (v is! String || v.isEmpty) throw FormatException('缺少字段 $key');
      return v;
    }

    final match = json['stepA_match'] as Map<String, dynamic>;
    final card = json['stepB_cardplay'] as Map<String, dynamic>;
    final falling = json['stepC_falling'] as Map<String, dynamic>;
    final reading = json['stepD_reading'] as Map<String, dynamic>;

    ({String id, String char, String radical}) rad(Map<String, dynamic> m) =>
        (id: str(m, 'id'), char: str(m, 'char'), radical: str(m, 'radical'));

    final unitNo = json['unit'];
    if (unitNo != null && (unitNo is! int || unitNo < 1)) {
      throw const FormatException('unit 必须是正整数');
    }

    final lessonOf = <String, int>{};
    void collect(Object? v) {
      if (v is List) {
        v.forEach(collect);
      } else if (v is Map && v['id'] is String && v['lesson'] is int) {
        lessonOf[v['id'] as String] = v['lesson'] as int;
      }
    }

    collect(match['pairs']);
    collect(card['start']);
    collect(card['hand']);
    collect(falling['targets']);
    collect((json['stepSentenceFill'] as Map?)?['questions']);
    collect((json['stepTransfer'] as Map?)?['questions']);

    return ChineseUnitData(
      lessonOf: lessonOf,
      unit: (unitNo as int?) ?? 1,
      matchPairs: list(match['pairs'], 'pairs')
          .map(
            (m) => (
              id: str(m, 'id'),
              char: str(m, 'char'),
              pinyin: str(m, 'pinyin'),
            ),
          )
          .toList(),
      cardStart: rad(card['start'] as Map<String, dynamic>),
      cardHand: list(card['hand'], 'hand').map(rad).toList(),
      fallingTargets: list(falling['targets'], 'targets').map(rad).toList(),
      fallingDistractors: list(
        falling['distractors'],
        'distractors',
      ).map(rad).toList(),
      fallingQuestion: str(falling, 'question'),
      reading: ReadingData.fromJson(reading),
      sentenceFills: _parseSentenceFills(json['stepSentenceFill']),
      transferFills: _parseSentenceFills(json['stepTransfer']),
    );
  }

  static List<
    ({String id, String sentence, List<String> options, int answerIndex})
  >
  _parseSentenceFills(Object? block) {
    if (block == null) return const [];
    if (block is! Map<String, dynamic>) {
      throw const FormatException('stepSentenceFill 必须是对象');
    }
    final items = block['questions'];
    if (items is! List) throw const FormatException('questions 必须是列表');
    return items.cast<Map<String, dynamic>>().map((m) {
      final id = m['id'];
      final sentence = m['sentence'];
      final options = m['options'];
      final answerIndex = m['answerIndex'];
      if (id is! String || id.isEmpty) throw const FormatException('缺少字段 id');
      if (sentence is! String || !sentence.contains('___')) {
        throw FormatException('句子缺少空缺标记：$id');
      }
      if (options is! List || options.any((o) => o is! String)) {
        throw FormatException('options 必须是字符串列表：$id');
      }
      final words = options.cast<String>();
      if (answerIndex is! int ||
          answerIndex < 0 ||
          answerIndex >= words.length) {
        throw FormatException('answerIndex 越界：$id');
      }
      return (
        id: id,
        sentence: sentence,
        options: words,
        answerIndex: answerIndex,
      );
    }).toList();
  }
}

/// 字与拼音配对（框架：配对）。每对两段文本共用同一个 id。
MatchConfig buildMatchConfig(ChineseUnitData data, AnswerReporter onAnswer) {
  final pairs = data.matchPairs.map((p) {
    return (
      GameItem(id: p.id, prompt: p.char),
      GameItem(id: p.id, prompt: p.pinyin),
    );
  }).toList();
  return MatchConfig(onAnswer: onAnswer, pairs: pairs);
}

/// 词语接龙（框架：出牌）。学科规则：同偏旁的字可以接龙。
CardPlayConfig buildCardPlayConfig(
  ChineseUnitData data,
  AnswerReporter onAnswer,
) {
  GameCard toCard(({String id, String char, String radical}) c) => GameCard(
    item: GameItem(id: c.id, prompt: c.char),
    attribute: c.radical,
  );
  return CardPlayConfig(
    onAnswer: onAnswer,
    startCard: toCard(data.cardStart),
    hand: data.cardHand.map(toCard).toList(),
  );
}

/// 举一反三「找字」（框架：FallingChoiceEngine 判定命中与误选；界面静止排格，不下落，CH-61）。
/// 学科规则：选出偏旁与题干一致的字。
FallingChoiceConfig buildFallingConfig(
  ChineseUnitData data,
  AnswerReporter onAnswer,
) {
  GameItem toItem(({String id, String char, String radical}) c) =>
      GameItem(id: c.id, prompt: c.char, hint: c.radical);
  return FallingChoiceConfig(
    onAnswer: onAnswer,
    targets: data.fallingTargets.map(toItem).toList(),
    distractors: data.fallingDistractors.map(toItem).toList(),
  );
}
