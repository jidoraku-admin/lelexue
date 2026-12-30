import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/atom_palette.dart';
import '../../content/pour_sort_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 「氧气的收集方法」的操作玩法（倒水分类里 mode=collect 的关卡）：
/// 加热后导管口先冒出的是装置里原来的空气，气泡忽快忽慢；过一阵才变成连续、均匀地冒。
/// 学生盯着气泡，自己判断什么时候点「现在收集」，把导管移到装满水的集气瓶下面。
/// 点早了，瓶里混进了空气，说明原因，点「重来」再来一次，不扣分、不限时；
/// 每一局空气气泡的个数和快慢都不同，靠看气泡，不能背节奏。
/// 收集好之后用两道确认题收尾：为什么能用排水法、收集完先做什么。
class CollectLevelPage extends StatefulWidget {
  const CollectLevelPage({
    super.key,
    required this.scoring,
    required this.level,
    this.random,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final PourLevel level;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  /// 测试里传固定种子，让每一局的气泡节奏可复现。
  final math.Random? random;

  @override
  State<CollectLevelPage> createState() => _CollectLevelPageState();
}

/// 一局里前几个（空气）气泡的个数范围、不均匀的间隔，以及变均匀以后的间隔（秒）。
const _minAir = 3;
const _maxAir = 6;
const _evenGap = 0.45;

/// 判断「已经均匀」至少要看到几个均匀的气泡（这样才看得出节奏是均匀的）。
const _evenSeen = 2;

/// 点了「现在收集」之后，导管移到瓶下、气体进瓶把水排走的动画长度（秒）。
const _collectSecs = 2.0;

/// 气泡连续均匀后，这么多秒内收集才算对；再久瓶口就有气体跑到空气里，浪费了。
const _lateSecs = 3.5;

/// 气泡从管口升到水面的时间（秒）。
const _riseSecs = 1.6;

class _CollectLevelPageState extends State<CollectLevelPage>
    with SingleTickerProviderStateMixin {
  late final math.Random _rng = widget.random ?? math.Random();
  late final Ticker _ticker = createTicker(_tick);

  double _abs = 0; // 页面打开以来的秒数（ticker 每次重新开始时从这里接着数）
  double _base = 0;
  double _t0 = 0; // 本局开始时的 _abs
  List<double> _times = const []; // 每个气泡冒出的时间（本局秒）
  int _air = 0; // 本局前几个是空气
  double? _pressAt; // 点「现在收集」的时间（本局秒）
  bool _early = false;
  bool _late = false;
  bool _everEarly = false;
  int _phase = 0; // 0 看气泡收集，1 确认题，2 结算
  int _check = 0;
  String? _wrongHint;
  final _wrongRun = WrongRun();
  String? _reason;
  final Set<String> _firstTry = {};
  final Set<String> _answered = {};

  double get _t => _abs - _t0;

  @override
  void initState() {
    super.initState();
    _newRound();
    _startTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration d) {
    setState(() => _abs = _base + d.inMicroseconds / 1e6);
    // 收集动画走完后就不用再刷新了。
    if (_pressAt != null && _t - _pressAt! > _collectSecs) _ticker.stop();
  }

  void _startTicker() {
    if (_ticker.isActive) return;
    _base = _abs;
    _ticker.start();
  }

  void _newRound() {
    _air = _minAir + _rng.nextInt(_maxAir - _minAir + 1);
    final times = <double>[];
    var at = 0.6;
    for (var i = 0; i < 300; i++) {
      times.add(at);
      at += i < _air - 1 ? 0.7 + _rng.nextDouble() * 1.4 : _evenGap;
    }
    _times = times;
    _pressAt = null;
    _early = false;
    _late = false;
    _t0 = _abs;
  }

  int get _emitted => _times.where((x) => x <= _t).length;

  /// 已经看到几个均匀冒出的气泡。
  bool get _evenNow => _emitted >= _air + _evenSeen;

  /// 气泡刚好连续均匀的那一刻（本局秒）。
  double get _evenAt => _times[_air + _evenSeen - 1];

  /// 等得太久：均匀之后已过了收集窗口。
  bool _pastWindow(double at) => at > _evenAt + _lateSecs;

  void _collectNow() {
    if (_pressAt != null) return;
    setState(() {
      _pressAt = _t;
      _early = !_evenNow;
      _late = !_early && _pastWindow(_t);
      if (_early || _late) _everEarly = true;
    });
    _startTicker();
  }

  void _retry() {
    setState(() => _newRound());
    _startTicker();
  }

  void _toChecks() => setState(() => _phase = 1);

  void _record(String id, bool ok) {
    if (_answered.add(id)) {
      if (ok) _firstTry.add(id);
      widget.scoring.recordAnswer(
        knowledgePointId: widget.level.knowledgePointId,
        level: widget.level.level,
        newContext: widget.level.level == 3,
        correct: ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: id,
      );
      widget.scoring.recordAppliedToo(
        knowledgePointId: widget.level.knowledgePointId,
        level: widget.level.level,
        correct: ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: id,
      );
    }
  }

  void _choose(int i) {
    final c = widget.level.checks[_check];
    final ok = i == c.answer;
    setState(() {
      _record(c.id, ok);
      _wrongRun.record(ok);
      if (ok) {
        _wrongHint = null;
        _reason = '✓ ${c.why}';
        if (_check + 1 >= widget.level.checks.length) {
          // 看气泡收集算一项：整局都没点早才算第一次就对。
          _record('collect-timing', !_everEarly);
          _phase = 2;
        } else {
          _check++;
        }
      } else {
        _wrongHint = c.hint;
        _reason = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_phase == 2) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: lv.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry.length,
          total: 1 + lv.checks.length,
          learned: [
            SettlementLearnedItem(title: '这一关', explanation: lv.explain),
            for (final i in lv.items)
              SettlementLearnedItem(title: i.label, explanation: i.why),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: lv.title,
      report: ChemReportButton(targetId: lv.title, questionId: lv.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _phase == 0
                  ? '加热高锰酸钾，导管口开始冒气泡。盯着气泡，觉得可以收集了，就点「现在收集」。'
                  : '氧气收好了。再回答 ${lv.checks.length} 个小问题。',
              key: const Key('col-title'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 230,
              child: CustomPaint(
                key: const Key('col-scene'),
                painter: _ScenePainter(
                  t: _t,
                  times: _times,
                  pressAt: _pressAt,
                  early: _early,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Legend(color: Color(0xFFB0BEC5), text: '空气'),
                const SizedBox(width: 18),
                _Legend(color: atomColorOf('O'), text: '氧气'),
              ],
            ),
            const SizedBox(height: 8),
            if (_phase == 0) ..._handsOn() else ..._checks(),
          ],
        ),
      ),
    );
  }

  List<Widget> _handsOn() {
    final pressed = _pressAt != null;
    final done = pressed && _t - _pressAt! >= _collectSecs;
    String msg;
    if (!pressed) {
      msg = _pastWindow(_t) && _evenNow
          ? '气泡一直在冒，瓶口已经有气体跑掉了，再不收集就浪费了！'
          : '气泡在冒了，再看看。';
    } else if (!done) {
      msg = '气体正在把集气瓶里的水排出来……';
    } else if (_early) {
      msg = '收早了：刚开始冒出来的是装置里原来的空气，它们混进了集气瓶，收到的氧气不纯。点「重来」再试一次，这一关会少一颗星。';
    } else if (_late) {
      msg = '收晚了：气泡连续冒了太久，集气瓶早就装满，多出来的氧气从瓶口跑掉了，白白浪费。点「重来」再试一次，这一关会少一颗星。';
    } else {
      msg = '✓ 气泡已经连续、均匀地冒了，这时候收集，瓶里是氧气。刚开始冒的气泡是装置里的空气，要等它们过去。';
    }
    return [
      Text(
        msg,
        key: const Key('col-msg'),
        style: TextStyle(
          color: done && !_early && !_late
              ? const Color(0xFF2E7D32)
              : LxColors.text,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          if (done && (_early || _late))
            OutlinedButton(
              key: const Key('col-retry'),
              onPressed: _retry,
              child: const Text('重来'),
            ),
          const Spacer(),
          if (done && !_early && !_late)
            FilledButton(
              key: const Key('col-next'),
              onPressed: _toChecks,
              child: const Text('继续'),
            )
          else
            FilledButton(
              key: const Key('col-now'),
              onPressed: pressed ? null : _collectNow,
              child: const Text('现在收集'),
            ),
        ],
      ),
    ];
  }

  List<Widget> _checks() {
    final c = widget.level.checks[_check];
    return [
      if (_reason != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            _reason!,
            key: const Key('col-reason'),
            style: const TextStyle(color: Color(0xFF2E7D32)),
          ),
        ),
      Text(
        '${_check + 1} / ${widget.level.checks.length}　${c.question}',
        key: const Key('col-question'),
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: LxColors.text,
        ),
      ),
      if (_wrongHint != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _wrongHint!,
            key: const Key('col-hint'),
            style: const TextStyle(color: LxColors.brandAccent),
          ),
        ),
      BackToLearnPrompt(run: _wrongRun, onTap: widget.onBackToLearn),
      const SizedBox(height: 8),
      for (var i = 0; i < c.options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            key: Key('col-opt-${c.id}-$i'),
            onPressed: () => _choose(i),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(c.options[i]),
            ),
          ),
        ),
    ];
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(fontSize: 12, color: LxColors.text)),
    ],
  );
}

/// 水槽、倒立的集气瓶、导管和气泡。
/// 点了「现在收集」后，管口从左边移到瓶口下面，气体进瓶，瓶里的水面从上往下降；
/// 收早了瓶里有灰色的空气点，收对了全是红色的氧气点。
class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.t,
    required this.times,
    required this.pressAt,
    required this.early,
  });
  final double t;
  final List<double> times;
  final double? pressAt;
  final bool early;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final waterTop = h * 0.30;
    final trough = Rect.fromLTRB(4, waterTop, w - 4, h - 4);
    final waterPaint = Paint()..color = const Color(0xFFD6EEFB);
    canvas.drawRRect(
      RRect.fromRectAndRadius(trough, const Radius.circular(14)),
      waterPaint,
    );
    final glass = Paint()
      ..color = const Color(0xFF6D8A99)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(trough, const Radius.circular(14)),
      glass,
    );

    // 集气瓶：倒立在水槽里，瓶口朝下、在水面以下。
    final jarW = w * 0.28;
    final jarCx = w * 0.62;
    final jarTop = h * 0.05;
    final jarBottom = h * 0.78;
    final jar = Rect.fromLTRB(
      jarCx - jarW / 2,
      jarTop,
      jarCx + jarW / 2,
      jarBottom,
    );
    final p = pressAt == null
        ? 0.0
        : ((t - pressAt!) / _collectSecs).clamp(0.0, 1.0);
    final gasFrac = ((p - 0.15) / 0.85).clamp(0.0, 1.0);
    final gasH = jar.height * gasFrac;
    // 瓶里：上面是气体（浅色），下面是水。
    canvas.drawRect(
      Rect.fromLTRB(jar.left, jar.top + gasH, jar.right, jar.bottom),
      Paint()..color = const Color(0xFFB5E0F7),
    );
    if (gasH > 0) {
      canvas.drawRect(
        Rect.fromLTRB(jar.left, jar.top, jar.right, jar.top + gasH),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      // 气体里的点：收早了一半是空气，收对了全是氧气。
      final dots = <Offset>[];
      for (var r = 0; r < (gasH / 16).floor(); r++) {
        for (var c = 0; c < 3; c++) {
          dots.add(
            Offset(
              jar.left + jar.width * (0.2 + 0.3 * c) + (r.isEven ? 0 : 8),
              jar.top + 10 + r * 16,
            ),
          );
        }
      }
      for (var k = 0; k < dots.length; k++) {
        final air = early && k.isEven;
        canvas.drawCircle(
          dots[k],
          5,
          Paint()..color = air ? const Color(0xFFB0BEC5) : atomColorOf('O'),
        );
      }
    }
    // 水面线（槽里的水面和瓶外一致）。
    canvas.drawLine(
      Offset(trough.left + 8, waterTop),
      Offset(trough.right - 8, waterTop),
      Paint()
        ..color = const Color(0xFF4FC3F7)
        ..strokeWidth = 3,
    );
    final jarLine = Paint()
      ..color = const Color(0xFF6D8A99)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final path = Path()
      ..moveTo(jar.left, jar.bottom)
      ..lineTo(jar.left, jar.top)
      ..lineTo(jar.right, jar.top)
      ..lineTo(jar.right, jar.bottom);
    canvas.drawPath(path, jarLine);

    // 导管：从左边伸进水里，管口在水槽底部附近；点了收集就移到瓶口下面。
    final mouthY = h * 0.84;
    final startX = w * 0.18;
    final mouthX = startX + (jarCx - startX) * (p / 0.15).clamp(0.0, 1.0);
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.12)
        ..lineTo(startX - 10, h * 0.12)
        ..quadraticBezierTo(startX - 10, mouthY, mouthX, mouthY),
      Paint()
        ..color = const Color(0xFF455A64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // 气泡：从管口升起，到水面（或瓶里的水面）消失。
    final top = pressAt != null && p > 0 ? jar.top + gasH : waterTop;
    for (final bt in times) {
      if (bt > t) break;
      final f = (t - bt) / _riseSecs;
      if (f >= 1) continue;
      final y = mouthY - (mouthY - (p > 0.15 ? top : waterTop)) * f;
      if (y < top) continue;
      canvas.drawCircle(
        Offset(mouthX + 3 * math.sin(f * 9 + bt * 7), y),
        5,
        Paint()..color = const Color(0xCCFFFFFF),
      );
      canvas.drawCircle(
        Offset(mouthX + 3 * math.sin(f * 9 + bt * 7), y),
        5,
        Paint()
          ..color = const Color(0xFF4FC3F7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter o) =>
      o.t != t || o.pressAt != pressAt || o.early != early || o.times != times;
}
