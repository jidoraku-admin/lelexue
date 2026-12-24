import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/build_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import 'build_button_theme.dart';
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

  @override
  void initState() {
    super.initState();
    _ready = widget.question.safety.isEmpty;
    _engine = DragBuildEngine()
      ..start(widget.question.toConfig(onAnswer: (_) {}, onResult: _onResult));
  }

  void _onResult(BuildResult r) {
    if (r.attempt == 1) {
      widget.scoring.recordAnswer(
        knowledgePointId: widget.question.knowledgePointId,
        level: widget.question.level,
        correct: r.completed,
        answeredAt: DateTime.now().toUtc(),
        questionId: widget.question.id,
      );
    }
    _tip = r.wrongCritical.isNotEmpty ? widget.question.criticalTip : null;
    _passed = r.completed;
    _result = r.completed
        ? '装配正确（第 ${r.attempt} 次）。${widget.question.explain}'
        : '还有槽位不对，再试试（不扣分）。';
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
        report: ChemReportButton(targetId: q.title),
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
    return LessonScaffold(
      subject: 'chemistry',
      title: q.displayTitle,
      report: ChemReportButton(targetId: q.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BuildButtonTheme(
              child: DragBuildView(
                engine: _engine,
                onSubmitted: (_) => setState(() {}),
              ),
            ),
            if (_tip != null)
              Text('安全提示：$_tip', style: const TextStyle(color: LxColors.text)),
            if (_result != null)
              _passed
                  ? FeedbackSheet.correct(message: _result!)
                  : FeedbackSheet.explain(
                      message: _result!,
                      onContinue: () => setState(() => _result = null),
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
