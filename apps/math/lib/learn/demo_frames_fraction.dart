// 「动一动」分帧演示数据：分数各课（6-3～6-6、7-2）和角的两课（5-3、5-4），
// 画面与各课文字一致（此前这几课都套用同一个「8 份涂 N 份」条或同一个小角图）。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

import 'demo_frames.dart';

const _hi = LxColors.brandStart;
const _ok = LxColors.correct;
const _gray = LxColors.textSecondary;
const _sun = Color(0xFFFFC83D);
const _blue = Color(0xFFCFE3FF);
const _white = Colors.white;

/// 一条平均分成 [n] 份的长条，[colors] 给出各份的颜色（不足的份留白）。
List<DemoShape> _bar(
  double y,
  int n,
  List<Color> colors, {
  double x0 = 30,
  double width = 240,
  double h = 34,
}) {
  final w = width / n;
  return [
    for (var i = 0; i < n; i++)
      DemoShape.rect(
        x0 + i * w,
        y,
        w,
        h,
        color: i < colors.length ? colors[i] : _white,
      ),
  ];
}

List<Color> _fill(int k, Color c) => List.filled(k, c);

DemoShape _t(double x, double y, String s, {Color? color, double size = 16}) =>
    DemoShape.text(x, y, s, size: size, color: color);

/// 一堆物体：[count] 个圆，4 个一组摆成 2×2；[colors] 给每组颜色。
List<DemoShape> _apples(List<Color> groupColors, {bool boxes = false}) {
  final out = <DemoShape>[];
  for (var g = 0; g < 3; g++) {
    final x0 = 25.0 + g * 90;
    for (var k = 0; k < 4; k++) {
      out.add(
        DemoShape.circle(
          x0 + 17 + (k % 2) * 34,
          60 + (k ~/ 2) * 34,
          14,
          color: groupColors[g],
        ),
      );
    }
    if (boxes) out.add(DemoShape.box(x0, 36, 70, 82, color: _hi));
  }
  return out;
}

/// 角：顶点 [v]，一条水平边，另一条边与水平方向成 [deg] 度、长 [len]。
List<DemoShape> _angle(
  Offset v,
  double deg,
  double len, {
  Color edge2 = LxColors.text,
  double len1 = 0,
}) {
  final r = deg * math.pi / 180;
  final l1 = len1 == 0 ? len : len1;
  return [
    DemoShape.line(v.dx, v.dy, v.dx + l1, v.dy, dotStart: true),
    DemoShape.line(
      v.dx,
      v.dy,
      v.dx + len * math.cos(r),
      v.dy - len * math.sin(r),
      color: edge2,
    ),
  ];
}

final Map<String, List<DemoFrame>> fractionAngleFrames = {
  // 5-3 角的认识：转动小棒，张口变大角变大（只看张口）
  'math.g3.v1.u05.l03': [
    DemoFrame('两根小棒的一端钉在一起，钉子的地方是角的顶点，两根小棒是角的两条边。', [
      ..._angle(const Offset(70, 140), 30, 190),
      _t(30, 146, '顶点'),
      _t(190, 40, '边', color: _hi),
    ]),
    DemoFrame('转动一根小棒，张得更开，角就变大。', [
      ..._angle(const Offset(70, 140), 65, 190, edge2: _hi),
      _t(30, 146, '顶点'),
      _t(190, 60, '张口变大', color: _hi),
    ]),
    DemoFrame('合拢一些，张口变小，角就变小。看角的大小，只看张口。', [
      ..._angle(const Offset(70, 140), 15, 190, edge2: _hi),
      _t(30, 146, '顶点'),
      _t(190, 100, '张口变小', color: _hi),
    ]),
  ],
  // 5-4 直角、锐角、钝角：用三角尺的直角来比
  'math.g3.v1.u05.l04': [
    DemoFrame('三角尺上有一个直角。把它的直角顶点对准要比的角的顶点，一条边对齐。', [
      DemoShape.line(110, 140, 250, 140, dotStart: true),
      DemoShape.line(110, 140, 110, 30, color: _gray),
      _t(60, 40, '三角尺的直角边', color: _gray, size: 13),
    ]),
    DemoFrame('另一条边正好对上，这个角和直角一样大，是直角。', [
      DemoShape.line(110, 140, 250, 140, dotStart: true),
      DemoShape.line(110, 140, 110, 30, color: _ok),
      _t(125, 60, '直角', color: _ok, size: 20),
    ]),
    DemoFrame('另一条边落在三角尺直角边的里面，比直角小，是锐角。', [
      DemoShape.line(110, 140, 250, 140, dotStart: true),
      DemoShape.line(110, 140, 110, 30, color: _gray),
      DemoShape.line(110, 140, 170, 71, color: _hi),
      _t(190, 80, '锐角', color: _hi, size: 20),
    ]),
    DemoFrame('另一条边落在三角尺直角边的外面，比直角大，是钝角。', [
      DemoShape.line(110, 140, 250, 140, dotStart: true),
      DemoShape.line(110, 140, 110, 30, color: _gray),
      DemoShape.line(110, 140, 52, 71, color: _hi),
      _t(150, 80, '钝角', color: _hi, size: 20),
    ]),
  ],
  // 6-3 分数大小比较：同样大的饼，1/4 和 3/4；分子是 1 比分母
  'math.g3.v1.u06.l03': [
    DemoFrame('视视吃了 1/4：把一块饼平均分成 4 份，吃了 1 份。', [
      _t(30, 18, '视视 1/4'),
      ..._bar(46, 4, _fill(1, _sun)),
    ]),
    DemoFrame('小红吃了 3/4：同样大的饼，也平均分成 4 份，吃了 3 份。', [
      _t(30, 18, '视视 1/4'),
      ..._bar(46, 4, _fill(1, _sun)),
      _t(30, 88, '小红 3/4'),
      ..._bar(116, 4, _fill(3, _blue)),
    ]),
    DemoFrame('比一比：分母相同，分子大的分数大。3/4 比 1/4 大，小红吃得多。', [
      _t(30, 18, '视视 1/4'),
      ..._bar(46, 4, _fill(1, _sun)),
      _t(30, 88, '小红 3/4'),
      ..._bar(116, 4, _fill(3, _blue)),
      DemoShape.box(26, 112, 248, 42, color: _ok),
    ]),
    DemoFrame('分子是 1 时：同样大的饼，平均分成 3 份的 1 份比平均分成 5 份的 1 份大，所以 1/3 比 1/5 大。', [
      _t(30, 18, '1/3'),
      ..._bar(46, 3, _fill(1, _sun)),
      _t(30, 88, '1/5'),
      ..._bar(116, 5, _fill(1, _blue)),
    ]),
  ],
  // 6-4 同分母分数加减：2/7 + 3/7
  'math.g3.v1.u06.l04': [
    DemoFrame('视视先吃了 2/7：蛋糕平均分成 7 份，吃了 2 份。', [
      _t(30, 24, '先吃 2/7'),
      ..._bar(60, 7, _fill(2, _sun)),
    ]),
    DemoFrame('后来又吃了 3/7：再吃 3 份（蓝色）。', [
      _t(30, 24, '又吃 3/7'),
      ..._bar(60, 7, [..._fill(2, _sun), ..._fill(3, _blue)]),
    ]),
    DemoFrame('合起来一共吃了 5 份，是 5/7。', [
      _t(30, 24, '一共 5/7'),
      ..._bar(60, 7, [..._fill(2, _sun), ..._fill(3, _blue)]),
      DemoShape.box(26, 56, 176, 42, color: _ok),
    ]),
    DemoFrame('分母不变，还是 7；只把分子相加：2 + 3 = 5，所以 2/7 + 3/7 = 5/7。', [
      ..._bar(30, 7, [..._fill(2, _sun), ..._fill(3, _blue)]),
      _t(30, 90, '2/7 + 3/7 = 5/7', size: 24, color: _hi),
      _t(30, 124, '分母不变，分子相加', size: 16),
    ]),
  ],
  // 6-5 问题解决：整根绳子看成 1，减去用去的
  'math.g3.v1.u06.l05': [
    DemoFrame('把整根绳子看成 1，平均分成 9 份。', [
      _t(30, 24, '整根绳子 = 1'),
      ..._bar(60, 9, const []),
      _t(30, 110, '一共 9 份'),
    ]),
    DemoFrame('用去它的 2/9：就是用去 2 份。', [
      _t(30, 24, '用去 2/9'),
      ..._bar(60, 9, _fill(2, _sun)),
    ]),
    DemoFrame('还剩几份？一共 9 份，用去 2 份，还剩 7 份，就是 7/9。', [
      _t(30, 24, '还剩 7/9'),
      ..._bar(60, 9, [..._fill(2, _sun), ..._fill(7, _blue)]),
      DemoShape.box(30 + 240 * 2 / 9 - 3, 56, 240 * 7 / 9 + 6, 42, color: _ok),
    ]),
    DemoFrame('也可以用减法：1 − 2/9 = 9/9 − 2/9 = 7/9。', [
      _t(30, 40, '1 − 2/9', size: 24),
      _t(30, 80, '= 9/9 − 2/9', size: 24),
      _t(30, 120, '= 7/9', size: 24, color: _hi),
    ]),
  ],
  // 6-6 进一步认识分数：一堆物品平均分，求 12 的 1/3
  'math.g3.v1.u06.l06': [
    DemoFrame('有 12 个苹果，把它们看成一个整体。', [
      ..._apples([_sun, _sun, _sun]),
      _t(30, 128, '12 个苹果'),
    ]),
    DemoFrame('平均分成 3 份，每份 4 个。', [
      ..._apples([_sun, _blue, const Color(0xFFD5F0DC)], boxes: true),
      _t(30, 128, '平均分成 3 份，每份 4 个'),
    ]),
    DemoFrame('取其中 1 份，是 4 个，占全部的 1/3。', [
      ..._apples([_sun, _white, _white], boxes: true),
      _t(30, 128, '1 份是 4 个，占 1/3', color: _hi),
    ]),
    DemoFrame('求 12 的 1/3：12 ÷ 3 = 4。求 12 的 2/3，就取 2 份，4 × 2 = 8。', [
      _t(30, 30, '12 的 1/3：12 ÷ 3 = 4', size: 20),
      _t(30, 80, '12 的 2/3：4 × 2 = 8', size: 20, color: _hi),
    ]),
  ],
  // 7-2 分数整理：分母分数各表示什么，比较和加减
  'math.g3.v1.u07.l02': [
    DemoFrame('把一个整体平均分成 4 份，每份是 1/4。', [
      _t(30, 24, '1/4'),
      ..._bar(60, 4, _fill(1, _sun)),
    ]),
    DemoFrame('分母 4 是平均分成的份数，分子 3 是取的份数：取 3 份就是 3/4。', [
      _t(30, 24, '3/4'),
      ..._bar(60, 4, _fill(3, _sun)),
      _t(30, 112, '分母：分成 4 份', size: 15),
      _t(160, 112, '分子：取 3 份', size: 15),
    ]),
    DemoFrame('比较：分母相同，分子大的分数大，3/4 比 1/4 大。', [
      _t(30, 18, '1/4'),
      ..._bar(46, 4, _fill(1, _sun)),
      _t(30, 88, '3/4'),
      ..._bar(116, 4, _fill(3, _blue)),
    ]),
    DemoFrame('加减：分母相同，分母不变，分子相加减。1/4 + 2/4 = 3/4。', [
      ..._bar(30, 4, [_sun, _blue, _blue]),
      _t(30, 90, '1/4 + 2/4 = 3/4', size: 24, color: _hi),
      _t(30, 124, '分母不变，分子相加', size: 16),
    ]),
  ],
};
