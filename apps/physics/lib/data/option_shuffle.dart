// 选项排布（PH-IN-62）：数据里答案多放在前几项，解析处按题 id 固定种子洗牌并重映射答案下标。
import 'package:shared/question/choice_shuffle.dart';

/// 按 [seedKey]（题 id 或题干）做确定性洗牌，返回新选项与重映射后的答案下标；
/// 同一题每次顺序相同。答案越界或选项少于 2 项时原样返回。
({List<String> options, int answer}) shuffleOptions(
  String seedKey,
  List<String> options,
  int answer, {
  int? slot,
}) {
  if (answer < 0 ||
      answer >= options.length ||
      options.length < 2 ||
      options.length > 6) {
    return (options: options, answer: answer);
  }
  // PH-IN-68：改用共通洗牌件（S-69-a/b），Web 与 VM 序列一致。
  final r = shuffleChoiceOptions(
    questionId: seedKey,
    options: options,
    answerIndexes: [answer],
  );
  final idx = List<int>.of(r.order);
  var pos = idx.indexOf(answer);
  // PH-IN-67：指定 [slot] 时把答案换到该位置（学页按序号轮换，保证各位置占比均匀）。
  if (slot != null && options.length >= 3) {
    final t = slot % options.length;
    final tmp = idx[t];
    idx[t] = idx[pos];
    idx[pos] = tmp;
    pos = t;
  }
  return (options: [for (final i in idx) options[i]], answer: pos);
}
