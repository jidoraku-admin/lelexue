import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/experiment_models.dart';
import '../chem_settlement.dart';
import '../chem_svg.dart';
import '../report_entry.dart';

/// 动手改装置：给一套装错的装置，学生点图上的编号圆点，选这个部件的摆法，改完按「开始」。
/// 全对：看到成功的图和说明；没全对：演示每个错处会出什么问题，再回来继续改。
/// 星级：按「第一次开始时改对了几处」，点开始前怎么改、改几次都不扣分。
/// 图层、摆法、后果都来自数据（[FixSetup]），换装置只换数据。
class FixSetupPage extends StatefulWidget {
  const FixSetupPage({super.key, required this.experiment, this.onFinished});

  final SpotErrorExperiment experiment;
  final void Function(bool allRight)? onFinished;

  @override
  State<FixSetupPage> createState() => _FixSetupPageState();
}

class _FixSetupPageState extends State<FixSetupPage> {
  late final FixSetup _fix = widget.experiment.fix!;
  late bool _safetyRead = widget.experiment.safety.trim().isEmpty;
  late final Map<String, int> _choice = {
    for (final p in _fix.parts) p.id: p.start,
  };
  String? _selected;
  bool _started = false;
  int? _firstRight;
  bool _showResult = false;

  FixState _state(FixPart p) => p.states[_choice[p.id]!];
  bool get _allRight => _fix.parts.every((p) => _state(p).correct);

  void _start() {
    setState(() {
      _started = true;
      _firstRight ??= _fix.parts.where((p) => _state(p).correct).length;
      if (_allRight) widget.onFinished?.call(true);
    });
  }

  void _pick(FixPart p, int i) {
    setState(() {
      _choice[p.id] = i;
      _started = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '动手改：${e.title ?? '改对这套装置'}',
      report: ChemReportButton(targetId: '动手改 ${e.id}'),
      onClose: () => Navigator.of(context).maybePop(),
      body: _showResult
          ? _settlement()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: !_safetyRead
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
                  : _content(),
            ),
    );
  }

  Widget _settlement() => ChemSettlement(
    firstTryCorrect: _firstRight ?? 0,
    total: _fix.parts.length,
    learned: [
      for (final p in _fix.parts)
        SettlementLearnedItem(title: p.label, explanation: p.right.why),
    ],
  );

  Widget _layer(String path, double size) => Positioned.fill(
    child: DefaultAssetBundle(
      bundle: chemistryBundle,
      child: ChemSvg(chemistryAssetPath(path), size: size),
    ),
  );

  Widget _stage() => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, c) {
        final done = _started && _allRight;
        return Semantics(
          label: '实验装置图',
          container: true,
          child: Stack(
            key: const Key('fix-stage'),
            children: [
              _layer(_fix.base, c.maxWidth),
              for (final p in _fix.parts) _layer(_state(p).layer, c.maxWidth),
              if (_started && !_allRight)
                for (final p in _fix.parts)
                  if (_state(p).effect != null)
                    _layer(_state(p).effect!, c.maxWidth),
              if (done) _layer(_fix.successLayer, c.maxWidth),
              for (var n = 0; n < _fix.parts.length; n++)
                _badge(_fix.parts[n], n + 1, c.maxWidth),
            ],
          ),
        );
      },
    ),
  );

  Widget _badge(FixPart p, int no, double size) {
    final sel = _selected == p.id;
    final checked = _started;
    final ok = _state(p).correct;
    final color = checked
        ? (ok ? LxColors.correct : const Color(0xFFE65100))
        : (sel ? LxColors.brandAccent : LxColors.text);
    const d = 44.0;
    return Positioned(
      left: p.x * size - d / 2,
      top: p.y * size - d / 2,
      width: d,
      height: d,
      child: Semantics(
        button: true,
        label: '部件$no ${p.label}',
        child: GestureDetector(
          key: Key('fix-part-${p.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selected = p.id),
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x55000000), blurRadius: 4),
                ],
              ),
              child: Text(
                checked ? (ok ? '✓' : '!') : '$no',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chooser() {
    final p = _selected == null
        ? null
        : _fix.parts.firstWhere((x) => x.id == _selected);
    if (p == null) {
      return const Text(
        '点图上的圆点，选这个部件该怎么放。',
        key: Key('fix-hint'),
        style: TextStyle(color: LxColors.text, fontSize: 16),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${p.label}怎么放？',
          style: const TextStyle(
            color: LxColors.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < p.states.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: _choice[p.id] == i
                  ? LxColors.brandAccent
                  : LxColors.background,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                key: Key('fix-opt-${p.id}-$i'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => _pick(p, i),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: LxColors.textSecondary),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.states[i].label,
                    style: const TextStyle(
                      color: LxColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _content() {
    final wrong = _fix.parts.where((p) => !_state(p).correct).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            '这套装置没有放对。点图上的圆点，把每个部件改成正确的放法，再按「开始」看结果。',
            style: TextStyle(fontSize: 17, color: LxColors.text),
          ),
        ),
        const SizedBox(height: 8),
        _stage(),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _chooser(),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: LxButton.primary(
            key: const Key('fix-start'),
            onPressed: _start,
            label: _fix.startLabel,
          ),
        ),
        if (_started && wrong.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Column(
              key: const Key('fix-problems'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '结果不对：',
                  style: TextStyle(
                    color: LxColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                for (final p in wrong)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${p.label}：${_state(p).why}',
                      style: const TextStyle(color: LxColors.text),
                    ),
                  ),
                const SizedBox(height: 4),
                const Text(
                  '改一改再试，不扣分。',
                  style: TextStyle(color: LxColors.textSecondary),
                ),
              ],
            ),
          ),
        if (_started && _allRight) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Text(
              _fix.successNote,
              key: const Key('fix-success'),
              style: const TextStyle(
                color: LxColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
          Padding(
            padding: const EdgeInsets.all(8),
            child: LxButton.primary(
              key: const Key('fix-finish'),
              onPressed: () => setState(() => _showResult = true),
              label: '看结果',
            ),
          ),
        ],
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
        ),
      ],
    );
  }
}
