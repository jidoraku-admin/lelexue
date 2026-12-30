import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/sim_trial_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 两个实践活动共用的外壳：标题、结算、记一次作答（第一次提交方案就通过算一次就对）。
class _SimShell extends StatefulWidget {
  const _SimShell({
    required this.scoring,
    required this.title,
    required this.kp,
    required this.questionId,
    required this.learnedTitle,
    required this.explain,
    required this.evaluate,
    required this.builder,
    required this.submitLabel,
    required this.submitKey,
  });

  final ChemistryScoring scoring;
  final String title;
  final String kp;
  final String questionId;
  final String learnedTitle;
  final String explain;
  final String submitLabel;
  final Key submitKey;

  /// 当前参数下的 (是否通过, 提示)
  final (bool, String) Function() evaluate;
  final Widget Function(
    BuildContext context,
    VoidCallback refresh,
    (bool, String)? verdict,
  )
  builder;

  @override
  State<_SimShell> createState() => _SimShellState();
}

class _SimShellState extends State<_SimShell> {
  (bool, String)? _verdict;
  int _tries = 0;
  bool _done = false;

  void _refresh() => setState(() => _verdict = null);

  void _submit() {
    final v = widget.evaluate();
    _tries++;
    if (_tries == 1) {
      widget.scoring.recordAnswer(
        knowledgePointId: widget.kp,
        level: 2,
        newContext: false,
        correct: v.$1,
        answeredAt: DateTime.now().toUtc(),
        questionId: widget.questionId,
      );
    }
    setState(() => _verdict = v);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: widget.title,
        report: ChemReportButton(targetId: widget.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          // 自选做法允许反复试：一次就对满分，改过再对仍算做成（一半）。
          firstTryCorrect: _tries == 1 ? 2 : 1,
          total: 2,
          learned: [
            SettlementLearnedItem(
              title: widget.learnedTitle,
              explanation: widget.explain,
            ),
          ],
        ),
      );
    }
    final v = _verdict;
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      report: ChemReportButton(targetId: widget.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.builder(context, _refresh, v),
            const SizedBox(height: 10),
            if (v != null) ...[
              Text(
                v.$2,
                key: const Key('sim-advice'),
                style: TextStyle(
                  color: v.$1 ? const Color(0xFF2E7D32) : LxColors.brandAccent,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                FilledButton(
                  key: widget.submitKey,
                  onPressed: _submit,
                  child: Text(widget.submitLabel),
                ),
                const Spacer(),
                if (v != null && v.$1)
                  FilledButton(
                    key: const Key('sim-next'),
                    onPressed: () => setState(() => _done = true),
                    child: const Text(UxLabels.viewResult),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _stepper({
  required Key keyBase,
  required String label,
  required String hint,
  required int value,
  required int max,
  required ValueChanged<int> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label　$value 档', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(hint, style: const TextStyle(fontSize: 12, color: LxColors.text)),
        Slider(
          key: keyBase,
          value: value.toDouble(),
          min: 0,
          max: max.toDouble(),
          divisions: max,
          onChanged: (x) => onChanged(x.round()),
        ),
      ],
    ),
  );
}

/// 实践活动5 低碳行动方案：调四个旋钮，实时看排放、吸收和净排放曲线。
class LowCarbonPage extends StatefulWidget {
  const LowCarbonPage({super.key, required this.scoring});
  final ChemistryScoring scoring;

  @override
  State<LowCarbonPage> createState() => _LowCarbonPageState();
}

class _LowCarbonPageState extends State<LowCarbonPage> {
  LowCarbonPlan _plan = const LowCarbonPlan();

  @override
  Widget build(BuildContext context) {
    return _SimShell(
      scoring: widget.scoring,
      title: '低碳行动方案：调一调',
      kp: 'chemistry.g9.v1.u06.k011',
      questionId: 'sim-lowcarbon',
      learnedTitle: '低碳行动方案',
      explain:
          '实现碳达峰（排放不再增长）、碳中和（排放的二氧化碳与吸收的相互抵消）要两头一起做：'
          '减排侧少用化石燃料、多用太阳能风能、推广节能；吸收侧植树造林、捕集利用封存二氧化碳。'
          '只减排不可能把排放减到零，只吸收又赶不上排放。',
      submitLabel: '提交方案',
      submitKey: const Key('sim-submit'),
      evaluate: () {
        final r = runLowCarbon(_plan);
        return (r.passed, r.advice);
      },
      builder: (context, refresh, v) {
        void set(LowCarbonPlan p) {
          setState(() => _plan = p);
          refresh();
        }

        final r = runLowCarbon(_plan);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '目标：$lowCarbonPeakYear 年前排放不再增长（碳达峰），'
              '$lowCarbonNeutralYear 年前排放的二氧化碳被吸收抵消（碳中和）。'
              '拖动下面四个旋钮，实时看曲线怎么变。曲线是相对值的示意，不是课本数据。',
              key: Key('sim-intro'),
            ),
            const SizedBox(height: 10),
            Container(
              key: const Key('sim-chart'),
              height: 170,
              decoration: BoxDecoration(
                border: Border.all(color: LxColors.tileEdge),
                borderRadius: BorderRadius.circular(8),
              ),
              child: CustomPaint(painter: _CarbonPainter(r)),
            ),
            const SizedBox(height: 4),
            const Text(
              '红线：排放　绿线：吸收　蓝线：净排放（排放−吸收）',
              style: TextStyle(fontSize: 12),
            ),
            Text(
              '排放最高在 ${r.peakYear} 年；'
              '$lowCarbonNeutralYear 年净排放 ${r.years.last.net.toStringAsFixed(0)}',
              key: const Key('sim-status'),
            ),
            const Text('减排侧', style: TextStyle(color: LxColors.brandAccent)),
            _stepper(
              keyBase: const Key('sim-clean'),
              label: '少用化石燃料，多用太阳能风能',
              hint: '清洁能源占的比重越高，排放越少',
              value: _plan.cleanEnergy,
              max: 5,
              onChanged: (x) => set(_plan.copyWith(cleanEnergy: x)),
            ),
            _stepper(
              keyBase: const Key('sim-saving'),
              label: '推广节能产品和技术',
              hint: '同样的事少耗能，间接少排放',
              value: _plan.saving,
              max: 5,
              onChanged: (x) => set(_plan.copyWith(saving: x)),
            ),
            const Text('吸收侧', style: TextStyle(color: LxColors.brandAccent)),
            _stepper(
              keyBase: const Key('sim-trees'),
              label: '植树造林，严禁乱砍滥伐',
              hint: '植物光合作用吸收二氧化碳',
              value: _plan.trees,
              max: 5,
              onChanged: (x) => set(_plan.copyWith(trees: x)),
            ),
            _stepper(
              keyBase: const Key('sim-capture'),
              label: '捕集、利用与封存二氧化碳',
              hint: '把排出的二氧化碳收集起来再利用或封存',
              value: _plan.capture,
              max: 5,
              onChanged: (x) => set(_plan.copyWith(capture: x)),
            ),
          ],
        );
      },
    );
  }
}

class _CarbonPainter extends CustomPainter {
  _CarbonPainter(this.r);
  final LowCarbonResult r;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 200.0;
    const bottom = -60.0;
    double yOf(double v) =>
        size.height - 8 - (v - bottom) / (top - bottom) * (size.height - 16);
    double xOf(int i) => 8 + i / (r.years.length - 1) * (size.width - 16);
    final zero = Paint()
      ..color = const Color(0xFF9E9E9E)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(8, yOf(0)), Offset(size.width - 8, yOf(0)), zero);
    void line(double Function(LowCarbonYear) f, Color c) {
      final path = Path();
      for (var i = 0; i < r.years.length; i++) {
        final p = Offset(xOf(i), yOf(f(r.years[i])));
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    line((y) => y.emit, const Color(0xFFE53935));
    line((y) => y.absorb, const Color(0xFF43A047));
    line((y) => y.net, const Color(0xFF1E88E5));
  }

  @override
  bool shouldRepaint(_CarbonPainter old) => old.r != r;
}

/// 实践活动6 家用燃料：选燃料、拖进风口、选通风，实时看火焰、烟和一氧化碳。
class HomeFuelPage extends StatefulWidget {
  const HomeFuelPage({super.key, required this.scoring});
  final ChemistryScoring scoring;

  @override
  State<HomeFuelPage> createState() => _HomeFuelPageState();
}

class _HomeFuelPageState extends State<HomeFuelPage> {
  HomeFuel _fuel = homeFuels.first;
  double _air = 20;
  bool _vent = false;

  @override
  Widget build(BuildContext context) {
    return _SimShell(
      scoring: widget.scoring,
      title: '家用燃料：点火看看',
      kp: 'chemistry.g9.v1.u07.k004',
      questionId: 'sim-fuel',
      learnedTitle: '家用燃料怎样烧得好',
      explain:
          '要让燃料充分燃烧，一是要有足够的空气（氧气），二是要让燃料与空气有足够大的接触面积。'
          '空气不够会燃烧不充分，浪费燃料，还会产生有毒的一氧化碳；空气太多又会带走热量。'
          '所以要按燃料选合适的燃具、调节进风口，用燃料的房间也要通风。',
      submitLabel: '确认这样用',
      submitKey: const Key('sim-submit'),
      evaluate: () {
        final r = runFuel(_fuel, _air.round(), _vent);
        return (r.passed, r.advice);
      },
      builder: (context, refresh, v) {
        final r = runFuel(_fuel, _air.round(), _vent);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '目标：火力足（$fuelPassHeat 以上）、不冒黑烟、不产生一氧化碳，房间还要通风。'
              '选一种燃料，拖动进风口，看火焰和仪表怎么变。数值是示意，不是课本数据。',
              key: Key('sim-intro'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final f in homeFuels)
                  ChoiceChip(
                    key: Key('sim-fuel-${f.id}'),
                    label: Text(f.name),
                    selected: f.id == _fuel.id,
                    onSelected: (_) {
                      setState(() => _fuel = f);
                      refresh();
                    },
                  ),
              ],
            ),
            Text(_fuel.desc, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            Center(
              child: SizedBox(
                key: const Key('sim-flame'),
                width: 120,
                height: 110,
                child: CustomPaint(painter: _FlamePainter(r)),
              ),
            ),
            _meter('火力', r.heat, const Color(0xFFFB8C00), good: true),
            _meter('黑烟', r.smoke, const Color(0xFF616161)),
            _meter('一氧化碳（有毒）', r.co, const Color(0xFFC62828)),
            Text(
              '进风口　${_air.round()}%',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Slider(
              key: const Key('sim-air'),
              value: _air,
              min: 0,
              max: 100,
              divisions: 20,
              onChanged: (x) {
                setState(() => _air = x);
                refresh();
              },
            ),
            SwitchListTile(
              key: const Key('sim-vent'),
              contentPadding: EdgeInsets.zero,
              title: const Text('室内通风（开窗）'),
              value: _vent,
              onChanged: (x) {
                setState(() => _vent = x);
                refresh();
              },
            ),
          ],
        );
      },
    );
  }

  Widget _meter(String label, int v, Color c, {bool good = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: v / 100,
                minHeight: 10,
                color: c,
                backgroundColor: const Color(0xFFEEEEEE),
              ),
            ),
          ),
          SizedBox(width: 36, child: Text(' $v', style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.r);
  final FuelRun r;

  @override
  void paint(Canvas canvas, Size size) {
    final h = 20 + r.heat / 100 * (size.height - 30);
    final full = r.co <= fuelMaxBad;
    final color = full ? const Color(0xFF42A5F5) : const Color(0xFFFFB300);
    final cx = size.width / 2;
    final base = size.height - 4;
    final path = Path()
      ..moveTo(cx - 28, base)
      ..quadraticBezierTo(cx - 36, base - h * 0.5, cx, base - h)
      ..quadraticBezierTo(cx + 36, base - h * 0.5, cx + 28, base)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    if (r.smoke > 5) {
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(cx + (i - 1) * 16, 8 + i * 6.0),
          4 + r.smoke / 100 * 8,
          Paint()..color = Color(0xFF424242).withValues(alpha: 0.25 + r.smoke / 200),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.r != r;
}
