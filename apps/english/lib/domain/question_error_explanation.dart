import 'error_explanation.dart';
import 'unit.dart' show Question;
import 'vocab_card.dart';

/// 按「这一道题」生成答错讲解（EN-T-465 ④）：规则写本题的「题面 → 答案」，
/// 正确用法给出正确答案（词题再配本词例句），本题错因写出孩子选了什么、应选什么。
/// 不再用整个单元共用的一条泛讲解，避免「题是手，讲解却是问候」。
/// 题目没有自带解释、或没选择任何一项时返回 null，由调用方退回预写错因库。
ErrorExplanation? explanationForQuestion(
  Question q,
  int? chosen, {
  required ErrorKind kind,
  List<VocabCard> vocab = const [],
  bool spelled = false,
}) {
  final text = q.explanation.trim();
  if (text.isEmpty ||
      chosen == null ||
      chosen < 0 ||
      chosen >= q.options.length ||
      q.answer < 0 ||
      q.answer >= q.options.length) {
    return null;
  }
  final right = q.options[q.answer];
  final picked = q.options[chosen];
  // 例句只在题里出现的词（题面或正确答案）确实有词卡时才给。
  String? example;
  for (final v in vocab) {
    final en = v.en.toLowerCase();
    if (en == right.toLowerCase() || en == q.prompt.toLowerCase()) {
      example = v.example;
      break;
    }
  }
  return ErrorExplanation(
    kind: kind,
    // 题目自带的解释已在答错提示条里显示，这里不重复，改写成本题的「题面 → 答案」。
    rule: '本题考的是：「${q.prompt}」对应「$right」。',
    correctUsage: example == null ? '正确答案：$right' : '正确答案：$right。例：$example',
    // 拼字题没有「选了哪一项」，不能把别的选项说成孩子选的（重玩发现串题）。
    whyWrong: spelled
        ? '题目是「${q.prompt}」，字母拼得不对，正确的词是「$right」。'
        : '题目是「${q.prompt}」，你选了「$picked」，应该选「$right」。',
  );
}
