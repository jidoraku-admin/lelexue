/// 考试三页（S-82-b）：入口、作答、结果。依据 unit-exam.md 第 3 节。
/// 作答页任何位置都不显示对错；结果页才揭晓。360×640 内按钮在屏内、文字可换行不截断。
library exam_pages;

import 'package:material_ui/material_ui.dart';

import '../exam_history.dart';
import '../exam_models.dart';
import '../exam_scorer.dart';
import 'exam_question_view.dart';

String examTitle(ExamScope s, ExamSpec spec) => switch (s.kind) {
      ExamKind.unit => '${spec.unit(s.unitId!)?.title ?? s.unitId} · 单元测试',
      ExamKind.midterm => '期中考试',
      ExamKind.final_ => '期末考试',
    };

String levelLabel(ExamLevel l) => switch (l) {
      ExamLevel.again => '再巩固',
      ExamLevel.pass => '达标',
      ExamLevel.mastered => '掌握',
    };

// ───────────────────────── 入口页 ─────────────────────────

class ExamIntroPage extends StatelessWidget {
  const ExamIntroPage({
    super.key,
    required this.spec,
    required this.scope,
    required this.readiness,
    required this.questionCount,
    required this.onStart,
    required this.onClose,
    this.lastAttempt,
    this.hasDraft = false,
    this.onContinue,
  });

  final ExamSpec spec;
  final ExamScope scope;
  final ExamReadiness readiness;
  final int questionCount;
  final ExamAttempt? lastAttempt;
  final bool hasDraft;
  final VoidCallback onStart;
  final VoidCallback? onContinue;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final d = spec.defaults;
    final minutes = d.minutes(scope.kind);
    return Scaffold(
      appBar: AppBar(
        title: Text(examTitle(scope, spec)),
        leading: IconButton(key: const Key('exam-close'), icon: const Icon(Icons.close), onPressed: onClose),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text('共 $questionCount 题，满分 100 分', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('建议用时约 $minutes 分钟，不倒计时，慢慢来。'),
              const SizedBox(height: 8),
              const Text('作答时不会提示对错；交卷后按知识点告诉你哪里还要补。'),
              const SizedBox(height: 16),
              if (lastAttempt != null)
                Text('上次成绩：${lastAttempt!.score} 分', key: const Key('exam-last')),
              if (!readiness.ready && !readiness.unlockAll)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('还有 ${readiness.remainingLessons} 课没学完，先去学更稳；也可以先试试。',
                      key: const Key('exam-not-ready')),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (hasDraft && onContinue != null)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      key: const Key('exam-continue'), onPressed: onContinue, child: const Text('继续上次没做完的')),
                ),
              if (hasDraft && onContinue != null) const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: (hasDraft && onContinue != null)
                    ? OutlinedButton(
                        key: const Key('exam-start'), onPressed: onStart, child: const Text('重新开始'))
                    : FilledButton(
                        key: const Key('exam-start'),
                        onPressed: onStart,
                        child: Text(readiness.ready || readiness.unlockAll ? '开始' : '先试试')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── 作答页 ─────────────────────────

class ExamPaperPage extends StatefulWidget {
  const ExamPaperPage({
    super.key,
    required this.spec,
    required this.paper,
    required this.onSubmit,
    required this.onExit,
    this.initialAnswers = const {},
    this.initialIndex = 0,
    this.onProgress,
    this.questionBuilder,
  });

  final ExamSpec spec;
  final ExamPaper paper;
  final Map<String, List<String>> initialAnswers;
  final int initialIndex;

  /// 每次答案或页码变化时回调（调用方存草稿，中途退出可恢复）。
  final void Function(Map<String, List<String>> answers, int index)? onProgress;
  final void Function(Map<String, List<String>> answers) onSubmit;
  final VoidCallback onExit;
  final ExamQuestionBuilder? questionBuilder;

  @override
  State<ExamPaperPage> createState() => _ExamPaperPageState();
}

class _ExamPaperPageState extends State<ExamPaperPage> {
  late final Map<String, List<String>> _answers = {
    for (final e in widget.initialAnswers.entries) e.key: List<String>.of(e.value)
  };
  late int _index = widget.initialIndex.clamp(0, widget.paper.questions.length - 1);

  int get _n => widget.paper.questions.length;
  bool _answered(int i) => (_answers[widget.paper.questions[i].id] ?? const []).isNotEmpty;
  int get _answeredCount => List.generate(_n, (i) => i).where(_answered).length;

  void _go(int i) {
    setState(() => _index = i);
    widget.onProgress?.call(_answers, _index);
  }

  Future<void> _submit() async {
    final missing = [for (var i = 0; i < _n; i++) if (!_answered(i)) i + 1];
    if (missing.isEmpty) {
      widget.onSubmit(_answers);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('还有题没做'),
        content: Text('未答：第 ${missing.join('、')} 题。', key: const Key('exam-missing')),
        actions: [
          TextButton(key: const Key('exam-back'), onPressed: () => Navigator.pop(c, false), child: const Text('回去做')),
          FilledButton(key: const Key('exam-confirm-submit'), onPressed: () => Navigator.pop(c, true), child: const Text('仍然交卷')),
        ],
      ),
    );
    if (ok == true) widget.onSubmit(_answers);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.paper.questions[_index];
    final last = _index == _n - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(examTitle(widget.paper.scope, widget.spec)),
        leading: IconButton(
            key: const Key('exam-exit'),
            tooltip: '先退出，进度已保存',
            icon: const Icon(Icons.close),
            onPressed: widget.onExit),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(children: [
              Text('第 ${_index + 1} / $_n 题', key: const Key('exam-position')),
              const Spacer(),
              Text('已答 $_answeredCount / $_n', key: const Key('exam-answered')),
            ]),
          ),
          Expanded(
            child: ExamQuestionView(
              key: ValueKey(q.id),
              question: q,
              given: _answers[q.id] ?? const [],
              builder: widget.questionBuilder,
              onChanged: (v) {
                setState(() => v.isEmpty ? _answers.remove(q.id) : _answers[q.id] = v);
                widget.onProgress?.call(_answers, _index);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                    key: const Key('exam-prev'), onPressed: _index == 0 ? null : () => _go(_index - 1), child: const Text('上一题')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: last
                    ? FilledButton(key: const Key('exam-submit'), onPressed: _submit, child: const Text('交卷'))
                    : FilledButton(key: const Key('exam-next'), onPressed: () => _go(_index + 1), child: const Text('下一题')),
              ),
            ]),
          ),
          if (!last)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextButton(key: const Key('exam-submit-early'), onPressed: _submit, child: const Text('交卷')),
            ),
        ]),
      ),
    );
  }
}

// ───────────────────────── 结果页 ─────────────────────────

class ExamResultPage extends StatelessWidget {
  const ExamResultPage({
    super.key,
    required this.spec,
    required this.paper,
    required this.result,
    required this.onReview,
    required this.onRetake,
    required this.onRetakeUnmastered,
    required this.onClose,
  });

  final ExamSpec spec;
  final ExamPaper paper;
  final ExamResult result;

  /// 回去补学：参数为知识点与其所在课编号。
  final void Function(ExamKnowledgePoint kp) onReview;
  final VoidCallback onRetake;
  final VoidCallback onRetakeUnmastered;
  final VoidCallback onClose;

  ExamKnowledgePoint? _kp(String id) {
    for (final u in spec.unitsIn(paper.scope)) {
      for (final p in u.points) {
        if (p.kpId == id) return p;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final unmastered = result.unmasteredKpIds;
    return Scaffold(
      appBar: AppBar(
        title: Text(examTitle(paper.scope, spec)),
        leading: IconButton(key: const Key('exam-close'), icon: const Icon(Icons.close), onPressed: onClose),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Center(child: Text('${result.score} 分', key: const Key('exam-score'), style: t.displaySmall)),
              Center(child: Text(levelLabel(result.level), key: const Key('exam-level'), style: t.titleMedium)),
              const SizedBox(height: 16),
              Text('知识点', style: t.titleSmall),
              for (final k in result.perKp) _kpRow(context, k),
              const SizedBox(height: 16),
              Text('每题讲解', style: t.titleSmall),
              for (var i = 0; i < result.items.length; i++) _itemTile(i, result.items[i]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton(key: const Key('exam-retake'), onPressed: onRetake, child: const Text('换题重考')),
              ),
              if (unmastered.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                      key: const Key('exam-retake-unmastered'),
                      onPressed: onRetakeUnmastered,
                      child: const Text('只考没掌握的')),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _kpRow(BuildContext context, ExamKpResult k) {
    final kp = _kp(k.kpId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(k.mastered ? Icons.check_circle : Icons.radio_button_unchecked, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text('${kp?.name ?? k.kpId}（${k.correct}/${k.total}）${k.mastered ? '掌握了' : '没掌握'}',
              key: Key('exam-kp-${k.kpId}')),
        ),
        if (!k.mastered && kp != null)
          TextButton(key: Key('exam-review-${k.kpId}'), onPressed: () => onReview(kp), child: const Text('回去补学')),
      ]),
    );
  }

  Widget _itemTile(int i, ExamItemResult it) {
    final q = it.question;
    return ExpansionTile(
      key: Key('exam-item-$i'),
      tilePadding: EdgeInsets.zero,
      leading: Icon(it.correct ? Icons.check : Icons.close, size: 20),
      title: Text('第 ${i + 1} 题 ${q.prompt}', maxLines: 2, overflow: TextOverflow.ellipsis),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
            alignment: Alignment.centerLeft,
            child: Text('你的答案：${it.given.isEmpty ? '没答' : it.given.join('、')}')),
        Align(alignment: Alignment.centerLeft, child: Text('正确答案：${q.answers.join('、')}')),
        if (q.explanation.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text(q.explanation)),
      ],
    );
  }
}
