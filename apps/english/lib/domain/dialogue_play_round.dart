import 'item_result.dart';
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 一个可选的回应。
class DialogueChoice {
  const DialogueChoice({
    required this.text,
    required this.correct,
    required this.result,
    this.anim = '',
  });

  final String text;
  final bool correct;

  /// 选了这个回应后场景里发生的事（对错都有，错的会有趣地「演砸」，不扣分）。
  final String result;

  /// 结果动画 id（数据给出，页面按 id 选图标）。
  final String anim;
}

/// 场景中的一步：角色说一句话，玩家选回应。
class DialogueStep {
  const DialogueStep({
    required this.speaker,
    required this.line,
    required this.choices,
    this.audioId = '',
    this.hintColor = '',
    this.hintEyes = 0,
  });

  final String speaker;
  final String line;
  final List<DialogueChoice> choices;
  final String audioId;

  /// 颜色图提示（EN-T-500）：问「What colour is it?」时在对话上方画出这个颜色，如 `blue`；空表示不画。
  final String hintColor;

  /// 数数的图提示：在对话上方画一张有 N 只眼睛的小熊脸（如「How many eyes?」）；0 表示不画。
  final int hintEyes;
}

/// 一段场景：选好扮演的角色，按步演完。
class DialogueScene {
  const DialogueScene({
    required this.title,
    required this.role,
    required this.steps,
  });

  final String title;
  final String role;
  final List<DialogueStep> steps;
}

/// 对话摆演一局（R5）：纯 Dart。选对进下一步；选错场景给出另一种结果，可重选不扣分；
/// 同一步连续选错 2 次自动降档（只留 1 个错项 + 正确项），降档后后面的步也只留 2 项。
class DialoguePlayRound {
  DialoguePlayRound({required List<DialogueScene> scenes})
    : scenes = List.unmodifiable(scenes) {
    if (scenes.isEmpty || scenes.any((s) => s.steps.isEmpty)) {
      throw ArgumentError('至少一段场景，且每段至少一步');
    }
  }

  static const int downgradeAfter = 2;

  final List<DialogueScene> scenes;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int sceneIndex = 0;
  int stepIndex = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInStep = 0;
  int totalWrong = 0;
  bool stepDone = false;
  final List<String> learned = [];

  /// 每步选对的回应对应的「发生了什么」，与 [learned] 一一对应，供结算页解释用。
  final List<String> learnedResults = [];

  /// 一次就选对的步数（结算页星级依据）。
  int firstTryCorrect = 0;

  /// 每步选对的回应的首答结果（EN-T-802）。
  final List<ItemResult> itemResults = [];
  final Set<int> _hidden = {};

  DialogueScene get scene => scenes[sceneIndex];
  DialogueStep get step => scene.steps[stepIndex];
  int get total => scenes.fold(0, (a, s) => a + s.steps.length);
  int get done =>
      scenes.take(sceneIndex).fold(0, (a, s) => a + s.steps.length) + stepIndex;
  bool get isFinished =>
      stepDone &&
      sceneIndex == scenes.length - 1 &&
      stepIndex == scene.steps.length - 1;

  /// 当前可见的回应下标（降档后收走多余错项）。
  List<int> get visible => [
    for (var i = 0; i < step.choices.length; i++)
      if (!_hidden.contains(i)) i,
  ];

  void _enterStep() {
    wrongInStep = 0;
    stepDone = false;
    _hidden.clear();
    if (simplified) _hide();
  }

  void _hide() {
    var keptWrong = 0;
    for (var i = 0; i < step.choices.length; i++) {
      if (!step.choices[i].correct && ++keptWrong > 1) _hidden.add(i);
    }
  }

  /// 选第 [i] 个回应（原下标）。返回是否选对；已隐藏或本步已完成则抛错。
  bool choose(int i) {
    if (stepDone || _hidden.contains(i)) {
      throw StateError('此回应当前不可选');
    }
    justSimplified = false;
    final c = step.choices[i];
    scorer.call(
      kit.GameAnswer(
        itemId: '$sceneIndex-$stepIndex-$i',
        correct: c.correct,
        durationMs: 0,
      ),
    );
    if (c.correct) {
      stepDone = true;
      learned.add(c.text);
      learnedResults.add(c.result);
      if (wrongInStep == 0) firstTryCorrect++;
      itemResults.add(ItemResult(c.text, firstTry: wrongInStep == 0));
      return true;
    }
    wrongInStep++;
    totalWrong++;
    if (wrongInStep >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
      _hide();
    }
    return false;
  }

  /// 进入下一步（跨场景自动换场）；最后一步无变化。
  void next() {
    if (!stepDone || isFinished) return;
    if (stepIndex < scene.steps.length - 1) {
      stepIndex++;
    } else {
      sceneIndex++;
      stepIndex = 0;
    }
    _enterStep();
  }
}
