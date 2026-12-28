import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/experiment_models.dart';
import '../../content/phenomenon_model.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'phenomenon_bench.dart';

/// C-R3 现象播放：先选预测 → 点「开始」逐幕看现象 → 对照预测。
/// 不计时：每一幕由学生点「下一幕」，无自动倒计时；答错不扣分，只高亮差异并解释。
/// 专用理由：共通暂无现象播放模板，本页为化学适配层，可上移。
class PhenomenonPage extends StatefulWidget {
  const PhenomenonPage({
    super.key,
    required this.experiment,
    required this.scene,
    this.onAnswered,
  });

  final PredictionExperiment experiment;
  final PhenomenonScene scene;

  /// 进入对照时回调（预测是否答对），由外层计分。
  final void Function(bool correct)? onAnswered;

  @override
  State<PhenomenonPage> createState() => _PhenomenonPageState();
}

enum _Phase { predict, play, compare }

class _PhenomenonPageState extends State<PhenomenonPage> {
  late bool _safetyRead = !widget.experiment.needsSafetyGate;
  _Phase _phase = _Phase.predict;
  int? _selected;

  /// 第一次选的项：计分只看第一次，之后改选不改变成绩。
  int? _first;
  int _frame = 0;

  void _next() {
    final last = widget.scene.scenes.length - 1;
    setState(() {
      if (_frame < last) {
        _frame++;
      } else {
        _phase = _Phase.compare;
        widget.onAnswered?.call(
          widget.experiment.isCorrect(_first ?? _selected!),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.experiment;
    return LessonScaffold(
      subject: 'chemistry',
      title: '现象预测',
      report: ChemReportButton(targetId: '现象播放 ${e.id}'),
      onClose: () => Navigator.of(context).maybePop(),
      body: _phase == _Phase.compare
          ? ChemSettlement(
              firstTryCorrect: e.isCorrect(_first ?? _selected!) ? 1 : 0,
              total: 1,
              learned: [
                SettlementLearnedItem(
                  title: '这次预测',
                  explanation: '结果是：${e.options[e.answerIndex]}。${e.explain}',
                ),
              ],
            )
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

  Widget _content(PredictionExperiment e) {
    final frames = widget.scene.scenes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          e.setup,
          style: const TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < e.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              subject: 'chemistry',
              label: e.options[i],
              state: _phase == _Phase.compare && e.isCorrect(i)
                  ? ChoiceState.correct
                  : i == _selected
                  ? ChoiceState.selected
                  : ChoiceState.normal,
              onTap: _phase == _Phase.predict
                  ? () => setState(() {
                      _first ??= i;
                      _selected = i;
                    })
                  : null,
            ),
          ),
        if (_phase == _Phase.predict && _selected != null) _feedback(e),
        if (_phase == _Phase.predict)
          LxButton.primary(
            key: const Key('phenomenon-start'),
            onPressed: _selected == null
                ? null
                : () => setState(() => _phase = _Phase.play),
            label: '开始看现象',
          ),
        if (_phase != _Phase.predict)
          _stage(frames[_frame], _frame > 0 ? frames[_frame - 1] : null),
        if (_phase == _Phase.play) ...[
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('phenomenon-next'),
            onPressed: _next,
            label: _frame < frames.length - 1 ? '看下一幕' : '对照预测',
          ),
        ],
        const SizedBox(height: 12),
        const Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
      ],
    );
  }

  /// 选完当场告诉对错（不扣分、不揭晓答案；可改选，成绩只记第一次）。
  Widget _feedback(PredictionExperiment e) {
    final ok = e.isCorrect(_selected!);
    final text = ok
        ? (_first == _selected
              ? '答对了！点「开始看现象」验证一下。'
              : '这次对了。第一次没选对，成绩按第一次算；点「开始看现象」验证一下。')
        : '这个不对哦。可以再想想改选，也可以直接点「开始看现象」看真实现象。';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        key: const Key('phenomenon-feedback'),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: ok ? LxColors.text : const Color(0xFFB3261E),
        ),
      ),
    );
  }

  Widget _stage(PhenomenonFrame f, PhenomenonFrame? prev) => Container(
    key: const Key('phenomenon-stage'),
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: LxColors.textSecondary),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          key: const Key('phenomenon-art'),
          height: 196,
          alignment: Alignment.center,
          child: f.look == null
              ? CustomPaint(
                  size: const Size(100, 120),
                  painter: PhenomenonArtPainter(f.layers),
                )
              : PhenomenonBench(from: prev?.look, to: f.look!),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final l in f.layers)
              Chip(
                label: Text(l, style: const TextStyle(color: LxColors.text)),
                backgroundColor: LxColors.background,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          f.caption,
          key: const Key('phenomenon-caption'),
          style: const TextStyle(color: LxColors.text),
        ),
      ],
    ),
  );
}

/// 现象幕插图：按图层文字画出试管与液体（颜色按关键词），静态无动画（0043）。
class PhenomenonArtPainter extends CustomPainter {
  PhenomenonArtPainter(this.layers);
  final List<String> layers;

  static Color? liquidColor(List<String> layers) {
    final t = layers.join();
    if (t.contains('红')) return const Color(0xFFE05A5A);
    if (t.contains('蓝')) return const Color(0xFF4A7FD8);
    if (t.contains('黄')) return const Color(0xFFE8C040);
    if (t.contains('紫')) return const Color(0xFF8B5CC8);
    if (t.contains('无色') || t.contains('水') || t.contains('溶液')) {
      return const Color(0xFFBFE3F2);
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final tube = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - 22, 6, 44, size.height - 12),
      bottomLeft: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );
    final c = liquidColor(layers);
    if (c != null) {
      canvas.save();
      canvas.clipRRect(tube);
      canvas.drawRect(
        Rect.fromLTWH(cx - 22, size.height * 0.5, 44, size.height),
        Paint()..color = c,
      );
      canvas.restore();
    }
    if (layers.any(
      (l) => l.contains('固体') || l.contains('块') || l.contains('粉'),
    )) {
      canvas.drawCircle(
        Offset(cx, size.height - 20),
        8,
        Paint()..color = LxColors.textSecondary,
      );
    }
    if (layers.any((l) => l.contains('气泡'))) {
      for (final o in [
        Offset(cx - 8, size.height * 0.4),
        Offset(cx + 6, size.height * 0.3),
      ]) {
        canvas.drawCircle(
          o,
          4,
          Paint()
            ..color = const Color(0xFFFFFFFF)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          o,
          4,
          Paint()
            ..color = LxColors.outline
            ..style = PaintingStyle.stroke,
        );
      }
    }
    canvas.drawRRect(
      tube,
      Paint()
        ..color = LxColors.textSecondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(PhenomenonArtPainter old) => old.layers != layers;
}
