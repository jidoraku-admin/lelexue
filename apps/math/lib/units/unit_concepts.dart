// MA-32-b：第 2–7 单元概念动画（分镜见 docs/ma-32-a-units2-7-concept-storyboards.md）。
// 11 段，每段 4 镜、约 12 秒、右上角常驻「跳过」；本期占位用 CustomPainter（0050），
// 经 S-12 封装（AnimationService）按资源键播放；不改判题。
// 视觉健康（0043）：无闪烁；标记依次出现间隔 ≥ 0.6s；系统「减少动态效果」时改为 4 张静态图逐镜切换。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

import '../unlock/island1_intro.dart';

/// 一段概念动画：键、所属单元、触发知识点（题 id 末段）与 4 镜字幕。
class UnitConcept {
  const UnitConcept({
    required this.key,
    required this.unitNo,
    required this.knowledgePoints,
    required this.captions,
  });

  /// 清单键，如 u02_order_a；同一单元两段以 _a、_b 结尾。
  final String key;
  final int unitNo;

  /// 答到这些知识点的题之前播放（如 k002）。
  final Set<String> knowledgePoints;
  final List<String> captions;

  /// S-12 资源键。
  AnimationKey get animationKey => AnimationKey('math.concept.$key');
}

const Duration unitConceptDuration = Duration(seconds: 12);

const List<UnitConcept> unitConcepts = [
  UnitConcept(
    key: 'u02_order_a',
    unitNo: 2,
    knowledgePoints: {'k002'},
    captions: ['这道算式有两种运算', '乘除跑得快，先算它', '先把它算出来', '再算加减'],
  ),
  UnitConcept(
    key: 'u02_paren_b',
    unitNo: 2,
    knowledgePoints: {'k003', 'k004'},
    captions: ['括号来了', '先算括号里面的', '顺序不同，结果可能不同', '先看括号，再动手'],
  ),
  UnitConcept(
    key: 'u03_unit10_a',
    unitNo: 3,
    knowledgePoints: {'k001', 'k002'},
    captions: ['这是 1 厘米', '把它平均分成 10 份', '10 厘米是 1 分米', '每上一级，大 10 倍'],
  ),
  UnitConcept(
    key: 'u03_kg_b',
    unitNo: 3,
    knowledgePoints: {'k008'},
    captions: ['这袋大米重 1 千克', '用克来称', '正好平衡', '1 千克 = 1000 克'],
  ),
  UnitConcept(
    key: 'u04_split_a',
    unitNo: 4,
    knowledgePoints: {'k002'},
    captions: ['几排，每排一样多', '先拆开', '分别乘', '再合起来'],
  ),
  UnitConcept(
    key: 'u04_carry_b',
    unitNo: 4,
    knowledgePoints: {'k004'},
    captions: ['从个位乘起', '满十了', '向前一位进 1', '别忘了加上它'],
  ),
  UnitConcept(
    key: 'u05_line_a',
    unitNo: 5,
    knowledgePoints: {'k001'},
    captions: ['两头都有端点：线段', '一头有端点：射线', '没有端点：直线', '只有线段能量长度'],
  ),
  UnitConcept(
    key: 'u05_angle_b',
    unitNo: 5,
    knowledgePoints: {'k006', 'k007'},
    captions: ['两条边，一个顶点', '用直角比一比', '小一些是锐角，大一些是钝角', '先和直角比'],
  ),
  UnitConcept(
    key: 'u06_unit_fraction_a',
    unitNo: 6,
    knowledgePoints: {'k001'},
    captions: ['这是一个整体', '平均分成 4 份', '取其中 1 份', '这是四分之一'],
  ),
  UnitConcept(
    key: 'u06_same_denominator_b',
    unitNo: 6,
    knowledgePoints: {'k006'},
    captions: ['先涂了 2 份', '又涂了 1 份', '一共 3 份', '每份大小没变，只数份数'],
  ),
  UnitConcept(
    key: 'u07_pairing_a',
    unitNo: 7,
    knowledgePoints: {'k011'},
    captions: ['2 件上衣，3 条裤子', '一件上衣配 3 种', '另一件也配 3 种', '每一步的选择数相乘'],
  ),
];

/// 按清单键取概念动画；不存在返回 null。
UnitConcept? unitConceptByKey(String key) {
  for (final c in unitConcepts) {
    if (c.key == key) return c;
  }
  return null;
}

final RegExp _itemIdRe = RegExp(r'\.u(\d+)\.(k\d+)$');

/// 题 id（如 math.g3.v1.u02.k002）对应的概念动画；没有则 null。
UnitConcept? unitConceptForItem(String itemId) {
  final m = _itemIdRe.firstMatch(itemId);
  if (m == null) return null;
  final unitNo = int.parse(m.group(1)!);
  for (final c in unitConcepts) {
    if (c.unitNo == unitNo && c.knowledgePoints.contains(m.group(2))) return c;
  }
  return null;
}

/// 把 11 段动画注册进 S-12 服务（由 buildMathAnimationService 调用）。
void registerUnitConcepts(DefaultAnimationService s) {
  for (final c in unitConcepts) {
    s.register(c.animationKey, AnimationKind.oneShot);
  }
}

const Color _teal = Color(0xFF46BEBE);
const Color _lamp = Color(0xFFFFD23C);
const Color _navy = Color(0xFF233246);
const Color _mid = Color(0xFF3C7882);

/// 概念动画播放器：播完或点「跳过」后回调 [onDone]，仅一次。
class UnitConceptAnimation extends StatefulWidget {
  const UnitConceptAnimation({
    super.key,
    required this.concept,
    required this.onDone,
    this.service,
    this.duration = unitConceptDuration,
  });

  final UnitConcept concept;
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration duration;

  @override
  State<UnitConceptAnimation> createState() => _UnitConceptAnimationState();
}

class _UnitConceptAnimationState extends State<UnitConceptAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _handle = (widget.service ?? buildMathAnimationService()).create(
      widget.concept.animationKey,
    );
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _handle.play();
    _c.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _c.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      key: const Key('unit-concept-animation'),
      color: _navy,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final shot = (_c.value * 4).floor().clamp(0, 3);
                final t = reduce ? (shot + 0.5) / 4 : _c.value;
                return CustomPaint(
                  key: const Key('unit-concept-canvas'),
                  painter: UnitConceptPainter(t),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      key: const Key('unit-concept-caption'),
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      color: _navy,
                      child: Text(
                        widget.concept.captions[shot],
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 24,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: TextButton(
              key: const Key('unit-concept-skip'),
              onPressed: _finish,
              child: const Text(
                '跳过',
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 占位绘制：4 镜通用——方块依次淡入（间隔 ≥ 0.6s）、第 2 镜高亮、第 3 镜靠拢、第 4 镜视视指向。
/// [t] 为 0..1 的总进度。无闪烁：最快变化为每 0.6s 一块淡入。
class UnitConceptPainter extends CustomPainter {
  UnitConceptPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final shot = (t * 4).floor().clamp(0, 3);
    final k = (t * 4) % 1.0;
    final c = Offset(size.width / 2, size.height * 0.42);
    final s = size.shortestSide * 0.12;
    Paint fill(Color color, [double a = 1]) =>
        Paint()..color = color.withValues(alpha: a.clamp(0.0, 1.0));
    final gap = shot < 2 ? s * 1.5 : s * 1.5 * (shot == 2 ? 1 - 0.3 * k : 0.7);
    for (var i = 0; i < 5; i++) {
      final a = shot == 0 ? ((k - 0.2 * i) * 5).clamp(0.0, 1.0) : 1.0;
      final hot = shot == 1 && i < 2;
      canvas.drawRect(
        Rect.fromCenter(
          center: c + Offset((i - 2) * gap, 0),
          width: s,
          height: s,
        ),
        fill(hot ? _lamp : (i < 2 ? _teal : _mid), a),
      );
    }
    if (shot == 3) {
      canvas.drawCircle(
        c + Offset(0, s * 1.8 + 4 * (k - 0.5)),
        10,
        fill(_lamp),
      );
    }
  }

  @override
  bool shouldRepaint(UnitConceptPainter old) => old.t != t;
}
