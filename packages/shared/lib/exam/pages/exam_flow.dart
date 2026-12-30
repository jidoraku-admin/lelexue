/// 考试流程（S-82-b）：入口 → 作答 → 结果，含草稿恢复、换题重考、补学回调。
/// 各科只传 spec、题库、gate、store 与「补学跳转」；本类不读时钟（由 [now]、[newSeed] 注入）。
library exam_flow;

import 'package:material_ui/material_ui.dart';

import '../exam_composer.dart';
import '../exam_gate.dart';
import '../exam_history.dart';
import '../exam_models.dart';
import '../exam_scorer.dart';
import 'exam_pages.dart';
import 'exam_question_view.dart';

class ExamFlow extends StatefulWidget {
  const ExamFlow({
    super.key,
    required this.spec,
    required this.scope,
    required this.bank,
    required this.gate,
    required this.store,
    required this.onReviewLesson,
    required this.onClose,
    required this.now,
    required this.newSeed,
    this.questionBuilder,
  });

  final ExamSpec spec;
  final ExamScope scope;
  final List<ExamQuestion> bank;
  final ExamGate gate;
  final ExamHistoryStore store;

  /// 回去补学：跳到该知识点所在课的学习页。
  final void Function(ExamKnowledgePoint kp) onReviewLesson;
  final VoidCallback onClose;
  final DateTime Function() now;
  final int Function() newSeed;
  final ExamQuestionBuilder? questionBuilder;

  @override
  State<ExamFlow> createState() => _ExamFlowState();
}

enum _Stage { loading, intro, paper, result }

class _ExamFlowState extends State<ExamFlow> {
  _Stage _stage = _Stage.loading;
  ExamHistory _history = const ExamHistory();
  ExamPaper? _paper;
  ExamResult? _result;
  Map<String, List<String>> _initial = const {};
  int _initialIndex = 0;
  Set<String>? _only;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await widget.store.load(widget.scope);
    if (!mounted) return;
    setState(() {
      _history = h;
      _stage = _Stage.intro;
    });
  }

  List<ExamScope> get _scopes => [widget.scope];

  Future<ExamPaper> _compose(int seed, Set<String>? only) async {
    final wrong = await widget.store.wrongKpIds(_scopes);
    return composeExam(
      spec: widget.spec,
      scope: widget.scope,
      bank: widget.bank,
      seed: seed,
      onlyKpIds: only,
      history: ExamComposeHistory(
        recentQuestionIds: _history.recentQuestionIds(widget.spec.defaults.excludeRecent),
        wrongKpIds: wrong,
      ),
    );
  }

  Future<void> _start({Set<String>? only}) async {
    final seed = widget.newSeed();
    final p = await _compose(seed, only);
    await widget.store.saveDraft(widget.scope, ExamDraft(seed: seed, answers: const {}, onlyKpIds: only?.toList()));
    if (!mounted) return;
    setState(() {
      _paper = p;
      _only = only;
      _initial = const {};
      _initialIndex = 0;
      _stage = _Stage.paper;
    });
  }

  Future<void> _continue() async {
    final d = _history.draft!;
    final only = d.onlyKpIds?.toSet();
    final p = await _compose(d.seed, only);
    if (!mounted) return;
    setState(() {
      _paper = p;
      _only = only;
      _initial = d.answers;
      _initialIndex = d.index;
      _stage = _Stage.paper;
    });
  }

  Future<void> _submit(Map<String, List<String>> answers) async {
    final p = _paper!;
    final r = scoreExam(p, answers, widget.spec.defaults);
    final attempt = ExamAttempt.fromResult(
        seed: p.seed, takenAt: widget.now().toIso8601String(), paper: p, result: r);
    await widget.store.saveAttempt(widget.scope, attempt);
    final h = await widget.store.load(widget.scope);
    if (!mounted) return;
    setState(() {
      _history = h;
      _result = r;
      _stage = _Stage.result;
    });
  }

  Future<void> _exitPaper() async {
    final h = await widget.store.load(widget.scope);
    if (!mounted) return;
    setState(() {
      _history = h;
      _stage = _Stage.intro;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _Stage.intro:
        final d = widget.spec.defaults;
        return ExamIntroPage(
          spec: widget.spec,
          scope: widget.scope,
          readiness: widget.gate.readiness(widget.scope),
          questionCount: d.count(widget.scope.kind),
          lastAttempt: _history.latest,
          hasDraft: _history.draft != null && _history.draft!.answers.isNotEmpty,
          onContinue: _history.draft != null && _history.draft!.answers.isNotEmpty ? _continue : null,
          onStart: _start,
          onClose: widget.onClose,
        );
      case _Stage.paper:
        final p = _paper!;
        return ExamPaperPage(
          key: ValueKey('paper-${p.seed}'),
          spec: widget.spec,
          paper: p,
          initialAnswers: _initial,
          initialIndex: _initialIndex,
          questionBuilder: widget.questionBuilder,
          onProgress: (a, i) => widget.store.saveDraft(
              widget.scope, ExamDraft(seed: p.seed, answers: a, index: i, onlyKpIds: _only?.toList())),
          onSubmit: _submit,
          onExit: _exitPaper,
        );
      case _Stage.result:
        return ExamResultPage(
          spec: widget.spec,
          paper: _paper!,
          result: _result!,
          onReview: widget.onReviewLesson,
          onRetake: () => _start(),
          onRetakeUnmastered: () => _start(only: _result!.unmasteredKpIds.toSet()),
          onClose: widget.onClose,
        );
    }
  }
}
