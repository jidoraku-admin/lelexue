import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/pour_sort_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../lab_art/lab_art.dart';
import '../report_entry.dart';

/// C-IN-82 倒水分类：先点一个物品，再点要倒入的瓶。
/// 不限时、不会输；倒错时该瓶变浑并说明原因，物品留在原处，不扣分；
/// 一瓶倒满开一朵花。每个物品首次倒对或首次倒错各计一次作答。
class PourSortPage extends StatefulWidget {
  const PourSortPage({
    super.key,
    required this.scoring,
    required this.level,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final PourLevel level;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  @override
  State<PourSortPage> createState() => _PourSortPageState();
}

/// 一次倾倒动画的起止位置（相对动画层）。
class _Flight {
  _Flight({
    required this.label,
    required this.from,
    required this.mouth,
    required this.bottleBody,
    required this.ok,
    required this.bottleId,
  });
  final String label;
  final Offset from; // 物品中心
  final Offset mouth; // 瓶口中心
  final Rect bottleBody;
  final bool ok;
  final String bottleId;
}

class _PourSortPageState extends State<PourSortPage>
    with TickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  final GlobalKey _stackKey = GlobalKey();
  final Map<String, GlobalKey> _itemKeys = {};
  final Map<String, GlobalKey> _bottleKeys = {};
  _Flight? _flight;

  /// 放对后瓶里演示后果的小动画（污染变浑、溢出、起泡、没问题）。
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..addStatusListener((_) => setState(() {}));
  String? _fxBottle;
  String? _fxItem;
  String _fxKind = '';

  GlobalKey _ik(String id) => _itemKeys.putIfAbsent(id, GlobalKey.new);
  GlobalKey _bk(String id) => _bottleKeys.putIfAbsent(id, GlobalKey.new);

  @override
  void dispose() {
    _anim.dispose();
    _fx.dispose();
    super.dispose();
  }

  Rect? _localRect(GlobalKey k) {
    final stack = _stackKey.currentContext?.findRenderObject();
    final box = k.currentContext?.findRenderObject();
    if (stack is! RenderBox || box is! RenderBox) return null;
    if (!stack.attached || !box.attached || !box.hasSize) return null;
    final tl = stack.globalToLocal(box.localToGlobal(Offset.zero));
    return tl & box.size;
  }

  /// 在状态更新前记下物品和瓶口位置，并启动（可随时重启的）倾倒动画。
  void _startFlight(PourItem item, PourBottle b, bool ok) {
    final from = _localRect(_ik(item.id));
    final bottle = _localRect(_bk(b.id));
    if (from == null || bottle == null) return;
    _flight = _Flight(
      label: item.label,
      from: from.center,
      mouth: Offset(bottle.center.dx, bottle.top + 6),
      bottleBody: bottle,
      ok: ok,
      bottleId: b.id,
    );
    _anim.forward(from: 0);
  }

  final Map<String, List<PourItem>> _in = {};
  final Set<String> _scored = {};
  final Set<String> _firstTry = {};
  String? _selected;
  String? _cloudy;
  String? _note;
  final _wrongRun = WrongRun();
  String? _reason;

  Iterable<PourItem> get _left =>
      widget.level.items.where((i) => !_in.values.any((l) => l.contains(i)));

  bool get _done => _left.isEmpty && !_fx.isAnimating;

  void _pour(PourBottle b) {
    final sel = _selected;
    if (sel == null) return;
    final item = widget.level.items.firstWhere((i) => i.id == sel);
    final r = judgePour(widget.level, item, b.id);
    _startFlight(item, b, r.ok);
    setState(() {
      if (_scored.add(item.id)) {
        if (r.ok) _firstTry.add(item.id);
        widget.scoring.recordAnswer(
          knowledgePointId: widget.level.knowledgePointId,
          level: widget.level.level,
          correct: r.ok,
          answeredAt: DateTime.now().toUtc(),
          questionId: item.id,
          newContext: widget.level.level == 3,
        );
        widget.scoring.recordAppliedToo(
          knowledgePointId: widget.level.knowledgePointId,
          level: widget.level.level,
          correct: r.ok,
          answeredAt: DateTime.now().toUtc(),
          questionId: item.id,
        );
      }
      _selected = null;
      _wrongRun.record(r.ok);
      if (r.ok) {
        (_in[b.id] ??= []).add(item);
        if (item.fx.isNotEmpty) {
          _fxBottle = b.id;
          _fxItem = item.id;
          _fxKind = item.fx;
          _fx.forward(from: 0);
        }
        _cloudy = null;
        _note = null;
        _reason = '✓ ${r.note}';
      } else {
        _cloudy = b.id;
        _note = r.note;
        _reason = null;
      }
    });
  }

  /// 矮屏时压缩固定区（见 build）。
  bool _tight = false;

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: lv.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry.length,
          total: lv.items.length,
          learned: [
            SettlementLearnedItem(title: '这一关分类', explanation: lv.explain),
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
      // 说明与瓶子固定在上方，物品在下面滚动：答错后的讲解和瓶子始终完整可见。
      body: Stack(
        key: _stackKey,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              // 矮屏（如 360×560）：固定区压缩，物品区才有地方露出来、可滚动。
              _tight = box.maxHeight < 460;
              return Padding(
                padding: EdgeInsets.all(_tight ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '先点一个物品，再点它该倒进的瓶。',
                      style: TextStyle(color: LxColors.text),
                    ),
                    // 讲解区高度固定：有没有讲解，瓶子和物品的位置都不动。
                    SizedBox(
                      height: _tight ? 48 : (lv.items.length > 6 ? 150 : 108),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_note != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _note!,
                                  key: const Key('ps-note'),
                                  style: const TextStyle(color: LxColors.text),
                                ),
                              ),
                            BackToLearnPrompt(
                              run: _wrongRun,
                              onTap: widget.onBackToLearn,
                            ),
                            if (_reason != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _reason!,
                                  key: const Key('ps-reason'),
                                  style: const TextStyle(color: LxColors.text),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final b in lv.bottles) Expanded(child: _bottle(b)),
                      ],
                    ),
                    SizedBox(height: _tight ? 4 : 12),
                    SizedBox(
                      height: _tight ? 0 : 28,
                      child: _selected == null && _in.isEmpty && _scored.isEmpty
                          ? const Text(
                              '先点一个物品试试',
                              key: Key('ps-finger'),
                              style: TextStyle(color: LxColors.brandAccent),
                            )
                          : null,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [for (final i in _left) _item(i)],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (_, _) => _flightLayer(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 倾倒动画层：物品飞到瓶口上方并倾斜，水流落入瓶中；
  /// 放错时物品弹回原处并淡出，瓶子左右晃动。不接收点击，不拖慢连续操作。
  Widget _flightLayer() {
    final f = _flight;
    if (f == null || !_anim.isAnimating) return const SizedBox.shrink();
    final t = _anim.value;
    final above = Offset(f.mouth.dx, f.mouth.dy - 24);
    final dir = f.mouth.dx >= f.from.dx ? 1.0 : -1.0;
    Offset pos;
    double angle = 0;
    double opacity = 1;
    if (t < 0.4) {
      final k = Curves.easeOut.transform(t / 0.4);
      pos = Offset.lerp(f.from, above, k)!;
    } else if (t < 0.75) {
      final k = Curves.easeInOut.transform((t - 0.4) / 0.35);
      pos = above;
      angle = dir * 1.1 * k;
    } else {
      final k = (t - 0.75) / 0.25;
      angle = dir * 1.1 * (1 - k);
      if (f.ok) {
        pos = above;
        opacity = 1 - k;
      } else {
        pos = Offset.lerp(above, f.from, Curves.easeIn.transform(k))!;
        opacity = 1 - k;
      }
    }
    final stream = <Widget>[];
    if (t >= 0.5 && t < 0.85) {
      final k = (t - 0.5) / 0.35;
      final color = f.ok ? const Color(0xFF4FC3F7) : const Color(0xFF90A4AE);
      for (var n = 0; n < 5; n++) {
        final p = (k * 1.4 - n * 0.12).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        final y = f.mouth.dy - 6 + p * 40;
        stream.add(
          Positioned(
            left: f.mouth.dx - 3 + (n.isEven ? 2 : -2),
            top: y,
            child: Container(
              width: 6,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        );
      }
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ...stream,
        Positioned(
          left: pos.dx - 36,
          top: pos.dy - 16,
          width: 72,
          height: 32,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: angle,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LxColors.brandAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  f.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: LxColors.text,
                    fontSize: 14,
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

  Widget _item(PourItem i) {
    return KeyedSubtree(
      key: _ik(i.id),
      child: Material(
        color: _selected == i.id ? LxColors.brandAccent : LxColors.background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: Key('ps-item-${i.id}'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _selected = i.id),
          child: Container(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: LxColors.textSecondary),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (i.art.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InstrumentArt(
                      LabInstrument.values.byName(i.art),
                      key: Key('ps-art-${i.id}'),
                      size: 44,
                      fill: i.artFill,
                      flame: i.artFlame,
                    ),
                  ),
                Flexible(
                  child: Text(
                    i.label,
                    style: const TextStyle(
                      color: LxColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottle(PourBottle b) {
    final got = _in[b.id] ?? const <PourItem>[];
    final total = widget.level.countIn(b.id);
    final full = got.length == total;
    final cloudy = _cloudy == b.id;
    final fill = total == 0 ? 0.0 : got.length / total;
    return KeyedSubtree(
      key: _bk(b.id),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, child) => Transform.translate(
          offset: Offset(
            _flight != null &&
                    !_flight!.ok &&
                    _flight!.bottleId == b.id &&
                    _anim.isAnimating &&
                    _anim.value > 0.5
                ? math.sin(_anim.value * 60) * 6 * (1 - _anim.value)
                : 0,
            0,
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: InkWell(
            key: Key('ps-bottle-${b.id}'),
            onTap: () => _pour(b),
            child: Column(
              children: [
                // 瓶口：窄一点，看起来像瓶子。
                Container(
                  width: 36,
                  height: 12,
                  decoration: BoxDecoration(
                    color: cloudy
                        ? const Color(0xFFCFD8DC)
                        : LxColors.background,
                    border: Border.all(color: LxColors.textSecondary),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ),
                Container(
                  height: _tight ? 96 : 168,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: cloudy
                        ? const Color(0xFFCFD8DC)
                        : LxColors.background,
                    border: Border.all(color: LxColors.textSecondary),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(10),
                      topRight: Radius.circular(10),
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOut,
                            heightFactor: fill,
                            widthFactor: 1,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0xFF9ED8F2),
                                border: Border(
                                  top: BorderSide(
                                    color: Color(0xFF4FC3F7),
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_fxBottle == b.id && _fx.isAnimating)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              key: Key('ps-fx-${b.id}'),
                              painter: _FxPainter(_fxKind, _fx.value),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Text(
                              full ? '✓ ${b.name}' : b.name,
                              style: const TextStyle(
                                color: LxColors.text,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${got.length}/$total',
                              key: Key('ps-count-${b.id}'),
                              style: const TextStyle(color: LxColors.text),
                            ),
                            if (cloudy)
                              const Text('放错了', key: Key('ps-cloudy')),
                            // 瓶子高度固定：放进的物品在瓶里滚动看，瓶子不再变高。
                            // C-IN-208：瓶里不再堆小字（被截断、看不清），
                            // 放进去的物品只留小图（无图的物品留一个点），整句话在上方反馈里讲。
                            Expanded(
                              child: SingleChildScrollView(
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    for (final i in got)
                                      Semantics(
                                        label: '已放入：${i.label}',
                                        child: i.art.isEmpty
                                            ? const Icon(
                                                Icons.circle,
                                                size: 14,
                                                color: LxColors.textSecondary,
                                              )
                                            : Stack(
                                                children: [
                                                  AnimatedBuilder(
                                                    animation: _fx,
                                                    builder: (_, child) {
                                                      final on =
                                                          i.id == _fxItem &&
                                                          _fx.isAnimating;
                                                      return Transform.scale(
                                                        scale: on
                                                            ? 1 +
                                                                  0.8 *
                                                                      math.sin(
                                                                        math.pi *
                                                                            _fx.value,
                                                                      )
                                                            : 1,
                                                        child: child,
                                                      );
                                                    },
                                                    child: InstrumentArt(
                                                      LabInstrument.values
                                                          .byName(i.art),
                                                      size: 30,
                                                      fill: i.artFill,
                                                      flame: i.artFlame,
                                                    ),
                                                  ),
                                                  // 刚放进去的这一项：后果就在这张药品／试管图上演示（放大、变色、起泡）。
                                                  if (i.id == _fxItem &&
                                                      i.fx.isNotEmpty &&
                                                      _fx.isAnimating)
                                                    Positioned.fill(
                                                      child: IgnorePointer(
                                                        child: AnimatedBuilder(
                                                          animation: _fx,
                                                          builder: (_, _) =>
                                                              CustomPaint(
                                                                key: Key(
                                                                  'ps-item-fx-${i.id}',
                                                                ),
                                                                painter:
                                                                    _FxPainter(
                                                                      i.fx,
                                                                      _fx.value,
                                                                    ),
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                  // 后果直接画在药品图上，留作记号。
                                                  if (i.fx.isNotEmpty &&
                                                      i.fx != 'ok')
                                                    Positioned.fill(
                                                      child: IgnorePointer(
                                                        child: CustomPaint(
                                                          key: Key(
                                                            'ps-mark-${i.id}',
                                                          ),
                                                          painter: _FxPainter(
                                                            i.fx,
                                                            0.7,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 放对后在瓶里演示这个做法的后果（一次性小动画，约 1.4 秒）。
class _FxPainter extends CustomPainter {
  _FxPainter(this.kind, this.t);
  final String kind;
  final double t; // 0～1

  @override
  void paint(Canvas canvas, Size size) {
    final fade = t < 0.75 ? 1.0 : (1 - t) / 0.25;
    final w = size.width;
    final h = size.height;
    switch (kind) {
      case 'stain':
        // 污染：墨色从瓶底向上扩散，把药液染浑。
        final p = Paint()
          ..color = const Color(0xFF6D4C41).withValues(alpha: 0.55 * fade);
        final r = (0.2 + 0.8 * t) * w;
        canvas.drawCircle(Offset(w * 0.5, h * 0.85), r, p);
        canvas.drawCircle(Offset(w * 0.3, h * 0.7), r * 0.5, p);
        canvas.drawCircle(Offset(w * 0.75, h * 0.6), r * 0.4, p);
      case 'overflow':
        // 浪费：药液涨过瓶口，溢出来。
        final top = h * (1 - 0.35 - 0.7 * t).clamp(0.0, 1.0);
        canvas.drawRect(
          Rect.fromLTRB(0, top, w, h),
          Paint()
            ..color = const Color(0xFF4FC3F7).withValues(alpha: 0.55 * fade),
        );
        final drop = Paint()
          ..color = const Color(0xFF4FC3F7).withValues(alpha: fade);
        for (var k = 0; k < 4; k++) {
          canvas.drawCircle(
            Offset(
              w * (0.2 + 0.2 * k),
              h * 0.1 + h * 0.6 * t * (0.6 + 0.2 * k),
            ),
            4,
            drop,
          );
        }
      case 'blister':
        // 伤手：红色灼伤斑点起泡。
        final red = Paint()
          ..color = const Color(0xFFE53935).withValues(alpha: 0.6 * fade);
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFFCDD2).withValues(alpha: fade);
        for (var k = 0; k < 5; k++) {
          final c = Offset(w * (0.2 + 0.15 * k), h * (0.35 + 0.12 * (k % 3)));
          final r = 3 + 9 * t * (0.6 + 0.1 * k);
          canvas.drawCircle(c, r, red);
          canvas.drawCircle(c, r, ring);
        }
      case 'ok':
        // 没问题：绿色对勾放大后淡出。
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF2E7D32).withValues(alpha: fade);
        final s = 0.6 + 0.4 * t;
        final c = Offset(w * 0.5, h * 0.55);
        final path = Path()
          ..moveTo(c.dx - 24 * s, c.dy)
          ..lineTo(c.dx - 6 * s, c.dy + 18 * s)
          ..lineTo(c.dx + 26 * s, c.dy - 20 * s);
        canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_FxPainter old) => old.t != t || old.kind != kind;
}
