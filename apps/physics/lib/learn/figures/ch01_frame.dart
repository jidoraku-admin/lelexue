// 1.2 运动的描述：换参照物看运动还是静止。
// 课本依据：人教版八年级上册物理第一章第 2 节（书内 p.17 起）：物体位置随时间的变化叫机械运动；
// 判断运动或静止要先选参照物，同一物体对不同参照物结论可以不同，运动和静止是相对的。
// 画法：被选作参照物的东西在画面里固定不动，其余东西按「相对它的速度」移动；
// 虚线框是开动前的位置。人只用座位上的圆点示意，不画人物。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxColors;

import 'ch01_fig_kit.dart';

/// 画面里的东西。速度只取相对大小（地面 0，向右为前进方向）。
enum FrameBody { ground, mine, other }

/// 被选参照物：站台、树都固定在地面上；座位、车厢、乘客都固定在自己的车上。
class FrameRef {
  const FrameRef(this.label, this.body);
  final String label;
  final FrameBody body;
}

enum FrameScene { trainFaster, trainSame, car, quiz }

const Map<FrameScene, List<FrameRef>> kFrameRefs = {
  FrameScene.trainFaster: [
    FrameRef('旁边的列车', FrameBody.other),
    FrameRef('站台', FrameBody.ground),
  ],
  FrameScene.trainSame: [
    FrameRef('站台', FrameBody.ground),
    FrameRef('你坐的座位', FrameBody.mine),
    FrameRef('窗外的树', FrameBody.ground),
    FrameRef('旁边同速的列车', FrameBody.other),
  ],
  FrameScene.car: [
    FrameRef('路边的树', FrameBody.ground),
    FrameRef('车里的乘客', FrameBody.mine),
  ],
  FrameScene.quiz: [FrameRef('地面', FrameBody.ground)],
};

int frameSpeed(FrameScene scene, FrameBody b) => switch (b) {
  FrameBody.ground => 0,
  FrameBody.mine => 2,
  FrameBody.other => scene == FrameScene.trainFaster ? 3 : 2,
};

/// [b] 相对参照物 [ref] 的速度：正数向前，负数向后，0 就是静止。
int relativeSpeed(FrameScene scene, FrameBody b, FrameBody ref) =>
    frameSpeed(scene, b) - frameSpeed(scene, ref);

String motionWord(int relative) =>
    relative == 0 ? '静止' : (relative > 0 ? '向前运动' : '向后运动');

String frameFigReadout(FrameScene scene, int refIndex) {
  if (scene == FrameScene.quiz) {
    return '拖一拖：车开动前后，座位上的你在车厢里的位置变了吗？';
  }
  final r = kFrameRefs[scene]![refIndex];
  final rel = relativeSpeed(scene, FrameBody.mine, r.body);
  final who = scene == FrameScene.car ? '汽车' : '你';
  return '以「${r.label}」为参照物：$who的位置'
      '${rel == 0 ? '没有变，$who是静止的。' : '在变，$who是运动的（${rel > 0 ? '向前' : '向后'}）。'}';
}

String _frameLabel(FrameScene s) => switch (s) {
  FrameScene.trainFaster => '你坐的列车和旁边的列车都向右开，旁边那列更快；后面是站台和一棵树。',
  FrameScene.trainSame => '你坐的列车和旁边的列车同向、同速向右开；后面是站台和一棵树。',
  FrameScene.car => '一辆载着乘客的汽车在路上向右开，路边有一棵树。',
  FrameScene.quiz => '一节向右开的车厢，圆点表示坐在座位上的你；后面有一棵树。',
};

class FrameSceneFig extends StatefulWidget {
  const FrameSceneFig({super.key, required this.scene});
  final FrameScene scene;
  @override
  State<FrameSceneFig> createState() => _FrameSceneFigState();
}

class _FrameSceneFigState extends State<FrameSceneFig> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final refs = kFrameRefs[widget.scene]!;
    final quiz = widget.scene == FrameScene.quiz;
    final two =
        widget.scene == FrameScene.trainFaster ||
        widget.scene == FrameScene.trainSame;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!quiz)
          FigChips(
            id: 'frame-fig-ref',
            labels: [for (final r in refs) r.label],
            selected: _i,
            onSelected: (i) => setState(() => _i = i),
          ),
        const SizedBox(height: 4),
        FigPlayer(
          id: 'frame-fig',
          initial: quiz ? 0 : 1,
          valueLabel: (p) => '开动过程 ${(p * 100).round()}%',
          builder: (context, p) => FigCanvas(
            key: const Key('frame-fig-canvas'),
            label: _frameLabel(widget.scene),
            height: two ? 196 : 146,
            painter: _FramePainter(widget.scene, _i, p),
          ),
        ),
        FigReadout(
          frameFigReadout(widget.scene, _i),
          key: const Key('frame-fig-readout'),
        ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.scene, this.refIndex, this.p);
  final FrameScene scene;
  final int refIndex;
  final double p;

  bool get _quiz => scene == FrameScene.quiz;
  bool get _two =>
      scene == FrameScene.trainFaster || scene == FrameScene.trainSame;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ref = kFrameRefs[scene]![refIndex];
    // 一份速度在整段时间里走画面宽的 1/10。
    double dx(FrameBody b) => relativeSpeed(scene, b, ref.body) * p * w * .1;
    const groundY = 62.0;
    // 地面上的东西：树、站台
    final g = dx(FrameBody.ground);
    canvas.drawLine(
      const Offset(0, groundY),
      Offset(w, groundY),
      figStroke(LxColors.outline, 2),
    );
    if (g != 0) _tree(canvas, Offset(w * .34, groundY), ghost: true);
    _tree(canvas, Offset(w * .34 + g, groundY));
    if (_two) {
      if (g != 0) _platform(canvas, w * .68, w, ghost: true);
      _platform(canvas, w * .68 + g, w);
      if (ref.label == '站台') {
        figText(
          canvas,
          '：参照物',
          Offset(w * .68 + g + 42, 26),
          align: -1,
          bold: true,
        );
      }
    }
    final gx = w * .34 + g;
    if (!_quiz) {
      _tag(
        canvas,
        Offset(gx - 12, 0),
        w,
        relativeSpeed(scene, FrameBody.ground, ref.body),
        ref: ref.label == '窗外的树' || ref.label == '路边的树',
        name: '树',
      );
    }
    if (_two) {
      _vehicle(canvas, w, 124, FrameBody.other, dx(FrameBody.other), ref);
      _vehicle(canvas, w, 190, FrameBody.mine, dx(FrameBody.mine), ref);
    } else {
      _vehicle(canvas, w, 138, FrameBody.mine, dx(FrameBody.mine), ref);
    }
  }

  /// 名字＋状态的小标签，写在物体旁边。
  void _tag(
    Canvas canvas,
    Offset at,
    double w,
    int rel, {
    required bool ref,
    required String name,
    Color color = kFigInk,
  }) => figText(
    canvas,
    '$name：${ref ? '参照物' : motionWord(rel)}',
    at,
    align: -1,
    maxX: w,
    bold: true,
    color: color,
    background: Colors.white.withValues(alpha: .85),
  );

  void _tree(Canvas canvas, Offset foot, {bool ghost = false}) {
    final crown = foot.translate(0, -34);
    if (ghost) {
      canvas.drawCircle(crown, 14, figStroke(LxColors.outline, 1.5));
      return;
    }
    canvas.drawRect(
      Rect.fromLTRB(foot.dx - 3, foot.dy - 24, foot.dx + 3, foot.dy),
      Paint()..color = const Color(0xFF8D6E63),
    );
    canvas.drawCircle(crown, 14, Paint()..color = LxColors.correct);
  }

  void _platform(Canvas canvas, double x, double w, {bool ghost = false}) {
    final r = Rect.fromLTRB(x, 48, x + w * .31, 62);
    if (ghost) {
      canvas.drawRect(r, figStroke(LxColors.outline, 1.5));
      return;
    }
    canvas.drawRect(r, Paint()..color = const Color(0xFF90A4AE));
    canvas.drawRect(
      Rect.fromLTRB(x + 4, 30, x + 7, 48),
      Paint()..color = kFigInk,
    );
    canvas.drawRect(Rect.fromLTRB(x, 24, x + 40, 42), Paint()..color = kFigInk);
    figText(canvas, '站台', Offset(x + 20, 26), color: Colors.white);
  }

  void _vehicle(
    Canvas canvas,
    double w,
    double rail,
    FrameBody b,
    double dx,
    FrameRef ref,
  ) {
    final car = scene == FrameScene.car;
    final len = w * (car ? .34 : .40);
    final x0 = w * .16;
    final x = x0 + dx;
    final top = rail - (car ? 36 : 40);
    final color = b == FrameBody.mine ? kFigBlue : kFigOrange;
    canvas.drawLine(
      Offset(0, rail),
      Offset(w, rail),
      figStroke(LxColors.textSecondary, 2),
    );
    RRect box(double left) => RRect.fromLTRBAndCorners(
      left,
      top,
      left + len,
      rail - 7,
      topLeft: Radius.circular(car ? 18 : 6),
      topRight: Radius.circular(car ? 22 : 20),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(6),
    );
    if (dx != 0) {
      canvas.drawRRect(box(x0), figStroke(color.withValues(alpha: .45)));
    }
    canvas.drawRRect(box(x), Paint()..color = color);
    for (final k in const [.18, .8]) {
      canvas.drawCircle(
        Offset(x + len * k, rail - 6),
        6,
        Paint()..color = kFigInk,
      );
    }
    if (b == FrameBody.mine) {
      // 大窗里看得到座位和坐着的「你」（圆点）
      final win = Rect.fromLTRB(
        x + len * .18,
        top + 5,
        x + len * .78,
        rail - 13,
      );
      canvas.drawRect(win, Paint()..color = Colors.white);
      final sx = x + len * .34;
      canvas.drawRect(
        Rect.fromLTRB(sx - 9, win.top + 3, sx - 5, win.bottom),
        Paint()..color = const Color(0xFF8D6E63),
      );
      canvas.drawRect(
        Rect.fromLTRB(sx - 9, win.bottom - 5, sx + 9, win.bottom),
        Paint()..color = const Color(0xFF8D6E63),
      );
      canvas.drawCircle(
        Offset(sx + 2, win.bottom - 11),
        6,
        Paint()..color = LxColors.sun,
      );
      canvas.drawCircle(
        Offset(sx + 2, win.bottom - 11),
        6,
        figStroke(kFigInk, 1),
      );
      figText(
        canvas,
        car ? '乘客' : '你',
        Offset(sx + 13, win.top + 4),
        align: -1,
        bold: true,
      );
    } else {
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(x + len * (.14 + i * .22), top + 7, len * .15, 12),
          Paint()..color = Colors.white,
        );
      }
    }
    final rel = relativeSpeed(scene, b, ref.body);
    if (!_quiz) {
      final mineRef = b == FrameBody.mine && ref.body == FrameBody.mine;
      _tag(
        canvas,
        Offset(2, top - 17),
        w,
        rel,
        ref: b == FrameBody.other && ref.body == FrameBody.other,
        name: b == FrameBody.other
            ? '旁边的列车'
            : (mineRef && !car ? '你（和座位）' : (car ? '汽车' : '你和你的列车')),
        color: b == FrameBody.other ? LxColors.brandEdge : kFigBlue,
      );
    }
    // 相对参照物的运动方向：箭头长短表示快慢
    if (rel != 0 && !_quiz) {
      final a = rel > 0
          ? Offset(x + len + 6, rail - 22)
          : Offset(x - 6, rail - 22);
      figArrow(canvas, a, a.translate(rel * 12, 0), color, 3);
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) =>
      o.p != p || o.refIndex != refIndex || o.scene != scene;
}
