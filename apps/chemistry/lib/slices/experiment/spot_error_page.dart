import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/experiment_models.dart';
import '../chem_svg.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'spot_figures.dart';

/// C-R6 查错热点：在装置图上点自认为错误的地方；点对圈出并显示纠正说明。
/// 找出全部 isError 热点即完成。无 rect 的旧数据回退为列表式热点（无装置图）。
///
/// 星级规则（说明与代码同源，见 [spotStars]）：点没错的地方算「点错」一次，
/// 按「一次找对数 = 错误处数 − 点错次数」套用共通星级（≥90% 三星、≥60% 两星、≥30% 一星）。
/// 点错不会让你无法过关，找全都能看讲解；但星级会少。
/// 专用理由：共通暂无热点模板，本页为化学适配层，可上移。
/// 找全后的星级：[errors] 处错误、点错 [misses] 次。结算页与说明文字都用它。
int spotStars(int errors, int misses) =>
    settlementStars((errors - misses).clamp(0, errors), errors);

/// 把星级规则写成一句话，例如「一次没点错 3 星；点错 1 次 2 星；点错 2 次 1 星；点错 3 次及以上 0 星」。
String spotStarRule(int errors) {
  final parts = <String>[];
  var lastStars = -1;
  var from = 0;
  for (var m = 0; m <= errors; m++) {
    final st = spotStars(errors, m);
    final end = m == errors || spotStars(errors, m + 1) != st;
    if (st != lastStars) {
      from = m;
      lastStars = st;
    }
    if (end) {
      final range = from == 0 && m == 0
          ? '一次都没点错'
          : m == errors
          ? '点错 $from 次及以上'
          : from == m
          ? '点错 $m 次'
          : '点错 $from～$m 次';
      parts.add('$range $st 星');
      lastStars = -1;
    }
  }
  return parts.join('；');
}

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
        _lastNote =
            '这里没问题，再找找。（点错 $_misses 次）'
            '${h.explain.isEmpty ? '' : '\n${h.explain}'}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '查错：找装置错误',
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
    assert(
      spotStars(errs.length, _misses) == settlementStars(right, errs.length),
    );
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
        const SizedBox(height: 4),
        Text(
          '星级：${spotStarRule(e.errorCount)}。点错不影响过关，找全都能看讲解。',
          key: const Key('spot-star-rule'),
          style: const TextStyle(fontSize: 14, color: LxColors.textSecondary),
        ),
        const SizedBox(height: 12),
        if (e.hasStage) _stage(e) else _list(e),
        const SizedBox(height: 8),
        Text(
          '已找出 ${_found.length}/${e.errorCount} · 点错 $_misses 次',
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

  Widget _mark(Hotspot h, {bool onFigure = false}) {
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
            color: found && onFigure ? const Color(0x3323A055) : null,
            border: Border.all(
              color: found
                  ? (onFigure ? LxColors.correct : LxColors.text)
                  : (onFigure
                        ? LxColors.textSecondary.withValues(alpha: .45)
                        : LxColors.textSecondary),
              width: found ? 3 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          // 图上的热点平时不写名字（不然等于告诉答案），找到后才标出。
          child: onFigure && !found
              ? null
              : Text(
                  found ? (onFigure ? '✓' : '✓ ${h.label}') : h.label,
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
            )
          else
            Positioned.fill(
              child: CustomPaint(
                key: const Key('spot-figure'),
                painter: SpotFigurePainter(e),
              ),
            ),
          for (final h in e.hotspots)
            Positioned(
              left: h.rect!.x * c.maxWidth,
              top: h.rect!.y * c.maxHeight,
              width: h.rect!.w * c.maxWidth,
              height: h.rect!.h * c.maxHeight,
              child: _mark(h, onFigure: true),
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
