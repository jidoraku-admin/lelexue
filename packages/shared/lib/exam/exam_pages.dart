/// 考试页面（S-82-b）：入口页、作答页、结果页。依据 unit-exam.md 第 3 节。
/// 作答中不显示任何对错；结果页才给分数、讲解、没掌握的知识点与补学入口。
library exam_pages;

import 'package:material_ui/material_ui.dart';

import '../widgets/lx_ui.dart';
import '../widgets/mascot.dart';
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

// ───────────────────────── 版面 ─────────────────────────

/// 宽屏（≥1000）用左右两栏。
bool _isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 1000;

/// 版心：<800 铺满；800–999 最宽 960；1000–1599 最宽 1200；≥1600 最宽 1580 并整体放大 1.15。
class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final maxW = w >= 1600 ? 1580.0 : w >= 1000 ? 1200.0 : w >= 800 ? 960.0 : double.infinity;
    final scale = w >= 1600 ? 1.15 : 1.0;
    Widget c = ConstrainedBox(
      key: const Key('exam-frame'),
      constraints: BoxConstraints(maxWidth: maxW),
      child: child,
    );
    if (scale != 1.0) {
      c = MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1) * scale)),
        child: c,
      );
    }
    return Align(alignment: Alignment.topCenter, child: c);
  }
}

final ButtonStyle _bigButton = ButtonStyle(
  minimumSize: WidgetStateProperty.all(
    const Size.fromHeight(UiTokens.primaryButtonHeight),
  ),
);

BoxDecoration _card([Color color = Colors.white]) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(UiTokens.cardRadius),
      border: Border.all(color: LxColors.outline),
    );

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
    this.subjectCode,
    this.kindCounts,
  });

  final ExamScope scope;
  final String title;
  final ExamSpec spec;
  final ExamReadiness readiness;
  final ExamAttempt? lastAttempt;

  /// 本场范围内题库的题型分布（ExamQuestion.kind → 题数）。只供展示；null 或空表示不显示。
  /// 是题库里范围内各题型的数量，不是某一份卷子的题数（卷子点「开始」才按种子组出来）。
  final Map<String, int>? kindCounts;
  final bool hasDraft;
  final VoidCallback onStart;
  final VoidCallback? onResumeDraft;
  final VoidCallback? onBack;

  /// 学科插画编码（english/math/chinese/physics/chemistry）；null 不显示。
  final String? subjectCode;

  String get _range {
    final us = spec.unitsIn(scope);
    if (us.isEmpty) return '';
    if (us.length == 1) return us.first.title;
    return '${us.first.title} 到 ${us.last.title}（共 ${us.length} 个单元）';
  }

  @override
  Widget build(BuildContext context) {
    final d = spec.defaults;
    final count = d.count(scope.kind), minutes = d.minutes(scope.kind);
    final wide = _isWide(context);
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          examKindLabel(scope.kind),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (_range.isNotEmpty)
          Text(
            '考试范围：$_range',
            key: const Key('exam-range'),
            style: const TextStyle(fontSize: 18, height: 1.5),
          ),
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
        const SizedBox(height: 12),
        Text(
          lastAttempt == null ? '还没考过，这是第一次。' : '上次成绩：${lastAttempt!.score} 分',
          key: const Key('exam-last-score'),
          style: const TextStyle(fontSize: 16),
        ),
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
    );
    final art = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Mascot(MascotPose.cheer, size: 160),
        if (subjectCode != null && kSubjectIllustrationCodes.contains(subjectCode))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SubjectIllustration(subjectCode!, size: 96),
          ),
      ],
    );
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: onBack == null ? null : BackButton(onPressed: onBack),
      ),
      body: SafeArea(
        child: _Frame(
          child: ListView(
            padding: const EdgeInsets.all(UiTokens.pagePadding),
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: info),
                    const SizedBox(width: 32),
                    Expanded(flex: 5, child: Center(child: art)),
                  ],
                )
              else ...[
                Center(child: art),
                const SizedBox(height: 12),
                info,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── 作答页 ─────────────────────────

class ExamPaperPage extends StatefulWidget {
  const ExamPaperPage({
    super.key,
    required this.controller,
    required this.title,
    required this.onSubmitted,
    this.questionBuilder,
    this.figureBuilder,
    this.onBack,
  });
  final ExamController controller;
  final String title;
  final void Function(ExamResult result) onSubmitted;
  final ExamQuestionBuilder? questionBuilder;

  /// 题干下方的配图（图形题、线段图等，用代码画）；返回 null 则不显示。
  final Widget? Function(BuildContext context, ExamQuestion question)?
      figureBuilder;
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

  /// 答题卡：题号一格一格，已答实心、未答空心、当前加粗边；点了跳到那题。
  Widget _sheet({VoidCallback? afterJump}) => Column(
        key: const Key('exam-sheet'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '答题卡 · 已答 ${c.answeredCount}/${c.total}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text('实心是已答，空心是没答，点题号可以跳过去。', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < c.total; i++)
                _SheetDot(
                  key: Key('exam-sheet-$i'),
                  number: i + 1,
                  answered: c.answerOf(c.paper.questions[i].id).isNotEmpty,
                  current: i == c.index,
                  onTap: () {
                    c.goTo(i);
                    afterJump?.call();
                  },
                ),
            ],
          ),
        ],
      );

  void _openSheet() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => AnimatedBuilder(
          animation: c,
          builder: (_, __) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: _sheet(afterJump: () => Navigator.pop(ctx)),
              ),
            ),
          ),
        ),
      );

  Widget _nav(bool last) => Row(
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
      );

  @override
  Widget build(BuildContext context) {
    final q = c.current;
    final given = c.answerOf(q.id);
    final last = c.index == c.total - 1;
    final wide = _isWide(context);
    final figure = widget.figureBuilder?.call(context, q);
    final body = ListView(
      padding: const EdgeInsets.all(UiTokens.pagePadding),
      children: [
        Container(
          padding: EdgeInsets.all(wide ? 24 : 16),
          decoration: _card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                q.prompt,
                key: const Key('exam-prompt'),
                style: TextStyle(fontSize: wide ? 22 : 18, height: 1.6),
              ),
              if (figure != null) ...[
                const SizedBox(height: 12),
                Center(child: figure),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        widget.questionBuilder?.call(context, q, given, (a) => _setAnswer(q, a)) ??
            _generic(q, given, wide),
      ],
    );
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        leading:
            widget.onBack == null ? null : BackButton(onPressed: widget.onBack),
      ),
      body: SafeArea(
        child: _Frame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '第 ${c.index + 1}/${c.total} 题',
                        key: const Key('exam-progress'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '已答 ${c.answeredCount}/${c.total}',
                      key: const Key('exam-answered'),
                      style: const TextStyle(fontSize: 14),
                    ),
                    if (!wide) ...[
                      const SizedBox(width: 8),
                      OutlinedButton(
                        key: const Key('exam-sheet-open'),
                        onPressed: _openSheet,
                        child: const Text('答题卡'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: body),
                          Container(
                            width: 360,
                            margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                            padding: const EdgeInsets.all(16),
                            decoration: _card(),
                            child: SingleChildScrollView(child: _sheet()),
                          ),
                        ],
                      )
                    : body,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _nav(last),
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
  Widget _generic(ExamQuestion q, List<String> given, bool wide) {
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
              big: wide,
              selected: given.contains(q.options[i]),
              onTap: () => c.choose(q.id, q.options[i]),
            ),
          ),
      ],
    );
  }
}

class _SheetDot extends StatelessWidget {
  const _SheetDot({
    super.key,
    required this.number,
    required this.answered,
    required this.current,
    required this.onTap,
  });
  final int number;
  final bool answered, current;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '第 $number 题${answered ? '，已答' : '，没答'}',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: UiTokens.minTouch,
            height: UiTokens.minTouch,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: answered ? LxColors.brandStart : Colors.white,
              border: Border.all(
                color: current ? LxColors.brandAccent : LxColors.brandStart,
                width: current ? 3 : 1.5,
              ),
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: answered ? Colors.white : LxColors.brandStart,
              ),
            ),
          ),
        ),
      );
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.big = false,
  });
  final String label;
  final bool selected;
  final bool big;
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
            constraints: BoxConstraints(minHeight: big ? 64 : UiTokens.minTouch),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: big ? 16 : 12),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE4EBFF) : Colors.white,
              border: Border.all(
                color: selected ? LxColors.brandStart : LxColors.outline,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: TextStyle(fontSize: big ? 20 : 17, height: 1.4)),
          ),
        ),
      );
}

// ───────────────────────── 结果页 ─────────────────────────

class ExamResultPage extends StatefulWidget {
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
    this.figureBuilder,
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

  /// 讲解里题干的配图（与作答页同一个）。
  final Widget? Function(BuildContext context, ExamQuestion question)?
      figureBuilder;

  @override
  State<ExamResultPage> createState() => _ExamResultPageState();
}

class _ExamResultPageState extends State<ExamResultPage> {
  bool _showAll = false;
  ExamSpec get spec => widget.spec;
  ExamResult get result => widget.result;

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
      for (final u in spec.unitsIn(widget.paper.scope))
        for (final p in u.points)
          if (!tested.contains(p.kpId)) p,
    ];
  }

  String get _encourage {
    final s = result.score;
    if (s >= 80) return '太棒了！这次考得很稳，继续保持。';
    if (s >= 60) return '不错，已经达标了！把下面几个小地方补一补会更好。';
    return '没关系，考试就是用来找到要补的地方。先从下面几个开始，补完再来一次。';
  }

  @override
  Widget build(BuildContext context) {
    final weakKps = [for (final k in result.perKp) if (!k.mastered) k];
    final okKps = [for (final k in result.perKp) if (k.mastered) k];
    final wide = _isWide(context);

    final summary = Container(
      padding: const EdgeInsets.all(20),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Mascot(
              result.score >= 60 ? MascotPose.happy : MascotPose.cheer,
              size: 96,
            ),
          ),
          Center(
            child: Text(
              '${result.score} 分',
              key: const Key('exam-score'),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800),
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
          if (widget.paper.partCount > 1)
            Center(
              child: Text(
                '第 ${widget.paper.part + 1}/${widget.paper.partCount} 部分',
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
          const SizedBox(height: 12),
          Text(
            _encourage,
            key: const Key('exam-encourage'),
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
          if (weakKps.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '先补这几个：${[
                for (final k in weakKps.take(3)) _kp(k.kpId)?.name ?? k.kpId,
              ].join('、')}',
              key: const Key('exam-first-fix'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.5),
            ),
          ],
          const SizedBox(height: 16),
          if (weakKps.isNotEmpty) ...[
            OutlinedButton(
              key: const Key('exam-retake-weak'),
              style: _bigButton,
              onPressed: () => widget.onRetakeWeak(result.unmasteredKpIds.toSet()),
              child: const Text('只考没掌握的'),
            ),
            const SizedBox(height: 12),
          ],
          if (widget.onNextPart != null) ...[
            FilledButton(
              key: const Key('exam-next-part'),
              style: _bigButton,
              onPressed: widget.onNextPart,
              child: const Text('考下一部分'),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton(
            key: const Key('exam-retake'),
            style: _bigButton,
            onPressed: widget.onRetake,
            child: const Text('换一套题再考'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('exam-exit'),
            style: _bigButton,
            onPressed: widget.onExit,
            child: const Text('回去'),
          ),
        ],
      ),
    );

    final skipped = notTested;
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('各知识点',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final k in weakKps) _kpRow(k),
        if (okKps.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('exam-ok-kps'),
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: weakKps.isEmpty,
              title: Text(
                '这次答对了的知识点（${okKps.length}）',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              children: [for (final k in okKps) _kpRow(k)],
            ),
          ),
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
                const Text('这次没考到',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const Text('这些知识点这次没出题，不算掌握，也不算没掌握。',
                    style: TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                for (final p in skipped)
                  Text('· ${p.name}', style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            const Text('每题讲解',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const Spacer(),
            SegmentedButton<bool>(
              key: const Key('exam-items-filter'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('只看错题')),
                ButtonSegment(value: true, label: Text('全部')),
              ],
              selected: {_showAll},
              onSelectionChanged: (s) => setState(() => _showAll = s.first),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ..._items(),
      ],
    );

    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        leading: BackButton(
          key: const Key('exam-result-back'),
          onPressed: widget.onExit,
        ),
      ),
      body: SafeArea(
        child: _Frame(
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 420,
                      child: ListView(
                        padding: const EdgeInsets.all(UiTokens.pagePadding),
                        children: [summary],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(UiTokens.pagePadding),
                        children: [detail],
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(UiTokens.pagePadding),
                  children: [summary, const SizedBox(height: 20), detail],
                ),
        ),
      ),
    );
  }

  List<Widget> _items() {
    final out = <Widget>[];
    for (var i = 0; i < result.items.length; i++) {
      if (_showAll || !result.items[i].correct) out.add(_itemTile(i, result.items[i]));
    }
    if (out.isEmpty) {
      out.add(const Padding(
        key: Key('exam-no-wrong'),
        padding: EdgeInsets.all(12),
        child: Text('这次全对，没有错题。想看讲解可以切到「全部」。',
            style: TextStyle(fontSize: 16)),
      ));
    }
    return out;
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
                Text(name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(
                  '${k.correct}/${k.total} 题对 · ${k.mastered ? '这次答对了' : '这次还需再练'}',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          if (!k.mastered && kp != null)
            TextButton(
              key: Key('exam-study-${k.kpId}'),
              onPressed: () => widget.onStudyLesson(kp.lessonId),
              child: const Text('回去补学'),
            ),
        ],
      ),
    );
  }

  Widget _itemTile(int i, ExamItemResult it) {
    final q = it.question;
    final fig = widget.figureBuilder?.call(context, q);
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
          if (fig != null) Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: fig)),
          const SizedBox(height: 6),
          Text('你的答案：${it.given.isEmpty ? '（没答）' : it.given.join('、')}',
              style: const TextStyle(fontSize: 16)),
          Text('正确答案：${q.answers.join('、')}', style: const TextStyle(fontSize: 16)),
          if (q.explanation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(q.explanation, style: const TextStyle(fontSize: 16, height: 1.5)),
          ],
        ],
      ),
    );
  }
}
