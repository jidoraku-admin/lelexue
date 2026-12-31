// 「学」页每屏配图与可拖演示（MA-130，决定 0094）：只用本科已有的通用画法，按 visual 字段填数据。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

part 'learn_visual_figs.dart';

/// 静态配图编号；新增单元只需往数据里填这些编号或在此补充。
const learnVisualIds = {
  ..._figIds,
  'solids', // 立体图形：正方体、圆柱、球
  'views3', // 前面、左面、上面看到的形状
  'topview', // 从正上方往下看
  'dice', // 骰子相对两面和是 7
  'net', // 正方体展开图
  'boxnet', // 长方体纸盒展开图（相对的面同色同大）
  'segmap', // 线段图：3 盒每盒 12 支，再加 5 支
  'segmap2', // 线段图：两种思路各先求什么
  'fraclabel', // 分数各部分：分子、分数线、分母
};

/// 可拖演示编号。
const learnDraggableIds = {'viewpoint', 'unfold'};

/// 用图片拼成的配图（曹冲称象：三格图，竖排或横排，图下配短句）；自己决定尺寸，不套 360×140 画布。
const learnPanelIds = {'caochong', 'caochong3'};

/// 一屏是否有图或演示：visual 非空且是已知编号。
bool learnVisualKnown(String? v) =>
    v != null &&
    (learnVisualIds.contains(v) ||
        learnDraggableIds.contains(v) ||
        learnPanelIds.contains(v));

/// 这类配图不按静态画布等比缩放（可拖演示、图片拼图）。
bool learnVisualSelfSized(String? v) =>
    learnDraggableIds.contains(v) || learnPanelIds.contains(v);

const _labels = {
  ..._figLabels,
  'solids': '正方体、圆柱、球',
  'views3': '前面、左面、上面看到的形状',
  'topview': '从正上方往下看',
  'dice': '骰子 2 点与 5 点相对',
  'net': '正方体展开图',
  'boxnet': '长方体纸盒展开图，相对的面颜色相同',
  'segmap': '线段图：3 段每段 12，再接 5，先求前面 3 段',
  'segmap2': '线段图：两种思路，先求红花黄花各多少，或先求共几行',
  'fraclabel': '五分之三：分数线上面是分子 3，下面是分母 5',
};

class LearnVisual extends StatelessWidget {
  const LearnVisual({super.key, required this.id, this.reveal});
  final String id;

  /// 「动一动」演示的进度 0～1：随步骤一点点画出来，不先把答案摆出来；null 表示整幅都画。
  final double? reveal;

  @override
  Widget build(BuildContext context) {
    if (id == 'viewpoint') return const ViewpointDemo();
    if (id == 'unfold') return const UnfoldDemo();
    if (learnPanelIds.contains(id)) return CaochongPanels(only3: id == 'caochong3');
    return Semantics(
      label: '配图：${_labels[id] ?? id}',
      child: LayoutBuilder(
        builder: (context, box) {
          // 按 360×140 的设计画面等比放大：宽屏最多放大到 1.5 倍；父级给了定高（矮屏等比缩小）就按高度收。
          final maxW = box.maxWidth.isFinite ? box.maxWidth : _designW;
          var k = math.min(maxW / _designW, 1.5);
          if (box.hasBoundedHeight && box.maxHeight.isFinite) {
            k = math.min(k, box.maxHeight / _designH);
          }
          final width = box.maxWidth.isFinite ? box.maxWidth : _designW * k;
          return Container(
            key: Key('learn-visual-$id'),
            width: width,
            height: _designH * k,
            decoration: BoxDecoration(
              color: LxColors.subjectTint('math'),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(painter: _StaticPainter(id, k, reveal ?? 1)),
          );
        },
      ),
    );
  }
}

const _designW = 360.0;
const _designH = 140.0;

void _text(Canvas c, String s, Offset center, {double size = 16}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        color: LxColors.text,
        fontSize: size,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

Paint _fill(Color col) => Paint()..color = col;
Paint _line() => Paint()
  ..color = LxColors.text
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2;

void _box(Canvas c, Rect r, Color col) {
  c.drawRect(r, _fill(col));
  c.drawRect(r, _line());
}

class _StaticPainter extends CustomPainter {
  _StaticPainter(this.id, this.k, this.rv);
  final String id;
  final double k;
  final double rv;

  @override
  void paint(Canvas c, Size size) {
    // 在 360×140 的设计画面上画，等比放大后水平居中。
    c.save();
    c.translate((size.width - _designW * k) / 2, 0);
    c.scale(k);
    _figScale = k;
    _figReveal = rv;
    _paintDesign(c);
    c.restore();
  }

  void _paintDesign(Canvas c) {
    const s = Size(_designW, _designH);
    if (_paintFigure(id, c, s)) return;
    final h = s.height;
    switch (id) {
      case 'solids':
        // 长方体和圆柱并排：上一行从前面看，下一行从上面看。
        final xs = [s.width * .3, s.width * .7];
        final y1 = h * .3;
        final y2 = h * .68;
        _box(
          c,
          Rect.fromCenter(center: Offset(xs[0], y1), width: 64, height: 40),
          LxColors.sun,
        );
        _box(
          c,
          Rect.fromCenter(center: Offset(xs[1], y1), width: 44, height: 40),
          LxColors.sun,
        );
        _box(
          c,
          Rect.fromCenter(center: Offset(xs[0], y2), width: 64, height: 30),
          LxColors.sun,
        );
        c.drawCircle(Offset(xs[1], y2), 20, _fill(LxColors.sun));
        c.drawCircle(Offset(xs[1], y2), 20, _line());
        _text(c, '长方体', Offset(xs[0], h - 8), size: 13);
        _text(c, '圆柱', Offset(xs[1], h - 8), size: 13);
        _text(c, '前面看', Offset(s.width * .06, y1), size: 12);
        _text(c, '上面看', Offset(s.width * .06, y2), size: 12);
      case 'views3':
        // 同一个长方体（长 70、宽 40、高 50）：前面 长×高，左面 宽×高，上面 长×宽。
        const sizes = [Size(70, 50), Size(40, 50), Size(70, 40)];
        for (var i = 0; i < 3; i++) {
          final r = Rect.fromCenter(
            center: Offset(s.width * (.2 + .3 * i), h / 2 - 8),
            width: sizes[i].width,
            height: sizes[i].height,
          );
          _box(c, r, LxColors.sun);
          _text(c, const ['前面', '左面', '上面'][i], Offset(r.center.dx, h - 14));
        }
      case 'topview':
        _box(
          c,
          Rect.fromCenter(
            center: Offset(s.width * .6, h * .7),
            width: 44,
            height: 44,
          ),
          LxColors.sun,
        );
        c.drawLine(
          Offset(s.width * .6, 10),
          Offset(s.width * .6, h * .7 - 30),
          _line(),
        );
        _text(c, '从上面往下看', Offset(s.width * .25, h * .35));
      case 'dice':
        for (var i = 0; i < 2; i++) {
          final ctr = Offset(s.width * (.35 + .3 * i), h / 2 + 8);
          _box(
            c,
            Rect.fromCenter(center: ctr, width: 70, height: 70),
            Colors.white,
          );
          final dots = i == 0
              ? [const Offset(-.25, -.25), const Offset(.25, .25)]
              : [
                  const Offset(-.25, -.25),
                  const Offset(.25, -.25),
                  Offset.zero,
                  const Offset(-.25, .25),
                  const Offset(.25, .25),
                ];
          for (final d in dots) {
            c.drawCircle(ctr + d * 70, 5, _fill(LxColors.text));
          }
        }
        _text(c, '2 + 5 = 7', Offset(s.width * .5, 14), size: 14);
      case 'net':
        _drawNet(c, Offset(s.width / 2 - 45, 4), 32, 1);
      case 'boxnet':
        _drawBoxNet(c, Offset(s.width / 2 - 94, 8), 1);
      case 'segmap':
        // 3 小段（每段 12）加 1 小段（5）：括号圈出前面 3 段，先求它。
        final w = math.min(54.0, (s.width - 32) / 4.6);
        final x0 = (s.width - w * 3 - w * .7) / 2;
        for (var i = 0; i < 3; i++) {
          final r = Rect.fromLTWH(x0 + i * w, h * .42, w, 30);
          _box(c, r, LxColors.sun);
          _text(c, '12', r.center, size: 14);
        }
        final r5 = Rect.fromLTWH(x0 + 3 * w, h * .42, w * .7, 30);
        _box(c, r5, Colors.white);
        _text(c, '5', r5.center, size: 14);
        if (_figReveal >= .6) {
          _bracketAbove(c, x0, x0 + 3 * w, h * .42 - 4, '先求 12 × 3 = 36');
        }
        if (_figReveal >= .99) {
          _text(
            c,
            '一共 36 + 5 = 41（支）',
            Offset(s.width / 2, h * .42 + 54),
            size: 14,
          );
        }
      case 'segmap2':
        // 上：红花 2 行、黄花 3 行（每行 6）；下：一共 5 行（每行 6）。
        final w = math.min(36.0, (s.width - 24) / 5.4);
        final x0 = (s.width - w * 5) / 2;
        for (var i = 0; i < 5; i++) {
          final r = Rect.fromLTWH(x0 + i * w, h * .34, w, 24);
          _box(c, r, i < 2 ? LxColors.sun : Colors.white);
          _text(c, '6', r.center, size: 13);
        }
        if (_figReveal >= .5) {
          _bracketAbove(c, x0, x0 + 2 * w, h * .34 - 3, '红 6×2', size: 12);
          _bracketAbove(
            c,
            x0 + 2 * w,
            x0 + 5 * w,
            h * .34 - 3,
            '黄 6×3',
            size: 12,
          );
        }
        if (_figReveal >= .7) {
          for (var i = 0; i < 5; i++) {
            final r = Rect.fromLTWH(x0 + i * w, h * .72, w, 24);
            _box(c, r, LxColors.sun);
            _text(c, '6', r.center, size: 13);
          }
          _bracketAbove(c, x0, x0 + 5 * w, h * .72 - 3, '先求 2+3=5 行', size: 12);
        }
      case 'fraclabel':
        final cx = s.width / 2;
        _text(c, '3', Offset(cx, h * .26), size: 30);
        c.drawLine(Offset(cx - 22, h * .5), Offset(cx + 22, h * .5), _line());
        _text(c, '5', Offset(cx, h * .74), size: 30);
        _text(c, '分子', Offset(cx + 70, h * .26), size: 14);
        _text(c, '分数线', Offset(cx + 70, h * .5), size: 14);
        _text(c, '分母', Offset(cx + 70, h * .74), size: 14);
        _text(c, '读作 五分之三', Offset(cx - 80, h * .5), size: 14);
    }
  }

  @override
  bool shouldRepaint(_StaticPainter o) => o.id != id || o.k != k || o.rv != rv;
}

/// 在 [x1, x2] 上方画一个括号，括号上写 [label]。
void _bracketAbove(
  Canvas c,
  double x1,
  double x2,
  double y,
  String label, {
  double size = 13,
}) {
  final p = Path()
    ..moveTo(x1, y)
    ..lineTo(x1, y - 5)
    ..lineTo(x2, y - 5)
    ..lineTo(x2, y);
  c.drawPath(p, _line());
  _text(c, label, Offset((x1 + x2) / 2, y - 16), size: size);
}

/// 十字形展开图：t=1 全部摊开，t=0 叠在一起。
void _drawNet(Canvas c, Offset o, double u, double t) {
  const cells = [
    Offset(1, 0),
    Offset(0, 1),
    Offset(1, 1),
    Offset(2, 1),
    Offset(1, 2),
    Offset(1, 3),
  ];
  const names = ['上', '左', '前', '右', '下', '后'];
  for (var i = 0; i < cells.length; i++) {
    final p = Offset.lerp(const Offset(1, 1), cells[i], t)!;
    final r = Rect.fromLTWH(o.dx + p.dx * u, o.dy + p.dy * u, u, u);
    _box(c, r, i == 2 ? LxColors.sun : Colors.white);
    if (t > .9) _text(c, names[i], r.center, size: 12);
  }
}

/// 长方体纸盒展开图（长 60、宽 34、高 44）：相对的面颜色相同、大小相同。
/// 一排四个：前、右、后、左（宽度 长、宽、长、宽），上面在前面上方，下面在前面下方。t=1 摊开，t=0 叠在前面上。
void _drawBoxNet(Canvas c, Offset o, double t) {
  const a = 60.0, b = 34.0, h = 44.0;
  // 每面：左上角 x、y，宽、高，名称，颜色序号。
  const faces = [
    (0.0, b, a, h, '前', 0),
    (a, b, b, h, '右', 1),
    (a + b, b, a, h, '后', 0),
    (a + b + a, b, b, h, '左', 1),
    (0.0, 0.0, a, b, '上', 2),
    (0.0, b + h, a, b, '下', 2),
  ];
  final cols = [LxColors.sun, LxColors.explainBg, Colors.white];
  for (final f in faces) {
    final x = f.$1 * t, y = b + (f.$2 - b) * t;
    final w = a + (f.$3 - a) * t, hh = h + (f.$4 - h) * t;
    final r = Rect.fromLTWH(o.dx + x, o.dy + y, w, hh);
    _box(c, r, cols[f.$6]);
    if (t > .9) _text(c, f.$5, r.center, size: 12);
  }
}

const viewpointNames = ['前面', '左面', '上面'];
// 每个位置看到的：正方体、长方体、圆柱、球。
const viewpointShapes = [
  ['正方形', '长方形', '长方形', '圆'],
  ['正方形', '长方形', '长方形', '圆'],
  ['正方形', '长方形', '圆', '圆'],
];

/// 可拖演示一：拖滑块换位置（前面、左面、上面），看到的形状跟着变。
class ViewpointDemo extends StatefulWidget {
  const ViewpointDemo({super.key});
  @override
  State<ViewpointDemo> createState() => _ViewpointDemoState();
}

class _ViewpointDemoState extends State<ViewpointDemo> {
  double _v = 0;
  @override
  Widget build(BuildContext context) {
    final i = _v.round().clamp(0, 2);
    return Column(
      key: const Key('viewpoint-demo'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '站在${viewpointNames[i]}看：正方体是${viewpointShapes[i][0]}，'
          '长方体是${viewpointShapes[i][1]}，圆柱是${viewpointShapes[i][2]}，'
          '球是${viewpointShapes[i][3]}。',
          key: const Key('viewpoint-caption'),
          style: const TextStyle(fontSize: 16),
        ),
        Slider(
          key: const Key('viewpoint-slider'),
          value: _v,
          min: 0,
          max: 2,
          divisions: 2,
          label: viewpointNames[i],
          onChanged: (x) => setState(() => _v = x),
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text('前面'), Text('左面'), Text('上面')],
        ),
      ],
    );
  }
}

/// 可拖演示二：拖滑块把纸盒一面一面摊开，再拖回去合上。
class UnfoldDemo extends StatefulWidget {
  const UnfoldDemo({super.key});
  @override
  State<UnfoldDemo> createState() => _UnfoldDemoState();
}

class _UnfoldDemoState extends State<UnfoldDemo> {
  double _t = 0;
  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('unfold-demo'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 140,
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: LxColors.text, width: 2),
          ),
          child: CustomPaint(painter: _UnfoldPainter(_t)),
        ),
        Slider(
          key: const Key('unfold-slider'),
          value: _t,
          onChanged: (x) => setState(() => _t = x),
        ),
        Text(
          _t > .9 ? '摊开了：一共 6 个面，相对的面颜色相同、形状一样，数一数。' : '拖动滑块，把盒子摊开。',
          key: const Key('unfold-caption'),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}

class _UnfoldPainter extends CustomPainter {
  _UnfoldPainter(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) =>
      _drawBoxNet(c, Offset(s.width / 2 - 94, 8), t);
  @override
  bool shouldRepaint(_UnfoldPainter o) => o.t != t;
}

/// 曹冲称象的三格图：宽屏横排，窄屏竖排（图在左、短句在右）；[only3] 只画「装石头」一格。
class CaochongPanels extends StatelessWidget {
  const CaochongPanels({super.key, this.only3 = false});
  final bool only3;

  static const _captions = [
    '大象上船，画水面线',
    '大象下船，船浮起',
    '装石头，线回水面',
  ];

  Widget _img(int i, {double? size}) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: size == null
        ? AspectRatio(
            aspectRatio: 1,
            child: Image.asset(
              'assets/pep/g3a/art/caochong_${i + 1}.jpg',
              fit: BoxFit.cover,
              semanticLabel: _captions[i],
            ),
          )
        : Image.asset(
            'assets/pep/g3a/art/caochong_${i + 1}.jpg',
            width: size,
            height: size,
            fit: BoxFit.cover,
            semanticLabel: _captions[i],
          ),
  );

  @override
  Widget build(BuildContext context) {
    final idx = only3 ? const [2] : const [0, 1, 2];
    return LayoutBuilder(
      builder: (context, box) {
        final maxW = box.maxWidth.isFinite ? box.maxWidth : 360.0;
        final wide = maxW >= 480 && !only3;
        return Container(
          key: Key(only3 ? 'learn-visual-caochong3' : 'learn-visual-caochong'),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: LxColors.subjectTint('math'),
            borderRadius: BorderRadius.circular(16),
          ),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final i in idx) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          children: [
                            _img(i),
                            const SizedBox(height: 6),
                            Text(
                              _captions[i],
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                )
              : Column(
                  children: [
                    for (final i in idx)
                      Padding(
                        padding: EdgeInsets.only(bottom: i == idx.last ? 0 : 8),
                        child: Row(
                          children: [
                            _img(i, size: 96),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _captions[i],
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
