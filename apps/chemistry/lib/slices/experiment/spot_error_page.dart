import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/experiment_models.dart';
import '../chem_svg.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// C-R6 查错热点：点自认为错误的地方；点对圈出并显示纠正说明，点没错处只提示，不扣分。
/// 找出全部 isError 热点即完成。无 rect 的旧数据回退为列表式热点。
/// 专用理由：共通暂无热点模板，本页为化学适配层，可上移。
class SpotErrorPage extends StatefulWidget {
  const SpotErrorPage({super.key, required this.experiment, this.onFinished});

  final SpotErrorExperiment experiment;

  /// 全部错误处找出时回调（allFound 恒为 true；点错不影响）。
  final void Function(bool allFound)? onFinished;

  @override
  State<SpotErrorPage> createState() => _SpotErrorPageState();
}

class _SpotErrorPageState extends State<SpotErrorPage> {
  late bool _safetyRead = widget.experiment.safety.trim().isEmpty;
  final Set<String> _found = {};
  String? _lastNote;
  int _misses = 0;
  bool _showResult = false;

  bool get _done => _found.length >= widget.experiment.errorCount;

  void _tap(Hotspot h) {
    if (_done || _found.contains(h.id)) return;
    setState(() {
      if (h.isError) {
        _found.add(h.id);
        _lastNote = '找到了：${h.label}。${h.explain}';
        if (_done) widget.onFinished?.call(true);
      } else {
        _misses++;
        _lastNote = '这里没问题，再找找。';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '查错：找出装置里的错误',
      report: ChemReportButton(targetId: '查错 ${e.id}'),
      onClose: () => Navigator.of(context).maybePop(),
      body: _showResult
          ? _settlement(e)
          : SingleChildScrollView(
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

  Widget _settlement(SpotErrorExperiment e) {
    final errs = e.hotspots.where((h) => h.isError).toList();
    final right = (errs.length - _misses).clamp(0, errs.length);
    return ChemSettlement(
      firstTryCorrect: right,
      total: errs.length,
      learned: [
        for (final h in errs)
          SettlementLearnedItem(title: h.label, explanation: h.explain),
      ],
    );
  }

  Widget _content(SpotErrorExperiment e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '这套装置有 ${e.errorCount} 处不规范，点出来吧（点错一次，结算时少算一处）。',
          style: const TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 12),
        if (e.hasStage) _stage(e) else _list(e),
        const SizedBox(height: 8),
        Text(
          '已找出 ${_found.length}/${e.errorCount}',
          key: const Key('spot-progress'),
          style: const TextStyle(color: LxColors.textSecondary),
        ),
        if (_lastNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _lastNote!,
              key: const Key('spot-note'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        if (_done) ...[
          const SizedBox(height: 8),
          const Text(
            '全部找出，做得好！',
            key: Key('spot-done'),
            style: TextStyle(fontWeight: FontWeight.bold, color: LxColors.text),
          ),
          const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('spot-finish'),
            onPressed: () => setState(() => _showResult = true),
            label: '看结果',
          ),
        ],
        const SizedBox(height: 12),
        const Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
      ],
    );
  }

  Widget _mark(Hotspot h) {
    final found = _found.contains(h.id);
    return Semantics(
      button: true,
      label: h.label,
      child: GestureDetector(
        key: Key('spot-${h.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(h),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: found ? const Color(0x3326A65B) : const Color(0x00FFFFFF),
            border: Border.all(
              color: found ? LxColors.text : LxColors.textSecondary,
              width: found ? 3 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            found ? '✓ ${h.label}' : h.label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: LxColors.text),
          ),
        ),
      ),
    );
  }

  Widget _stage(SpotErrorExperiment e) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, c) => Stack(
        key: const Key('spot-stage'),
        children: [
          if (e.figure != null)
            Positioned.fill(
              child: Semantics(
                label: '装置图',
                child: DefaultAssetBundle(
                  bundle: chemistryBundle,
                  child: ChemSvg(
                    chemistryAssetPath(e.figure!),
                    size: c.maxWidth,
                  ),
                ),
              ),
            ),
          for (final h in e.hotspots)
            Positioned(
              left: h.rect!.x * c.maxWidth,
              top: h.rect!.y * c.maxHeight,
              width: h.rect!.w * c.maxWidth,
              height: h.rect!.h * c.maxHeight,
              child: _mark(h),
            ),
        ],
      ),
    ),
  );

  Widget _list(SpotErrorExperiment e) => Column(
    key: const Key('spot-list'),
    children: [
      for (final h in e.hotspots)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(height: 48, child: _mark(h)),
        ),
    ],
  );
}
