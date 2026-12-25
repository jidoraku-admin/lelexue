// 「学」页每屏配图与可拖演示（MA-130，决定 0094）：只用本科已有的通用画法，按 visual 字段填数据。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

/// 静态配图编号；新增单元只需往数据里填这些编号或在此补充。
const learnVisualIds = {
  'solids', // 立体图形：正方体、圆柱、球
  'views3', // 前面、左面、上面看到的形状
  'topview', // 从正上方往下看
  'dice', // 骰子相对两面和是 7
  'net', // 正方体展开图
};

/// 可拖演示编号。
const learnDraggableIds = {'viewpoint', 'unfold'};

/// 一屏是否有图或演示：visual 非空且是已知编号。
bool learnVisualKnown(String? v) =>
    v != null && (learnVisualIds.contains(v) || learnDraggableIds.contains(v));

const _labels = {
  'solids': '正方体、圆柱、球',
  'views3': '前面、左面、上面看到的形状',
  'topview': '从正上方往下看',
  'dice': '骰子 2 点与 5 点相对',
  'net': '正方体展开图',
};

class LearnVisual extends StatelessWidget {
  const LearnVisual({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    if (id == 'viewpoint') return const ViewpointDemo();
    if (id == 'unfold') return const UnfoldDemo();
    return Semantics(
      label: '配图：${_labels[id] ?? id}',
      child: Container(
        key: Key('learn-visual-$id'),
        height: 140,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(color: LxColors.text, width: 2),
        ),
        child: CustomPaint(painter: _StaticPainter(id)),
      ),
    );
  }
}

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
  _StaticPainter(this.id);
  final String id;

  @override
  void paint(Canvas c, Size s) {
    final h = s.height;
    switch (id) {
      case 'solids':
        final y = h / 2 - 8;
        _box(
          c,
          Rect.fromCenter(
            center: Offset(s.width * .2, y),
            width: 60,
            height: 60,
          ),
          LxColors.sun,
        );
        final cyl = Rect.fromCenter(
          center: Offset(s.width * .5, y),
          width: 56,
          height: 64,
        );
        _box(c, cyl, LxColors.sun);
        _box(c, Rect.fromLTWH(cyl.left, cyl.top - 8, 56, 16), Colors.white);
        c.drawCircle(Offset(s.width * .8, y), 32, _fill(LxColors.sun));
        c.drawCircle(Offset(s.width * .8, y), 32, _line());
        _text(c, '正方体', Offset(s.width * .2, h - 12), size: 14);
        _text(c, '圆柱', Offset(s.width * .5, h - 12), size: 14);
        _text(c, '球', Offset(s.width * .8, h - 12), size: 14);
      case 'views3':
        for (var i = 0; i < 3; i++) {
          final r = Rect.fromCenter(
            center: Offset(s.width * (.2 + .3 * i), h / 2 - 8),
            width: i == 2 ? 70 : 50,
            height: i == 2 ? 40 : 50,
          );
          _box(c, r, LxColors.sun);
          _text(c, const ['前面', '左面', '上面'][i], Offset(r.center.dx, h - 14));
        }
      case 'topview':
        _box(
          c,
          Rect.fromCenter(
            center: Offset(s.width * .6, h * .7),
            width: 60,
            height: 36,
          ),
          LxColors.sun,
        );
        c.drawLine(
          Offset(s.width * .6, 10),
          Offset(s.width * .6, h * .7 - 24),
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
    }
  }

  @override
  bool shouldRepaint(_StaticPainter o) => o.id != id;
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

const viewpointNames = ['前面', '左面', '上面'];
// 每个位置看到的：正方体、圆柱、球。
const viewpointShapes = [
  ['正方形', '长方形', '圆'],
  ['正方形', '长方形', '圆'],
  ['正方形', '圆', '圆'],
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
          '圆柱是${viewpointShapes[i][1]}，球是${viewpointShapes[i][2]}。',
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
          _t > .9 ? '摊开了：一共 6 个面，数一数。' : '拖动滑块，把盒子摊开。',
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
      _drawNet(c, Offset(s.width / 2 - 45, 4), 32, t);
  @override
  bool shouldRepaint(_UnfoldPainter o) => o.t != t;
}
