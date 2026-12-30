/// 作答状态（S-82-b）：只管答案、题序、草稿与交卷，不判对错给学生看（作答中不提示对错）。
library exam_controller;

import 'package:flutter/foundation.dart';

import 'exam_history.dart';
import 'exam_models.dart';
import 'exam_scorer.dart';

class ExamController extends ChangeNotifier {
  ExamController({
    required this.paper,
    required this.defaults,
    Map<String, List<String>>? initialAnswers,
    int initialIndex = 0,
    this.onDraft,
    this.onlyKpIds,
  })  : _answers = {for (final e in (initialAnswers ?? const {}).entries) e.key: [...e.value]},
        _index = initialIndex.clamp(0, paper.questions.isEmpty ? 0 : paper.questions.length - 1);

  final ExamPaper paper;
  final ExamDefaults defaults;

  /// 本卷若是「只考没掌握的」重考，记下限定的知识点，草稿恢复时用。
  final List<String>? onlyKpIds;

  /// 每次作答变化后回调，调用方写入 [ExamHistoryStore.saveDraft]。
  final void Function(ExamDraft draft)? onDraft;

  final Map<String, List<String>> _answers;
  int _index;
  ExamResult? _result;

  int get index => _index;
  int get total => paper.questions.length;
  ExamQuestion get current => paper.questions[_index];
  Map<String, List<String>> get answers => Map.unmodifiable(_answers);
  List<String> answerOf(String qid) => _answers[qid] ?? const [];
  bool get submitted => _result != null;
  ExamResult? get result => _result;

  int get answeredCount => paper.questions.where((q) => answerOf(q.id).isNotEmpty).length;

  /// 还没答的题序号（从 1 起，给学生看）。
  List<int> get unansweredNumbers =>
      [for (var i = 0; i < total; i++) if (answerOf(paper.questions[i].id).isEmpty) i + 1];

  /// 单选：直接换成这个答案。多选（标准答案多于 1 个）：点一下加入或取消。
  void choose(String qid, String option) {
    if (submitted) return;
    final q = paper.questions.firstWhere((x) => x.id == qid);
    final cur = [...answerOf(qid)];
    if (q.answers.length > 1) {
      cur.contains(option) ? cur.remove(option) : cur.add(option);
      _set(qid, cur);
    } else {
      _set(qid, [option]);
    }
  }

  /// 填空：整段文字作为答案；空串视为未答。
  void setText(String qid, String text) {
    if (submitted) return;
    _set(qid, text.trim().isEmpty ? <String>[] : [text]);
  }

  void _set(String qid, List<String> v) {
    if (v.isEmpty) {
      _answers.remove(qid);
    } else {
      _answers[qid] = v;
    }
    _emitDraft();
    notifyListeners();
  }

  void goTo(int i) {
    if (i < 0 || i >= total || i == _index) return;
    _index = i;
    _emitDraft();
    notifyListeners();
  }

  void next() => goTo(_index + 1);
  void prev() => goTo(_index - 1);

  void _emitDraft() => onDraft?.call(ExamDraft(seed: paper.seed, answers: _answers, index: _index, onlyKpIds: onlyKpIds, part: paper.part));

  /// 交卷：打分后锁定作答。
  ExamResult submit() {
    return _result ??= (() {
      final r = scoreExam(paper, _answers, defaults);
      notifyListeners();
      return r;
    })();
  }
}
