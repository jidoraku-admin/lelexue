// MA-49-c：字幕、所属单元、触发知识点改读目录数据；画面绘制仍在代码里。
// MA-32-b：第 2–7 单元概念动画（分镜见 docs/ma-32-a-units2-7-concept-storyboards.md）。
// 11 段，每段 4 镜、约 12 秒、右上角常驻「跳过」；本期占位用 CustomPainter（0050），
// 经 S-12 封装（AnimationService）按资源键播放；不改判题。
// 视觉健康（0043）：无闪烁；标记依次出现间隔 ≥ 0.6s；系统「减少动态效果」时改为 4 张静态图逐镜切换。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

import '../catalog/math_catalog.dart';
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

/// 当前目录的概念动画清单（数据在 <版本>/<册>/concepts.json，MA-49-c）。
List<UnitConcept> get unitConcepts => MathCatalogRegistry.current.concepts;

/// 解析 concepts.json；格式不对时抛 [FormatException]。
List<UnitConcept> parseUnitConcepts(String json) {
  final root = jsonDecode(json);
  final raw = root is Map<String, dynamic> ? root['concepts'] : null;
  if (raw is! List) throw const FormatException('concepts 缺少 concepts 列表');
  final seen = <String>{};
  final out = <UnitConcept>[];
  for (final c in raw) {
    if (c is! Map<String, dynamic>) {
      throw const FormatException('concept 必须是对象');
    }
    final key = c['key'];
    final unitNo = c['unitNo'];
    final kps = c['knowledgePoints'];
    final caps = c['captions'];
    if (key is! String || key.isEmpty || unitNo is! int) {
      throw const FormatException('concept 缺少 key 或 unitNo');
    }
    if (!seen.add(key)) throw FormatException('概念键重复：$key');
    if (kps is! List || kps.isEmpty) {
      throw FormatException('概念 $key 缺少 knowledgePoints');
    }
    if (caps is! List || caps.length != 4) {
      throw FormatException('概念 $key 的字幕必须是 4 镜');
    }
    out.add(
      UnitConcept(
        key: key,
        unitNo: unitNo,
        knowledgePoints: {for (final k in kps) k as String},
        captions: [for (final t in caps) t as String],
      ),
    );
  }
  return List.unmodifiable(out);
}

/// 按清单键取概念动画；不存在返回 null。
UnitConcept? unitConceptByKey(String key) {
  for (final c in unitConcepts) {
    if (c.key == key) return c;
  }
  return null;
}

final RegExp _itemSuffixRe = RegExp(r'^u(\d+)\.(k\d+)$');

/// 题 id（如 math.g3.v1.u02.k002）对应的概念动画；没有则 null。
/// 前缀取目录的 kpPrefix，不写死版本与册。
UnitConcept? unitConceptForItem(String itemId) {
  final prefix = '${MathCatalogRegistry.current.kpPrefix}.';
  if (!itemId.startsWith(prefix)) return null;
  final m = _itemSuffixRe.firstMatch(itemId.substring(prefix.length));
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

// 视觉 v2：动画配色取共通令牌（主色=数学学科色，灯=太阳黄，底=正文深色）。
final Color _teal = LxColors.subjectColor('math');
const Color _lamp = LxColors.sun;
const Color _navy = LxColors.text;
final Color _mid = LxColors.gradientOf('math').last;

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
                          color: LxColors.background,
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
            child: LxButton.secondary(
              key: const Key('unit-concept-skip'),
              label: '跳过',
              expand: false,
              onPressed: _finish,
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
