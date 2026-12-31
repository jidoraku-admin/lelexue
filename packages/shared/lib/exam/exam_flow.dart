// 考试整场流程（五科共用）：入口 → 作答 → 交卷 → 结果 → 补学 / 换题重考。
// 组卷、评分、存储、页面都在共通；学科只给数据（spec、题库）、开放条件和「补学跳转」。
// 做错的点交卷后登记为「还需再练」，练习与复习按它出题（WeakPointStore）。
library exam_flow;

import 'package:material_ui/material_ui.dart';

import '../core/core.dart';
import '../progress/progress_store.dart';
import 'exam_composer.dart';
import 'exam_controller.dart';
import 'exam_history.dart';
import 'exam_models.dart';
import 'exam_pages.dart';
import 'exam_scorer.dart';
import 'exam_sync.dart';
import 'exam_weak_points.dart';

class ExamFlow extends StatefulWidget {
  const ExamFlow({
    super.key,
    required this.subject,
    required this.scope,
    required this.title,
    required this.spec,
    required this.bank,
    required this.userId,
    required this.storage,
    required this.readiness,
    required this.onStudyLesson,
    required this.onExit,
    this.figureBuilder,
    this.seedOf = _clockSeed,
    this.nowIso = _nowIso,
    this.sync,
  });

  /// 学科（决定成绩与「还需再练」的存储分区，也决定入口页的学科插画）。
  final SubjectCode subject;

  /// 单元测试 [ExamScope.unit]、期中 [ExamScope.midterm]、期末 [ExamScope.finalExam]。
  final ExamScope scope;
  final String title;
  final ExamSpec spec;
  final List<ExamQuestion> bank;
  final UserId userId;
  final ProgressStorage storage;
  final ExamReadiness readiness;

  /// 「回去补学」：按课编号跳到学习页（调用方先退出考试再打开）。
  final void Function(String lessonId) onStudyLesson;
  final VoidCallback onExit;

  /// 题目配图（几何图、观察图、听音播放按钮等），读 [ExamQuestion.params]。
  final Widget? Function(BuildContext context, ExamQuestion question)? figureBuilder;

  /// 取种子与当前时间：默认用时钟，测试注入固定值。
  final int Function() seedOf;
  final String Function() nowIso;

  /// 跨设备同步（成绩与「还需再练」）；不给就只存本机。进入时先取回，交卷后上传，失败不影响考试。
  final ExamSync? sync;

  static int _clockSeed() => DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
  static String _nowIso() => DateTime.now().toUtc().toIso8601String();

  @override
  State<ExamFlow> createState() => _ExamFlowState();
}

enum _Stage { loading, intro, paper, result }

class _ExamFlowState extends State<ExamFlow> {
  late final ExamHistoryStore _store = ExamHistoryStore(
    storage: widget.storage,
    subject: widget.subject,
    userId: widget.userId,
    bookId: widget.spec.bookId,
  );
  late final WeakPointStore _weak = WeakPointStore(
    storage: widget.storage,
    subject: widget.subject,
    userId: widget.userId,
    bookId: widget.spec.bookId,
  );
  _Stage _stage = _Stage.loading;
  ExamHistory _history = const ExamHistory();
  ExamPaper? _paper;
  ExamController? _controller;
  ExamResult? _result;

  @override
  void initState() {
    super.initState();
    _initialLoad().then((h) {
      if (!mounted) return;
      setState(() {
        _history = h;
        _stage = _Stage.intro;
      });
    });
  }

  Future<ExamHistory> _initialLoad() async {
    final sync = widget.sync;
    if (sync != null) {
      try {
        await sync.pull().timeout(const Duration(seconds: 5));
      } on Object {
        // 断网或超时：用本机记录
      }
    }
    return _store.load(widget.scope);
  }

  Future<ExamPaper> _compose(int seed, {Set<String>? only}) async {
    final history = await buildExamComposeHistory(history: _store, weak: _weak, scopes: [widget.scope]);
    return composeExam(
      spec: widget.spec,
      scope: widget.scope,
      bank: widget.bank,
      seed: seed,
      history: history,
      onlyKpIds: only,
    );
  }

  Future<void> _begin({int? seed, Set<String>? only, ExamDraft? resume}) async {
    final paper = await _compose(seed ?? widget.seedOf(), only: only);
    if (!mounted) return;
    final c = ExamController(
      paper: paper,
      defaults: widget.spec.defaults,
      initialAnswers: resume?.answers,
      initialIndex: resume?.index ?? 0,
      onlyKpIds: only?.toList(),
      onDraft: (d) => _store.saveDraft(widget.scope, d),
    );
    setState(() {
      _paper = paper;
      _controller = c;
      _stage = _Stage.paper;
    });
  }

  Future<void> _resume() async {
    final d = _history.draft!;
    await _begin(seed: d.seed, only: d.onlyKpIds?.toSet(), resume: d);
  }

  Future<void> _submitted(ExamResult r) async {
    final paper = _paper!;
    await _store.saveAttempt(
      widget.scope,
      ExamAttempt.fromResult(seed: paper.seed, takenAt: widget.nowIso(), paper: paper, result: r),
    );
    await _weak.recordExam(r); // 没掌握的点标「还需再练」，掌握的点移出
    final sync = widget.sync;
    if (sync != null) {
      try {
        await sync.afterSubmit(widget.scope).timeout(const Duration(seconds: 5));
      } on Object {
        // 补传在下次进入时继续
      }
    }
    final h = await _store.load(widget.scope);
    if (!mounted) return;
    setState(() {
      _history = h;
      _result = r;
      _stage = _Stage.result;
    });
  }

  /// 范围内题库的题型分布，给入口页展示。
  Map<String, int> _kindCounts() {
    final unitIds = {for (final u in widget.spec.unitsIn(widget.scope)) u.unitId};
    final out = <String, int>{};
    for (final q in widget.bank) {
      if (unitIds.contains(q.unitId)) out[q.kind] = (out[q.kind] ?? 0) + 1;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.loading:
        return Scaffold(appBar: AppBar(title: Text(widget.title)), body: const Center(child: CircularProgressIndicator()));
      case _Stage.intro:
        return ExamIntroPage(
          scope: widget.scope,
          title: widget.title,
          spec: widget.spec,
          readiness: widget.readiness,
          lastAttempt: _history.latest,
          hasDraft: _history.draft != null,
          subjectCode: widget.subject.wireName,
          kindCounts: _kindCounts(),
          onResumeDraft: _resume,
          onStart: () async {
            if (_history.draft != null) await _store.clearDraft(widget.scope);
            await _begin();
          },
          onBack: widget.onExit,
        );
      case _Stage.paper:
        return ExamPaperPage(
          controller: _controller!,
          title: widget.title,
          figureBuilder: widget.figureBuilder,
          onSubmitted: _submitted,
          onBack: () => setState(() => _stage = _Stage.intro), // 草稿已自动保存，回入口可继续
        );
      case _Stage.result:
        return ExamResultPage(
          title: widget.title,
          spec: widget.spec,
          paper: _paper!,
          result: _result!,
          figureBuilder: widget.figureBuilder,
          onStudyLesson: widget.onStudyLesson,
          onRetake: () => _begin(),
          onRetakeWeak: (kps) => _begin(only: kps),
          onExit: widget.onExit,
        );
    }
  }
}
