import 'experiment_models.dart';

/// 各因素是否被学生改变（true＝改变，false＝保持不变）。
typedef DialState = Map<String, bool>;

/// 一次「试一试」的结果。
class DialOutcome {
  const DialOutcome({
    required this.result,
    required this.isControlled,
    required this.isTarget,
  });

  /// 给学生看的观察结果或提示。
  final String result;

  /// 只改一个因素才是有效对照。
  final bool isControlled;

  /// 有效对照且改的正是实验要探究的因素。
  final bool isTarget;
}

/// C-R7 判定（纯 Dart）：只改一个因素才算有效对照。
DialOutcome evaluate(VariableControlExperiment e, DialState state) {
  for (final k in state.keys) {
    if (!e.factors.contains(k)) {
      throw FormatException('未知因素：$k');
    }
  }
  final changed = [
    for (final f in e.factors)
      if (state[f] == true) f,
  ];
  if (changed.isEmpty) {
    return const DialOutcome(
      result: '还没有改变任何因素，先打开一个开关再试。',
      isControlled: false,
      isTarget: false,
    );
  }
  if (changed.length > 1) {
    return DialOutcome(
      result: '一次只改一个：你同时改了 ${changed.join('、')}，看不出是谁起作用。',
      isControlled: false,
      isTarget: false,
    );
  }
  final isTarget = changed.single == e.varied;
  return DialOutcome(
    result: isTarget
        ? e.expectedResult
        : '只改了「${changed.single}」，其余不变，已记录；再试试别的因素。',
    isControlled: true,
    isTarget: isTarget,
  );
}
