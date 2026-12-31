import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/valence_build_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 化合价积木：点 ＋／－ 增减正价、负价元素的原子个数，天平两边是「正价总数」与「负价总数」；
/// 两边相等且是最小整数比时，积木拼成化学式。不限时、不扣分；用了「提示」的那一题不算第一次就对。
class ValenceBuildPage extends StatefulWidget {
  const ValenceBuildPage({
    super.key,
    required this.scoring,
    required this.level,
  });

  final ChemistryScoring scoring;
  final ValenceLevel level;

  @override
  State<ValenceBuildPage> createState() => _ValenceBuildPageState();
}

const _subs = '₀₁₂₃₄₅₆₇₈₉';

String _sub(int n) =>
    n == 1 ? '' : [for (final c in '$n'.split('')) _subs[int.parse(c)]].join();

class _ValenceBuildPageState extends State<ValenceBuildPage> {
  int _idx = 0;
  int _p = 1;
  int _n = 1;

  /// 开局个数：各 1 个；若 1:1 本来就是答案，改成正价元素 2 个，必须动手调。
  void _resetCounts() {
    final it = _item;
    _p = it.posCount == 1 && it.negCount == 1 ? 2 : 1;
    _n = 1;
  }

  @override
  void initState() {
    super.initState();
    _resetCounts();
  }

  bool _hinted = false;
  bool _showHint = false;
  int _firstTry = 0;

  ValenceItem get _item => widget.level.items[_idx];

  void _bump(bool pos, int d) => setState(() {
    if (pos) {
      _p = (_p + d).clamp(1, 9);
    } else {
      _n = (_n + d).clamp(1, 9);
    }
    _showHint = false;
  });

  void _next() {
    final ok = !_hinted;
    if (ok) _firstTry++;
    widget.scoring.recordAnswer(
      knowledgePointId: widget.level.knowledgePointId,
      level: widget.level.level,
      newContext: widget.level.level == 3,
      correct: ok,
      answeredAt: DateTime.now().toUtc(),
      questionId: _item.id,
    );
    setState(() {
      _idx++;
      if (_idx < widget.level.items.length) _resetCounts();
      _hinted = false;
      _showHint = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_idx >= lv.items.length) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: 'valence-L${lv.level}'),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry,
          total: lv.items.length,
          learned: [
            SettlementLearnedItem(title: '由化合价写化学式', explanation: lv.explain),
            for (final it in lv.items)
              SettlementLearnedItem(
                title: '${it.name} ${it.formula}',
                explanation: it.why,
              ),
          ],
        ),
      );
    }
    final it = _item;
    final posTotal = _p * it.pos.v;
    final negTotal = _n * it.neg.v;
    final balanced = posTotal == negTotal;
    final simplest = balanced && _p == it.posCount && _n == it.negCount;
    final formula = '${it.pos.sym}${_sub(_p)}${it.neg.sym}${_sub(_n)}';

    String msg;
    if (simplest) {
      msg = '✓ 平了！$formula 读作${it.name}。';
    } else if (balanced) {
      msg = '两边相等了，但个数还能约成更小的整数比，再调一调。';
    } else {
      msg = '还没平：正价总数 +$posTotal，负价总数 −$negTotal。调整原子个数，让两边一样大。';
    }

    return LessonScaffold(
      subject: 'chemistry',
      title: lv.title,
      report: ChemReportButton(targetId: lv.title, questionId: 'valence-L${lv.level}'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '第 ${_idx + 1} / ${lv.items.length} 个：${it.pos.name}显 +${it.pos.v} 价，${it.neg.name}显 −${it.neg.v} 价。点 ＋／－ 让天平放平。',
              key: const Key('val-title'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: CustomPaint(
                key: const Key('val-beam'),
                painter: _BeamPainter(
                  left: posTotal,
                  right: negTotal,
                  solved: simplest,
                  balanced: balanced,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _stepper('pos', it.pos, _p, '+${it.pos.v}', true),
                _stepper('neg', it.neg, _n, '−${it.neg.v}', false),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                formula,
                key: const Key('val-formula'),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: simplest ? const Color(0xFF2E7D32) : LxColors.text,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              msg,
              key: const Key('val-msg'),
              style: TextStyle(
                color: simplest ? const Color(0xFF2E7D32) : LxColors.text,
              ),
            ),
            if (_showHint && !simplest)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  balanced
                      ? '提示：两种原子的个数有公约数，同时除掉它。'
                      : '提示：先找正价数 ${it.pos.v} 和负价数 ${it.neg.v} 的最小公倍数，再用它除以各自的化合价，就是各自的原子个数。',
                  key: const Key('val-hint-text'),
                  style: const TextStyle(color: LxColors.brandAccent),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  key: const Key('val-hint'),
                  onPressed: simplest
                      ? null
                      : () => setState(() {
                          _hinted = true;
                          _showHint = true;
                        }),
                  child: const Text('提示'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('val-next'),
                  onPressed: simplest ? _next : null,
                  child: Text(_idx + 1 == lv.items.length ? '完成' : '下一个'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepper(String k, ValenceAtom a, int count, String val, bool pos) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${a.sym}（$val）',
          style: const TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _round('val-$k-minus', '−', () => _bump(pos, -1)),
            SizedBox(
              width: 30,
              child: Text(
                '$count',
                key: Key('val-$k-count'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: LxColors.text,
                ),
              ),
            ),
            _round('val-$k-plus', '＋', () => _bump(pos, 1)),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 3,
          runSpacing: 3,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: pos
                      ? const Color(0xFFE57373)
                      : const Color(0xFF64B5F6),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _round(String key, String t, VoidCallback f) => SizedBox(
    width: 34,
    height: 34,
    child: OutlinedButton(
      key: Key(key),
      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: f,
      child: Text(t, style: const TextStyle(fontSize: 18)),
    ),
  );
}

/// 天平：左边正价总数大就左边低，右边负价总数大就右边低；平衡时放平，最简时变绿。
class _BeamPainter extends CustomPainter {
  _BeamPainter({
    required this.left,
    required this.right,
    required this.solved,
    required this.balanced,
  });
  final int left;
  final int right;
  final bool solved;
  final bool balanced;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const top = 26.0;
    final half = math.min(size.width / 2 - 36, 130.0);
    final tilt = balanced ? 0.0 : ((left - right) * 0.05).clamp(-0.4, 0.4);
    final dy = math.sin(tilt) * half;
    final lp = Offset(cx - half, top + dy);
    final rp = Offset(cx + half, top - dy);
    final color = solved
        ? const Color(0xFF43A047)
        : (balanced ? const Color(0xFFFFB300) : const Color(0xFF8D6E63));
    final line = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(lp, rp, line);
    canvas.drawLine(Offset(cx, top), Offset(cx, size.height - 6), line);
    canvas.drawCircle(Offset(cx, top), 6, Paint()..color = color);
    for (final e in [(lp, '+$left'), (rp, '−$right')]) {
      final p = e.$1;
      canvas.drawLine(p, p + const Offset(0, 22), line..strokeWidth = 2);
      canvas.drawArc(
        Rect.fromCenter(center: p + const Offset(0, 22), width: 52, height: 26),
        0,
        math.pi,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: e.$2,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p + Offset(-tp.width / 2, 38));
    }
  }

  @override
  bool shouldRepaint(_BeamPainter o) =>
      o.left != left ||
      o.right != right ||
      o.solved != solved ||
      o.balanced != balanced;
}
