import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/experiment_models.dart';
import '../chem_settlement.dart';
import '../chem_svg.dart';
import '../report_entry.dart';

/// 把星级规则写成一句话：总共 [total] 处，第一次做对几处得几星。
String fixStarRule(int total) {
  final byStars = <int, List<int>>{};
  for (var right = total; right >= 0; right--) {
    byStars.putIfAbsent(settlementStars(right, total), () => []).add(right);
  }
  final parts = <String>[];
  for (final e
      in byStars.entries.toList()..sort((a, b) => b.key.compareTo(a.key))) {
    final hi = e.value.first;
    final lo = e.value.last;
    final range = hi == total && lo == total
        ? '全对'
        : lo == hi
        ? '对 $hi 处'
        : '对 $lo～$hi 处';
    parts.add('$range ${e.key} 星');
  }
  return parts.join('；');
}

enum _Phase { edit, pour, done }

/// 动手改装置：给一套装错的装置，学生点图上的编号圆点，选这个部件的摆法，改完按「开始」。
/// 没全对：图上演示每个错处的后果（有过程），再回来继续改；全对：进入「倒液体」，
/// 按住按钮沿玻璃棒慢慢倒，倒太快液面超过滤纸边缘就溢出，松手让液体滤下去，攒够滤液完成。
/// 星级：总共「部件数 + 倒液体」处，第一次按「开始」时改对几处，加上倒液体没溢出算一处；改几次、
/// 溢出几次都能过关，只是星级少一点（规则写在页面上，与这里同源，见 [fixStarRule]）。
/// 图层、摆法、后果、倒液体的几何和速度都来自数据（[FixSetup]），换装置只换数据。
class FixSetupPage extends StatefulWidget {
  const FixSetupPage({super.key, required this.experiment, this.onFinished});

  final SpotErrorExperiment experiment;
  final void Function(bool allRight)? onFinished;

  @override
  State<FixSetupPage> createState() => _FixSetupPageState();
}

class _FixSetupPageState extends State<FixSetupPage>
    with TickerProviderStateMixin {
  late final FixSetup _fix = widget.experiment.fix!;
  late bool _safetyRead = widget.experiment.safety.trim().isEmpty;
  late final Map<String, int> _choice = {
    for (final p in _fix.parts) p.id: p.start,
  };
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Ticker _ticker = createTicker(_tick);

  String? _selected;
  bool _started = false;
  int? _firstRight;
  bool _showResult = false;
  _Phase _phase = _Phase.edit;

  // 倒液体环节
  double _level = 0; // 0（漏斗底）～1（漏斗口）
  double _clear = 0; // 烧杯里清的滤液，占满杯的比例
  double _turbid = 0; // 烧杯里浑的滤液
  int _overflows = 0;
  bool _holding = false;
  Duration _pourUntil = Duration.zero;
  Duration _last = Duration.zero;
  String? _pourNote;

  FixState _state(FixPart p) => p.states[_choice[p.id]!];
  bool get _allRight => _fix.parts.every((p) => _state(p).correct);
  int get _total => _fix.parts.length + (_fix.pour == null ? 0 : 1);
  int get _right =>
      (_firstRight ?? 0) + (_fix.pour != null && _overflows == 0 ? 1 : 0);
  bool get _pouring => _holding || _last < _pourUntil;

  @override
  void dispose() {
    _ticker.dispose();
    _fx.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _firstRight ??= _fix.parts.where((p) => _state(p).correct).length;
      if (_allRight) {
        _fx.reset();
        _started = true;
        if (_fix.pour == null) {
          _phase = _Phase.done;
          widget.onFinished?.call(true);
        } else {
          _phase = _Phase.pour;
          _selected = null;
          _last = Duration.zero;
          _ticker.start();
        }
      } else {
        _started = true;
        _fx.forward(from: 0);
      }
    });
  }

  void _pick(FixPart p, int i) {
    setState(() {
      _choice[p.id] = i;
      _started = false;
      _fx.reset();
    });
  }

  // ---- 倒液体 ----

  void _pourStart() {
    _holding = true;
    _pourUntil = _last + const Duration(milliseconds: 300); // 点一下也倒一小会儿
  }

  void _pourStop() => _holding = false;

  void _tick(Duration elapsed) {
    final pour = _fix.pour;
    if (pour == null || _phase != _Phase.pour) return;
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    final prev = _last;
    _last = elapsed;
    if (dt <= 0) return;
    final edgeLevel = (pour.bottomY - pour.edgeY) / (pour.bottomY - pour.rimY);
    var done = false;
    String? note;
    var at = prev;
    // 大步长拆成小步，避免一帧跳过溢出判断。
    while (dt > 0) {
      final h = math.min(dt, 0.05);
      dt -= h;
      at += Duration(microseconds: (h * 1e6).round());
      final pouring = _holding || at < _pourUntil;
      if (pouring) _level += pour.pourRate * h;
      if (_level > 0) {
        _level -= pour.drainRate * h;
        _clear += 0.15 * h;
      }
      if (_level < 0) _level = 0;
      if (_level > edgeLevel) {
        _overflows++;
        _turbid += 0.12;
        _level = edgeLevel * 0.55;
        note = pour.overflowNote;
      }
      if (_clear + _turbid >= 1) {
        _clear = math.min(_clear, 1 - _turbid);
        done = true;
        break;
      }
    }
    setState(() {
      if (note != null) _pourNote = note;
      if (done) {
        _level = 0;
        _holding = false;
        _phase = _Phase.done;
        _ticker.stop();
        widget.onFinished?.call(true);
      }
    });
  }

  // ---- 界面 ----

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
    firstTryCorrect: _right,
    total: _total,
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

  /// 后果图层带出现过程：rise 从下往上涨，burst 从某点放大扩散，fade 渐显。
  Widget _effectLayer(FixState s, double size) {
    final layer = _layer(s.effect!, size);
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _fx,
        builder: (_, child) {
          final t = Curves.easeOut.transform(_fx.value);
          switch (s.effectAnim) {
            case 'rise':
              return ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: t.clamp(0.001, 1.0),
                  child: SizedBox(width: size, height: size, child: child),
                ),
              );
            case 'burst':
              return Opacity(
                opacity: t,
                child: Transform.scale(
                  scale: 0.4 + 0.6 * t,
                  alignment: Alignment(s.effectX * 2 - 1, s.effectY * 2 - 1),
                  child: child,
                ),
              );
            default:
              return Opacity(opacity: t, child: child);
          }
        },
        child: Stack(children: [layer]),
      ),
    );
  }

  Widget _stage() => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, c) {
        final pour = _fix.pour;
        final dynamicPour = pour != null && _phase != _Phase.edit;
        return Semantics(
          label: '实验装置图',
          container: true,
          child: Stack(
            key: const Key('fix-stage'),
            children: [
              _layer(_fix.base, c.maxWidth),
              for (final p in _fix.parts)
                if (!(dynamicPour && pour.hideParts.contains(p.id)))
                  _layer(_state(p).layer, c.maxWidth),
              if (_phase == _Phase.edit && _started && !_allRight)
                for (final p in _fix.parts)
                  if (_state(p).effect != null)
                    _effectLayer(_state(p), c.maxWidth),
              if (pour == null && _phase == _Phase.done)
                _layer(_fix.successLayer, c.maxWidth),
              if (dynamicPour)
                Positioned.fill(
                  child: CustomPaint(
                    key: const Key('fix-pour-paint'),
                    painter: _PourPainter(
                      pour: pour,
                      level: _level,
                      clear: _clear,
                      turbid: _turbid,
                      pouring: _phase == _Phase.pour && _pouring,
                    ),
                  ),
                ),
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
    final editing = _phase == _Phase.edit;
    final checked = _started || !editing;
    final ok = _state(p).correct;
    final color = checked
        ? (ok ? LxColors.correct : const Color(0xFFE65100))
        : (sel ? LxColors.brandAccent : LxColors.text);
    const hit = 64.0;
    return Positioned(
      left: p.x * size - hit / 2,
      top: p.y * size - hit / 2,
      width: hit,
      height: hit,
      child: Semantics(
        button: editing,
        label: '部件$no ${p.label}',
        child: GestureDetector(
          key: Key('fix-part-${p.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: editing ? () => setState(() => _selected = p.id) : null,
          child: Center(
            child: Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), blurRadius: 5),
                ],
              ),
              child: Text(
                checked ? (ok ? '✓' : '!') : '$no',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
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

  Widget _pourControls() {
    final pour = _fix.pour!;
    final done = _phase == _Phase.done;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          done
              ? (_overflows > 0 && pour.partialNote != null
                    ? pour.partialNote!
                    : _fix.successNote)
              : pour.intro,
          key: Key(done ? 'fix-success' : 'fix-pour-intro'),
          style: TextStyle(
            color: LxColors.text,
            fontWeight: done ? FontWeight.bold : FontWeight.normal,
            fontSize: 16,
          ),
        ),
        // 溢出提示占位固定，出现时按钮不会被顶走。
        SizedBox(
          height: 84,
          child: _pourNote == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '$_pourNote（溢出 $_overflows 次）',
                    key: const Key('fix-overflow'),
                    style: const TextStyle(color: Color(0xFFBF360C)),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        if (!done)
          Listener(
            onPointerDown: (_) => _pourStart(),
            onPointerUp: (_) => _pourStop(),
            onPointerCancel: (_) => _pourStop(),
            child: Semantics(
              button: true,
              label: pour.button,
              child: Container(
                key: const Key('fix-pour-btn'),
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LxColors.brandAccent,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Text(
                  pour.button,
                  style: const TextStyle(
                    color: LxColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        if (done) ...[
          const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('fix-finish'),
            onPressed: () => setState(() => _showResult = true),
            label: '看结果',
          ),
        ],
      ],
    );
  }

  Widget _content() {
    final wrong = _fix.parts.where((p) => !_state(p).correct).toList();
    final editing = _phase == _Phase.edit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶部说明占位固定，各环节切换时图不会跳动。
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SizedBox(
            height: 76,
            child: Text(
              editing
                  ? '这套装置没有放对。点图上的圆点，把每个部件改成正确的放法，再按「开始」看结果。'
                  : (_phase == _Phase.pour ? '装置改对了，接下来往漏斗里倒液体。' : '过滤完成。'),
              style: const TextStyle(fontSize: 17, color: LxColors.text),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _stage(),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: editing ? _editControls(wrong) : _pourControls(),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            '星级：${fixStarRule(_total)}（第一次按「开始」时改对几处'
            '${_fix.pour != null ? '，加上倒液体没溢出算一处' : ''}；改几次都能过关）。',
            key: const Key('fix-star-rule'),
            style: const TextStyle(fontSize: 13, color: LxColors.textSecondary),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
        ),
      ],
    );
  }

  Widget _editControls(List<FixPart> wrong) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _chooser(),
      const SizedBox(height: 8),
      LxButton.primary(
        key: const Key('fix-start'),
        onPressed: _start,
        label: _fix.startLabel,
      ),
      if (_started && wrong.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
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
                '改一改再试。',
                style: TextStyle(color: LxColors.textSecondary),
              ),
            ],
          ),
        ),
    ],
  );
}

/// 倒液体环节的动态画面：漏斗里的液面、沿玻璃棒流下的液流、烧杯里的滤液（清的蓝、浑的棕）。
class _PourPainter extends CustomPainter {
  _PourPainter({
    required this.pour,
    required this.level,
    required this.clear,
    required this.turbid,
    required this.pouring,
  });

  final FixPour pour;
  final double level;
  final double clear;
  final double turbid;
  final bool pouring;

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    Offset pt(double x, double y) => Offset(x * k, y * k);
    final span = pour.bottomY - pour.rimY;
    double leftAt(double y) =>
        _lerp(pour.coneTop[0], pour.coneBottom[0], (y - pour.rimY) / span);
    double rightAt(double y) =>
        _lerp(pour.coneTop[1], pour.coneBottom[1], (y - pour.rimY) / span);

    // 漏斗里的液体
    final surfaceY = pour.bottomY - level.clamp(0.0, 1.0) * span;
    if (level > 0.001) {
      final path = ui.Path()
        ..moveTo(leftAt(surfaceY) * k, surfaceY * k)
        ..lineTo(rightAt(surfaceY) * k, surfaceY * k)
        ..lineTo(pour.coneBottom[1] * k, pour.bottomY * k)
        ..lineTo(pour.coneBottom[0] * k, pour.bottomY * k)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xE6D9CBA8));
      canvas.drawLine(
        pt(leftAt(surfaceY), surfaceY),
        pt(rightAt(surfaceY), surfaceY),
        Paint()
          ..color = const Color(0xFF1E88E5)
          ..strokeWidth = 1.4 * k,
      );
    }
    // 烧杯里的滤液：浑的在下，清的在上
    final h = pour.beakerBottom - pour.beakerTop;
    final tubTop = pour.beakerBottom - turbid * h;
    final clrTop = tubTop - clear * h;
    if (turbid > 0) {
      canvas.drawRect(
        Rect.fromLTRB(
          pour.beakerX1 * k,
          tubTop * k,
          pour.beakerX2 * k,
          pour.beakerBottom * k,
        ),
        Paint()..color = const Color(0xCCB59A66),
      );
    }
    if (clear > 0) {
      canvas.drawRect(
        Rect.fromLTRB(
          pour.beakerX1 * k,
          clrTop * k,
          pour.beakerX2 * k,
          tubTop * k,
        ),
        Paint()..color = const Color(0xD9BFE3F2),
      );
    }
    // 倒的时候：沿玻璃棒流下的液流，再落进漏斗里
    if (pouring) {
      final p = Paint()
        ..color = const Color(0xFFD9CBA8)
        ..strokeWidth = 1.8 * k
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        pt(pour.streamFrom.x - 1.5, pour.streamFrom.y + 1),
        pt(pour.streamTo.x - 1, pour.streamTo.y),
        p,
      );
      canvas.drawLine(
        pt(pour.streamTo.x - 1, pour.streamTo.y),
        pt(
          (pour.coneBottom[0] + pour.coneBottom[1]) / 2,
          math.max(surfaceY, pour.streamTo.y + 3),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_PourPainter o) =>
      o.level != level ||
      o.clear != clear ||
      o.turbid != turbid ||
      o.pouring != pouring;
}
