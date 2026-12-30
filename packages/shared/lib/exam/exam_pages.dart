/// 考试页面（S-82-b）：入口页、作答页、结果页。依据 unit-exam.md 第 3 节。
/// 作答中不显示任何对错；结果页才给分数、讲解、没掌握的知识点与补学入口。
library exam_pages;

import 'package:material_ui/material_ui.dart';

import '../widgets/lx_ui.dart';
import '../widgets/ui_kit.dart';
import 'exam_controller.dart';
import 'exam_history.dart';
import 'exam_models.dart';
import 'exam_scorer.dart';

/// 学科特殊题型（听音、竖式、方程式等）的自定义渲染；返回 null 则用通用渲染。
typedef ExamQuestionBuilder = Widget? Function(
  BuildContext context,
  ExamQuestion question,
  List<String> given,
  void Function(List<String> answer) onAnswer,
);

String examLevelLabel(ExamLevel l) => switch (l) {
      ExamLevel.again => '再巩固一下',
      ExamLevel.pass => '达标',
      ExamLevel.mastered => '掌握得很好',
    };

String examKindLabel(ExamKind k) => switch (k) {
      ExamKind.unit => '单元测试',
      ExamKind.midterm => '期中考试',
      ExamKind.final_ => '期末考试',
    };

// ───────────────────────── 入口页 ─────────────────────────

class ExamIntroPage extends StatelessWidget {
  const ExamIntroPage({
    super.key,
    required this.scope,
    required this.title,
    required this.spec,
    required this.readiness,
    required this.onStart,
    this.lastAttempt,
    this.hasDraft = false,
    this.onResumeDraft,
    this.onBack,
  });

  final ExamScope scope;
  final String title;
  final ExamSpec spec;
  final ExamReadiness readiness;
  final ExamAttempt? lastAttempt;
  final bool hasDraft;
  final VoidCallback onStart;
  final VoidCallback? onResumeDraft;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final d = spec.defaults;
    final count = d.count(scope.kind), minutes = d.minutes(scope.kind);
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: onBack == null ? null : BackButton(onPressed: onBack),
      ),
      body: SafeArea(
        child: _Narrow(
          child: ListView(
            padding: const EdgeInsets.all(UiTokens.pagePadding),
            children: [
              Text(
                examKindLabel(scope.kind),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '约 $count 题，满分 100 分。建议 $minutes 分钟，不倒计时，慢慢来。',
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 4),
              const Text(
                '考试时不会告诉你对错，交卷后会给分数、每题讲解，还会告诉你哪里要再学一学。',
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 16),
              if (!readiness.ready)
                Container(
                  key: const Key('exam-not-ready'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: LxColors.explainBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '还有 ${readiness.remainingLessons} 课没学完，先去学会更稳；也可以先试试。',
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ),
              if (lastAttempt != null) ...[
                const SizedBox(height: 12),
                Text(
                  '上次成绩：${lastAttempt!.score} 分',
                  key: const Key('exam-last-score'),
                  style: const TextStyle(fontSize: 16),
                ),
              ],
              const SizedBox(height: 20),
              if (hasDraft && onResumeDraft != null) ...[
                FilledButton(
                  key: const Key('exam-resume'),
                  style: _bigButton,
                  onPressed: onResumeDraft,
                  child: const Text('继续上次没做完的'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('exam-start'),
                  style: _bigButton,
                  onPressed: onStart,
                  child: const Text('重新开始'),
                ),
              ] else
                FilledButton(
                  key: const Key('exam-start'),
                  style: _bigButton,
                  onPressed: onStart,
                  child: Text(readiness.ready ? '开始考试' : '先试试'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 宽屏时把内容收窄到便于阅读的宽度并居中（手机不受影响）。
class _Narrow extends StatelessWidget {
  const _Narrow({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child,
        ),
      );
}

final ButtonStyle _bigButton = ButtonStyle(
  minimumSize: WidgetStateProperty.all(
    const Size.fromHeight(UiTokens.primaryButtonHeight),
  ),
);

// ───────────────────────── 作答页 ─────────────────────────

class ExamPaperPage extends StatefulWidget {
  const ExamPaperPage({
    super.key,
    required this.controller,
    required this.title,
    required this.onSubmitted,
    this.questionBuilder,
    this.onBack,
  });
  final ExamController controller;
  final String title;
  final void Function(ExamResult result) onSubmitted;
  final ExamQuestionBuilder? questionBuilder;
  final VoidCallback? onBack;

  @override
  State<ExamPaperPage> createState() => _ExamPaperPageState();
}

class _ExamPaperPageState extends State<ExamPaperPage> {
  ExamController get c => widget.controller;
  final _text = TextEditingController();
  String? _textFor;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    _text.dispose();
    super.dispose();
  }

  void _onChange() => setState(() {});

  Future<void> _confirmSubmit() async {
    final left = c.unansweredNumbers;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('要交卷了吗？'),
        content: Text(
          left.isEmpty
              ? '所有题都答了，交卷后会给分数。'
              : '还有 ${left.length} 题没答（第 ${left.join('、')} 题）。没答的按答错算，要回去答吗？',
        ),
        actions: [
          TextButton(
            key: const Key('exam-back-to-answer'),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('回去答题'),
          ),
          FilledButton(
            key: const Key('exam-confirm-submit'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('交卷'),
          ),
        ],
      ),
    );
    if (ok == true) widget.onSubmitted(c.submit());
  }

  @override
  Widget build(BuildContext context) {
    final q = c.current;
    final given = c.answerOf(q.id);
    final last = c.index == c.total - 1;
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        leading:
            widget.onBack == null ? null : BackButton(onPressed: widget.onBack),
      ),
      body: SafeArea(
        child: _Narrow(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Text(
                      '第 ${c.index + 1}/${c.total} 题',
                      key: const Key('exam-progress'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '已答 ${c.answeredCount}/${c.total}',
                      key: const Key('exam-answered'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(UiTokens.pagePadding),
                  children: [
                    Text(
                      q.prompt,
                      key: const Key('exam-prompt'),
                      style: const TextStyle(fontSize: 18, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    widget.questionBuilder?.call(
                          context,
                          q,
                          given,
                          (a) => _setAnswer(q, a),
                        ) ??
                        _generic(q, given),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('exam-prev'),
                        onPressed: c.index == 0 ? null : c.prev,
                        child: const Text('上一题'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: last
                          ? FilledButton(
                              key: const Key('exam-submit'),
                              onPressed: _confirmSubmit,
                              child: const Text('交卷'),
                            )
                          : FilledButton(
                              key: const Key('exam-next'),
                              onPressed: c.next,
                              child: const Text('下一题'),
                            ),
                    ),
                    if (!last) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('exam-submit'),
                          onPressed: _confirmSubmit,
                          child: const Text('交卷'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setAnswer(ExamQuestion q, List<String> a) {
    for (final s in a) {
      c.choose(q.id, s);
    }
  }

  /// 通用渲染：有选项按选项（选中只变色，不判对错）；没有选项用文字框。
  Widget _generic(ExamQuestion q, List<String> given) {
    if (q.options.isEmpty) {
      if (_textFor != q.id) {
        _textFor = q.id;
        _text.text = given.isEmpty ? '' : given.first;
      }
      return TextField(
        key: const Key('exam-text'),
        controller: _text,
        style: const TextStyle(fontSize: 18),
        decoration: const InputDecoration(
          hintText: '把答案写在这里',
          border: OutlineInputBorder(),
        ),
        onChanged: (v) => c.setText(q.id, v),
      );
    }
    final multi = q.answers.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (multi)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('可以选多个', style: TextStyle(fontSize: 14)),
          ),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              key: Key('exam-option-$i'),
              label: q.options[i],
              selected: given.contains(q.options[i]),
              onTap: () => c.choose(q.id, q.options[i]),
            ),
          ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: UiTokens.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE4EBFF) : Colors.white,
              border: Border.all(
                color: selected ? LxColors.brandStart : LxColors.outline,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Text(label, style: const TextStyle(fontSize: 17, height: 1.4)),
          ),
        ),
      );
}

// ───────────────────────── 结果页 ─────────────────────────

class ExamResultPage extends StatelessWidget {
  const ExamResultPage({
    super.key,
    required this.title,
    required this.spec,
    required this.paper,
    required this.result,
    required this.onStudyLesson,
    required this.onRetake,
    required this.onRetakeWeak,
    required this.onExit,
    this.onNextPart,
  });

  final String title;
  final ExamSpec spec;
  final ExamPaper paper;
  final ExamResult result;

  /// 单元分上、下次考时，「考下一部分」。最后一部分或不分部分时为 null 不显示。
  final VoidCallback? onNextPart;

  /// 「回去补学」：按课编号跳到该课学习页。
  final void Function(String lessonId) onStudyLesson;

  /// 换题重考（全部）。
  final VoidCallback onRetake;

  /// 只考没掌握的知识点。
  final void Function(Set<String> kpIds) onRetakeWeak;
  final VoidCallback onExit;

  ExamKnowledgePoint? _kp(String id) {
    for (final u in spec.units) {
      for (final p in u.points) {
        if (p.kpId == id) return p;
      }
    }
    return null;
  }

  /// 本范围内这次没考到的知识点（不算掌握，也不算没掌握）。
  List<ExamKnowledgePoint> get notTested {
    final tested = {for (final k in result.perKp) k.kpId};
    return [
      for (final u in spec.unitsIn(paper.scope))
        for (final p in u.points)
          if (!tested.contains(p.kpId)) p,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final weak = result.unmasteredKpIds;
    final skipped = notTested;
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
      body: SafeArea(
        child: _Narrow(
          child: ListView(
            padding: const EdgeInsets.all(UiTokens.pagePadding),
            children: [
              Center(
                child: Text(
                  '${result.score} 分',
                  key: const Key('exam-score'),
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Center(
                child: Text(
                  examLevelLabel(result.level),
                  key: const Key('exam-level'),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(height: 4),
              if (paper.partCount > 1)
                Center(
                  child: Text(
                    '第 ${paper.part + 1}/${paper.partCount} 部分',
                    key: const Key('exam-part'),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              Center(
                child: Text(
                  '答对 ${result.items.where((i) => i.correct).length}/${result.items.length} 题',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '各知识点',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final k in result.perKp) _kpRow(k),
              if (skipped.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  key: const Key('exam-not-tested'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: LxColors.explainBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '这次没考到',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        '这些知识点这次没出题，不算掌握，也不算没掌握。',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      for (final p in skipped)
                        Text(
                          '· ${p.name}',
                          style: const TextStyle(fontSize: 14),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                '每题讲解',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < result.items.length; i++)
                _itemTile(i, result.items[i]),
              const SizedBox(height: 20),
              if (weak.isNotEmpty)
                OutlinedButton(
                  key: const Key('exam-retake-weak'),
                  style: _bigButton,
                  onPressed: () => onRetakeWeak(weak.toSet()),
                  child: const Text('只考没掌握的'),
                ),
              if (weak.isNotEmpty) const SizedBox(height: 12),
              if (onNextPart != null) ...[
                FilledButton(
                  key: const Key('exam-next-part'),
                  style: _bigButton,
                  onPressed: onNextPart,
                  child: const Text('考下一部分'),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                key: const Key('exam-retake'),
                style: _bigButton,
                onPressed: onRetake,
                child: const Text('换一套题再考'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('exam-exit'),
                style: _bigButton,
                onPressed: onExit,
                child: const Text('回去'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpRow(ExamKpResult k) {
    final kp = _kp(k.kpId);
    final name = kp?.name ?? k.kpId;
    return Container(
      key: Key('exam-kp-${k.kpId}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: k.mastered ? LxColors.correctBg : LxColors.explainBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${k.correct}/${k.total} 题对 · ${k.mastered ? '掌握了' : '还没掌握'}',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          if (!k.mastered && kp != null)
            TextButton(
              key: Key('exam-study-${k.kpId}'),
              onPressed: () => onStudyLesson(kp.lessonId),
              child: const Text('回去补学'),
            ),
        ],
      ),
    );
  }

  Widget _itemTile(int i, ExamItemResult it) {
    final q = it.question;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        key: Key('exam-item-$i'),
        title: Text(
          '第 ${i + 1} 题 ${it.correct ? '✓ 对' : '✗ 错'}',
          style: const TextStyle(fontSize: 16),
        ),
        subtitle: Text(q.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q.prompt, style: const TextStyle(fontSize: 16, height: 1.5)),
          const SizedBox(height: 6),
          Text(
            '你的答案：${it.given.isEmpty ? '（没答）' : it.given.join('、')}',
            style: const TextStyle(fontSize: 16),
          ),
          Text(
            '正确答案：${q.answers.join('、')}',
            style: const TextStyle(fontSize: 16),
          ),
          if (q.explanation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              q.explanation,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}
