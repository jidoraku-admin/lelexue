/// 句型转换判题（WBS 9.4，英语-45）。
///
/// 依据 docs/product/english-question-templates-g3.md §3：
/// transform 答案 kind 为 text 或 sequence，适用星级 2、3，每题 1 分。
/// text：忽略大小写、首尾与连续空格、句末标点，命中 accepted 任一项即对；
/// sequence：所选 id 顺序须与标准顺序完全一致。
library;

import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

const _invalid = ChooseJudgement(JudgeVerdict.invalid, 0);
const _correct = ChooseJudgement(JudgeVerdict.correct, 1);
const _wrong = ChooseJudgement(JudgeVerdict.wrong, 0);

String _norm(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[\u2018\u2019\u02BC]'), "'")
    .replaceAll(RegExp(r'[,，]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'\s*[.!?。！？]+$'), '');

/// 判文本型句型转换题。accepted 为空或含空串、星级不是 2、3，返回 invalid；
/// 学生未作答（null 或空白）同样 invalid，不当作答错。
ChooseJudgement judgeTransformText({
  required List<String> accepted,
  required String? input,
  required int level,
}) {
  if (level != 2 && level != 3) return _invalid;
  if (accepted.isEmpty || accepted.any((a) => _norm(a).isEmpty)) {
    return _invalid;
  }
  if (input == null || _norm(input).isEmpty) return _invalid;
  final got = _norm(input);
  return accepted.any((a) => _norm(a) == got) ? _correct : _wrong;
}

/// 判排序型句型转换题。order 为标准顺序（选项 id），chosen 为学生排出的 id 顺序。
/// order 为空或有重复、星级不是 2、3，返回 invalid；
/// 学生未排完（长度不符、含未知或重复 id）按 wrong 处理，空列表为 invalid。
ChooseJudgement judgeTransformSequence({
  required List<String> order,
  required List<String> chosen,
  required int level,
}) {
  if (level != 2 && level != 3) return _invalid;
  if (order.isEmpty || order.toSet().length != order.length) return _invalid;
  if (chosen.isEmpty) return _invalid;
  if (chosen.length != order.length) return _wrong;
  for (var i = 0; i < order.length; i++) {
    if (chosen[i] != order[i]) return _wrong;
  }
  return _correct;
}
