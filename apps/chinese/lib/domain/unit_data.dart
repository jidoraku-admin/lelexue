// 语文第 1 单元首切片：学科适配层。
//
// 把 docs/data/chinese-unit<n>.json 的内容映射为共通玩法框架（game kit）的配置。
// 框架不认识学科：这里只负责题目来源、字与题的映射、以及学科规则。
// 计分与记录由调用方通过 onAnswer 回调处理。

import 'package:shared/game_kit/game_kit.dart';

import 'reading_session.dart';

/// 某课的找字组。
class FallingGroup {
  const FallingGroup(this.question, this.targets, this.distractors);
  final String question;
  final List<({String id, String char, String radical})> targets;
  final List<({String id, String char, String radical})> distractors;
}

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
    required this.unit,
    this.lessons = const {},
    this.fallingGroups = const {},
    this.cardPinyin = const {},
  });

  /// 题目 id → 课次（取自各题的 `lesson` 字段，CH-63-c 按课筛选用）。无 `lesson` 的题不在表中。
  final Map<String, int> lessons;

  /// 偏旁卡的拼音（id → 带调拼音）。有拼音的卡出字音辨认题，没有的（教材讲偏旁处）仍出偏旁题（CH-94）。
  final Map<String, String> cardPinyin;

  bool _in(String id, int lesson) => lessons[id] == lesson;

  /// 本单元出现过题目的课次（升序）。
  List<int> get lessonNos => (lessons.values.toSet().toList()..sort());

  /// 取某一课的题（字音配对、句中选词、选词迁移、找字）；其余字段原样保留。
  /// 偏旁选字另见 [buildRadicalPickConfig] 的 `lesson` 参数；阅读为单元级，不按课筛。
  /// 找字：目标取该课第一个偏旁的字；干扰项为本单元其他偏旁的字（原干扰项加上其他偏旁的目标字）。
  ChineseUnitData forLesson(int lesson) {
    final group = fallingGroups[lesson];
    if (group != null) {
      return ChineseUnitData(
        unit: unit,
        lessons: lessons,
        cardPinyin: cardPinyin,
        matchPairs: matchPairs.where((p) => _in(p.id, lesson)).toList(),
        cardStart: cardStart,
        cardHand: cardHand,
        fallingTargets: group.targets,
        fallingDistractors: group.distractors,
        fallingQuestion: group.question,
        reading: reading,
        sentenceFills: sentenceFills.where((q) => _in(q.id, lesson)).toList(),
        transferFills: transferFills.where((q) => _in(q.id, lesson)).toList(),
      );
    }
    final mine = fallingTargets.where((t) => _in(t.id, lesson)).toList();
    final radical = mine.isEmpty ? null : mine.first.radical;
    final targets = radical == null
        ? <({String id, String char, String radical})>[]
        : mine.where((t) => t.radical == radical).toList();
    final distractors = radical == null
        ? <({String id, String char, String radical})>[]
        : [
            ...fallingDistractors.where((d) => d.radical != radical),
            ...fallingTargets.where((t) => t.radical != radical),
          ];
    return ChineseUnitData(
      unit: unit,
      lessons: lessons,
      cardPinyin: cardPinyin,
      matchPairs: matchPairs.where((p) => _in(p.id, lesson)).toList(),
      cardStart: cardStart,
      cardHand: cardHand,
      fallingTargets: targets,
      fallingDistractors: distractors,
      fallingQuestion: radical == null ? fallingQuestion : '选出偏旁为「$radical」的字',
      reading: reading,
      sentenceFills: sentenceFills.where((q) => _in(q.id, lesson)).toList(),
      transferFills: transferFills.where((q) => _in(q.id, lesson)).toList(),
    );
  }

  /// 某一课的偏旁卡片（起始卡 + 手牌中属于该课的）。
  List<({String id, String char, String radical})> cardsOfLesson(int lesson) =>
      [cardStart, ...cardHand].where((c) => _in(c.id, lesson)).toList();

  /// 单元编号，取自 JSON 的 unit 字段（缺失时按 1）。入口据此显示单元名，不写死。
  final int unit;

  final List<({String id, String char, String pinyin})> matchPairs;
  final ({String id, String char, String radical}) cardStart;
  final List<({String id, String char, String radical})> cardHand;
  final List<({String id, String char, String radical})> fallingTargets;
  final List<({String id, String char, String radical})> fallingDistractors;
  final String fallingQuestion;

  /// 按课找字组（stepC_falling.lessonGroups）：单元偏旁在该课无生字时，
  /// 用该课生字自己的偏旁组成一组。键为课次。
  final Map<int, FallingGroup> fallingGroups;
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
    if (unitNo is! int || unitNo < 1) {
      // 单元号由数据声明，缺省不再按第 1 单元（CH-69-c）。
      throw const FormatException('unit 必须是正整数');
    }

    final lessons = <String, int>{};
    void collect(Object? items) {
      if (items is! List) return;
      for (final m in items) {
        if (m is Map && m['id'] is String && m['lesson'] is int) {
          lessons[m['id'] as String] = m['lesson'] as int;
        }
      }
    }

    collect(match['pairs']);
    collect([card['start']]);
    collect(card['hand']);
    collect(falling['targets']);
    collect(falling['distractors']);
    final groups = <int, FallingGroup>{};
    for (final g in (falling['lessonGroups'] as List?) ?? const []) {
      final gm = g as Map<String, dynamic>;
      final no = gm['lesson'];
      if (no is! int) throw const FormatException('lessonGroups.lesson 必须是整数');
      final ts = list(gm['targets'], 'targets').map(rad).toList();
      final ds = list(gm['distractors'], 'distractors').map(rad).toList();
      groups[no] = FallingGroup(str(gm, 'question'), ts, ds);
      collect(gm['targets']);
      collect(gm['distractors']);
    }
    collect((json['stepSentenceFill'] as Map?)?['questions']);
    collect((json['stepTransfer'] as Map?)?['questions']);

    final cardPinyin = <String, String>{};
    for (final m in [
      card['start'] as Map<String, dynamic>,
      ...list(card['hand'], 'hand'),
    ]) {
      final py = m['pinyin'];
      if (py is String && py.isNotEmpty) cardPinyin[m['id'] as String] = py;
    }

    return ChineseUnitData(
      lessons: lessons,
      cardPinyin: cardPinyin,
      unit: unitNo,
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
      fallingGroups: groups,
      reading: ReadingData.fromJson(reading, unit: unitNo),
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
