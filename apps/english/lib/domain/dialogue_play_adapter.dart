import 'dart:math';

import 'dialogue_play_round.dart';
import 'lesson_scope.dart';
import 'option_shuffle.dart';

/// 对话摆演（R5，决定 0082）：从 dialogue_play.json 的 `units[<unitKey>]` 转为场景，
/// 代码里不写死任何课的内容。字段：scenes[].{title, role, steps[].{speaker, line, audio,
/// choices[].{text, correct, result, anim}}}。每步须恰有 1 个正确回应且至少 2 个选项，否则跳过该场景。
List<DialogueScene> dialogueScenesFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 3,
  int? lesson,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final out = <DialogueScene>[];
  final tags = <DialogueScene, int?>{};
  for (final s in (u['scenes'] as List? ?? const [])) {
    final m = s as Map;
    final steps = <DialogueStep>[];
    var valid = true;
    for (final st in (m['steps'] as List? ?? const [])) {
      final sm = st as Map;
      final rawChoices = [
        for (final c in (sm['choices'] as List? ?? const []))
          DialogueChoice(
            text: (c as Map)['text'] as String? ?? '',
            correct: c['correct'] == true,
            result: c['result'] as String? ?? '',
            anim: c['anim'] as String? ?? '',
          ),
      ];
      final line = sm['line'] as String?;
      // EN-T-366：选项按「课|场景|步」固定种子洗牌，正确回应不再总在第 1 项。
      final okIdx = rawChoices.indexWhere((c) => c.correct);
      final sh = shuffleOptions(
        'a$unitKey|${m['title'] ?? ''}|${steps.length}|${sm['line'] ?? ''}',
        [for (final c in rawChoices) c.text],
        okIdx,
        salt: 6,
      );
      final order = sh.options.length == rawChoices.length && okIdx >= 0
          ? [
              for (final t in sh.options)
                rawChoices.firstWhere((c) => c.text == t),
            ]
          : rawChoices;
      final choices = order.length == rawChoices.length ? order : rawChoices;
      if (line == null ||
          choices.length < 2 ||
          choices.where((c) => c.correct).length != 1 ||
          choices.any((c) => c.text.isEmpty)) {
        valid = false;
        break;
      }
      steps.add(
        DialogueStep(
          speaker: sm['speaker'] as String? ?? '',
          line: line,
          choices: choices,
          audioId: sm['audio'] as String? ?? line,
          hintColor: sm['hintColor'] as String? ?? '',
          hintEyes: (sm['hintEyes'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    if (!valid || steps.isEmpty) continue;
    final scene = DialogueScene(
      title: m['title'] as String? ?? '',
      role: m['role'] as String? ?? '',
      steps: steps,
    );
    out.add(scene);
    tags[scene] = lessonTagOf(m);
  }
  // 给了课号：整场只含本课和已学过各课的内容（场景的 lesson 取其中最晚的一课）。
  if (lesson != null) {
    return scopeByLesson<DialogueScene>(
      out,
      lesson,
      (s) => tags[s],
      seed: seed,
    ).take(count).toList();
  }
  out.shuffle(Random(seed));
  return out.take(count).toList();
}
