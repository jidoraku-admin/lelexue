import 'dart:math';

import 'dialogue_play_round.dart';

/// 对话摆演（R5，决定 0082）：从 dialogue_play.json 的 `units[<unitKey>]` 转为场景，
/// 代码里不写死任何课的内容。字段：scenes[].{title, role, steps[].{speaker, line, audio,
/// choices[].{text, correct, result, anim}}}。每步须恰有 1 个正确回应且至少 2 个选项，否则跳过该场景。
List<DialogueScene> dialogueScenesFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 3,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final out = <DialogueScene>[];
  for (final s in (u['scenes'] as List? ?? const [])) {
    final m = s as Map;
    final steps = <DialogueStep>[];
    var valid = true;
    for (final st in (m['steps'] as List? ?? const [])) {
      final sm = st as Map;
      final choices = [
        for (final c in (sm['choices'] as List? ?? const []))
          DialogueChoice(
            text: (c as Map)['text'] as String? ?? '',
            correct: c['correct'] == true,
            result: c['result'] as String? ?? '',
            anim: c['anim'] as String? ?? '',
          ),
      ];
      final line = sm['line'] as String?;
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
        ),
      );
    }
    if (!valid || steps.isEmpty) continue;
    out.add(
      DialogueScene(
        title: m['title'] as String? ?? '',
        role: m['role'] as String? ?? '',
        steps: steps,
      ),
    );
  }
  out.shuffle(Random(seed));
  return out.take(count).toList();
}
