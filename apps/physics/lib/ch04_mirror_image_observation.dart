// 第四章「平面镜成像」观测关纯逻辑（原创）：先预测像的位置，再对照读数；答案由数据推出。
import 'dart:convert';

import 'package:lelexue_physics/data/option_shuffle.dart';

class MirrorReading {
  const MirrorReading(this.object, this.image, this.sameSize, this.virtual);

  final int object;
  final int image;
  final bool sameSize;
  final bool virtual;

  /// 像距与物距相等由读数推出，不写死。
  bool get equalDistance => object == image;
}

class MirrorQuestion {
  const MirrorQuestion(
    this.q,
    this.options,
    this.answer, [
    this.why = '',
    this.whyByOption = const {},
    this.tryDistances = const [],
  ]);

  final String q;

  /// 答错时的讲解（为空只给正确答案）。
  final String why;

  /// 按选项文字给的针对性讲解（PH-IN-176）：学生选了哪一项，就讲那一项错在哪。
  final Map<String, String> whyByOption;

  /// 非空：先在示意图上把蜡烛放到这些距离试一试，看过至少一档才能作答（亲手验证再答）。
  final List<int> tryDistances;

  /// 答错时给的讲解：优先本选项的针对性讲解，没有就用本题通用讲解。
  String explainWrong(int choice) =>
      (whyByOption[options[choice]] ?? '').isNotEmpty
          ? '${whyByOption[options[choice]]} $why'.trim()
          : why;
  final List<String> options;
  final int answer;

  bool isCorrect(int choice) => choice == answer;
}

/// 整关流程页文案键（PH-IN-24：文案在数据文件 texts 中，缺键解析即报错）。
const mirrorTextKeys = [
  'startQuiz',
  'settle',
  'quizTitle',
  'result',
  'correct',
  'wrong',
  'next',
  'toSettle',
  'obsTitle',
  'tryHint',
  'tryChip',
  'tryReading',
  'obsIntro',
  'optionLabel',
  'cmLabel',
  'moveHint',
  'readingTemplate',
  'compare',
  'fact',
  'concInconsistent',
  'concCorrect',
  'concWrong',
];

class MirrorData {
  const MirrorData(
    this.distances,
    this.readings,
    this.questions, [
    this.texts = const {},
  ]);

  final List<int> distances;
  final List<MirrorReading> readings;
  final List<MirrorQuestion> questions;

  /// 整关流程页文案（键见 [mirrorTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  MirrorReading readingFor(int object) =>
      readings.firstWhere((r) => r.object == object);

  /// 各档读数都满足像距等于物距、大小相同、为虚像。
  bool get allEqual =>
      readings.every((r) => r.equalDistance && r.sameSize && r.virtual);
}

MirrorData parseMirrorData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in mirrorTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return MirrorData(
    [for (final a in j['distances'] as List) (a as num).toInt()],
    [
      for (final r in j['readings'] as List)
        MirrorReading(
          ((r as Map)['object'] as num).toInt(),
          (r['image'] as num).toInt(),
          r['sameSize'] as bool,
          r['virtual'] as bool,
        ),
    ],
    [for (final q in j['questions'] as List) _mirrorQ(q as Map)],
    texts,
  );
}

/// 预测：猜测的像距（厘米）与该档读数一致才算对。
bool isImagePredictionCorrect(int guess, MirrorReading r) => guess == r.image;

/// 调节不同物距达到 2 档才可对照。
bool canCompare(Set<int> triedDistances) => triedDistances.length >= 2;

String mirrorConclusion(bool predictionCorrect, MirrorData d) {
  if (!d.allEqual) return d.text('concInconsistent');
  return d.text(predictionCorrect ? 'concCorrect' : 'concWrong', {
    'fact': d.text('fact'),
  });
}

/// 2★：预测像距正确得 1★，5 道小题正确率 ≥80% 再得 1★。
int mirrorStars(bool predictionCorrect, int correct, int total) =>
    (predictionCorrect ? 1 : 0) +
    (total >= 5 && correct / total >= 0.8 ? 1 : 0);

/// 选项排布（PH-IN-67）：按题干固定种子洗牌。
MirrorQuestion _mirrorQ(Map q) {
  final sh = shuffleOptions(q['q'] as String, [
    for (final o in q['options'] as List) o as String,
  ], (q['answer'] as num).toInt());
  return MirrorQuestion(
    q['q'] as String,
    sh.options,
    sh.answer,
    (q['why'] as String?) ?? '',
    {
      for (final e in ((q['whyByOption'] as Map?) ?? const {}).entries)
        e.key as String: e.value as String,
    },
    [for (final x in ((q['tryDistances'] as List?) ?? const [])) (x as num).toInt()],
  );
}
