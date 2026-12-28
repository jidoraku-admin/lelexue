// 第四章「光的反射」观测关纯逻辑（原创）：先预测，再对照量角器读数；答案由数据推出。
import 'dart:convert';

import 'package:lelexue_physics/data/option_shuffle.dart';

enum AngleRelation { less, equal, greater }

/// 观测页文案键（PH-IN-24：文案在数据文件 texts 中，缺键解析即报错）。
const reflectionTextKeys = [
  'obsTitle',
  'obsIntro',
  'relLess',
  'relEqual',
  'relGreater',
  'predictedAsk',
  'degLabel',
  'adjustHint',
  'aimNow',
  'measure',
  'protractor',
  'compare',
  'degCorrect',
  'degWrong',
  'fact',
  'concCorrect',
  'concWrong',
];

class ReflectionReading {
  const ReflectionReading(this.incident, this.reflected);

  final int incident;
  final int reflected;

  /// 关系由两角读数推出，不写死。
  AngleRelation get relation => reflected < incident
      ? AngleRelation.less
      : reflected > incident
      ? AngleRelation.greater
      : AngleRelation.equal;
}

class ReflectionQuestion {
  const ReflectionQuestion(this.q, this.options, this.answer);

  final String q;
  final List<String> options;
  final int answer;

  bool isCorrect(int choice) => choice == answer;
}

class ReflectionData {
  const ReflectionData(
    this.angles,
    this.readings,
    this.questions, [
    this.texts = const {},
  ]);

  final List<int> angles;
  final List<ReflectionReading> readings;
  final List<ReflectionQuestion> questions;

  /// 观测页文案（键见 [reflectionTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  /// 预测选项的文字。
  String relationLabel(AngleRelation r) => text(switch (r) {
    AngleRelation.less => 'relLess',
    AngleRelation.equal => 'relEqual',
    AngleRelation.greater => 'relGreater',
  });

  ReflectionReading readingFor(int incident) =>
      readings.firstWhere((r) => r.incident == incident);

  /// 整组数据的关系；各档不一致时返回 null。
  AngleRelation? get overallRelation {
    final rels = {for (final r in readings) r.relation};
    return rels.length == 1 ? rels.first : null;
  }
}

ReflectionData parseReflectionData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in reflectionTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return ReflectionData(
    [for (final a in j['angles'] as List) (a as num).toInt()],
    [
      for (final r in j['readings'] as List)
        ReflectionReading(
          ((r as Map)['incident'] as num).toInt(),
          (r['reflected'] as num).toInt(),
        ),
    ],
    [for (final q in j['questions'] as List) _reflectionQ(q as Map)],
    texts,
  );
}

bool isRelationCorrect(AngleRelation p, ReflectionData d) =>
    p == d.overallRelation;

/// 具体度数预测：与该档反射角读数一致才算对。
bool isDegreeCorrect(int guess, ReflectionReading r) => guess == r.reflected;

/// 调节不同入射角达到 2 档才可对照。
bool canCompare(Set<int> triedAngles) => triedAngles.length >= 2;

String reflectionConclusion(AngleRelation p, ReflectionData d) => d.text(
  isRelationCorrect(p, d) ? 'concCorrect' : 'concWrong',
  {'fact': d.text('fact')},
);

/// 选项排布（PH-IN-67）：按题干固定种子洗牌。
ReflectionQuestion _reflectionQ(Map q) {
  final sh = shuffleOptions(q['q'] as String, [
    for (final o in q['options'] as List) o as String,
  ], (q['answer'] as num).toInt());
  return ReflectionQuestion(q['q'] as String, sh.options, sh.answer);
}
