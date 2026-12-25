import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/experiment_models.dart';
import '../../content/variable_dial_judge.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 观察记录表中的一行。
class ObservationEntry {
  const ObservationEntry({required this.changed, required this.result});
  final List<String> changed;
  final String result;
}

/// 记录表，可回看。
class ObservationLog extends StatelessWidget {
  const ObservationLog({super.key, required this.entries});
  final List<ObservationEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Text(
        '记录表还是空的。',
        style: TextStyle(color: LxColors.textSecondary),
      );
    }
    return Column(
      key: const Key('dial-log'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${i + 1}. 改变：${entries[i].changed.join('、')} → ${entries[i].result}',
              style: const TextStyle(color: LxColors.text),
            ),
          ),
      ],
    );
  }
}

/// C-R7 可调参数观察：每个因素一个开关，每次只改一个，点「试一试」记录现象；
/// 对要探究的因素做过一次有效对照即完成。同时改多个只提示，不扣分。
/// 专用理由：共通暂无参数调节模板，本页为化学适配层，可上移。
class VariableDialPage extends StatefulWidget {
  const VariableDialPage({
    super.key,
    required this.experiment,
    this.onFinished,
  });

  final VariableControlExperiment experiment;

  /// 完成有效对照时回调（恒为 true）。
  final void Function(bool)? onFinished;

  @override
  State<VariableDialPage> createState() => _VariableDialPageState();
}

class _VariableDialPageState extends State<VariableDialPage> {
  late bool _safetyRead = widget.experiment.safety.trim().isEmpty;
  late final DialState _state = {
    for (final f in widget.experiment.factors) f: false,
  };
  final List<ObservationEntry> _log = [];
  String? _note;
  bool _done = false;
  bool _showResult = false;
  int _tries = 0;

  void _try() {
    final e = widget.experiment;
    final o = evaluate(e, _state);
    setState(() {
      if (!_done && !o.isTarget) _tries++;
      _note = o.result;
      if (o.isControlled) {
        _log.add(
          ObservationEntry(
            changed: [
              for (final f in e.factors)
                if (_state[f] == true) f,
            ],
            result: o.result,
          ),
        );
      }
      if (o.isTarget && !_done) {
        _done = true;
        widget.onFinished?.call(true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '控制变量 ${e.id}',
      report: ChemReportButton(targetId: '控制变量 ${e.id}'),
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _showResult
            ? ChemSettlement(
                firstTryCorrect: _tries == 0 ? 1 : 0,
                total: 1,
                learned: [
                  SettlementLearnedItem(
                    title: '只改一个因素，看${e.varied}',
                    explanation: e.explain,
                  ),
                ],
              )
            : !_safetyRead
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '安全提示：${e.safety}',
                    key: const Key('safety-gate'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                  const SizedBox(height: 16),
                  LxButton.primary(
                    onPressed: () => setState(() => _safetyRead = true),
                    label: '我读完了',
                  ),
                ],
              )
            : _content(e),
      ),
    );
  }

  Widget _content(VariableControlExperiment e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '每次只改一个因素，点「试一试」看现象（可以反复试，不扣分）。',
          style: TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 8),
        for (final f in e.factors)
          SwitchListTile(
            key: Key('dial-$f'),
            title: Text('改变：$f', style: const TextStyle(color: LxColors.text)),
            value: _state[f]!,
            onChanged: (v) => setState(() => _state[f] = v),
          ),
        LxButton.primary(onPressed: _try, label: '试一试'),
        if (_note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _note!,
              key: const Key('dial-note'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          '观察记录',
          style: TextStyle(fontWeight: FontWeight.bold, color: LxColors.text),
        ),
        ObservationLog(entries: _log),
        if (_done) ...[
          const SizedBox(height: 8),
          Text(
            e.explain,
            key: const Key('dial-done'),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('dial-result'),
            onPressed: () => setState(() => _showResult = true),
            label: '看结果',
          ),
        ],
        const SizedBox(height: 12),
        const Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
      ],
    );
  }
}
