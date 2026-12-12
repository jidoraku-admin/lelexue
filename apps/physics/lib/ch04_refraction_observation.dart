// 第四章「光的折射」观测关（PH-405）：先预测偏折方向，再拖拽拼光路。
// 框架（DragBuild）不判断物理含义；偏折方向由折射率数据推出，判定函数在此。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

class RefractionPrediction {
  const RefractionPrediction(this.q, this.from, this.to, this.options);

  final String q;
  final String from;
  final String to;
  final List<String> options;
}

class RefractionPart {
  const RefractionPart(this.id, this.kind, this.label, this.bend, this.hint);

  final String id;
  final String kind;
  final String label;
  final String? bend;
  final String? hint;
}

class RefractionSlot {
  const RefractionSlot(this.id, this.label, this.x, this.y);

  final String id;
  final String label;
  final double x;
  final double y;
}

class RefractionBuild {
  const RefractionBuild(
    this.id,
    this.story,
    this.from,
    this.to,
    this.slots,
    this.parts,
  );

  final String id;
  final String story;
  final String from;
  final String to;
  final List<RefractionSlot> slots;
  final List<RefractionPart> parts;
}

class RefractionData {
  const RefractionData(this.indices, this.predictions, this.builds);

  final Map<String, double> indices;
  final List<RefractionPrediction> predictions;
  final List<RefractionBuild> builds;

  /// 偏折方向由折射率推出：进入折射率更大的介质向法线偏折，反之远离。
  String bendFor(String from, String to) {
    final a = indices[from]!;
    final b = indices[to]!;
    if (a == b) return 'straight';
    return b > a ? 'toward' : 'away';
  }

  String bendOption(String bend) => switch (bend) {
    'toward' => '向法线偏折',
    'away' => '远离法线偏折',
    _ => '不偏折',
  };

  bool isPredictionCorrect(RefractionPrediction p, int choice) =>
      p.options[choice] == bendOption(bendFor(p.from, p.to));
}

RefractionData parseRefractionData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  return RefractionData(
    {
      for (final e in (j['indices'] as Map).entries)
        e.key as String: (e.value as num).toDouble(),
    },
    [
      for (final p in j['predictions'] as List)
        RefractionPrediction(
          (p as Map)['q'] as String,
          p['from'] as String,
          p['to'] as String,
          [for (final o in p['options'] as List) o as String],
        ),
    ],
    [
      for (final b in j['builds'] as List)
        RefractionBuild(
          (b as Map)['id'] as String,
          b['story'] as String,
          b['from'] as String,
          b['to'] as String,
          [
            for (final s in b['slots'] as List)
              RefractionSlot(
                (s as Map)['id'] as String,
                s['label'] as String,
                (s['x'] as num).toDouble(),
                (s['y'] as num).toDouble(),
              ),
          ],
          [
            for (final p in b['parts'] as List)
              RefractionPart(
                (p as Map)['id'] as String,
                p['kind'] as String,
                p['label'] as String,
                p['bend'] as String?,
                p['hint'] as String?,
              ),
          ],
        ),
    ],
  );
}

/// 把一道拖拽题适配为 DragBuildConfig；judge 由物理提供。
/// 槽位 id 同时作为部件 kind，保证部件只能放进同类槽位。
DragBuildConfig buildRefractionConfig(
  RefractionData data,
  RefractionBuild b, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
  int shuffleSeed = 7,
}) {
  final expected = data.bendFor(b.from, b.to);
  final byId = {for (final p in b.parts) p.id: p};
  JudgeResult judge(Placements pl) {
    final per = <String, bool>{};
    for (final s in b.slots) {
      final part = byId[pl[s.id]];
      per[s.id] =
          part != null &&
          part.kind == s.id &&
          (s.id != 'refracted' || part.bend == expected);
    }
    return JudgeResult(correct: per.values.every((v) => v), perSlot: per);
  }

  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: b.id,
    layout: BuildLayout.free,
    slots: [
      for (final s in b.slots)
        DragSlot(id: s.id, acceptsKind: {s.id}, x: s.x, y: s.y, w: 110, h: 56),
    ],
    parts: [
      for (final p in b.parts)
        DragPart(id: p.id, kind: p.kind, label: p.label, hint: p.hint),
    ],
    judge: judge,
    shuffleSeed: shuffleSeed,
  );
}

/// 2★：预测全对得 1★，所有拖拽题都完成再得 1★。
int refractionStars(int predictionsCorrect, int predictionsTotal, int built, int buildTotal) =>
    (predictionsCorrect == predictionsTotal ? 1 : 0) +
    (built == buildTotal ? 1 : 0);
