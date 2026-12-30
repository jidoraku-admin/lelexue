import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/build_loader.dart';
import '../../content/build_run_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import 'build_button_theme.dart';
import 'kind_hint.dart';
import 'run_stage.dart';
import '../report_entry.dart';

/// C-R4 搭建加「试运行」：装好后点「试运行」，装置按装配结果出现现象。
/// 判定仍用 [DragBuildEngine.submit]；首次提交计一次作答，重试只给反馈，不扣分、不计时。
class BuildRunPage extends StatefulWidget {
  const BuildRunPage({
    super.key,
    required this.scoring,
    required this.question,
    required this.run,
  });

  final ChemistryScoring scoring;
  final BuildQuestion question;
  final BuildRunSpec run;

  @override
  State<BuildRunPage> createState() => _BuildRunPageState();
}

class _BuildRunPageState extends State<BuildRunPage> {
  late final DragBuildEngine _engine;
  late bool _ready;
  RunOutcome? _outcome;
  bool _firstTry = false;
  bool _showSettlement = false;
  String? _kindHint;

  @override
  void initState() {
    super.initState();
    _ready = widget.question.safety.isEmpty;
    _engine = DragBuildEngine()
      ..start(widget.question.toConfig(onAnswer: (_) {}, onResult: _onResult));
  }

  void _onResult(BuildResult r) {
    if (r.attempt == 1) {
      _firstTry = r.completed;
      widget.scoring.recordAnswer(
        knowledgePointId: widget.question.knowledgePointId,
        level: widget.question.level,
        newContext: widget.question.level == 3,
        correct: r.completed,
        answeredAt: DateTime.now().toUtc(),
        questionId: widget.question.id,
      );
    }
    _outcome = resolveRun(widget.question, _engine.placements, widget.run);
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  String _slotName(String slotId) {
    final i = widget.question.slots.indexWhere((s) => s.id == slotId);
    // 数据里写了槽名（如「盛水的容器」）就用槽名，否则才叫「第 N 处」。
    return widget.question.slots[i < 0 ? 0 : i].label ?? '第 ${i + 1} 处';
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    if (!_ready) {
      return LessonScaffold(
        subject: 'chemistry',
        title: q.displayTitle,
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '安全提示：${q.safety}',
                style: const TextStyle(color: LxColors.text),
              ),
              const SizedBox(height: 16),
              LxButton.primary(
                onPressed: () => setState(() => _ready = true),
                label: '我读完了',
              ),
            ],
          ),
        ),
      );
    }
    if (_showSettlement) {
      // C-IN-84：装对后进统一结算页（乐乐、星级随首次正确率、下一步）。
      return LessonScaffold(
        subject: 'chemistry',
        title: q.displayTitle,
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          // C-IN-88：先错后对不低于 2 星（3/5 = 60%），一次就对 3 星。
          firstTryCorrect: _firstTry ? 1 : 3,
          total: _firstTry ? 1 : 5,
          learned: [
            SettlementLearnedItem(
              title: q.displayTitle,
              explanation: q.explain,
            ),
          ],
          onReplay: () => setState(() {
            _showSettlement = false;
            _outcome = null;
          }),
        ),
      );
    }
    final o = _outcome;
    return LessonScaffold(
      subject: 'chemistry',
      title: q.displayTitle,
      report: ChemReportButton(targetId: q.title, questionId: q.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BuildButtonTheme(
              child: WrongKindHintListener(
                engine: _engine,
                onWrongKind: (t) => setState(() => _kindHint = t),
                child: DragBuildView(
                  engine: _engine,
                  submitLabel: '试运行',
                  onSubmitted: (_) => setState(() => _kindHint = null),
                ),
              ),
            ),
            if (o != null) ...[
              const SizedBox(height: 12),
              RunStage(
                key: ValueKey(
                  '${o.ok}-${o.scene.sceneKey}-${o.reasons.length}',
                ),
                sceneKey: o.scene.sceneKey,
                caption: o.scene.caption,
              ),
              if (o.ok) ...[
                FeedbackSheet.correct(message: '装置运行正常。${q.explain}'),
                const SizedBox(height: 8),
                LxButton.primary(
                  key: const Key('run-to-settlement'),
                  onPressed: () => setState(() => _showSettlement = true),
                  label: UxLabels.viewResult,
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
                Container(
                  key: const Key('build-fail-tip'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: LxColors.explainBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '装置还没运行成功，直接调整零件再试试（成绩按第一次算）。',
                    style: const TextStyle(color: LxColors.text),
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
            const SizedBox(height: 8),
            const Text(
              '仅作教材实验示意，不在家操作',
              style: TextStyle(color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
