// 第五章概念关「光线实验台」（PH-IN-110）：把透镜放进平行光的光路，亲眼看光线怎么走，
// 再确定该用哪块。光路按几何画：凸透镜会聚到焦点、凹透镜发散（虚线为反向延长线）、平板玻璃不变。
// 数据来自 lensbench-ch05.json；不计时，答错不扣分，可随便换透镜试。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';

class LensTask {
  const LensTask(this.prompt, this.answer, this.why);
  final String prompt;
  final String answer;
  final String why;
}

class LensBenchData {
  LensBenchData._(this.title, this.intro, this.texts, this.lenses, this.tasks, this.learn);

  final String title;
  final String intro;
  final Map<String, dynamic> texts;

  /// id → (名称, 效果描述)
  final Map<String, ({String label, String effect})> lenses;
  final List<LensTask> tasks;
  final String learn;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key] as String;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  factory LensBenchData.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final lenses = {
      for (final l in (j['lenses'] as List).cast<Map<String, dynamic>>())
        l['id'] as String: (label: l['label'] as String, effect: l['effect'] as String),
    };
    final tasks = [
      for (final t in (j['tasks'] as List).cast<Map<String, dynamic>>())
        LensTask(t['prompt'] as String, t['answer'] as String, t['why'] as String),
    ];
    for (final t in tasks) {
      if (!lenses.containsKey(t.answer)) {
        throw FormatException('题目「${t.prompt}」的答案不在透镜里');
      }
    }
    return LensBenchData._(
      j['title'] as String,
      j['intro'] as String,
      j['texts'] as Map<String, dynamic>,
      lenses,
      tasks,
      j['learn'] as String,
    );
  }
}

class LensBenchLoader extends StatefulWidget {
  const LensBenchLoader({super.key});

  @override
  State<LensBenchLoader> createState() => _LensBenchLoaderState();
}

class _LensBenchLoaderState extends State<LensBenchLoader> {
  Future<LensBenchData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('lensbench-ch05.json'))
        .then(LensBenchData.parse);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LensBenchData>(
    future: _future,
    builder: (context, s) => s.hasData
        ? LensBenchPage(data: s.data!)
        : LessonScaffold(
            subject: 'physics',
            title: '',
            phase: 1,
            onClose: () => Navigator.of(context).maybePop(),
            body: Center(
              child: s.hasError
                  ? const Text('关卡数据读取失败，请稍后再试。')
                  : const CircularProgressIndicator(),
            ),
          ),
  );
}

class LensBenchPage extends StatefulWidget {
  const LensBenchPage({super.key, required this.data});
  final LensBenchData data;

  @override
  State<LensBenchPage> createState() => _LensBenchPageState();
}

class _LensBenchPageState extends State<LensBenchPage> {
  int _i = 0;
  String? _lens; // 光路里当前的透镜
  bool _solved = false;
  bool _wrongOnce = false;
  String? _msg;
  String? _selectedCard;
  final List<bool> _first = [];

  LensBenchData get _d => widget.data;
  bool get _finished => _i >= _d.tasks.length;

  void _put(String id) => setState(() {
    if (_solved) return;
    _lens = id;
    _msg = null;
    _selectedCard = null;
  });

  void _check() {
    if (_lens == null || _solved) return;
    final t = _d.tasks[_i];
    final ok = _lens == t.answer;
    setState(() {
      if (ok) {
        _solved = true;
        _first.add(!_wrongOnce);
        _msg = t.why;
      } else {
        _wrongOnce = true;
        final l = _d.lenses[_lens]!;
        _msg =
            '${_d.text('wrongPrefix', {'lens': l.label, 'effect': l.effect})}${_d.text('retry')}';
      }
    });
  }

  void _next() => setState(() {
    _i++;
    _lens = null;
    _solved = false;
    _wrongOnce = false;
    _msg = null;
  });

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch05_lens_concept',
        kind: FeedbackTargetKind.game,
        unit: 'u5',
      ),
      body: _finished ? _summary() : _play(),
    );
  }

  Widget _summary() => PhysicsSettlement(
    key: const Key('lensbench-settlement'),
    results: List.of(_first),
    summaryLine: _d.text('summary', {
      'correct': _first.where((x) => x).length,
      'total': _first.length,
    }),
    learned: [SettlementLearnedItem(title: _d.title, explanation: _d.learn)],
    onNext: () => Navigator.of(context).maybePop(),
    onBackToLesson: () => Navigator.of(context).maybePop(),
  );

  Widget _play() {
    final t = _d.tasks[_i];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _d.text('progress', {'n': _i + 1, 'total': _d.tasks.length}),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (_i == 0) ...[const SizedBox(height: 4), Text(_d.intro)],
        const SizedBox(height: 8),
        Text(t.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        DragTarget<String>(
          onWillAcceptWithDetails: (_) => !_solved,
          onAcceptWithDetails: (d) => _put(d.data),
          builder: (context, cand, _) => Container(
            key: const Key('lensbench-beam'),
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFF10223A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cand.isNotEmpty ? const Color(0xFFFFB300) : Colors.transparent,
                width: 3,
              ),
            ),
            child: CustomPaint(
              painter: LensBeamPainter(_lens, paperLabel: _d.text('paper')),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        if (_lens == null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_d.text('empty'), style: const TextStyle(color: Color(0xFF757575))),
          ),
        const SizedBox(height: 10),
        Text(_d.text('lensTray')),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final e in _d.lenses.entries) _card(e.key, e.value.label)],
        ),
        const SizedBox(height: 12),
        if (_msg != null)
          Text(
            _msg!,
            key: const Key('lensbench-feedback'),
            style: TextStyle(
              color: _solved ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
            ),
          ),
        const SizedBox(height: 8),
        if (!_solved)
          LxButton.primary(
            key: const Key('lensbench-check'),
            onPressed: _lens == null ? null : _check,
            label: _d.text('check'),
          )
        else
          LxButton.primary(
            key: const Key('lensbench-next'),
            onPressed: _next,
            label: _d.text('next'),
          ),
      ],
    );
  }

  Widget _card(String id, String label) {
    final chip = Container(
      key: Key('lensbench-card-$id'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _lens == id ? const Color(0xFFFFF3CD) : const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _selectedCard == id ? const Color(0xFF2962FF) : const Color(0xFF90A4AE),
          width: _selectedCard == id ? 3 : 1.5,
        ),
      ),
      child: Text(label),
    );
    return Draggable<String>(
      data: id,
      maxSimultaneousDrags: _solved ? 0 : 1,
      feedback: Material(color: Colors.transparent, child: Opacity(opacity: 0.85, child: chip)),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      // 点一下卡片就放进光路（拖放之外的另一种操作）。
      child: GestureDetector(onTap: () => _put(id), child: chip),
    );
  }
}

/// 光路画法（逻辑坐标按画布宽高缩放）：5 条平行光从左入射，透镜在 x = 0.4 处，白纸放在焦平面。
class LensBeamPainter extends CustomPainter {
  LensBeamPainter(this.lens, {required this.paperLabel});

  final String? lens;
  final String paperLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);
    final cy = h / 2;
    final lx = w * 0.4;
    final f = w * 0.3; // 焦距（画面长度）
    final spread = h * 0.14;
    final ray = Paint()
      ..color = const Color(0xFFFFD54F)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final dash = Paint()
      ..color = const Color(0xAAFFD54F)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final axis = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, cy), Offset(w, cy), axis);
    for (var k = -2; k <= 2; k++) {
      final y = cy + k * spread;
      final path = Path()..moveTo(0, y);
      if (lens == null) {
        path.lineTo(w, y);
      } else {
        path.lineTo(lx, y);
        switch (lens) {
          case 'convex':
            // 过焦点后继续前进到画面右端。
            final fx = lx + f, fy = cy;
            final dx = fx - lx, dy = fy - y;
            final tEnd = (w - lx) / dx;
            path.lineTo(lx + dx * tEnd, y + dy * tEnd);
          case 'concave':
            // 反向延长线过左侧虚焦点 (lx - f, cy)。
            final vx = lx - f, vy = cy;
            final dx = lx - vx, dy = y - vy;
            final tEnd = (w - vx) / dx;
            path.lineTo(vx + dx * tEnd, vy + dy * tEnd);
            canvas.drawLine(Offset(lx, y), Offset(vx, vy), dash);
          default:
            path.lineTo(w, y);
        }
      }
      canvas.drawPath(path, ray);
    }
    if (lens == 'convex' || lens == 'concave') {
      final fill = Paint()..color = const Color(0xCC90CAF9);
      final edge = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final top = cy - h * 0.38, bot = cy + h * 0.38;
      final lensPath = Path();
      if (lens == 'convex') {
        lensPath
          ..moveTo(lx, top)
          ..quadraticBezierTo(lx + 22, cy, lx, bot)
          ..quadraticBezierTo(lx - 22, cy, lx, top);
      } else {
        lensPath
          ..moveTo(lx - 12, top)
          ..lineTo(lx + 12, top)
          ..quadraticBezierTo(lx - 2, cy, lx + 12, bot)
          ..lineTo(lx - 12, bot)
          ..quadraticBezierTo(lx + 2, cy, lx - 12, top);
      }
      canvas.drawPath(lensPath, fill);
      canvas.drawPath(lensPath, edge);
    } else if (lens == 'glass') {
      final r = Rect.fromLTRB(lx - 8, cy - h * 0.38, lx + 8, cy + h * 0.38);
      canvas.drawRect(r, Paint()..color = const Color(0x8890CAF9));
      canvas.drawRect(
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (lens == 'convex') {
      // 白纸在焦点处，光斑最小最亮。
      final px = lx + f;
      canvas.drawLine(
        Offset(px, cy - h * 0.3),
        Offset(px, cy + h * 0.3),
        Paint()
          ..color = Colors.white70
          ..strokeWidth = 3,
      );
      canvas.drawCircle(Offset(px, cy), 7, Paint()..color = const Color(0xFFFFF59D));
      final tp = TextPainter(
        text: TextSpan(
          text: paperLabel,
          style: TextStyle(fontFamily: LxTheme.fontFamily, color: Colors.white70, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(px - tp.width / 2, cy + h * 0.3 + 2));
    }
  }

  @override
  bool shouldRepaint(LensBeamPainter old) => old.lens != lens;
}
