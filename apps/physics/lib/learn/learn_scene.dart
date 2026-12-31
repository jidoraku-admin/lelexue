// 学页第 1 屏的情景图：整张按原比例显示（960×400），不裁、不盖字。
// 只有 ch04-l1（树下光斑）在图上用代码补画光斑，因为光斑必须落在树的右下方，由图上的太阳方向决定。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

import '../core/catalog.dart';

const double kSceneAspect = 960 / 400;

String learnScenePath(String key) =>
    '${PhysicsCatalog.current.root}learn/scenes/$key.jpg';

/// 单栏宽屏时最宽 560，免得整张图撑满一屏；两栏时由左栏宽度决定。
const double kSceneMaxWidth = 560;

Widget learnScene(String key, {Key? imageKey, double? maxWidth}) {
  final scene = _scene(key, imageKey);
  if (maxWidth == null) return scene;
  return Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: scene,
    ),
  );
}

Widget _scene(String key, Key? imageKey) => ClipRRect(
  borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
  child: AspectRatio(
    aspectRatio: kSceneAspect,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          learnScenePath(key),
          key: imageKey,
          fit: BoxFit.contain,
          excludeFromSemantics: true, // 情景由正文说明，图只是画面
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        if (key == 'ch04-l1') const _TreeLightSpots(),
        if (key == 'ch01-l3') const _StartLine(),
      ],
    ),
  ),
);

/// 太阳在左上：光从树叶缝隙向右下落到地面，光斑在树的右下方（图的下方偏中间）。
/// 坐标按整张图的比例（0~1）。
class _TreeLightSpots extends StatelessWidget {
  const _TreeLightSpots();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: CustomPaint(
      key: Key('scene-ch04-l1-spots'),
      painter: _SpotsPainter(),
    ),
  );
}

/// 赛道起点线（ch01-l3）：图上只有右边的终点线（斜线），没有起点线。
/// 这里按终点线同样的倾斜画一条，贴在红车车头，两条道长度才相等（图里蓝车因透视略靠后）。
/// 坐标按整张图的比例（0~1）：终点线约从 (806,238) 到 (846,364)，斜率 40/126。
const Offset kStartLineTop = Offset(219.5 / 960, 232 / 400);
const Offset kStartLineBottom = Offset(262 / 960, 366 / 400);

class _StartLine extends StatelessWidget {
  const _StartLine();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: CustomPaint(
      key: Key('scene-ch01-l3-startline'),
      painter: _StartLinePainter(),
    ),
  );
}

class _StartLinePainter extends CustomPainter {
  const _StartLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(kStartLineTop.dx * size.width, kStartLineTop.dy * size.height),
      Offset(
        kStartLineBottom.dx * size.width,
        kStartLineBottom.dy * size.height,
      ),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = size.width * 0.0065
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// 光斑中心（比例）：都在树干和人的右侧偏下，地面上。
const List<Offset> kTreeSpotCenters = [
  Offset(0.50, 0.855),
  Offset(0.55, 0.915),
  Offset(0.60, 0.86),
  Offset(0.66, 0.92),
  Offset(0.71, 0.865),
];

class _SpotsPainter extends CustomPainter {
  const _SpotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final spot = Paint()..color = const Color(0xCCFFF6C2);
    final edge = Paint()
      ..color = const Color(0x66E8C84A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final c in kTreeSpotCenters) {
      final r = Rect.fromCenter(
        center: Offset(c.dx * size.width, c.dy * size.height),
        width: size.width * 0.045,
        height: size.height * 0.05,
      );
      canvas.drawOval(r, spot);
      canvas.drawOval(r, edge);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
