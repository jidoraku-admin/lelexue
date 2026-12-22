import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/dialogue_play_round.dart';

DialogueStep _step(int wrongs) => DialogueStep(
  speaker: 'A',
  line: 'Hello!',
  choices: [
    const DialogueChoice(text: 'Hi!', correct: true, result: 'ok'),
    for (var i = 0; i < wrongs; i++)
      DialogueChoice(text: 'bad$i', correct: false, result: 'oops$i'),
  ],
);

DialogueScene _scene(int steps, {int wrongs = 3}) => DialogueScene(
  title: 't',
  role: 'r',
  steps: [for (var i = 0; i < steps; i++) _step(wrongs)],
);

void main() {
  test('选对进下一步，跨场景，一组结束产出已学内容', () {
    final r = DialoguePlayRound(scenes: [_scene(1), _scene(1)]);
    expect(r.total, 2);
    expect(r.choose(0), isTrue);
    expect(r.isFinished, isFalse);
    r.next();
    expect(r.sceneIndex, 1);
    expect(r.choose(0), isTrue);
    expect(r.isFinished, isTrue);
    expect(r.learned, ['Hi!', 'Hi!']);
  });

  test('选错：不结束、不扣分，可重选', () {
    final r = DialoguePlayRound(scenes: [_scene(1)]);
    expect(r.choose(1), isFalse);
    expect(r.stepDone, isFalse);
    expect(r.scorer.score, 0);
    expect(r.choose(0), isTrue);
    expect(r.totalWrong, 1);
  });

  test('未完成不能 next；完成后不能再选', () {
    final r = DialoguePlayRound(scenes: [_scene(2)]);
    r.next();
    expect(r.stepIndex, 0);
    r.choose(0);
    expect(() => r.choose(1), throwsStateError);
  });

  test('连续选错 2 次降档：只留 1 个错项，后面的步也只留 2 项', () {
    final r = DialoguePlayRound(scenes: [_scene(2)]);
    expect(r.visible.length, 4);
    r.choose(1);
    r.choose(2);
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    expect(r.visible, [0, 1]);
    expect(() => r.choose(3), throwsStateError);
    expect(r.choose(0), isTrue);
    r.next();
    expect(r.visible.length, 2);
    expect(r.wrongInStep, 0);
  });

  test('适配层：缺单元为空；跳过无正确项、多正确项或选项不足的场景', () {
    Map<String, dynamic> step(List<bool> flags) => {
      'line': 'x',
      'choices': [
        for (var i = 0; i < flags.length; i++)
          {'text': 'c$i', 'correct': flags[i]},
      ],
    };
    final json = {
      'units': {
        'u': {
          'scenes': [
            {
              'steps': [
                step([true, false]),
              ],
            },
            {
              'steps': [
                step([false, false]),
              ],
            },
            {
              'steps': [
                step([true, true]),
              ],
            },
            {
              'steps': [
                step([true]),
              ],
            },
            {'steps': []},
          ],
        },
      },
    };
    expect(dialogueScenesFromJson(json, 'zzz'), isEmpty);
    expect(dialogueScenesFromJson(json, 'u').length, 1);
  });

  final data =
      jsonDecode(File('assets/data/pep/dialogue_play.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final n in [1, 2, 3]) {
    test('数据驱动：Unit $n 不改代码即可玩', () {
      final scenes = dialogueScenesFromJson(data, 'unit$n', seed: 3);
      expect(scenes, isNotEmpty);
      final r = DialoguePlayRound(scenes: scenes);
      var steps = 0;
      while (true) {
        final i = r.step.choices.indexWhere((c) => c.correct);
        expect(r.choose(i), isTrue, reason: r.step.line);
        steps++;
        if (r.isFinished) break;
        r.next();
      }
      expect(steps, r.total);
      expect(r.learned.length, r.total);
    });
  }
}
