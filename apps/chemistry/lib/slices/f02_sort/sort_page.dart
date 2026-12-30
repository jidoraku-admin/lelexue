import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/display_name.dart';
import '../../content/sort_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// F-02 实验步骤排序页（化学适配层）。无倒计时；首次提交计一次作答（一次成功才算正确），
/// 之后重试只给反馈，不再计入。安全步骤错位时弹原理提示；在位/不在位由框架用图标加文字区分。
class SortPage extends StatefulWidget {
  const SortPage({super.key, required this.scoring, required this.question});

  final ChemistryScoring scoring;
  final SortQuestion question;

  @override
  State<SortPage> createState() => _SortPageState();
}

class _SortPageState extends State<SortPage> {
  late final SortEngine _engine;
  late bool _ready;
  String? _tip;
  String? _result;
  bool _passed = false;
  bool _firstTry = false;

  @override
  void initState() {
    super.initState();
    _ready = widget.question.safety.isEmpty;
    _engine = SortEngine()
      ..start(widget.question.toConfig(onAnswer: (_) {}, onResult: _onResult));
  }

  void _onResult(SortResult r) {
    if (r.attempt == 1) {
      _firstTry = r.completed;
      widget.scoring.recordAnswer(
        knowledgePointId: widget.question.knowledgePointId,
        level: widget.question.level,
        correct: r.completed,
        answeredAt: DateTime.now().toUtc(),
        questionId: widget.question.id,
        newContext: widget.question.level == 3,
      );
    }
    _tip = r.misplacedCritical.isNotEmpty ? widget.question.criticalTip : null;
    _passed = r.completed;
    _result = r.completed
        ? '顺序正确（第 ${r.attempt} 次）。${widget.question.explain}'
        : '${_misplacedText(r)}一次就排对 3 星，调整后排对至少 2 星。';
  }

  /// 指出哪几步还不在位（用卡片上的文字），不直接说正确位置。
  String _misplacedText(SortResult r) {
    final labels = <String>[
      for (final it in widget.question.items)
        if (r.inPlace[it.id] == false) '「${it.label}」',
    ];
    if (labels.isEmpty) return '还有步骤不在位，再试试。';
    return '这几步还不在位：${labels.join('、')}，再想想它们该排在哪里。';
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
        title: displayName(q.title),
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
    if (_passed) {
      return LessonScaffold(
        subject: 'chemistry',
        title: displayName(q.title),
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          // 一次排对 3 星；调整后排对至少 2 星（3/5），与页面提示一致。
          firstTryCorrect: _firstTry ? 1 : 3,
          total: _firstTry ? 1 : 5,
          learned: [
            SettlementLearnedItem(title: '这一关排序', explanation: q.explain),
            if (q.criticalTip.isNotEmpty)
              SettlementLearnedItem(title: '安全提示', explanation: q.criticalTip),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: displayName(q.title),
      report: ChemReportButton(targetId: q.title, questionId: q.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SortOrderView(engine: _engine, onSubmitted: (_) => setState(() {})),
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
