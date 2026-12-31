// 「学」页补图（MA-300）：线段图、尺子、天平、秤、表格等静态配图。
// 只画数据里已经写明的数，不改任何旁白文字。画面按 360×140 设计，字号不小于 13，
// 外框在 learn_visual.dart 里：圆角浅色底、不画黑框。
part of 'learn_visual.dart';

const _figIds = {
  'topview2', // 立体物 + 向下箭头 + 看到的俯视图
  'oneface', // 一个面时的几种可能，再看一个面缩小范围
  'circlemul', // 30 − 6 × 2：乘法部分圈起来先算
  'rows', // 4 排每排 6 人，再来 5 人
  'segtimes', // 6、3 倍、再多 2
  'faretable', // 买票方案对比表
  'unitladder', // 长度进率梯子
  'rulerdraw', // 尺子上画 5 厘米 8 毫米
  'lenscale', // 1 米、10 米、100 米、1000 米
  'balance', // 天平称硬币
  'massgroups', // 克、千克、吨三档
  'scaleface', // 秤面读数
  'placetable', // 数位表 432
  'seg15x6', // 15 的 6 倍线段图
  'idcode', // 身份证号分段
  'lines1', // 过一点、过两点画直线
  'angledraw', // 角的画法与名称
  'anglecmp', // 边长不同、张口相同的两个角
  'crossangles', // 两条直线相交成 4 个角
  'segcount', // 4 个点数线段 3+2+1
  'rays3', // 一点引出 3 条射线数角
  'fracruler', // 米尺与钟面分数
  'fracone', // 1 看成 7/7，涂 2 份剩 5 份
  'chain', // 数的组成 → 加减 → 乘法
  'seg360', // 全程 360 千米线段图
  'geotable', // 线段射线直线与三种角
  'teams4', // 4 个队两两比赛 6 场
  'tree257', // 2、5、7 摆两位数树状图
  'topviews', // 圆柱、平放长方体的俯视图
  'frac38', // 3/8 是 3 个 1/8
  'masstable', // 质量小调查表
};

const _figLabels = {
  'topview2': '从上面往下看：立体物、向下的箭头和看到的俯视图',
  'oneface': '只看一个正方形的面，可能是正方体或长方体；再看一个长方形的面，就只能是长方体',
  'circlemul': '30 减 6 乘 2，把 6 乘 2 圈起来先算',
  'rows': '4 排每排 6 人，再来 5 人',
  'segtimes': '线段图：6，它的 3 倍，再多 2',
  'faretable': '买票方案对比表',
  'unitladder': '长度单位进率：千米、米、分米、厘米、毫米',
  'rulerdraw': '尺子：从 0 数到 5 厘米，再数 8 小格',
  'lenscale': '1 米、10 米、100 米、1000 米，示意图没有按比例画',
  'balance': '天平：一枚硬币约 6 克，用 5 克和 1 克两个砝码称',
  'massgroups': '克、千克、吨三档的物品',
  'scaleface': '秤面：指针指在 200 克',
  'placetable': '数位表：432 是 4 个百、3 个十、2 个一',
  'seg15x6': '线段图：6 个 15',
  'idcode': '身份证号码各段的意思，示例号码用 × 代替数字',
  'lines1': '过一点能画很多条直线，过两点只能画一条直线',
  'angledraw': '角：顶点 O，边 OA、OB，写作 ∠AOB',
  'anglecmp': '两个张口一样的角，边画长了角的大小不变',
  'crossangles': '两条直线相交，组成 4 个角',
  'segcount': '线上 4 个点：3 + 2 + 1 = 6 条线段',
  'rays3': '从一点引出 3 条射线，一共 3 个角',
  'fracruler': '米尺平均分成 10 份，钟面平均分成 12 份',
  'fracone': '把 1 看成 7/7，涂 2 份，剩 5 份',
  'chain': '数的组成、加减、乘法互相联系',
  'seg360': '线段图：全程 360 千米，已开 150 和 120，还剩多少',
  'geotable': '线段、射线、直线与直角、锐角、钝角对照表',
  'teams4': '4 个队两两比赛：3 + 2 + 1 = 6 场',
  'tree257': '树状图：用 2、5、7 摆两位数',
  'topviews': '圆柱从上面看是圆，平放的长方体从上面看是长方形，底面是正方形时是正方形',
  'frac38': '一个圆平均分成 8 份，取 3 份，是 3 个八分之一',
  'masstable': '质量小调查表：物品名称和质量',
};

/// 当前画面的缩放倍数与「动一动」进度（0～1，1 为整幅）；由 _StaticPainter 在画之前写入。
double _figScale = 1;
double _figReveal = 1;

/// 第 [k] 步（共 [n] 步）是否已经点到。
bool _stepAt(int k, int n) => _figReveal >= k / n - 1e-6;

/// 画面缩小后，把偏小的字放大一点，保证屏上最小的字不小于约 12.6 像素。
double _fs(double size) {
  final onScreen = size * _figScale;
  if (onScreen >= 12.6) return size;
  return math.min(size * 1.25, 12.6 / _figScale);
}

// ───────── 配色：数学主题色（青绿）、深蓝灰线条 ─────────

final Color _ink = LxColors.text;
final Color _acc = LxColors.subjectColor('math');
final Color _accMid = Color.alphaBlend(
  _acc.withValues(alpha: .32),
  Colors.white,
);
final Color _accSoft = Color.alphaBlend(
  _acc.withValues(alpha: .14),
  Colors.white,
);
const Color _paper = Colors.white;
const Color _warn = Color(0xFFD9822B);

Paint _ln([double w = 2, Color? col]) => Paint()
  ..color = col ?? _ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint _fl(Color col) => Paint()..color = col;

void _rrect(
  Canvas c,
  Rect r,
  Color fill, {
  double radius = 6,
  bool edge = true,
}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  c.drawRRect(rr, _fl(fill));
  if (edge) c.drawRRect(rr, _ln(1.6));
}

double _tw(String s, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: _fs(size)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return tp.width;
}

void _tx(
  Canvas c,
  String s,
  Offset center, {
  double size = 14,
  Color? col,
  bool bold = false,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        color: col ?? _ink,
        fontSize: _fs(size),
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

void _txL(
  Canvas c,
  String s,
  Offset leftCenter, {
  double size = 14,
  Color? col,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        color: col ?? _ink,
        fontSize: _fs(size),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, leftCenter - Offset(0, tp.height / 2));
}

void _arr(Canvas c, Offset a, Offset b, {Color? col, double w = 2}) {
  final p = _ln(w, col);
  c.drawLine(a, b, p);
  final d = b - a;
  final u = d / d.distance;
  final n = Offset(-u.dy, u.dx);
  final head = Path()
    ..moveTo(b.dx, b.dy)
    ..lineTo(b.dx - u.dx * 9 + n.dx * 5, b.dy - u.dy * 9 + n.dy * 5)
    ..lineTo(b.dx - u.dx * 9 - n.dx * 5, b.dy - u.dy * 9 - n.dy * 5)
    ..close();
  c.drawPath(head, _fl(col ?? _ink));
}

void _pt(Canvas c, Offset p, {double r = 4, Color? col}) =>
    c.drawCircle(p, r, _fl(col ?? _ink));

/// 一排 [n] 个等宽格子，左上角 [o]，格内写 [labels]。
void _row(
  Canvas c,
  Offset o,
  int n,
  double w,
  double h,
  Color fill, {
  List<String>? labels,
  double size = 14,
}) {
  for (var i = 0; i < n; i++) {
    final r = Rect.fromLTWH(o.dx + i * w, o.dy, w, h);
    c.drawRect(r, _fl(fill));
    c.drawRect(r, _ln(1.6));
    if (labels != null && i < labels.length) {
      _tx(c, labels[i], r.center, size: size);
    }
  }
}

/// 在 [x1, x2] 上方画括号，字写在括号上面；[below] 为 true 时括号在下、字在下面。
void _brace(
  Canvas c,
  double x1,
  double x2,
  double y,
  String label, {
  double size = 13,
  bool below = false,
  Color? col,
}) {
  final d = below ? 1.0 : -1.0;
  final p = Path()
    ..moveTo(x1, y)
    ..lineTo(x1, y + d * 6)
    ..lineTo(x2, y + d * 6)
    ..lineTo(x2, y);
  c.drawPath(p, _ln(1.8, col ?? _acc));
  _tx(c, label, Offset((x1 + x2) / 2, y + d * 18), size: size);
}

// ───────── 小图标（约 22 见方）─────────

void _icon(Canvas c, String kind, Offset o, {double s = 22}) {
  final r = s / 2;
  switch (kind) {
    case 'coin':
      c.drawCircle(o, r, _fl(const Color(0xFFFFD25A)));
      c.drawCircle(o, r, _ln(1.6));
      c.drawCircle(o, r * .55, _ln(1.2));
    case 'egg':
      final e = Rect.fromCenter(center: o, width: s * .72, height: s);
      c.drawOval(e, _fl(const Color(0xFFFFF1D0)));
      c.drawOval(e, _ln(1.6));
    case 'pencil':
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(-math.pi / 4);
      final b = Rect.fromLTWH(-r, -3.5, s * .72, 7);
      c.drawRect(b, _fl(const Color(0xFFFFC83D)));
      c.drawRect(b, _ln(1.4));
      final tip = Path()
        ..moveTo(-r + s * .72, -3.5)
        ..lineTo(r + 2, 0)
        ..lineTo(-r + s * .72, 3.5)
        ..close();
      c.drawPath(tip, _fl(const Color(0xFFF2D6B0)));
      c.drawPath(tip, _ln(1.2));
      c.restore();
    case 'bag':
      final b = Rect.fromCenter(
        center: o + const Offset(0, 2),
        width: s * .8,
        height: s * .86,
      );
      _rrect(c, b, const Color(0xFFF3E3C3), radius: 5);
      c.drawLine(
        Offset(b.left + 2, b.top + 5),
        Offset(b.right - 2, b.top + 5),
        _ln(1.4),
      );
      _tx(c, '米', b.center + const Offset(0, 3), size: 11);
    case 'person':
      c.drawCircle(
        o + Offset(0, -r * .55),
        r * .38,
        _fl(const Color(0xFFFFE0BD)),
      );
      c.drawCircle(o + Offset(0, -r * .55), r * .38, _ln(1.4));
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: o + Offset(0, r * .45),
          width: s * .6,
          height: s * .55,
        ),
        const Radius.circular(6),
      );
      c.drawRRect(body, _fl(_accMid));
      c.drawRRect(body, _ln(1.4));
    case 'truck':
      final cargo = Rect.fromLTWH(o.dx - r, o.dy - r * .6, s * .62, s * .55);
      _rrect(c, cargo, _accSoft, radius: 2);
      final cab = Rect.fromLTWH(
        o.dx - r + s * .62,
        o.dy - r * .25,
        s * .36,
        s * .3,
      );
      _rrect(c, cab, _fl(_acc).color, radius: 2);
      for (final x in [-r * .45, r * .65]) {
        c.drawCircle(o + Offset(x, r * .55), 3.6, _fl(_ink));
      }
    case 'elephant':
      final grey = const Color(0xFF9AA3AE);
      c.drawOval(
        Rect.fromCenter(
          center: o + const Offset(-2, 0),
          width: s * .8,
          height: s * .55,
        ),
        _fl(grey),
      );
      c.drawCircle(o + Offset(r * .6, -r * .2), r * .36, _fl(grey));
      final trunk = Path()
        ..moveTo(o.dx + r * .85, o.dy - r * .1)
        ..quadraticBezierTo(
          o.dx + r + 3,
          o.dy + r * .5,
          o.dx + r * .65,
          o.dy + r * .75,
        );
      c.drawPath(trunk, _ln(3, grey));
      c.drawCircle(
        o + Offset(r * .35, -r * .2),
        r * .22,
        _fl(const Color(0xFF7F8893)),
      );
      for (final x in [-r * .6, -r * .1]) {
        c.drawRect(
          Rect.fromLTWH(o.dx + x, o.dy + r * .15, 4, r * .65),
          _fl(grey),
        );
      }
      c.drawCircle(o + Offset(r * .72, -r * .3), 1.4, _fl(_ink));
    case 'ticket':
      final t = Rect.fromCenter(center: o, width: s, height: s * .66);
      _rrect(c, t, const Color(0xFFFFE9A8), radius: 3);
      c.drawCircle(Offset(t.left, o.dy), 3, _fl(_accSoft));
      c.drawCircle(Offset(t.right, o.dy), 3, _fl(_accSoft));
      c.drawLine(
        Offset(o.dx + 2, t.top + 3),
        Offset(o.dx + 2, t.bottom - 3),
        _ln(1, _ink),
      );
    case 'cube':
      final q = Rect.fromCenter(center: o, width: s * .8, height: s * .8);
      _rrect(c, q, _accMid, radius: 3);
    case 'rod':
      final q = Rect.fromCenter(center: o, width: s * .26, height: s * .95);
      _rrect(c, q, _accMid, radius: 2);
    case 'unit':
      c.drawCircle(o, s * .22, _fl(_acc));
  }
}

bool _paintFigure(String id, Canvas c, Size s) {
  const mid = 180.0; // 设计画面 360 宽的中线
  switch (id) {
    case 'topview2':
      final front = Rect.fromLTWH(46, 62, 78, 42);
      _cuboid(c, front, 26, 20, _accMid);
      _arr(c, const Offset(85, 8), const Offset(85, 40));
      _txL(c, '从上面往下看', const Offset(100, 18), size: 14);
      _tx(c, '长方体', Offset(front.center.dx + 12, 126), size: 14);
      _arr(c, const Offset(176, 82), const Offset(222, 82));
      final seen = Rect.fromLTWH(236, 58, 80, 48);
      _rrect(c, seen, _paper);
      _tx(c, '长方形', seen.center, size: 15);
      _tx(c, '看到的形状', Offset(seen.center.dx, 126), size: 14);
    case 'oneface':
      _rrect(c, const Rect.fromLTWH(73, 14, 34, 34), _accMid, radius: 4);
      _tx(c, '只看一个面', const Offset(90, 66), size: 14);
      _tx(c, '正方体？长方体？', const Offset(90, 90), size: 14);
      _tx(c, '好几种可能', const Offset(90, 114), size: 14, col: _warn);
      c.drawLine(const Offset(180, 10), const Offset(180, 130), _ln(1.4, _acc));
      _rrect(c, const Rect.fromLTWH(222, 18, 30, 30), _accMid, radius: 4);
      _rrect(c, const Rect.fromLTWH(258, 18, 50, 30), _accMid, radius: 4);
      _tx(c, '再看一个面', const Offset(270, 66), size: 14);
      _tx(c, '只能是长方体', const Offset(270, 90), size: 14, bold: true);
      _tx(c, '范围缩小了', const Offset(270, 114), size: 14, col: _acc);
    case 'circlemul':
      const size = 36.0;
      final a = _tw('30', size), b = _tw('  −  ', size), d = _tw('6 × 2', size);
      final x0 = mid - (a + b + d) / 2;
      _txL(c, '30', Offset(x0, 52), size: size);
      _txL(c, '  −  ', Offset(x0 + a, 52), size: size);
      _txL(c, '6 × 2', Offset(x0 + a + b, 52), size: size);
      if (_stepAt(2, 3)) {
        c.drawOval(
          Rect.fromLTWH(x0 + a + b - 12, 28, d + 24, 48),
          _ln(3, _warn),
        );
        _arr(
          c,
          Offset(x0 + a + b + d / 2, 112),
          Offset(x0 + a + b + d / 2, 82),
          col: _warn,
        );
        _tx(c, '先算乘法', Offset(x0 + a + b + d / 2 - 70, 100), size: 15);
      }
    case 'rows':
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 6; j++) {
          final p = Offset(28 + j * 26, 16 + i * 24);
          c.drawCircle(p, 9, _fl(_accMid));
          c.drawCircle(p, 9, _ln(1.6));
        }
      }
      for (var j = 0; j < 5; j++) {
        final p = Offset(226 + (j % 3) * 26, 28 + (j ~/ 3) * 24);
        c.drawCircle(p, 9, _fl(_paper));
        c.drawCircle(p, 9, _ln(1.6));
      }
      _tx(c, '4 排，每排 6 人', const Offset(96, 120), size: 14);
      _tx(c, '再来 5 人', const Offset(252, 120), size: 14);
    case 'segtimes':
      const u = 40.0, x0 = 92.0;
      _row(c, const Offset(x0, 12), 1, u, 28, _accMid, labels: ['6'], size: 15);
      _txL(c, '一盒', const Offset(30, 26), size: 14);
      _row(
        c,
        const Offset(x0, 76),
        3,
        u,
        28,
        _accMid,
        labels: ['6', '6', '6'],
        size: 15,
      );
      _row(
        c,
        const Offset(x0 + 3 * u, 76),
        1,
        u * .6,
        28,
        _paper,
        labels: ['2'],
        size: 15,
      );
      _txL(c, '另一盒', const Offset(14, 90), size: 14);
      _brace(c, x0, x0 + 3 * u, 72, '6 的 3 倍', size: 14);
      _txL(c, '再多 2', const Offset(x0 + 3.6 * u + 8, 90), size: 14);
      _tx(c, '6 × 3 + 2 = 20（支）', const Offset(mid, 126), size: 15);
    case 'faretable':
      const cw = 108.0, x0 = 18.0;
      const rows = [
        ['方案', '算式', '钱数'],
        ['单人票', '15 × 10', '150 元'],
        ['团体票', '12 × 10', '120 元'],
      ];
      _tx(c, '例：10 人去公园买票', const Offset(mid, 12), size: 14);
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 3; j++) {
          final r = Rect.fromLTWH(x0 + j * cw, 26 + i * 30, cw, 30);
          c.drawRect(
            r,
            _fl(
              i == 0
                  ? _accMid
                  : (i == 2 && j == 2 ? LxColors.correctBg : _paper),
            ),
          );
          c.drawRect(r, _ln(1.6));
          if (j == 0 && i > 0) {
            _icon(
              c,
              i == 1 ? 'person' : 'ticket',
              Offset(r.left + 20, r.center.dy),
              s: 20,
            );
            _tx(c, rows[i][j], Offset(r.center.dx + 14, r.center.dy), size: 14);
          } else {
            _tx(c, rows[i][j], r.center, size: 14, bold: i == 0);
          }
        }
      }
      _tx(c, '先算每种方案要多少钱，再选最省的', const Offset(mid, 128), size: 14);
    case 'unitladder':
      const names = ['千米', '米', '分米', '厘米', '毫米'];
      const rates = ['×1000', '×10', '×10', '×10'];
      for (var i = 0; i < 5; i++) {
        final r = Rect.fromLTWH(12 + i * 68, 46, 60, 40);
        _rrect(c, r, i == 0 ? _accMid : _paper);
        _tx(c, names[i], r.center, size: 16);
        if (i < 4) {
          _arr(c, Offset(r.right + 1, 66), Offset(r.right + 7, 66), w: 1.6);
          _tx(c, rates[i], Offset(r.right + 4, 32), size: 13, col: _acc);
        }
      }
      _tx(c, '大换小乘进率，小换大除以进率', const Offset(mid, 112), size: 15);
    case 'rulerdraw':
      const u = 40.0, x0 = 40.0;
      _txL(c, '0 刻度对准起点', const Offset(x0 - 6, 10), size: 14);
      final rr = Rect.fromLTWH(x0 - 12, 20, u * 7 + 24, 38);
      _rrect(c, rr, _paper, radius: 4);
      for (var i = 0; i <= 70; i++) {
        final x = x0 + i * u / 10;
        c.drawLine(
          Offset(x, 20),
          Offset(x, 20 + (i % 10 == 0 ? 14 : (i % 5 == 0 ? 11 : 7))),
          _ln(1.2),
        );
        if (i % 10 == 0) _tx(c, '${i ~/ 10}', Offset(x, 46), size: 13);
      }
      // 线段紧贴尺子下沿，从 0 刻度画到 5 厘米 8 毫米
      c.drawLine(
        const Offset(x0, 62),
        const Offset(x0 + u * 5.8, 62),
        _ln(5, _warn),
      );
      _pt(c, const Offset(x0, 62), r: 4.5);
      _pt(c, const Offset(x0 + u * 5.8, 62), r: 4.5);
      _brace(c, x0, x0 + u * 5, 74, '5 厘米', below: true, size: 14);
      _brace(
        c,
        x0 + u * 5 + 2,
        x0 + u * 5.8,
        74,
        '8 小格',
        below: true,
        size: 14,
        col: _warn,
      );
      _tx(
        c,
        '示意图',
        const Offset(330, 126),
        size: 13,
        col: LxColors.textSecondary,
      );
    case 'lenscale':
      const labels = ['1 米', '10 米', '100 米', '1000 米'];
      const subs = ['约一大步', '约一间教室长', '约操场的直跑道', '1000 个 1 米首尾相接'];
      const lens = [10.0, 30.0, 60.0, 100.0];
      for (var i = 0; i < 4; i++) {
        if (!_stepAt(i + 1, 4) && !(i == 0 && _figReveal == 0)) continue;
        final y = 16 + i * 26.0;
        _txL(c, labels[i], Offset(10, y), size: 14);
        c.drawLine(Offset(78, y), Offset(78 + lens[i], y), _ln(7, _acc));
        _txL(c, subs[i], Offset(78 + lens[i] + 10, y), size: 13);
      }
      _tx(c, '示意图，没有按比例画', const Offset(mid, 126), size: 13, col: _warn);
    case 'balance':
      c.drawLine(const Offset(70, 42), const Offset(290, 42), _ln(3.5));
      c.drawLine(const Offset(180, 42), const Offset(180, 108), _ln(3.5));
      c.drawLine(const Offset(150, 108), const Offset(210, 108), _ln(3.5));
      _pt(c, const Offset(180, 42), r: 5);
      for (final x in [96.0, 264.0]) {
        c.drawLine(Offset(x, 42), Offset(x - 26, 82), _ln(1.6));
        c.drawLine(Offset(x, 42), Offset(x + 26, 82), _ln(1.6));
        c.drawLine(Offset(x - 32, 82), Offset(x + 32, 82), _ln(3.5));
      }
      _icon(c, 'coin', const Offset(96, 70), s: 20);
      _tx(c, '硬币', const Offset(96, 22), size: 14);
      if (_figReveal < 1) {
        _tx(c, '放上砝码，称一称', const Offset(264, 22), size: 14);
        _tx(c, '一枚硬币有多重？', const Offset(mid, 128), size: 15);
        break;
      }
      final w5 = Rect.fromLTWH(236, 62, 28, 20);
      final w1 = Rect.fromLTWH(266, 66, 22, 16);
      _rrect(c, w5, _accMid, radius: 3);
      _rrect(c, w1, _accMid, radius: 3);
      _tx(c, '5克', w5.center, size: 13);
      _tx(c, '1克', w1.center, size: 13);
      _tx(c, '5 克 + 1 克', const Offset(264, 22), size: 14);
      _tx(c, '一枚硬币约 6 克', const Offset(mid, 128), size: 15);
    case 'massgroups':
      const heads = ['克', '千克', '吨'];
      const items = [
        [
          ['egg', '鸡蛋'],
          ['pencil', '铅笔'],
        ],
        [
          ['bag', '一袋米'],
          ['person', '人的体重'],
        ],
        [
          ['truck', '大卡车'],
          ['elephant', '大象'],
        ],
      ];
      for (var i = 0; i < 3; i++) {
        final x = 10 + i * 118.0;
        final r = Rect.fromLTWH(x, 6, 112, 30);
        _rrect(c, r, _accMid);
        _tx(c, heads[i], r.center, size: 17, bold: true);
        for (var j = 0; j < 2; j++) {
          final q = Rect.fromLTWH(x, 44 + j * 48, 112, 42);
          _rrect(c, q, _paper);
          _icon(c, items[i][j][0], Offset(q.left + 22, q.center.dy), s: 26);
          _tx(c, items[i][j][1], Offset(q.left + 72, q.center.dy), size: 14);
        }
      }
    case 'scaleface':
      const cx = 180.0, cy = 106.0, r = 66.0;
      c.drawArc(
        Rect.fromCircle(center: const Offset(cx, cy), radius: r),
        math.pi,
        math.pi,
        false,
        _ln(3),
      );
      c.drawLine(const Offset(cx - r, cy), const Offset(cx + r, cy), _ln(3));
      for (var i = 0; i <= 25; i++) {
        final a = math.pi + math.pi * i / 25;
        final big = i % 5 == 0;
        final p1 = Offset(cx + math.cos(a) * r, cy + math.sin(a) * r);
        final p2 = Offset(
          cx + math.cos(a) * (r - (big ? 13 : 7)),
          cy + math.sin(a) * (r - (big ? 13 : 7)),
        );
        c.drawLine(p1, p2, _ln(big ? 2.2 : 1.2));
        if (big) {
          _tx(
            c,
            '${i * 20}',
            Offset(cx + math.cos(a) * (r + 15), cy + math.sin(a) * (r + 13)),
            size: 13,
          );
        }
      }
      const a = math.pi + math.pi * 10 / 25;
      _arr(
        c,
        const Offset(cx, cy),
        Offset(cx + math.cos(a) * (r - 6), cy + math.sin(a) * (r - 6)),
        col: LxColors.error,
        w: 2.4,
      );
      _pt(c, const Offset(cx, cy), r: 5);
      _tx(c, '一大格 100 克，指针过了 2 大格，是 200 克', const Offset(mid, 128), size: 14);
    case 'placetable':
      // 第一列 70 宽，其后三列各 88 宽，共 334。
      const x0 = 13.0, w0 = 70.0, cw = 88.0;
      const hd = ['', '百位', '十位', '个位'];
      const ds = ['数', '4', '3', '2'];
      const vs = ['等于', '4×100', '3×10', '2×1'];
      for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 4; i++) {
          final left = j == 0 ? x0 : x0 + w0 + (j - 1) * cw;
          final rect = Rect.fromLTWH(left, 4 + i * 27.0, j == 0 ? w0 : cw, 27);
          c.drawRect(rect, _fl(i == 0 ? _accMid : _paper));
          c.drawRect(rect, _ln(1.6));
          if (i == 2) {
            if (j == 0) {
              _tx(c, '图示', rect.center, size: 14);
            } else {
              // 百位 4 个方块、十位 3 根小棒、个位 2 个点
              final cnt = j == 1 ? 4 : (j == 2 ? 3 : 2);
              final kind = j == 1 ? 'cube' : (j == 2 ? 'rod' : 'unit');
              for (var t = 0; t < cnt; t++) {
                _icon(
                  c,
                  kind,
                  Offset(
                    rect.center.dx + (t - (cnt - 1) / 2) * 17,
                    rect.center.dy,
                  ),
                  s: 16,
                );
              }
            }
          } else {
            _tx(
              c,
              [
                hd,
                ds,
                ['', '', '', ''],
                vs,
              ][i][j],
              rect.center,
              size: 14,
              bold: i == 0,
            );
          }
        }
      }
      _tx(c, '432 = 4×100 + 3×10 + 2×1', const Offset(mid, 126), size: 15);
    case 'seg15x6':
      const u = 36.0, x0 = 82.0;
      _row(c, const Offset(x0, 14), 1, u, 28, _paper, labels: ['15'], size: 14);
      _txL(c, '小乐', const Offset(30, 28), size: 14);
      _row(
        c,
        const Offset(x0, 72),
        6,
        u,
        28,
        _accMid,
        labels: List.filled(6, '15'),
        size: 14,
      );
      _txL(c, '小明', const Offset(30, 86), size: 14);
      _brace(c, x0, x0 + 6 * u, 68, '6 个 15', size: 14);
      _tx(c, '15 × 6 = 90（张）', const Offset(mid, 124), size: 15);
    case 'idcode':
      const parts = ['××××××', '××××××××', '×××', '×'];
      const names2 = ['地址码', '出生日期', '顺序码', '校验码'];
      const ws = [84.0, 108.0, 56.0, 34.0];
      var x = mid - 282 / 2;
      _tx(c, '示例：第二代身份证号码 18 位', const Offset(mid, 16), size: 14);
      for (var i = 0; i < 4; i++) {
        final r = Rect.fromLTWH(x, 36, ws[i], 36);
        _rrect(c, r, i == 1 ? _accMid : _paper, radius: 4);
        _tx(c, parts[i], r.center, size: 11.5);
        _tx(c, names2[i], Offset(r.center.dx, 92), size: 13);
        x += ws[i];
      }
      _tx(
        c,
        '每一段各有意思（× 代表数字）',
        const Offset(mid, 122),
        size: 14,
        col: LxColors.textSecondary,
      );
    case 'lines1':
      const p = Offset(90, 58);
      for (var i = 0; i < 5; i++) {
        final a = math.pi * i / 5 + .15;
        c.drawLine(
          p - Offset(math.cos(a), math.sin(a)) * 58,
          p + Offset(math.cos(a), math.sin(a)) * 58,
          _ln(1.8),
        );
      }
      _pt(c, p, r: 5, col: _warn);
      _tx(c, '过一点，可以画很多条', const Offset(90, 124), size: 14);
      const pa = Offset(232, 82), pb = Offset(312, 46);
      final dir = (pb - pa) / (pb - pa).distance;
      c.drawLine(pa - dir * 50, pb + dir * 30, _ln(2.2, _acc));
      _pt(c, pa, r: 5, col: _warn);
      _pt(c, pb, r: 5, col: _warn);
      _tx(c, 'A', pa + const Offset(-4, 16), size: 14);
      _tx(c, 'B', pb + const Offset(8, 16), size: 14);
      _tx(c, '过两点，只能画一条', const Offset(270, 124), size: 14);
    case 'angledraw':
      const o = Offset(64, 108);
      _arr(c, o, const Offset(200, 108));
      _arr(c, o, const Offset(164, 28));
      c.drawArc(
        Rect.fromCircle(center: o, radius: 34),
        -.89,
        .89,
        false,
        _ln(3.5, _warn),
      );
      _pt(c, o, r: 5);
      _tx(c, '顶点 O', const Offset(36, 126), size: 14);
      _tx(c, 'A', const Offset(176, 18), size: 15);
      _tx(c, 'B', const Offset(212, 112), size: 15);
      _tx(c, '边 OA', const Offset(94, 56), size: 14);
      _tx(c, '边 OB', const Offset(136, 126), size: 14);
      _txL(c, '写作 ∠AOB', const Offset(238, 60), size: 16);
    case 'anglecmp':
      for (var i = 0; i < 2; i++) {
        if (i == 1 && !_stepAt(2, 4)) continue;
        final o = Offset(34 + i * 170.0, 100);
        final len = i == 0 ? 80.0 : 132.0;
        const ang = .62;
        c.drawLine(o, Offset(o.dx + len, o.dy), _ln(2.4));
        c.drawLine(
          o,
          o + Offset(math.cos(-ang), math.sin(-ang)) * len,
          _ln(2.4),
        );
        c.drawArc(
          Rect.fromCircle(center: o, radius: 30),
          -ang,
          ang,
          false,
          _ln(3.5, _warn),
        );
        _tx(c, i == 0 ? '边短' : '边画长了', Offset(o.dx + len / 2, 124), size: 14);
      }
      if (_stepAt(2, 4)) {
        _tx(
          c,
          '角的大小不变',
          const Offset(mid, 14),
          size: 15,
          col: _acc,
          bold: true,
        );
      }
    case 'crossangles':
      const o = Offset(120, 70);
      c.drawLine(
        o + const Offset(-100, 48),
        o + const Offset(100, -48),
        _ln(2.4),
      );
      c.drawLine(
        o + const Offset(-100, -48),
        o + const Offset(100, 48),
        _ln(2.4),
      );
      const pos = [
        Offset(0, -28),
        Offset(52, 0),
        Offset(0, 28),
        Offset(-52, 0),
      ];
      if (_stepAt(3, 4)) {
        for (var i = 0; i < 4; i++) {
          _tx(c, '${i + 1}', o + pos[i], size: 17, col: _warn, bold: true);
        }
        _txL(c, '相交成', const Offset(246, 52), size: 16);
        _txL(c, '4 个角', const Offset(246, 82), size: 16);
      }
    case 'segcount':
      for (var i = 0; i < 4; i++) {
        _pt(c, Offset(100 + i * 53.0, 28), r: 5, col: _acc);
        _tx(c, 'ABCD'[i], Offset(100 + i * 53.0, 12), size: 14);
      }
      c.drawLine(const Offset(100, 28), const Offset(259, 28), _ln(2.4, _acc));
      const rowsT = ['从 A 数：AB、AC、AD，3 条', '从 B 数：BC、BD，2 条', '从 C 数：CD，1 条'];
      for (var i = 0; i < 3; i++) {
        _tx(c, rowsT[i], Offset(mid, 54 + i * 22.0), size: 14);
      }
      _tx(c, '3 + 2 + 1 = 6（条）', const Offset(mid, 126), size: 16, bold: true);
    case 'rays3':
      const o = Offset(28, 118);
      const ends = [Offset(150, 106), Offset(130, 56), Offset(78, 20)];
      for (var i = 0; i < 3; i++) {
        _arr(c, o, ends[i], w: 2.2);
        _tx(c, 'ABC'[i], ends[i] + const Offset(12, -4), size: 15);
      }
      _pt(c, o, r: 5);
      _tx(c, 'O', o + const Offset(-4, 14), size: 14);
      _txL(c, '小角：∠AOB、∠BOC', const Offset(190, 32), size: 14);
      _txL(c, '大角：∠AOC', const Offset(190, 68), size: 14);
      _txL(c, '一共 3 个角', const Offset(190, 104), size: 15, col: _warn);
    case 'fracruler':
      const x0 = 10.0, rw = 180.0;
      _tx(c, '1 米平均分成 10 份', const Offset(100, 20), size: 14);
      final rr = Rect.fromLTWH(x0, 40, rw, 32);
      _rrect(c, rr, _paper, radius: 3);
      c.drawRect(Rect.fromLTWH(x0, 40, rw / 10, 32), _fl(_accMid));
      for (var i = 1; i < 10; i++) {
        c.drawLine(
          Offset(x0 + rw * i / 10, 40),
          Offset(x0 + rw * i / 10, 72),
          _ln(1.2),
        );
      }
      c.drawRect(rr, _ln(1.8));
      _tx(c, '1 份是 1/10 米', const Offset(100, 94), size: 14);
      if (!_stepAt(4, 5)) break;
      const cc = Offset(278, 66);
      c.drawCircle(cc, 46, _fl(_paper));
      for (var i = 0; i < 12; i++) {
        final a = math.pi * 2 * i / 12 - math.pi / 2;
        c.drawLine(cc, cc + Offset(math.cos(a), math.sin(a)) * 46, _ln(1.2));
      }
      final sector = Path()
        ..moveTo(cc.dx, cc.dy)
        ..arcTo(
          Rect.fromCircle(center: cc, radius: 46),
          -math.pi / 2,
          math.pi * 2 / 12,
          false,
        )
        ..close();
      c.drawPath(sector, _fl(_accMid));
      c.drawCircle(cc, 46, _ln(2));
      _tx(c, '钟面分成 12 份', const Offset(278, 126), size: 14);
    case 'fracone':
      const u = 42.0, x0 = 33.0;
      for (var i = 0; i < 7; i++) {
        final r = Rect.fromLTWH(x0 + i * u, 44, u, 32);
        c.drawRect(r, _fl(i < 2 ? _accMid : _paper));
        c.drawRect(r, _ln(1.6));
      }
      _brace(c, x0, x0 + 7 * u, 40, '1 = 7/7', size: 15);
      _tx(c, '涂 2 份', Offset(x0 + u, 96), size: 14);
      _tx(c, '剩 5 份', Offset(x0 + 4.5 * u, 96), size: 14);
      _tx(c, '1 − 2/7 = 7/7 − 2/7 = 5/7', const Offset(mid, 124), size: 15);
    case 'chain':
      const ns = ['数的组成', '加减', '乘法', '混合运算'];
      for (var i = 0; i < 4; i++) {
        if (i > 0 && !_stepAt(i + 1, 4)) continue;
        final r = Rect.fromLTWH(10 + i * 88.0, 42, 72, 44);
        _rrect(c, r, i == 0 ? _accMid : _paper);
        _tx(c, ns[i], r.center, size: 14);
        if (i < 3 && _stepAt(i + 2, 4)) {
          _arr(c, Offset(r.right + 2, 64), Offset(r.right + 14, 64), w: 1.8);
        }
      }
      _tx(c, '一步一步连起来', const Offset(mid, 18), size: 15, bold: true);
      if (_stepAt(3, 4)) {
        _tx(c, '几个几相加，就是乘法', const Offset(mid, 116), size: 15);
      }
    case 'seg360':
      const x0 = 20.0, uw = 320.0;
      final r1 = Rect.fromLTWH(x0, 74, uw * 150 / 360, 30);
      final r2 = Rect.fromLTWH(x0 + uw * 150 / 360, 74, uw * 120 / 360, 30);
      final r3 = Rect.fromLTWH(x0 + uw * 270 / 360, 74, uw * 90 / 360, 30);
      for (final q in [
        (r1, _accMid, '150'),
        (r2, _accSoft, '120'),
        (r3, _paper, '?'),
      ]) {
        c.drawRect(q.$1, _fl(q.$2));
        c.drawRect(q.$1, _ln(1.6));
        _tx(c, q.$3, q.$1.center, size: 16);
      }
      _brace(c, x0, x0 + uw, 44, '全程 360 千米', size: 14);
      _brace(c, x0, x0 + uw * 270 / 360, 70, '已开 150 + 120 = 270', size: 13);
      _tx(c, '还剩 360 − 270 = 90（千米）', const Offset(mid, 126), size: 15);
    case 'geotable':
      const names = ['线段', '射线', '直线', '角'];
      const txts = [
        '有 2 个端点，能量长度',
        '有 1 个端点，一端无限长',
        '没有端点，两端无限长',
        '直角 90°；锐角比它小，钝角比它大',
      ];
      for (var i = 0; i < 4; i++) {
        final y = 6 + i * 32.0;
        final r0 = Rect.fromLTWH(8, y, 70, 30);
        final r1 = Rect.fromLTWH(78, y, 54, 30);
        final r2 = Rect.fromLTWH(132, y, 220, 30);
        for (final q in [r0, r1, r2]) {
          c.drawRect(q, _fl(q == r1 ? _accMid : _paper));
          c.drawRect(q, _ln(1.4));
        }
        final cy = y + 15;
        switch (i) {
          case 0:
            c.drawLine(
              Offset(r0.left + 10, cy),
              Offset(r0.right - 10, cy),
              _ln(2),
            );
            _pt(c, Offset(r0.left + 10, cy), r: 3.5);
            _pt(c, Offset(r0.right - 10, cy), r: 3.5);
          case 1:
            _pt(c, Offset(r0.left + 10, cy), r: 3.5);
            _arr(c, Offset(r0.left + 10, cy), Offset(r0.right - 6, cy), w: 2);
          case 2:
            _arr(c, Offset(r0.center.dx, cy), Offset(r0.right - 6, cy), w: 2);
            _arr(c, Offset(r0.center.dx, cy), Offset(r0.left + 6, cy), w: 2);
          default:
            c.drawLine(
              Offset(r0.left + 12, y + 24),
              Offset(r0.right - 10, y + 24),
              _ln(2),
            );
            c.drawLine(
              Offset(r0.left + 12, y + 24),
              Offset(r0.left + 40, y + 6),
              _ln(2),
            );
        }
        _tx(c, names[i], r1.center, size: 15, bold: true);
        _txL(c, txts[i], Offset(r2.left + 6, cy), size: i == 3 ? 12.5 : 13.5);
      }
    case 'teams4':
      const pts = [
        Offset(56, 32),
        Offset(146, 32),
        Offset(146, 108),
        Offset(56, 108),
      ];
      for (var i = 0; i < 4; i++) {
        for (var j = i + 1; j < 4; j++) {
          c.drawLine(pts[i], pts[j], _ln(1.8, _acc));
        }
      }
      for (var i = 0; i < 4; i++) {
        c.drawCircle(pts[i], 15, _fl(_accMid));
        c.drawCircle(pts[i], 15, _ln(1.8));
        _tx(c, 'ABCD'[i], pts[i], size: 15, bold: true);
      }
      _txL(c, 'AB　AC　AD', const Offset(198, 30), size: 16);
      _txL(c, 'BC　BD', const Offset(198, 62), size: 16);
      _txL(c, 'CD', const Offset(198, 94), size: 16);
      _txL(c, '3 + 2 + 1 = 6（场）', const Offset(198, 126), size: 15, col: _warn);
    case 'tree257':
      const tens = ['2', '5', '7'];
      const ones = [
        ['5', '7'],
        ['2', '7'],
        ['2', '5'],
      ];
      const root = Offset(30, 74);
      _tx(c, '十位', const Offset(104, 10), size: 13);
      _tx(c, '个位', const Offset(178, 10), size: 13);
      for (var i = 0; i < 3; i++) {
        if (!_stepAt(i + 1, 4)) continue;
        final parent = Offset(104, 40 + i * 38.0);
        c.drawLine(root, parent - const Offset(13, 0), _ln(1.4));
        c.drawCircle(parent, 13, _fl(_accMid));
        c.drawCircle(parent, 13, _ln(1.6));
        _tx(c, tens[i], parent, size: 15, bold: true);
        for (var j = 0; j < 2; j++) {
          final leaf = Offset(178, parent.dy - 10 + j * 20.0);
          c.drawLine(
            parent + const Offset(13, 0),
            leaf - const Offset(10, 0),
            _ln(1.4),
          );
          c.drawCircle(leaf, 9, _fl(_paper));
          c.drawCircle(leaf, 9, _ln(1.6));
          _tx(c, ones[i][j], leaf, size: 13);
          _txL(c, '${tens[i]}${ones[i][j]}', Offset(204, leaf.dy), size: 15);
        }
      }
      _pt(c, root, r: 5);
      if (_stepAt(4, 4)) {
        _txL(c, '一共 6 个', const Offset(262, 62), size: 15, col: _warn);
        _txL(c, '两位数', const Offset(262, 88), size: 15, col: _warn);
      }
    case 'topviews':
      const xs = [62.0, 180.0, 298.0];
      for (var i = 0; i < 3; i++) {
        final cx = xs[i];
        if (i == 0) {
          _cylinder(c, Offset(cx, 36), 40, 30);
        } else if (i == 1) {
          _cuboid(c, Rect.fromLTWH(cx - 36, 28, 56, 28), 16, 12, _accMid);
        } else {
          _cuboid(c, Rect.fromLTWH(cx - 28, 24, 32, 32), 16, 12, _accMid);
        }
        _arr(c, Offset(cx, 64), Offset(cx, 82));
        if (i == 0) {
          c.drawCircle(Offset(cx, 102), 17, _fl(_paper));
          c.drawCircle(Offset(cx, 102), 17, _ln(1.8));
        } else {
          final sw = i == 1 ? 56.0 : 34.0;
          final r = Rect.fromCenter(
            center: Offset(cx, 102),
            width: sw,
            height: i == 1 ? 30 : 34,
          );
          c.drawRect(r, _fl(_paper));
          c.drawRect(r, _ln(1.8));
        }
        _tx(
          c,
          const ['圆柱：圆', '长方体：长方形', '正方体：正方形'][i],
          Offset(cx, 128),
          size: 13,
        );
      }
    case 'frac38':
      const cc = Offset(80, 70);
      for (var i = 0; i < 8; i++) {
        final a0 = -math.pi / 2 + math.pi * 2 * i / 8;
        final path = Path()
          ..moveTo(cc.dx, cc.dy)
          ..arcTo(
            Rect.fromCircle(center: cc, radius: 54),
            a0,
            math.pi * 2 / 8,
            false,
          )
          ..close();
        c.drawPath(path, _fl(i < 3 ? _accMid : _paper));
        c.drawPath(path, _ln(1.6));
      }
      _txL(c, '平均分成 8 份', const Offset(160, 26), size: 16);
      _txL(c, '每份是 1/8', const Offset(160, 56), size: 16);
      _txL(c, '取 3 份：3 个 1/8', const Offset(160, 86), size: 16);
      _txL(c, '也就是 3/8', const Offset(160, 116), size: 17, col: _warn);
    case 'masstable':
      const rows3 = [
        ['', '物品', '质量'],
        ['coin', '硬币', '约 6 克'],
        ['bag', '一袋米', '约 5 千克'],
        ['truck', '大卡车', '约 5 吨'],
      ];
      for (var i = 0; i < 4; i++) {
        final x0 = 40.0;
        final cells = [
          Rect.fromLTWH(x0, 8 + i * 31.0, 46, 31),
          Rect.fromLTWH(x0 + 46, 8 + i * 31.0, 110, 31),
          Rect.fromLTWH(x0 + 156, 8 + i * 31.0, 124, 31),
        ];
        for (var j = 0; j < 3; j++) {
          c.drawRect(cells[j], _fl(i == 0 ? _accMid : _paper));
          c.drawRect(cells[j], _ln(1.6));
          if (j == 0 && i > 0) {
            _icon(c, rows3[i][0], cells[0].center, s: 24);
          } else if (j > 0) {
            _tx(c, rows3[i][j], cells[j].center, size: 15, bold: i == 0);
          }
        }
      }
    default:
      return false;
  }
  return true;
}

/// 长方体（或正方体）：正面 [front]，向右上错开 ([dx], [dy])，顶面、右侧面都画出来。
void _cuboid(Canvas c, Rect front, double dx, double dy, Color col) {
  final top = Path()
    ..moveTo(front.left, front.top)
    ..lineTo(front.left + dx, front.top - dy)
    ..lineTo(front.right + dx, front.top - dy)
    ..lineTo(front.right, front.top)
    ..close();
  final side = Path()
    ..moveTo(front.right, front.top)
    ..lineTo(front.right + dx, front.top - dy)
    ..lineTo(front.right + dx, front.bottom - dy)
    ..lineTo(front.right, front.bottom)
    ..close();
  c.drawRect(front, _fl(col));
  c.drawRect(front, _ln(1.8));
  c.drawPath(top, _fl(_paper));
  c.drawPath(top, _ln(1.8));
  c.drawPath(
    side,
    _fl(Color.alphaBlend(Colors.black.withValues(alpha: .12), col)),
  );
  c.drawPath(side, _ln(1.8));
}

void _cylinder(Canvas c, Offset center, double w, double h) {
  final body = Rect.fromCenter(center: center, width: w, height: h);
  final topE = Rect.fromCenter(
    center: Offset(center.dx, body.top),
    width: w,
    height: 12,
  );
  final botE = Rect.fromCenter(
    center: Offset(center.dx, body.bottom),
    width: w,
    height: 12,
  );
  c.drawRect(body, _fl(_accMid));
  c.drawOval(botE, _fl(_accMid));
  c.drawLine(body.topLeft, body.bottomLeft, _ln(1.8));
  c.drawLine(body.topRight, body.bottomRight, _ln(1.8));
  c.drawArc(botE, 0, math.pi, false, _ln(1.8));
  c.drawOval(topE, _fl(_paper));
  c.drawOval(topE, _ln(1.8));
}
