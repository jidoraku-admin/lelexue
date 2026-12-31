// 数学单元测试整场流程（MA-201）：入口 → 作答 → 交卷 → 结果 → 补学 / 换题重考。
// 组卷、评分、存储、页面都用共通 packages/shared/lib/exam；这里只接数学的数据与存储。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';


class MathExamFlow extends StatefulWidget {
  const MathExamFlow({
    super.key,
    this.unitNo,
    this.scope,
    required this.title,
    required this.spec,
    required this.bank,
    required this.userId,
    required this.storage,
    required this.readiness,
    required this.onStudyLesson,
    required this.onExit,
    this.seedOf = _clockSeed,
    this.nowIso = _nowIso,
    this.sync,
  });

  /// 单元测试给 [unitNo]；期中、期末给 [scope]（二选一）。
  final int? unitNo;
  final ExamScope? scope;
  final String title;
  final ExamSpec spec;
  final List<ExamQuestion> bank;
  final UserId userId;
  final ProgressStorage storage;
  final ExamReadiness readiness;

  /// 「回去补学」：按课编号跳到学习页（调用方先退出考试再打开）。
  final void Function(String lessonId) onStudyLesson;
  final VoidCallback onExit;

  /// 取种子与当前时间：默认用时钟，测试注入固定值。
  final int Function() seedOf;
  final String Function() nowIso;

  /// 跨设备同步成绩（决定 0099）；不给就只存本机。进入时先取回，交卷后上传，失败不影响考试。
  final ExamSync? sync;

  static int _clockSeed() => DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
  static String _nowIso() => DateTime.now().toUtc().toIso8601String();

  @override
  State<MathExamFlow> createState() => _MathExamFlowState();
}

enum _Stage { loading, intro, paper, result }

class _MathExamFlowState extends State<MathExamFlow> {
  late final ExamScope _scope =
      widget.scope ?? ExamScope.unit('u${widget.unitNo!.toString().padLeft(2, '0')}');
  late final ExamHistoryStore _store = ExamHistoryStore(
    storage: widget.storage,
    subject: SubjectCode.math,
    userId: widget.userId,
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
    return _store.load(_scope);
  }

  Future<ExamPaper> _compose(int seed, {Set<String>? only}) async {
    final wrong = await _store.wrongKpIds([_scope]);
    return composeExam(
      spec: widget.spec,
      scope: _scope,
      bank: widget.bank,
      seed: seed,
      history: ExamComposeHistory(
        recentQuestionIds: _history.recentQuestionIds(widget.spec.defaults.excludeRecent),
        wrongKpIds: wrong,
        seenKpIds: await _store.seenKpIds([_scope]),
      ),
      onlyKpIds: only,
    );
  }

  Future<void> _begin({int? seed, Set<String>? only, ExamDraft? resume}) async {
    final paper = await _compose(seed ?? widget.seedOf(), only: only);
    if (!mounted) return;
    final onlyList = only?.toList();
    final c = ExamController(
      paper: paper,
      defaults: widget.spec.defaults,
      initialAnswers: resume?.answers,
      initialIndex: resume?.index ?? 0,
      onlyKpIds: onlyList,
      onDraft: (d) => _store.saveDraft(_scope, d),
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
      _scope,
      ExamAttempt.fromResult(seed: paper.seed, takenAt: widget.nowIso(), paper: paper, result: r),
    );
    final sync = widget.sync;
    if (sync != null) {
      try {
        await sync.afterSubmit(_scope).timeout(const Duration(seconds: 5));
      } on Object {
        // 补传在下次进入时继续
      }
    }
    final h = await _store.load(_scope);
    if (!mounted) return;
    setState(() {
      _history = h;
      _result = r;
      _stage = _Stage.result;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.loading:
        return Scaffold(appBar: AppBar(title: Text(widget.title)), body: const Center(child: CircularProgressIndicator()));
      case _Stage.intro:
        return ExamIntroPage(
          scope: _scope,
          title: widget.title,
          spec: widget.spec,
          readiness: widget.readiness,
          lastAttempt: _history.latest,
          hasDraft: _history.draft != null,
          onResumeDraft: _resume,
          onStart: () async {
            if (_history.draft != null) await _store.clearDraft(_scope);
            await _begin();
          },
          onBack: widget.onExit,
        );
      case _Stage.paper:
        return ExamPaperPage(
          controller: _controller!,
          title: widget.title,
          onSubmitted: _submitted,
          onBack: () => setState(() => _stage = _Stage.intro), // 草稿已自动保存，回入口可继续
        );
      case _Stage.result:
        return ExamResultPage(
          title: widget.title,
          spec: widget.spec,
          paper: _paper!,
          result: _result!,
          onStudyLesson: widget.onStudyLesson,
          onRetake: () => _begin(),
          onRetakeWeak: (kps) => _begin(only: kps),
          onExit: widget.onExit,
        );
    }
  }
}
