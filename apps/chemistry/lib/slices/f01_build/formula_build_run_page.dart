import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/build_loader.dart';
import '../../content/build_run_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'build_button_theme.dart';
import 'kind_hint.dart';

/// 搭分子连做：一个入口连着做几关（第四单元课题3「物质组成的表示」），
/// 每关目标常驻台面，拖零件搭好后点「检查」，对了看原子拼成分子，点「下一关」直接进下一关。
/// 每关首次检查计一次作答，之后重试只给提示，不扣分、不计时。
/// 化学适配层，沿用共通拖拽搭建引擎，不改共通代码。
class FormulaBuildRunPage extends StatefulWidget {
  const FormulaBuildRunPage({
    super.key,
    required this.scoring,
    required this.questions,
    required this.runs,
  }) : assert(questions.length > 0);

  final ChemistryScoring scoring;
  final List<BuildQuestion> questions;
  final Map<String, BuildRunSpec> runs;

  @override
  State<FormulaBuildRunPage> createState() => _FormulaBuildRunPageState();
}

class _FormulaBuildRunPageState extends State<FormulaBuildRunPage> {
  int _index = 0;
  int _right = 0;

  void _next(bool firstTryCorrect) => setState(() {
    if (firstTryCorrect) _right++;
    _index++;
  });

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    if (_index >= qs.length) {
      return LessonScaffold(
        subject: 'chemistry',
        title: '搭分子',
        report: const ChemReportButton(targetId: '搭分子'),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _right,
          total: qs.length,
          learned: [
            for (final q in qs)
              SettlementLearnedItem(
                title: q.displayTitle,
                explanation: q.explain,
              ),
          ],
        ),
      );
    }
    final q = qs[_index];
    return _FormulaStep(
      key: ValueKey(q.id),
      scoring: widget.scoring,
      question: q,
      run: widget.runs[buildRunKey(q)]!,
      runLabel: '第 ${_index + 1} / ${qs.length} 关',
      isLast: _index == qs.length - 1,
      onDone: _next,
    );
  }
}

class _FormulaStep extends StatefulWidget {
  const _FormulaStep({
    super.key,
    required this.scoring,
    required this.question,
    required this.run,
    required this.runLabel,
    required this.isLast,
    required this.onDone,
  });

  final ChemistryScoring scoring;
  final BuildQuestion question;
  final BuildRunSpec run;
  final String runLabel;
  final bool isLast;
  final void Function(bool firstTryCorrect) onDone;

  @override
  State<_FormulaStep> createState() => _FormulaStepState();
}

class _FormulaStepState extends State<_FormulaStep> {
  late final DragBuildEngine _engine;
  RunOutcome? _outcome;
  Map<String, int> _built = const {};
  bool _firstTry = false;
  int _tries = 0;
  String? _kindHint;

  @override
  void initState() {
    super.initState();
    _engine = DragBuildEngine()
      ..start(widget.question.toConfig(onAnswer: (_) {}, onResult: _onResult));
  }

  void _onResult(BuildResult r) {
    final q = widget.question;
    if (r.attempt == 1) {
      _firstTry = r.completed;
      widget.scoring.recordAnswer(
        knowledgePointId: q.knowledgePointId,
        level: q.level,
        newContext: q.level == 3,
        correct: r.completed,
        answeredAt: DateTime.now().toUtc(),
        questionId: q.id,
      );
    }
    final placed = _engine.placements;
    final built = <String, int>{};
    for (final partId in placed.values) {
      q.partAtoms[partId]?.forEach((el, n) => built[el] = (built[el] ?? 0) + n);
    }
    _built = built;
    _tries++;
    _outcome = resolveRun(q, placed, widget.run);
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  String _slotName(String slotId) =>
      widget.question.slots.firstWhere((s) => s.id == slotId).label ?? slotId;

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final t = q.target!;
    final o = _outcome;
    return LessonScaffold(
      subject: 'chemistry',
      title: q.displayTitle,
      report: ChemReportButton(targetId: q.title, questionId: q.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.runLabel, key: const Key('formula-run-label')),
            const SizedBox(height: 8),
            _TargetCard(target: t),
            const SizedBox(height: 8),
            BuildButtonTheme(
              child: WrongKindHintListener(
                engine: _engine,
                onWrongKind: (m) => setState(() => _kindHint = m),
                child: DragBuildView(
                  engine: _engine,
                  submitLabel: '检查',
                  onSubmitted: (_) => setState(() => _kindHint = null),
                ),
              ),
            ),
            if (o != null) ...[
              const SizedBox(height: 12),
              _MoleculeStage(
                key: ValueKey('stage-$_tries-${o.ok}'),
                atoms: _built,
                target: t.atoms,
                merged: o.ok,
              ),
              if (o.ok) ...[
                const SizedBox(height: 8),
                FeedbackSheet.correct(
                  message: _firstTry
                      ? '搭对了！${q.explain}'
                      : '调整之后搭对了。${q.explain}',
                ),
                const SizedBox(height: 8),
                LxButton.primary(
                  key: const Key('formula-next'),
                  onPressed: () => widget.onDone(_firstTry),
                  label: widget.isLast ? UxLabels.viewResult : '下一关',
                ),
              ] else ...[
                for (final r in o.reasons)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${_slotName(r.slotId)}：${r.message}',
                      key: Key('run-reason-${r.slotId}'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                  ),
                const SizedBox(height: 6),
                Container(
                  key: const Key('build-fail-tip'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: LxColors.explainBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '搭出的粒子和目标还不一样，直接调整零件再检查（不扣分）。',
                    style: TextStyle(color: LxColors.text),
                  ),
                ),
              ],
            ],
            if (_kindHint != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _kindHint!,
                  key: const Key('build-kind-hint'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 目标卡：名称、化学式，加上用空心圆画出的目标分子轮廓。
class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.target});
  final MoleculeTarget target;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('formula-target'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LxColors.explainBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            height: 56,
            child: CustomPaint(
              painter: _AtomsPainter(
                atoms: target.atoms,
                spread: 0,
                ghost: true,
                radius: 15,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '目标：搭出 1 个${target.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: LxColors.text,
                  ),
                ),
                Text(
                  '化学式 ${target.formula}',
                  style: const TextStyle(color: LxColors.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 检查后的画面：搭出来的原子。搭对了，散开的原子向中间靠拢拼成分子；
/// 没搭对，原子保持散开，和目标放在一起对照。
class _MoleculeStage extends StatelessWidget {
  const _MoleculeStage({
    super.key,
    required this.atoms,
    required this.target,
    required this.merged,
  });
  final Map<String, int> atoms;
  final Map<String, int> target;
  final bool merged;

  @override
  Widget build(BuildContext context) {
    final label = merged
        ? '原子靠拢，拼成了分子'
        : atoms.isEmpty
        ? '台面上还没有原子'
        : '搭出的原子（和目标不一样）';
    return Container(
      key: Key('molecule-stage-${merged ? 'ok' : 'fail'}'),
      height: 130,
      decoration: BoxDecoration(
        color: merged ? LxColors.correctBg : LxColors.background,
        border: Border.all(color: LxColors.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeInOut,
              builder: (_, t, _) => CustomPaint(
                size: Size.infinite,
                painter: _AtomsPainter(
                  atoms: atoms,
                  spread: merged ? 1 - t : 1,
                  ghost: false,
                  radius: 20,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(label, style: const TextStyle(color: LxColors.text)),
          ),
        ],
      ),
    );
  }
}

const Map<String, Color> _atomColors = {
  'H': LxColors.starOff,
  'O': LxColors.brandAccent,
  'C': LxColors.textSecondary,
  'S': LxColors.sun,
  'P': LxColors.correct,
};

/// 把原子画成一排圆：[spread]=0 紧挨成团，=1 彼此分开；[ghost] 只画空心轮廓。
class _AtomsPainter extends CustomPainter {
  _AtomsPainter({
    required this.atoms,
    required this.spread,
    required this.ghost,
    required this.radius,
  });
  final Map<String, int> atoms;
  final double spread;
  final bool ghost;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final list = <String>[
      for (final e in atoms.entries)
        for (var i = 0; i < e.value; i++) e.key,
    ];
    if (list.isEmpty) return;
    final n = list.length;
    // 每行最多 5 个，多了换行；紧凑时圆挨着，分开时拉开间距。
    final perRow = math.min(n, 5);
    final rows = (n / perRow).ceil();
    final gap = radius * (1.7 + 1.3 * spread);
    final maxW = size.width - radius * 2;
    final step = perRow > 1 ? math.min(gap, maxW / (perRow - 1)) : 0.0;
    for (var i = 0; i < n; i++) {
      final row = i ~/ perRow;
      final inRow = math.min(perRow, n - row * perRow);
      final col = i % perRow;
      final x = size.width / 2 + (col - (inRow - 1) / 2) * step;
      final y =
          size.height / 2 +
          (row - (rows - 1) / 2) * radius * 1.7 +
          (spread > 0 ? math.sin(i * 1.7) * radius * 0.5 * spread : 0);
      final c = Offset(x, y);
      final color = _atomColors[list[i]] ?? LxColors.outline;
      if (ghost) {
        canvas.drawCircle(
          c,
          radius,
          Paint()
            ..color = LxColors.textSecondary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        canvas.drawCircle(c, radius, Paint()..color = color);
        canvas.drawCircle(
          c,
          radius,
          Paint()
            ..color = LxColors.text
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      final tp = TextPainter(
        text: TextSpan(
          text: list[i],
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: radius * 0.9,
            fontWeight: FontWeight.w700,
            color: ghost ? LxColors.textSecondary : LxColors.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_AtomsPainter old) =>
      old.spread != spread ||
      old.atoms != atoms ||
      old.ghost != ghost ||
      old.radius != radius;
}
