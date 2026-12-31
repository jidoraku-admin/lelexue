// 化学课页「学」第一屏的情境舞台（C-IN-337）：背景是情景图（按 SceneAssets 登记取图，
// 图未到位时先用主题色），实验装置、微观粒子这类要求精确的内容一律由代码画，
// 叠在舞台右侧中下部的空位上（图里不画装置）。没有登记装置的课只出背景。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:shared/widgets/lx_ui.dart';

import '../../content/atom_palette.dart';
import '../chem_svg.dart';
import 'micro_models.dart';

/// 舞台设计宽高（像素），叠加物按它换算比例，与数学舞台同尺寸。
const double kStageW = 960;
const double kStageH = 400;

/// 装置所在区域占舞台宽高的比例：右侧中下部。
/// 手机：装置几乎占满卡片宽度。
const Rect kApparatusAreaNarrow = Rect.fromLTRB(0.03, 0.04, 0.97, 0.97);
const Rect kApparatusArea = Rect.fromLTRB(0.40, 0.14, 0.98, 0.97);

/// 有情景图的课（课 id → assets/rj/g9a/images/stage/ 下的文件）、装置落脚的台面上沿比例、
/// 宽屏时图的明暗（dim<1 表示图里有人物会被叠上的示意图盖住，调淡一些）。
/// 图里台面横贯底部；装置的底座和水槽落在台面上沿，不悬空。图到位的课在这里加一行。
const Map<String, ({String file, double tableTop, double dim})> kStageScene = {
  'u06.l2': (file: 'chem_u06_l2.jpg', tableTop: 0.82, dim: 1),
  'u04.x3': (file: 'chem_u04_x3.jpg', tableTop: 0.82, dim: 1),
  'u06.a3': (file: 'chem_u06_a3.jpg', tableTop: 0.82, dim: 1),
  'u03.l3': (file: 'chem_u03_l3.jpg', tableTop: 0.82, dim: 1),
  'u04.l2': (file: 'chem_u04_l2.jpg', tableTop: 0.64, dim: 1),
  'u06.x5': (file: 'chem_u06_x5.jpg', tableTop: 0.82, dim: 1),
  'u06.l1': (file: 'chem_u06_l1.jpg', tableTop: 0.82, dim: 1),
  'u07.l1': (file: 'chem_u07_l1.jpg', tableTop: 0.9, dim: 1),
  'u03.x2': (file: 'chem_u03_x2.jpg', tableTop: 0.82, dim: 1),
  'u01.l1': (file: 'chem_u01_l1.jpg', tableTop: 0.82, dim: 1),
  'u01.l2': (file: 'chem_u01_l2.jpg', tableTop: 0.82, dim: 1),
  'u02.l1': (file: 'chem_u02_l1.jpg', tableTop: 0.82, dim: 1),
  'u02.l2': (file: 'chem_u02_l2.jpg', tableTop: 0.82, dim: 1),
  'u02.x1': (file: 'chem_u02_x1.jpg', tableTop: 0.82, dim: 1),
  'u02.l3': (file: 'chem_u02_l3.jpg', tableTop: 0.82, dim: 1),
  'u02.a1': (file: 'chem_u02_a1.jpg', tableTop: 0.835, dim: 1),
  'u03.l1': (file: 'chem_u03_l1.jpg', tableTop: 0.82, dim: 1),
  'u03.l2': (file: 'chem_u03_l2.jpg', tableTop: 0.82, dim: 1),
  'u04.a2': (file: 'chem_u04_a2.jpg', tableTop: 0.86, dim: 1),
  'u04.l1': (file: 'chem_u04_l1.jpg', tableTop: 0.82, dim: 1),
  'u04.l3': (file: 'chem_u04_l3.jpg', tableTop: 0.82, dim: 1),
  'u05.l2': (file: 'chem_u05_l2.jpg', tableTop: 0.82, dim: 1),
  'u05.x4': (file: 'chem_u05_x4.jpg', tableTop: 0.82, dim: 1),
  'u06.l3': (file: 'chem_u06_l3.jpg', tableTop: 0.83, dim: 1),
  'u07.a4': (file: 'chem_u07_a4.jpg', tableTop: 0.87, dim: 1),
  'u07.l2': (file: 'chem_u07_l2.jpg', tableTop: 0.82, dim: 1),
  'u07.x6': (file: 'chem_u07_x6.jpg', tableTop: 0.82, dim: 1),
};

/// 哪些课要叠装置（课 id 如 u02.l3）。新增课只需在这里加一行并写对应的 painter。
const Map<String, ApparatusKind> kStageApparatus = {
  'u02.l3': ApparatusKind.heatSolidWaterCollect,
  'u02.a1': ApparatusKind.heatSolidWaterCollect,
  'u04.l2': ApparatusKind.electrolysis,
  'u04.a2': ApparatusKind.electrolysis,
  'u06.l3': ApparatusKind.co2Prep,
  'u06.a3': ApparatusKind.co2Prep,
  'u07.a4': ApparatusKind.burnBlocks,
  'u07.l1': ApparatusKind.burnCopper,
  'u03.l1': ApparatusKind.microHcl,
  'u03.l2': ApparatusKind.microCarbon,
  'u03.l3': ApparatusKind.microElements,
  'u03.x2': ApparatusKind.microModels,
};

enum ApparatusKind {
  heatSolidWaterCollect,
  electrolysis,
  co2Prep,
  burnCopper,
  burnBlocks,
  microHcl,
  microCarbon,
  microElements,
  microModels,
}

/// 舞台：[background] 为情景图（可空），[lessonId] 如 u02.l3。
class ChemLessonStage extends StatelessWidget {
  const ChemLessonStage({
    super.key,
    required this.lessonId,
    this.background,
    this.mode = StageMode.full,
  });

  final String lessonId;
  final StageMode mode;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    var kind = kStageApparatus[lessonId];
    var scene = kStageScene[lessonId];
    if (mode == StageMode.scene) kind = null;
    if (mode == StageMode.diagram) scene = null;
    // 没有装置的课（只有情景图）和 scene 模式：整张图按原比例显示，不裁
    final sceneOnly = scene != null && kind == null;
    final diagram = mode == StageMode.diagram;
    final cropPhone = !sceneOnly && !diagram;
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 600;
        final double ratio;
        if (diagram) {
          ratio = narrow ? 1.5 : 2.0;
        } else if (sceneOnly) {
          ratio = kStageW / kStageH;
        } else {
          // 手机（窄屏）：卡片加高，装置占满卡片宽度，场景图只取右六成作淡背景
          ratio = narrow ? 1.25 : kStageW / kStageH;
        }
        final Rect area;
        if (diagram || (narrow && cropPhone)) {
          area = kApparatusAreaNarrow;
        } else if (scene != null) {
          // 装置底座落在台面上：painter 的地面线在区域高度的约 97% 处
          const top = 0.10;
          area = Rect.fromLTRB(
            0.42,
            top,
            0.98,
            top + (scene.tableTop - top) / 0.97,
          );
        } else {
          area = kApparatusArea;
        }
        final maxH = box.hasBoundedHeight ? box.maxHeight : double.infinity;
        final sw = math.min(box.maxWidth, maxH * ratio);
        return Align(
          child: SizedBox(
            key: const Key('chem-stage-box'),
            width: sw,
            height: sw / ratio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: (narrow && cropPhone) ? 0.5 : 1,
                    child:
                        background ??
                        _sceneImage(context, scene, narrow && cropPhone) ??
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFD9F2E3), Color(0xFFB9E4CF)],
                            ),
                          ),
                        ),
                  ),
                  if (kind != null)
                    Positioned.fromRelativeRect(
                      rect: RelativeRect.fromLTRB(
                        area.left * sw,
                        area.top * sw / ratio,
                        (1 - area.right) * sw,
                        (1 - area.bottom) * sw / ratio,
                      ),
                      child: _withLegend(
                        kind,
                        CustomPaint(
                          key: Key('chem-stage-apparatus-${kind.name}'),
                          painter: _ApparatusPainter(kind),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 微观示意图要配图例：每种颜色是什么，并注明是示意图。其余装置图没有图例。
Widget _withLegend(ApparatusKind kind, Widget painter) {
  final (items, note) = switch (kind) {
    ApparatusKind.microHcl => (
      [(atomColorOf('H'), '氢原子'), (atomColorOf('Cl'), '氯原子')],
      '示意图，原子大小只表示相对大小，不表示真实比例',
    ),
    ApparatusKind.microCarbon => (
      [(kProtonColor, '质子'), (kNeutronColor, '中子'), (kElectronColor, '电子')],
      '示意图，电子并不沿固定轨道运动',
    ),
    ApparatusKind.microElements => (
      [
        (atomColorOf('O'), '氧原子'),
        (atomColorOf('H'), '氢原子'),
        (atomColorOf('C'), '碳原子'),
      ],
      '示意图，三种物质里都有氧原子，即都含氧元素',
    ),
    ApparatusKind.microModels => (
      [(kProtonColor, '带正电的部分'), (kElectronColor, '电子')],
      '示意图，从左到右：道尔顿、汤姆森、卢瑟福的原子模型',
    ),
    _ => (<(Color, String)>[], ''),
  };
  if (items.isEmpty) return painter;
  return Column(
    key: const Key('chem-stage-legend'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: painter),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        children: [
          for (final (c, t) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x66506080)),
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  t,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF3F4756),
                  ),
                ),
              ],
            ),
          Text(
            note,
            style: const TextStyle(fontSize: 10, color: Color(0xFF6B7587)),
          ),
        ],
      ),
    ],
  );
}

/// 手机版背景只取场景图 40% 以右的部分（人物都在左边，装置和示意图叠在右边，不会盖住人）。
const double kPhoneSceneCropLeft = 0.40;

/// 示意图单独占一屏的课（情景图和示意图分成先后两屏，示意图放在干净的渐变底上）：
/// 这些课的场景图里人物站在中间偏右，叠上去会压住人。
const Set<String> kStageDiagramScreen = {
  'u03.l1',
  'u03.l2',
  'u03.l3',
  'u03.x2',
  'u07.l1',
};

/// 舞台的三种用法：full 情景图加装置（装置落在台面上）；scene 只放情景图；diagram 渐变底上只放示意图。
enum StageMode { full, scene, diagram }

Widget? _sceneImage(
  BuildContext context,
  ({String file, double tableTop, double dim})? scene,
  bool narrow,
) {
  if (scene == null) return null;
  final image = Image(
    image: AssetImage(
      'assets/rj/g9a/images/stage/${scene.file}',
      bundle: ChemSvg.bundleFor(DefaultAssetBundle.of(context)),
    ),
    fit: narrow ? BoxFit.fill : BoxFit.cover,
    alignment: Alignment.bottomCenter,
    errorBuilder: (_, _, _) => const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9F2E3), Color(0xFFB9E4CF)],
        ),
      ),
    ),
  );
  if (!narrow) return image;
  return ClipRect(
    key: const Key('chem-stage-scene-phone'),
    child: FittedBox(
      fit: BoxFit.cover,
      child: ClipRect(
        child: Align(
          alignment: Alignment.centerRight,
          widthFactor: 1 - kPhoneSceneCropLeft,
          child: SizedBox(width: kStageW, height: kStageH, child: image),
        ),
      ),
    ),
  );
}

class _ApparatusPainter extends CustomPainter {
  _ApparatusPainter(this.kind);
  final ApparatusKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case ApparatusKind.heatSolidWaterCollect:
        _heatSolidWater(canvas, size);
      case ApparatusKind.electrolysis:
        _electrolysis(canvas, size);
      case ApparatusKind.co2Prep:
        _co2Prep(canvas, size);
      case ApparatusKind.burnCopper:
        _burnCopper(canvas, size);
      case ApparatusKind.burnBlocks:
        _burnBlocks(canvas, size);
      case ApparatusKind.microHcl:
        _microHcl(canvas, size);
      case ApparatusKind.microCarbon:
        _microCarbon(canvas, size);
      case ApparatusKind.microElements:
        _microElements(canvas, size);
      case ApparatusKind.microModels:
        _microModels(canvas, size);
    }
  }

  /// 加热高锰酸钾制氧、排水法收集（课本 P44 装置）：铁架台 + 铁夹（夹在离管口约 1/3 处）
  /// 固定略向下倾斜的试管；管底平铺紫黑色高锰酸钾；管口一团棉花、带导管的单孔橡皮塞；
  /// 酒精灯外焰对着药品部位；导管经水槽伸到倒扣集气瓶的瓶口附近，瓶内上气下水。
  /// 线条用柔和的蓝灰细线，加玻璃高光，与五科插画的柔和风格一致。
  void _heatSolidWater(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);
    final lw = math.max(1.6, h * 0.012);
    Paint line(Color c, [double k = 1]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = lw * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color c) => Paint()..color = c;
    const edge = Color(0xFF7F9ABF); // 玻璃边线（蓝灰）
    const glass = Color(0x55D6EBFF);
    const metal = Color(0xFF8B98AD);
    const waterC = Color(0xFF8FD0F2);

    // ---- 铁架台：底座 + 立杆 ----
    final poleX = 0.06;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0, 0.955 * h, 0.30 * w, 0.985 * h),
        Radius.circular(h * .015),
      ),
      fill(metal),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          poleX * w - h * .012,
          0.16 * h,
          poleX * w + h * .012,
          0.96 * h,
        ),
        Radius.circular(h * .01),
      ),
      fill(metal),
    );

    // ---- 水槽与水 ----
    final trough = Rect.fromLTRB(0.50 * w, 0.74 * h, 0.98 * w, 0.96 * h);
    final troughRR = RRect.fromRectAndCorners(
      trough,
      bottomLeft: Radius.circular(h * .05),
      bottomRight: Radius.circular(h * .05),
    );
    canvas.drawRRect(troughRR, fill(glass));
    final waterTop = 0.80 * h;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(trough.left, waterTop, trough.right, trough.bottom),
        bottomLeft: Radius.circular(h * .05),
        bottomRight: Radius.circular(h * .05),
      ),
      fill(waterC.withValues(alpha: .55)),
    );
    canvas.drawRRect(troughRR, line(edge));

    // ---- 集气瓶：倒扣，瓶口在水面下；瓶内下方是水、上方是收集到的氧气 ----
    final jar = Rect.fromLTRB(0.64 * w, 0.30 * h, 0.88 * w, 0.87 * h);
    final jarPath = _jarOutline(jar, true);
    final level = 0.56 * h; // 瓶内水面（水面以上是气体）
    canvas.save();
    canvas.clipPath(Path.from(jarPath)..close());
    canvas.drawRect(jar, fill(const Color(0x66EAF6FF)));
    canvas.drawRect(
      Rect.fromLTRB(jar.left, level, jar.right, jar.bottom),
      fill(waterC.withValues(alpha: .8)),
    );
    canvas.drawLine(
      Offset(jar.left, level),
      Offset(jar.right, level),
      line(const Color(0xCCFFFFFF), 1.4),
    );
    canvas.restore();
    canvas.drawPath(jarPath, line(edge));
    _jarMouth(canvas, jar, true, h, edge);
    // 玻璃高光
    canvas.drawLine(
      Offset(jar.left + w * .018, jar.top + h * .07),
      Offset(jar.left + w * .018, level - h * .05),
      line(const Color(0xCCFFFFFF), 2),
    );

    // ---- 酒精灯：外焰对着药品部位 ----
    final cx = 0.19 * w;
    final lampBody = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - 0.07 * w, 0.80 * h, cx + 0.07 * w, 0.95 * h),
      Radius.circular(h * .05),
    );
    canvas.drawRRect(lampBody, fill(const Color(0x66D6EBFF)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          cx - 0.07 * w + 2,
          0.87 * h,
          cx + 0.07 * w - 2,
          0.95 * h - 2,
        ),
        Radius.circular(h * .04),
      ),
      fill(const Color(0x55FFE08A)),
    );
    canvas.drawRRect(lampBody, line(edge));
    final neck = Path()
      ..moveTo(cx - 0.03 * w, 0.80 * h)
      ..lineTo(cx - 0.02 * w, 0.75 * h)
      ..lineTo(cx + 0.02 * w, 0.75 * h)
      ..lineTo(cx + 0.03 * w, 0.80 * h);
    canvas.drawPath(neck, fill(const Color(0x66D6EBFF)));
    canvas.drawPath(neck, line(edge));
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.012 * w, 0.715 * h, cx + 0.012 * w, 0.75 * h),
      fill(const Color(0xFF6B7A90)),
    );
    final flame = Path()
      ..moveTo(cx, 0.715 * h)
      ..cubicTo(
        cx - 0.032 * w,
        0.68 * h,
        cx - 0.018 * w,
        0.62 * h,
        cx,
        0.49 * h,
      )
      ..cubicTo(
        cx + 0.018 * w,
        0.62 * h,
        cx + 0.032 * w,
        0.68 * h,
        cx,
        0.715 * h,
      );
    canvas.drawPath(flame, fill(const Color(0xCCFFB357)));
    canvas.drawPath(
      Path()
        ..moveTo(cx, 0.715 * h)
        ..cubicTo(
          cx - 0.014 * w,
          0.69 * h,
          cx - 0.008 * w,
          0.66 * h,
          cx,
          0.60 * h,
        )
        ..cubicTo(
          cx + 0.008 * w,
          0.66 * h,
          cx + 0.014 * w,
          0.69 * h,
          cx,
          0.715 * h,
        ),
      fill(const Color(0xCCFFE9A8)),
    );

    // ---- 试管（局部坐标：x 轴沿管，原点在封闭端中心）----
    final c0 = p(0.12, 0.40);
    const ang = 0.20; // 管口朝右下，略向下倾斜
    final tl = w * 0.40; // 试管长
    final r = h * 0.065; // 半径
    Offset toWorld(double lx, double ly) =>
        c0 +
        Offset(
          lx * math.cos(ang) - ly * math.sin(ang),
          lx * math.sin(ang) + ly * math.cos(ang),
        );
    canvas.save();
    canvas.translate(c0.dx, c0.dy);
    canvas.rotate(ang);
    final tube = Path()
      ..moveTo(tl, -r)
      ..lineTo(0, -r)
      ..arcToPoint(Offset(0, r), radius: Radius.circular(r), clockwise: false)
      ..lineTo(tl, r);
    canvas.drawPath(
      Path.from(tube)
        ..lineTo(tl, -r)
        ..close(),
      fill(glass),
    );
    // 高锰酸钾：紫黑色，平铺在试管底部（靠封闭端、贴下壁）
    final drug = Path()
      ..moveTo(r * .25, r * .45)
      ..lineTo(tl * .42, r * .45)
      ..lineTo(tl * .42, r - lw)
      ..lineTo(r * .05, r - lw)
      ..arcToPoint(
        Offset(r * .25, r * .15),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(drug, fill(const Color(0xFF4A2760)));
    // 棉花：塞在管口内、橡皮塞前
    for (final o in [
      Offset(tl * .77, -r * .35),
      Offset(tl * .81, r * .35),
      Offset(tl * .85, -r * .1),
      Offset(tl * .79, r * .1),
    ]) {
      canvas.drawCircle(o, r * .5, fill(const Color(0xFFFFFFFF)));
    }
    // 导管穿过橡皮塞，管内只露出一点
    final tubeW = math.max(3.0, h * .02);
    canvas.drawLine(
      Offset(tl * .90, 0),
      Offset(tl * 1.06, 0),
      Paint()
        ..color = edge
        ..strokeWidth = tubeW
        ..strokeCap = StrokeCap.butt,
    );
    canvas.drawLine(
      Offset(tl * .90, 0),
      Offset(tl * 1.06, 0),
      Paint()
        ..color = const Color(0xFFEAF6FF)
        ..strokeWidth = tubeW - lw * 1.6
        ..strokeCap = StrokeCap.butt,
    );
    // 单孔橡皮塞（梯形，外大内小）
    final stopper = Path()
      ..moveTo(tl * .96, -r * .78)
      ..lineTo(tl * 1.04, -r * 1.05)
      ..lineTo(tl * 1.04, r * 1.05)
      ..lineTo(tl * .96, r * .78)
      ..close();
    canvas.drawPath(stopper, fill(const Color(0xFFC98A5E)));
    canvas.drawLine(
      Offset(tl * 1.04, -tubeW / 2),
      Offset(tl * 1.07, -tubeW / 2),
      line(const Color(0xFF9C6A44), 1),
    );
    // 试管线和高光
    canvas.drawPath(tube, line(edge));
    canvas.drawLine(
      Offset(r * .8, -r * .55),
      Offset(tl * .74, -r * .55),
      line(const Color(0xCCFFFFFF), 2),
    );
    // 铁夹：夹在离管口约 1/3 处
    final cl = tl * (1 - 1 / 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cl - tl * .028, -r - 3, cl + tl * .028, r + 3),
        const Radius.circular(3),
      ),
      fill(const Color(0xFF6F7C92)),
    );
    canvas.restore();
    // 铁夹：夹子上方一根短杆向上，再水平连到立杆中段的固定夹（杆在试管上方，不穿过管）
    final clampTop = toWorld(cl, -r - 3);
    final yArm = c0.dy - r - h * .07;
    final arm = Path()
      ..moveTo(clampTop.dx, clampTop.dy)
      ..lineTo(clampTop.dx, yArm)
      ..lineTo(poleX * w, yArm);
    canvas.drawPath(arm, line(metal, 2.6));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(poleX * w, yArm),
          width: h * .07,
          height: h * .05,
        ),
        Radius.circular(h * .012),
      ),
      fill(const Color(0xFF6F7C92)),
    );

    // ---- 导管：出塞后向右，越过水槽壁，沿水下绕到集气瓶口，伸进瓶口附近 ----
    final out = toWorld(tl * 1.07, 0);
    final down = Offset(0.57 * w, out.dy + h * .03);
    final bottomY = 0.915 * h;
    final inX = (jar.left + jar.right) / 2;
    final endY = jar.bottom - h * .09; // 只伸进瓶口一点
    final pipe = Path()
      ..moveTo(out.dx, out.dy)
      ..lineTo(down.dx, down.dy)
      ..lineTo(down.dx, bottomY)
      ..lineTo(inX, bottomY)
      ..lineTo(inX, endY);
    canvas.drawPath(pipe, line(edge, 3.4));
    canvas.drawPath(pipe, line(const Color(0xFFEAF6FF), 1.8));
    // 气泡：从导管口升进瓶内
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(inX + (i - 1) * w * .012, endY - h * (.05 + i * .06)),
        h * (.016 - i * .002),
        fill(const Color(0xCCFFFFFF)),
      );
    }
  }

  /// 集气瓶轮廓：宽身、平肩、短颈、口沿外翻；[inv] 为倒扣（瓶口朝下）。
  /// 返回闭合区域路径（瓶口那一端开口，不封）。
  Path _jarOutline(Rect r, bool inv) {
    double my(double y) => inv ? r.top + r.bottom - y : y;
    final cx = r.center.dx;
    final nw = r.width * .24; // 瓶颈半宽
    final sh = r.height * .20; // 肩高
    final cr = r.height * .05;
    final path = Path()
      ..moveTo(cx - nw, my(r.top))
      ..lineTo(cx - nw, my(r.top + sh * .45))
      ..quadraticBezierTo(
        r.left,
        my(r.top + sh * .45),
        r.left,
        my(r.top + sh * 1.2),
      )
      ..lineTo(r.left, my(r.bottom - cr))
      ..quadraticBezierTo(r.left, my(r.bottom), r.left + cr, my(r.bottom))
      ..lineTo(r.right - cr, my(r.bottom))
      ..quadraticBezierTo(r.right, my(r.bottom), r.right, my(r.bottom - cr))
      ..lineTo(r.right, my(r.top + sh * 1.2))
      ..quadraticBezierTo(
        r.right,
        my(r.top + sh * .45),
        cx + nw,
        my(r.top + sh * .45),
      )
      ..lineTo(cx + nw, my(r.top));
    return path;
  }

  /// 瓶口：外翻的口沿，口沿面是磨砂的（浅灰色加细斜纹）。
  void _jarMouth(Canvas canvas, Rect r, bool inv, double h, Color edge) {
    double my(double y) => inv ? r.top + r.bottom - y : y;
    final cx = r.center.dx;
    final nw = r.width * .24;
    final lip = Rect.fromLTRB(
      cx - nw - r.width * .06,
      math.min(my(r.top), my(r.top + h * .035)),
      cx + nw + r.width * .06,
      math.max(my(r.top), my(r.top + h * .035)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lip, Radius.circular(h * .01)),
      _fl(const Color(0xFFE3E9F1)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lip, Radius.circular(h * .01)),
      _ln(h, edge),
    );
    final hatch = _ln(h, const Color(0xFFB4BFCF), .5);
    for (
      var x = lip.left + lip.width * .1;
      x < lip.right - lip.width * .05;
      x += lip.width * .12
    ) {
      canvas.drawLine(
        Offset(x, lip.top + lip.height * .2),
        Offset(x + lip.width * .05, lip.bottom - lip.height * .2),
        hatch,
      );
    }
  }

  Paint _ln(double w, Color c, [double k = 1]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.6, w * 0.012) * k
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint _fl(Color c) => Paint()..color = c;

  /// 探究燃烧条件（课本 P159 书页 / P166 正文演示实验，课题 1）：烧杯里盛热水，铜片盖在烧杯口上，
  /// 铜片两端各贴着放一块白磷（左）和红磷（右），热水里另有一块白磷；烧杯由石棉网和三脚架托着，
  /// 下面用酒精灯加热。（学生不动手，是老师演示。）
  void _burnCopper(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const metal = Color(0xFF8E9BB0);
    final line = _ln(h, edge);
    Offset p(double x, double y) => Offset(x * w, y * h);

    canvas.drawLine(p(0.20, 0.97), p(0.80, 0.97), _ln(h, metal, 1.4));
    _lamp(canvas, w, h, 0.50, 0.84, 0.97, line);

    final netY = 0.62 * h;
    canvas.drawLine(
      Offset(0.25 * w, netY + 0.01 * h),
      Offset(0.75 * w, netY + 0.01 * h),
      _ln(h, const Color(0xFFB8BFCB), 3.0),
    );
    for (final x in [0.32, 0.68]) {
      canvas.drawLine(
        Offset(x * w, netY),
        p(x + (x < .5 ? -0.05 : 0.05), 0.97),
        _ln(h, metal, 1.6),
      );
    }

    // 烧杯：热水（水面在杯口下方）
    final bk = Rect.fromLTRB(0.28 * w, 0.30 * h, 0.72 * w, netY);
    canvas.drawRect(
      Rect.fromLTRB(bk.left, 0.40 * h, bk.right, bk.bottom),
      _fl(const Color(0xFF8FD0F2)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(bk.left, bk.top)
        ..lineTo(bk.left, bk.bottom)
        ..lineTo(bk.right, bk.bottom)
        ..lineTo(bk.right, bk.top),
      line,
    );
    canvas.drawLine(
      Offset(bk.left + 0.012 * w, bk.top + 0.04 * h),
      Offset(bk.left + 0.012 * w, bk.bottom - 0.05 * h),
      _ln(h, const Color(0xCCFFFFFF), 1.6),
    );
    // 铜片：横盖在杯口上，两端伸出杯外
    final cu = Rect.fromLTRB(0.25 * w, 0.27 * h, 0.75 * w, 0.30 * h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cu, Radius.circular(h * .01)),
      _fl(const Color(0xFFC98A5A)),
    );
    // 白磷（左）、红磷（右）贴着铜片放
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.39, 0.255),
        width: 0.07 * w,
        height: 0.04 * h,
      ),
      _fl(const Color(0xFFF4EBC0)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.61, 0.255),
        width: 0.07 * w,
        height: 0.04 * h,
      ),
      _fl(const Color(0xFFB23A3A)),
    );
    // 水中的白磷（沉在杯底）
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.50, 0.585),
        width: 0.07 * w,
        height: 0.05 * h,
      ),
      _fl(const Color(0xFFF4EBC0)),
    );
    for (final c in [p(0.36, 0.52), p(0.62, 0.48), p(0.44, 0.45)]) {
      canvas.drawCircle(c, h * 0.014, _fl(const Color(0xCCFFFFFF)));
    }
  }

  /// 酒精灯：灯体、灯芯、火焰（[cx] 中心横坐标比例，[top]/[bottom] 灯体纵向范围比例）。
  void _lamp(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double top,
    double bottom,
    Paint line,
  ) {
    final lamp = Rect.fromLTRB(
      (cx - 0.10) * w,
      top * h,
      (cx + 0.10) * w,
      bottom * h,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lamp, Radius.circular(h * .04)),
      _fl(const Color(0x55D6EBFF)),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        (cx - 0.10) * w,
        (bottom - 0.05) * h,
        (cx + 0.10) * w,
        bottom * h,
      ),
      _fl(const Color(0xFFE6E2C0)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lamp, Radius.circular(h * .04)),
      line,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        (cx - 0.015) * w,
        (top - 0.04) * h,
        (cx + 0.015) * w,
        top * h,
      ),
      _fl(const Color(0xFF8E9BB0)),
    );
    final flame = Path()
      ..moveTo(cx * w, (top - 0.20) * h)
      ..quadraticBezierTo(
        (cx + 0.045) * w,
        (top - 0.10) * h,
        (cx + 0.02) * w,
        (top - 0.04) * h,
      )
      ..lineTo((cx - 0.02) * w, (top - 0.04) * h)
      ..quadraticBezierTo(
        (cx - 0.045) * w,
        (top - 0.10) * h,
        cx * w,
        (top - 0.20) * h,
      );
    canvas.drawPath(flame, _fl(const Color(0xFFF7BE72)));
  }

  /// 实验活动 4 燃烧条件的探究（课本 P188 书页 181）：取大小相同的小木块和小煤块，分别用坩埚钳夹住，
  /// 同时放到酒精灯火焰上加热；另用蜡烛和烧杯：点燃的蜡烛罩上烧杯，说明燃烧需要氧气。
  void _burnBlocks(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const metal = Color(0xFF8E9BB0);
    final line = _ln(h, edge);
    Offset p(double x, double y) => Offset(x * w, y * h);

    canvas.drawLine(p(0.04, 0.95), p(0.96, 0.95), _ln(h, metal, 1.4));
    // 左：酒精灯 + 两把坩埚钳各夹一块（小木块、小煤块）停在火焰上方
    _lamp(canvas, w, h, 0.26, 0.78, 0.95, line);
    final blockY = 0.57 * h;
    final wood = Rect.fromCenter(
      center: Offset(0.215 * w, blockY),
      width: 0.07 * w,
      height: 0.07 * h,
    );
    final coal = Rect.fromCenter(
      center: Offset(0.305 * w, blockY),
      width: 0.07 * w,
      height: 0.07 * h,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(wood, Radius.circular(h * .008)),
      _fl(const Color(0xFFD9B27A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(coal, Radius.circular(h * .012)),
      _fl(const Color(0xFF3A3D44)),
    );
    final tongs = _ln(h, metal, 1.6);
    canvas.drawLine(
      Offset(0.20 * w, blockY - 0.035 * h),
      Offset(0.15 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.23 * w, blockY - 0.035 * h),
      Offset(0.185 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.29 * w, blockY - 0.035 * h),
      Offset(0.335 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.32 * w, blockY - 0.035 * h),
      Offset(0.37 * w, 0.30 * h),
      tongs,
    );

    // 右：蜡烛（点燃）和罩在上面的烧杯
    final cx = 0.72 * w;
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.03 * w, 0.76 * h, cx + 0.03 * w, 0.95 * h),
      _fl(const Color(0xFFF6F1E4)),
    );
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.03 * w, 0.76 * h, cx + 0.03 * w, 0.95 * h),
      _ln(h, const Color(0xFFD8D1BE), .7)..style = PaintingStyle.stroke,
    );
    canvas.drawLine(
      Offset(cx, 0.76 * h),
      Offset(cx, 0.72 * h),
      _ln(h, const Color(0xFF55627A), .7),
    );
    final fl = Path()
      ..moveTo(cx, 0.60 * h)
      ..quadraticBezierTo(cx + 0.03 * w, 0.67 * h, cx + 0.012 * w, 0.72 * h)
      ..lineTo(cx - 0.012 * w, 0.72 * h)
      ..quadraticBezierTo(cx - 0.03 * w, 0.67 * h, cx, 0.60 * h);
    canvas.drawPath(fl, _fl(const Color(0xFFF7BE72)));
    // 倒扣的烧杯：杯口朝下，罩住蜡烛，杯口落在桌面上
    final bk = Rect.fromLTRB(cx - 0.11 * w, 0.40 * h, cx + 0.11 * w, 0.95 * h);
    canvas.drawRect(bk, _fl(const Color(0x33D6EBFF)));
    canvas.drawPath(
      Path()
        ..moveTo(bk.left, bk.bottom)
        ..lineTo(bk.left, bk.top)
        ..lineTo(bk.right, bk.top)
        ..lineTo(bk.right, bk.bottom),
      line,
    );
    canvas.drawLine(
      Offset(bk.left + 0.012 * w, bk.top + 0.05 * h),
      Offset(bk.left + 0.012 * w, bk.bottom - 0.1 * h),
      _ln(h, const Color(0xCCFFFFFF), 1.6),
    );
  }

  /// 画一个原子球：按元素取统一的颜色和半径比例，带细描边和高光。
  void _atomBall(Canvas canvas, Offset c, String sym, double pmToPx) {
    final r = atomRadiusOf(sym) * pmToPx;
    canvas.drawCircle(c, r, _fl(atomColorOf(sym)));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, r * .07)
        ..color = const Color(0x66506080),
    );
    canvas.drawCircle(
      c.translate(-r * .3, -r * .3),
      r * .22,
      _fl(const Color(0x88FFFFFF)),
    );
  }

  /// 氢气在氯气中燃烧生成氯化氢（课本 P68）：三格从左到右——H₂ 和 Cl₂ 分子、分成原子、重新组合成两个 HCl 分子。
  /// 原子大小按真实原子半径之比，同一元素同色；前后原子个数相等（见 micro_models.dart）。
  void _microHcl(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final panelW = 0.28 * w;
    final panelH = 0.80 * h;
    final k = 0.18 * w / 320; // pm → px：Cl₂ 宽约 0.23 个舞台宽，落在一格里
    final arrow = _ln(h, const Color(0xFF8E9BB0), 1.6);
    for (var i = 0; i < hclReaction.length; i++) {
      final cx = (0.16 + i * 0.34) * w;
      final panel = Rect.fromCenter(
        center: Offset(cx, 0.50 * h),
        width: panelW,
        height: panelH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(panel, Radius.circular(h * .04)),
        _fl(const Color(0x66FFFFFF)),
      );
      final mols = hclReaction[i].mols;
      if (i == 1) {
        // 单个原子排成 2×2：H 在上，Cl 在下
        for (var j = 0; j < mols.length; j++) {
          final col = j % 2;
          final row = j ~/ 2;
          _atomBall(
            canvas,
            Offset(
              cx + (col == 0 ? -1 : 1) * 0.076 * w,
              (0.34 + row * 0.32) * h,
            ),
            mols[j].atoms.first,
            k,
          );
        }
      } else {
        for (var j = 0; j < mols.length; j++) {
          final my = (0.34 + j * 0.32) * h;
          final mol = mols[j];
          for (var a = 0; a < mol.atoms.length; a++) {
            _atomBall(
              canvas,
              Offset(cx + mol.centers[a].dx * k, my),
              mol.atoms[a],
              k,
            );
          }
        }
      }
    }
    // 箭头最后画，盖在面板之上，不被右边的面板挡住
    for (var i = 0; i < hclReaction.length - 1; i++) {
      final cx = (0.16 + i * 0.34) * w;
      {
        final ax = cx + panelW / 2 + 0.015 * w;
        final bx = ax + 0.045 * w;
        canvas.drawLine(Offset(ax, 0.5 * h), Offset(bx, 0.5 * h), arrow);
        canvas.drawLine(
          Offset(bx, 0.5 * h),
          Offset(bx - 0.012 * w, 0.5 * h - 0.02 * h),
          arrow,
        );
        canvas.drawLine(
          Offset(bx, 0.5 * h),
          Offset(bx - 0.012 * w, 0.5 * h + 0.02 * h),
          arrow,
        );
      }
    }
  }

  /// 碳原子的构成（课本 P72–P73）：中心是原子核（6 个质子红、6 个中子灰），
  /// 核外 6 个电子（蓝）分两层，内层 2 个、外层 4 个。
  void _microCarbon(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(0.5 * w, 0.5 * h);
    final r1 = 0.26 * h;
    final r2 = 0.46 * h;
    final shell = _ln(h, const Color(0xFF9FB4D1), .8);
    canvas.drawCircle(c, r1, shell);
    canvas.drawCircle(c, r2, shell);
    // 原子核：12 个核子用向日葵排布挤成一团，质子和中子交错
    final n = kCarbonProtons + kCarbonNeutrons;
    final rn = 0.040 * h;
    for (var i = 0; i < n; i++) {
      final rad = rn * 1.05 * math.sqrt(i + .5);
      final ang = i * 2.399963;
      final pos = c + Offset(math.cos(ang) * rad, math.sin(ang) * rad);
      final proton = i.isEven;
      canvas.drawCircle(pos, rn, _fl(proton ? kProtonColor : kNeutronColor));
      canvas.drawCircle(pos, rn, _ln(h, const Color(0x66506080), .5));
    }
    // 电子：内层 2 个、外层 4 个，各自均匀分布
    void electrons(double rad, int count, double phase) {
      for (var i = 0; i < count; i++) {
        final a = phase + i * 2 * math.pi / count;
        final pos = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
        canvas.drawCircle(pos, 0.03 * h, _fl(kElectronColor));
        canvas.drawCircle(pos, 0.03 * h, _ln(h, const Color(0x66FFFFFF), .5));
      }
    }

    electrons(r1, kCarbonShells[0], -math.pi / 4);
    electrons(r2, kCarbonShells[1], math.pi / 6);
  }

  /// 元素（课本 P79–P80）：三格分别是氧气、水、二氧化碳的分子，三种物质里都有红色的氧原子，
  /// 说明它们都含氧元素。原子大小按共价半径之比，同一元素同色。
  void _microElements(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final panelW = 0.30 * w;
    final k = 0.24 * w / 416;
    for (var i = 0; i < oxygenInThreeSubstances.length; i++) {
      final cx = (0.17 + i * 0.33) * w;
      final panel = Rect.fromCenter(
        center: Offset(cx, 0.50 * h),
        width: panelW,
        height: 0.62 * h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(panel, Radius.circular(h * .04)),
        _fl(const Color(0x66FFFFFF)),
      );
      final mol = oxygenInThreeSubstances[i];
      final cy = (i == 1 ? 0.45 : 0.50) * h;
      for (var a = 0; a < mol.atoms.length; a++) {
        _atomBall(
          canvas,
          Offset(cx + mol.centers[a].dx * k, cy + mol.centers[a].dy * k),
          mol.atoms[a],
          k,
        );
      }
    }
  }

  /// 原子模型的演变（课本 P76–P77，书页 69–70）：道尔顿的实心球、汤姆森的「葡萄干布丁」
  /// （带正电的球里嵌着电子）、卢瑟福的核式（中心很小的原子核，电子在核外运动）。
  void _microModels(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final panelW = 0.28 * w;
    final r = math.min(0.22 * h, 0.105 * w);
    const names = ['道尔顿：实心球', '汤姆森：正电球嵌电子', '卢瑟福：核式模型'];
    for (var i = 0; i < 3; i++) {
      final cx = (0.17 + i * 0.33) * w;
      final c = Offset(cx, 0.55 * h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, 0.5 * h),
            width: panelW,
            height: 0.84 * h,
          ),
          Radius.circular(h * .04),
        ),
        _fl(const Color(0x66FFFFFF)),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: names[i],
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: math.max(9, math.min(0.05 * h, 0.026 * w)),
            color: const Color(0xFF3D4A5C),
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: panelW - 6);
      tp.paint(canvas, Offset(cx - tp.width / 2, 0.14 * h));
      switch (i) {
        case 0: // 实心球
          canvas.drawCircle(c, r, _fl(const Color(0xFFB8C0CC)));
          canvas.drawCircle(c, r, _ln(h, const Color(0xAA506080), .8));
          canvas.drawCircle(
            c.translate(-r * .3, -r * .3),
            r * .2,
            _fl(const Color(0x88FFFFFF)),
          );
        case 1: // 带正电的球，里面嵌着电子
          canvas.drawCircle(c, r, _fl(const Color(0xFFF2B8B2)));
          canvas.drawCircle(c, r, _ln(h, const Color(0xAA506080), .8));
          for (var e = 0; e < 8; e++) {
            final ang = e * math.pi / 4 + .3;
            final rad = (e.isEven ? .58 : .30) * r;
            canvas.drawCircle(
              c + Offset(math.cos(ang) * rad, math.sin(ang) * rad),
              0.026 * h,
              _fl(kElectronColor),
            );
          }
        default: // 核式：中心小核 + 核外电子
          canvas.drawCircle(c, r, _ln(h, const Color(0xFF9FB4D1), .7));
          canvas.drawCircle(c, 0.04 * h, _fl(kProtonColor));
          for (var e = 0; e < 4; e++) {
            final ang = e * math.pi / 2 + .5;
            canvas.drawCircle(
              c + Offset(math.cos(ang) * r, math.sin(ang) * r),
              0.026 * h,
              _fl(kElectronColor),
            );
          }
      }
    }
    final arrow = _ln(h, const Color(0xFF8E9BB0), 1.6);
    for (var i = 0; i < 2; i++) {
      final ax = (0.17 + i * 0.33) * w + 0.14 * w + 0.006 * w;
      final bx = ax + 0.034 * w;
      canvas.drawLine(Offset(ax, 0.55 * h), Offset(bx, 0.55 * h), arrow);
      canvas.drawLine(
        Offset(bx, 0.55 * h),
        Offset(bx - 0.01 * w, 0.55 * h - 0.02 * h),
        arrow,
      );
      canvas.drawLine(
        Offset(bx, 0.55 * h),
        Offset(bx - 0.01 * w, 0.55 * h + 0.02 * h),
        arrow,
      );
    }
  }

  /// 电解水（课本 P78 装置）：水槽里两支倒立的玻璃管（各套一根电极），通直流电；
  /// 与电源负极相连的一管气体约是另一管的 2 倍。电源只画结构和正负记号，不写字。
  void _electrolysis(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    const waterC = Color(0xFF8FD0F2);
    const metal = Color(0xFF6F7C92);
    final line = _ln(h, edge);

    // 水槽
    final tr = Rect.fromLTRB(0.06 * w, 0.58 * h, 0.64 * w, 0.84 * h);
    final trRR = RRect.fromRectAndCorners(
      tr,
      bottomLeft: Radius.circular(h * .05),
      bottomRight: Radius.circular(h * .05),
    );
    canvas.drawRRect(trRR, _fl(glass));
    final surf = 0.64 * h;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(tr.left, surf, tr.right, tr.bottom),
        bottomLeft: Radius.circular(h * .05),
        bottomRight: Radius.circular(h * .05),
      ),
      _fl(waterC.withValues(alpha: .6)),
    );
    canvas.drawRRect(trRR, line);

    // 两支倒立管：负极管气体多（约 2 份），正极管气体少（约 1 份）
    void tube(double cx, double gasBottom, {required bool neg}) {
      final left = (cx - 0.055) * w;
      final right = (cx + 0.055) * w;
      final top = 0.10 * h;
      final bottom = 0.80 * h;
      final r = (right - left) / 2;
      final body = Path()
        ..moveTo(left, bottom)
        ..lineTo(left, top + r)
        ..arcToPoint(Offset(right, top + r), radius: Radius.circular(r))
        ..lineTo(right, bottom);
      canvas.save();
      canvas.clipPath(Path.from(body)..close());
      canvas.drawRect(
        Rect.fromLTRB(left, top, right, bottom),
        _fl(const Color(0x66EAF6FF)),
      );
      canvas.drawRect(
        Rect.fromLTRB(left, gasBottom * h, right, bottom),
        _fl(waterC.withValues(alpha: .8)),
      );
      canvas.drawLine(
        Offset(left, gasBottom * h),
        Offset(right, gasBottom * h),
        _ln(h, const Color(0xCCFFFFFF), 1.4),
      );
      canvas.restore();
      canvas.drawPath(body, line);
      canvas.drawLine(
        Offset(left + r * .45, top + r * 1.2),
        Offset(left + r * .45, gasBottom * h - h * .04),
        _ln(h, const Color(0xCCFFFFFF), 2),
      );
      // 电极：从槽底伸进管里
      final ex = cx * w;
      canvas.drawRect(
        Rect.fromLTRB(ex - w * .006, 0.64 * h, ex + w * .006, 0.84 * h),
        _fl(const Color(0xFF3F4756)),
      );
      // 电极上冒出的气泡
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(ex + (i - 1) * w * .012, 0.62 * h - i * h * .045),
          h * .014,
          _fl(const Color(0xCCFFFFFF)),
        );
      }
    }

    tube(0.20, 0.10 + 0.52 * 0.64, neg: true); // 气体约 2 份
    tube(0.44, 0.10 + 0.26 * 0.64, neg: false); // 气体约 1 份（上半管比下面更满）

    // 电源（右侧）：小方盒，接线柱在盒底边，导线从下方接上来，不穿过盒面；加减记号在盒面上
    final box = Rect.fromLTRB(0.68 * w, 0.46 * h, 0.96 * w, 0.76 * h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(h * .03)),
      _fl(const Color(0xFFDCE4EE)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(h * .03)),
      line,
    );
    final posT = Offset(0.74 * w, box.bottom); // 靠近的接线柱：正极
    final negT = Offset(0.90 * w, box.bottom); // 较远的接线柱：负极
    for (final t in [negT, posT]) {
      canvas.drawCircle(t, h * .02, _fl(metal));
    }
    final mk = _ln(h, const Color(0xFF3F4756), 1.6);
    final my = box.bottom - h * .09;
    canvas.drawLine(
      Offset(negT.dx - w * .014, my),
      Offset(negT.dx + w * .014, my),
      mk,
    );
    canvas.drawLine(
      Offset(posT.dx - w * .014, my),
      Offset(posT.dx + w * .014, my),
      mk,
    );
    canvas.drawLine(
      Offset(posT.dx, my - w * .014),
      Offset(posT.dx, my + w * .014),
      mk,
    );

    // 导线：负极管电极 → 电源负极；正极管电极 → 电源正极；两根线互不相交
    final wire = _ln(h, const Color(0xFF55627A), 1.6);
    final wA = Path()
      ..moveTo(p(0.20, 0.84).dx, p(0.20, 0.84).dy)
      ..lineTo(p(0.20, 0.96).dx, p(0.20, 0.96).dy)
      ..lineTo(negT.dx, 0.96 * h)
      ..lineTo(negT.dx, negT.dy + h * .02);
    final wB = Path()
      ..moveTo(p(0.44, 0.84).dx, p(0.44, 0.84).dy)
      ..lineTo(p(0.44, 0.90).dx, p(0.44, 0.90).dy)
      ..lineTo(posT.dx, 0.90 * h)
      ..lineTo(posT.dx, posT.dy + h * .02);
    canvas.drawPath(wA, wire);
    canvas.drawPath(wB, wire);
  }

  /// 实验室制二氧化碳（课本 P113 装置）：锥形瓶里放大理石，经双孔橡皮塞插长颈漏斗
  /// （下端浸在液面以下）和导管（刚伸出塞子），导管通到集气瓶底，向上排空气法，瓶口盖玻璃片。
  void _co2Prep(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    final line = _ln(h, edge);
    final cx = 0.22 * w;

    // 锥形瓶
    final neckL = cx - 0.035 * w, neckR = cx + 0.035 * w;
    final neckTop = 0.38 * h, shoulder = 0.54 * h, base = 0.94 * h;
    final halfBase = 0.15 * w;
    final flask = Path()
      ..moveTo(neckL, neckTop)
      ..lineTo(neckL, shoulder)
      ..lineTo(cx - halfBase, base - h * .04)
      ..quadraticBezierTo(cx - halfBase, base, cx - halfBase + h * .04, base)
      ..lineTo(cx + halfBase - h * .04, base)
      ..quadraticBezierTo(cx + halfBase, base, cx + halfBase, base - h * .04)
      ..lineTo(neckR, shoulder)
      ..lineTo(neckR, neckTop);
    canvas.save();
    canvas.clipPath(Path.from(flask)..close());
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _fl(const Color(0x33EAF6FF)));
    final liquidTop = 0.76 * h;
    canvas.drawRect(
      Rect.fromLTRB(0, liquidTop, w, h),
      _fl(const Color(0xAAB9DDF2)),
    );
    canvas.restore();
    // 大理石块（灰白色，沉在底部）
    for (final o in [
      Offset(-0.07, 0.0),
      Offset(0.0, -0.02),
      Offset(0.07, 0.01),
      Offset(-0.03, -0.07),
    ]) {
      final c = Offset(cx + o.dx * w, 0.89 * h + o.dy * h);
      final lump = Path()
        ..moveTo(c.dx - w * .026, c.dy + h * .03)
        ..lineTo(c.dx - w * .03, c.dy - h * .01)
        ..lineTo(c.dx, c.dy - h * .04)
        ..lineTo(c.dx + w * .03, c.dy - h * .005)
        ..lineTo(c.dx + w * .024, c.dy + h * .03)
        ..close();
      canvas.drawPath(lump, _fl(const Color(0xFFEFEDE6)));
      canvas.drawPath(lump, _ln(h, const Color(0xFFB7B4AB), .8));
    }
    // 气泡
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(cx + (i - 1.5) * w * .02, 0.80 * h - i * h * .035),
        h * .014,
        _fl(const Color(0xCCFFFFFF)),
      );
    }
    canvas.drawPath(flask, line);
    canvas.drawLine(
      Offset(neckL + w * .008, shoulder + h * .05),
      Offset(cx - halfBase + w * .02, base - h * .1),
      _ln(h, const Color(0xCCFFFFFF), 2),
    );

    // 双孔橡皮塞
    final stop = Path()
      ..moveTo(neckL - w * .014, 0.33 * h)
      ..lineTo(neckR + w * .014, 0.33 * h)
      ..lineTo(neckR - w * .004, 0.415 * h)
      ..lineTo(neckL + w * .004, 0.415 * h)
      ..close();
    canvas.drawPath(stop, _fl(const Color(0xFFC98A5E)));

    // 长颈漏斗：漏斗口在上，长管穿过塞子，下端在液面以下
    final fx = cx - 0.018 * w;
    final bowl = Path()
      ..moveTo(fx - w * .05, 0.10 * h)
      ..lineTo(fx + w * .05, 0.10 * h)
      ..lineTo(fx + w * .008, 0.22 * h)
      ..lineTo(fx - w * .008, 0.22 * h)
      ..close();
    canvas.drawPath(bowl, _fl(glass));
    canvas.drawPath(bowl, line);
    final stem = _ln(h, edge, 3.2);
    canvas.drawLine(Offset(fx, 0.22 * h), Offset(fx, 0.88 * h), stem);
    canvas.drawLine(
      Offset(fx, 0.22 * h),
      Offset(fx, 0.88 * h),
      _ln(h, const Color(0xFFEAF6FF), 1.6),
    );

    // 导管：刚伸出塞子 → 向上、向右 → 向下伸到集气瓶底
    final tx = cx + 0.018 * w;
    final jar = Rect.fromLTRB(0.58 * w, 0.44 * h, 0.88 * w, 0.94 * h);
    final jcx = jar.center.dx;
    final jnw = jar.width * .24;
    final jx = jcx - jnw * .55; // 导管从瓶口左边的缝进去
    final pipe = Path()
      ..moveTo(tx, 0.43 * h)
      ..lineTo(tx, 0.28 * h)
      ..lineTo(jx, 0.28 * h)
      ..lineTo(jx, jar.bottom - h * .07);
    canvas.drawPath(pipe, _ln(h, edge, 3.2));
    canvas.drawPath(pipe, _ln(h, const Color(0xFFEAF6FF), 1.6));

    // 集气瓶：口朝上，宽身短颈、磨砂口沿；玻璃片盖住瓶口一部分，导管从留出的缝里进去
    final jarPath = _jarOutline(jar, false);
    canvas.save();
    canvas.clipPath(Path.from(jarPath)..close());
    canvas.drawRect(jar, _fl(const Color(0x33EAF6FF)));
    canvas.restore();
    canvas.drawPath(jarPath, line);
    _jarMouth(canvas, jar, false, h, edge);
    final plate = Rect.fromLTRB(
      jx + w * .02,
      jar.top - h * .035,
      jcx + jnw + w * .05,
      jar.top - h * .005,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(h * .01)),
      _fl(const Color(0x99D6EBFF)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(h * .01)),
      line,
    );
    canvas.drawLine(
      Offset(jar.left + w * .014, jar.top + h * .20),
      Offset(jar.left + w * .014, jar.bottom - h * .1),
      _ln(h, const Color(0xCCFFFFFF), 2),
    );
  }

  @override
  bool shouldRepaint(_ApparatusPainter o) => o.kind != kind;
}
