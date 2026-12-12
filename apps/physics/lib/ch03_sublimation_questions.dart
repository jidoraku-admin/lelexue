// 第三章 物态变化 · 概念关「升华和凝华」题目（原创，共 5 题）。
//
// 设计依据：docs/product/physics-ch3-new-gameplay-design.md 第 4 节（PH-305）。
// 4 道三态循环排序（Q1、Q2 各 2 个变体，用 S-21 SortOrder，mode = cyclic）加 1 道选择题。
// 学科适配层：把题目数据映射成 SortConfig，不改框架字段。
import 'package:shared/game_kit/game_kit.dart';

/// 一道循环排序题的数据（物理侧，与框架解耦）。
class SublimationSortQuestion {
  const SublimationSortQuestion({
    required this.id,
    required this.prompt,
    required this.ring,
    required this.hints,
    required this.shuffleSeed,
    this.declared,
  });

  final String id;
  final String prompt;

  /// 环的期望顺序（首尾相接，任意旋转都算对）。
  final List<String> ring;

  /// 条目 → 提示（连续 3 次未全对后才显示，不给位置）。
  final Map<String, String> hints;
  final int shuffleSeed;

  /// 条目声明顺序；不写则同 [ring]。初始乱序由框架按 [shuffleSeed] 生成。
  final List<String>? declared;

  SortConfig toConfig({
    required AnswerReporter onAnswer,
    SortResultReporter? onResult,
  }) =>
      SortConfig(
        onAnswer: onAnswer,
        id: id,
        items: [
          for (final l in declared ?? ring)
            SortItem(id: l, label: l, hint: hints[l]),
        ],
        expectedOrder: ring,
        shuffleSeed: shuffleSeed,
        mode: SortMode.cyclic,
        onResult: onResult,
      );
}

const _waterHints = {
  '固态': '冰是固态，它受热会变成液态。',
  '熔化': '固态变成液态，叫熔化。',
  '液态': '水是液态，受热会变成气态。',
  '汽化': '液态变成气态，叫汽化。',
  '气态': '水蒸气是气态，遇冷可以直接变回固态。',
  '凝华': '气态直接变成固态，叫凝华。',
};

const _iodineHints = {
  '固态碘': '碘晶体是固态。',
  '升华': '固态直接变成气态，叫升华。',
  '碘蒸气': '碘蒸气是气态，遇冷会直接变回固态。',
  '凝华': '气态直接变成固态，叫凝华。',
};

const _camphorHints = {
  '固态樟脑': '樟脑丸是固态，放久了会越变越小。',
  '升华': '固态直接变成气态，叫升华。',
  '樟脑气体': '樟脑气体遇冷会直接变回固态。',
  '凝华': '气态直接变成固态，叫凝华。',
};

const List<SublimationSortQuestion> ch03SublimationSortQuestions = [
  SublimationSortQuestion(
    id: 'ph305-q1a',
    prompt: '灯灯：把水的三态循环排成一个环，从固态开始，沿着变化的方向排好。',
    ring: ['固态', '熔化', '液态', '汽化', '气态', '凝华'],
    hints: _waterHints,
    shuffleSeed: 3051,
  ),
  SublimationSortQuestion(
    id: 'ph305-q1b',
    prompt: '灯灯：这次从气态出发，把水的三态循环排成一个环。',
    ring: ['气态', '凝华', '固态', '熔化', '液态', '汽化'],
    declared: ['固态', '熔化', '液态', '汽化', '气态', '凝华'],
    hints: _waterHints,
    shuffleSeed: 3052,
  ),
  SublimationSortQuestion(
    id: 'ph305-q2a',
    prompt: '灯灯：加热碘晶体会产生紫色蒸气，蒸气遇冷又会变回碘晶体。把这个循环排成环。',
    ring: ['固态碘', '升华', '碘蒸气', '凝华'],
    hints: _iodineHints,
    shuffleSeed: 3053,
  ),
  SublimationSortQuestion(
    id: 'ph305-q2b',
    prompt: '灯灯：衣柜里的樟脑丸越放越小，气体遇冷又会在别处变回固体。把这个循环排成环。',
    ring: ['樟脑气体', '凝华', '固态樟脑', '升华'],
    declared: ['固态樟脑', '升华', '樟脑气体', '凝华'],
    hints: _camphorHints,
    shuffleSeed: 3054,
  ),
];

class SublimationChoiceQuestion {
  const SublimationChoiceQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const SublimationChoiceQuestion ch03SublimationChoice =
    SublimationChoiceQuestion(
  '灯灯：下列物态变化中，需要放出热量的是哪一个？',
  options: ['熔化', '汽化', '升华', '凝华'],
  correctIndex: 3,
);
