// 第四章「平面镜成像」观测关纯逻辑（原创）：先预测像的位置，再对照读数；答案由数据推出。
import 'dart:convert';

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
  const MirrorQuestion(this.q, this.options, this.answer);

  final String q;
  final List<String> options;
  final int answer;

  bool isCorrect(int choice) => choice == answer;
}

class MirrorData {
  const MirrorData(this.distances, this.readings, this.questions);

  final List<int> distances;
  final List<MirrorReading> readings;
  final List<MirrorQuestion> questions;

  MirrorReading readingFor(int object) =>
      readings.firstWhere((r) => r.object == object);

  /// 各档读数都满足像距等于物距、大小相同、为虚像。
  bool get allEqual =>
      readings.every((r) => r.equalDistance && r.sameSize && r.virtual);
}

MirrorData parseMirrorData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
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
    [
      for (final q in j['questions'] as List)
        MirrorQuestion((q as Map)['q'] as String, [
          for (final o in q['options'] as List) o as String,
        ], (q['answer'] as num).toInt()),
    ],
  );
}

/// 预测：猜测的像距（厘米）与该档读数一致才算对。
bool isImagePredictionCorrect(int guess, MirrorReading r) => guess == r.image;

/// 调节不同物距达到 2 档才可对照。
bool canCompare(Set<int> triedDistances) => triedDistances.length >= 2;

String mirrorConclusion(bool predictionCorrect, MirrorData d) {
  const fact = '像到镜面的距离等于物到镜面的距离，像与物大小相同，是虚像（光屏上接不到）。';
  if (!d.allEqual) return '读数不一致，请重新观测。';
  return predictionCorrect ? '预测正确。$fact' : '预测与读数不一致。$fact 想一想：像能否用光屏接到？';
}

/// 2★：预测像距正确得 1★，5 道小题正确率 ≥80% 再得 1★。
int mirrorStars(bool predictionCorrect, int correct, int total) =>
    (predictionCorrect ? 1 : 0) +
    (total >= 5 && correct / total >= 0.8 ? 1 : 0);
