import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/build_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import 'build_button_theme.dart';
import 'kind_hint.dart';
import '../report_entry.dart';

/// F-01 拖拽搭建页（化学适配层）。无倒计时；首次提交计一次作答（一次成功才算正确），
/// 之后重试只给反馈，不再计入。关键槽位放错弹出原理安全提示，不渲染危险画面。
class BuildPage extends StatefulWidget {
  const BuildPage({super.key, required this.scoring, required this.question});

  final ChemistryScoring scoring;
  final BuildQuestion question;

  @override
  State<BuildPage> createState() => _BuildPageState();
}

class _BuildPageState extends State<BuildPage> {
  late final DragBuildEngine _engine;
  late bool _ready;
  String? _tip;
  String? _result;
  bool _passed = false;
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
    _tip = r.wrongCritical.isNotEmpty ? widget.question.criticalTip : null;
    _passed = r.completed;
    _result = r.completed
        ? '装配正确（第 ${r.attempt} 次）。${widget.question.explain}'
        : '还有槽位不对，再试试（成绩按第一次算）。';
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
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
      // C-IN-85：装对后进统一结算页。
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
            _engine.clear();
            _result = null;
            _tip = null;
            _passed = false;
          }),
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: q.displayTitle,
      report: ChemReportButton(targetId: q.title, questionId: q.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        // 底部留白，按钮不贴底。
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BuildButtonTheme(
              child: WrongKindHintListener(
                engine: _engine,
                onWrongKind: (t) => setState(() => _kindHint = t),
                child: DragBuildView(
                  engine: _engine,
                  onSubmitted: (_) => setState(() => _kindHint = null),
                ),
              ),
            ),
            if (_tip != null)
              Text('安全提示：$_tip', style: const TextStyle(color: LxColors.text)),
            if (_result != null)
              _passed
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FeedbackSheet.correct(message: _result!),
                        const SizedBox(height: 8),
                        LxButton.primary(
                          key: const Key('build-to-settlement'),
                          onPressed: () =>
                              setState(() => _showSettlement = true),
                          label: UxLabels.viewResult,
                        ),
                      ],
                    )
                  : Container(
                      key: const Key('build-fail-tip'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: LxColors.explainBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _result!,
                        style: const TextStyle(color: LxColors.text),
                      ),
                    ),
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
