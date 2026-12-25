import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/experiment_models.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 现象预测页（设计稿 §2.1）：安全提示读完才进入 → 选预测 → 看结果与解释。
/// 答错不扣分；结果以文字呈现（颜色之外附文字），无闪烁动效，动画键留给 CX-02。
class PredictionPage extends StatefulWidget {
  const PredictionPage({super.key, required this.experiment, this.onAnswered});

  final PredictionExperiment experiment;

  /// 作答后回调（是否答对），由调用方记入掌握事件。
  final void Function(bool correct)? onAnswered;

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> {
  late bool _safetyRead = !widget.experiment.needsSafetyGate;
  int? _selected;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '现象预测 ${e.id}',
      report: ChemReportButton(targetId: '现象预测 ${e.id}'),
      onClose: () => Navigator.of(context).maybePop(),
      body: _done
          ? ChemSettlement(
              firstTryCorrect: e.isCorrect(_selected!) ? 1 : 0,
              total: 1,
              learned: [
                SettlementLearnedItem(
                  title: '这次预测',
                  explanation: '结果是：${e.options[e.answerIndex]}。${e.explain}',
                ),
              ],
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: !_safetyRead
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '安全提示：${e.safety}',
                          key: const Key('safety-gate'),
                          style: const TextStyle(color: LxColors.text),
                        ),
                        const Spacer(),
                        LxButton.primary(
                          onPressed: () => setState(() => _safetyRead = true),
                          label: '我读完了',
                        ),
                      ],
                    )
                  : _body(e),
            ),
    );
  }

  Widget _body(PredictionExperiment e) {
    final answered = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (e.needsSafetyGate)
          Text(
            '安全提示：${e.safety}',
            style: const TextStyle(color: LxColors.text),
          ),
        const SizedBox(height: 12),
        Text(
          e.setup,
          style: const TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < e.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              subject: 'chemistry',
              label: e.options[i],
              state: !answered
                  ? ChoiceState.normal
                  : e.isCorrect(i)
                  ? ChoiceState.correct
                  : i == _selected
                  ? ChoiceState.selected
                  : ChoiceState.normal,
              onTap: answered
                  ? null
                  : () {
                      setState(() => _selected = i);
                      widget.onAnswered?.call(e.isCorrect(i));
                    },
            ),
          ),
        if (answered) ...[
          Text(
            e.isCorrect(_selected!)
                ? '预测正确。'
                : '再想想。结果是：${e.options[e.answerIndex]}',
            key: const Key('prediction-result'),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(e.explain, style: const TextStyle(color: LxColors.text)),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('prediction-finish'),
            onPressed: () => setState(() => _done = true),
            label: '看结果',
          ),
        ],
      ],
    );
  }
}
