// 第四章「光的反射」观测关纯逻辑（原创）：先预测，再对照量角器读数；答案由数据推出。
import 'dart:convert';

enum AngleRelation { less, equal, greater }

extension AngleRelationLabel on AngleRelation {
  String get label => switch (this) {
    AngleRelation.less => '反射角小于入射角',
    AngleRelation.equal => '反射角等于入射角',
    AngleRelation.greater => '反射角大于入射角',
  };
}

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
  const ReflectionData(this.angles, this.readings, this.questions);

  final List<int> angles;
  final List<ReflectionReading> readings;
  final List<ReflectionQuestion> questions;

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
  return ReflectionData(
    [for (final a in j['angles'] as List) (a as num).toInt()],
    [
      for (final r in j['readings'] as List)
        ReflectionReading(
          ((r as Map)['incident'] as num).toInt(),
          (r['reflected'] as num).toInt(),
        ),
    ],
    [
      for (final q in j['questions'] as List)
        ReflectionQuestion(
          (q as Map)['q'] as String,
          [for (final o in q['options'] as List) o as String],
          (q['answer'] as num).toInt(),
        ),
    ],
  );
}

bool isRelationCorrect(AngleRelation p, ReflectionData d) =>
    p == d.overallRelation;

/// 具体度数预测：与该档反射角读数一致才算对。
bool isDegreeCorrect(int guess, ReflectionReading r) => guess == r.reflected;

/// 调节不同入射角达到 2 档才可对照。
bool canCompare(Set<int> triedAngles) => triedAngles.length >= 2;

String reflectionConclusion(AngleRelation p, ReflectionData d) {
  const fact = '反射角等于入射角，入射光线、反射光线和法线在同一平面内。';
  return isRelationCorrect(p, d)
      ? '预测正确。$fact'
      : '预测与读数不一致。$fact 想一想：法线是哪条线？';
}
