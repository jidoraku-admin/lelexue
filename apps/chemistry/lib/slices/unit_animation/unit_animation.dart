import 'package:lelexue_chemistry/content/chemistry_edition.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// CX-02：第 2–7 单元新动画的分镜数据与通用播放组件（占位，决定 0052）。
/// 分镜依据 docs/product/chemistry-units2-7-animation-scripts.md；
/// 动画键约定 `u<单元号>_01`，资源键 `chemistry.<版本>.<册>.<animKey>`（0023 第 5 条，经 S-12 封装）。
class UnitScene {
  const UnitScene(this.state, this.seconds, this.caption);
  final String state;
  final int seconds;
  final String caption;
}

class UnitAnimationSpec {
  const UnitAnimationSpec({
    required this.animKey,
    required this.title,
    required this.scenes,
    required this.safetyStates,
    required this.safetyText,
  });
  final String animKey;
  final String title;
  final List<UnitScene> scenes;

  /// 显示安全提示条的分镜状态（常驻则列出全部）。
  final Set<String> safetyStates;
  final String safetyText;

  AnimationKey get key => AnimationKey(chemistryAnimationKeyValue(animKey));
  int get totalSeconds => scenes.fold(0, (a, s) => a + s.seconds);
}

/// 解析一份动画脚本 JSON（C-IN-21，S-54-a：台词、秒数、安全提示均为数据）。
/// 格式不合法时抛出 FormatException。
UnitAnimationSpec parseUnitAnimationSpec(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('动画脚本根节点必须是对象');
  }
  final animKey = root['animKey'];
  final title = root['title'];
  final states = root['safetyStates'];
  final text = root['safetyText'];
  final scenes = root['scenes'];
  if (animKey is! String ||
      title is! String ||
      states is! List ||
      text is! String ||
      scenes is! List ||
      scenes.isEmpty) {
    throw const FormatException('动画脚本字段不正确');
  }
  return UnitAnimationSpec(
    animKey: animKey,
    title: title,
    safetyStates: {for (final e in states) e as String},
    safetyText: text,
    scenes: [
      for (final e in scenes)
        if (e is Map<String, dynamic> &&
            e['state'] is String &&
            e['seconds'] is int &&
            e['caption'] is String)
          UnitScene(
            e['state'] as String,
            e['seconds'] as int,
            e['caption'] as String,
          )
        else
          throw const FormatException('分镜字段不正确'),
    ],
  );
}

AnimationService buildUnitAnimationService(UnitAnimationSpec spec) {
  final s = DefaultAnimationService();
  s.register(
    spec.key,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 舞台区静态图兜底：试管，液面与气泡随分镜推进变化（动画资源缺失时也有画面）。
class UnitStagePainter extends CustomPainter {
  const UnitStagePainter(this.index, this.count);
  final int index;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final t = count <= 1 ? 1.0 : index / (count - 1);
    final cx = size.width / 2;
    const w = 44.0;
    const top = 6.0;
    final bottom = size.height - 6;
    final h = bottom - top;
    final glass = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF5B6B7A);
    final liquidTop = bottom - h * (0.25 + 0.5 * t);
    canvas.drawRect(
      Rect.fromLTRB(cx - w / 2 + 2, liquidTop, cx + w / 2 - 2, bottom - 2),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF9AD0F5),
          const Color(0xFFF2B36B),
          t,
        )!,
    );
    for (var i = 0; i <= index && i < 5; i++) {
      canvas.drawCircle(
        Offset(cx - 10 + (i % 3) * 10, liquidTop + 14 + i * 4),
        3,
        Paint()..color = const Color(0xCCFFFFFF),
      );
    }
    canvas.drawLine(Offset(cx - w / 2, top), Offset(cx - w / 2, bottom), glass);
    canvas.drawLine(Offset(cx + w / 2, top), Offset(cx + w / 2, bottom), glass);
    canvas.drawLine(
      Offset(cx - w / 2, bottom),
      Offset(cx + w / 2, bottom),
      glass,
    );
  }

  @override
  bool shouldRepaint(UnitStagePainter old) =>
      old.index != index || old.count != count;
}

/// 占位动画：分镜字幕加进度点，无闪烁；可跳过、可重看、可上一步/下一步。
class UnitAnimation extends StatefulWidget {
  const UnitAnimation({
    super.key,
    required this.spec,
    this.onFinished,
    this.service,
    this.embedded = false,
  });
  final UnitAnimationSpec spec;

  /// 嵌在「学」的一屏里时为真：自带按钮改叫「上一幕/下一幕/重播」，不再出现「完成」，
  /// 避免和外层「上一屏/下一屏」叠在一起点错（窄屏实测）。
  final bool embedded;
  final AnimationService? service;
  final VoidCallback? onFinished;

  @override
  State<UnitAnimation> createState() => _UnitAnimationState();
}

class _UnitAnimationState extends State<UnitAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildUnitAnimationService(widget.spec)).create(
      widget.spec.key,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    final n = widget.spec.scenes.length;
    setState(() => _index = i.clamp(0, n - 1));
    if (i <= 0) _handle.play();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final scene = spec.scenes[_index];
    final last = _index == spec.scenes.length - 1;
    const ink = LxColors.text;
    return Container(
      color: LxColors.explainBg,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(spec.title, style: const TextStyle(color: ink)),
              LxButton.secondary(
                key: const Key('unit-anim-skip'),
                expand: false,
                onPressed: () {
                  _goto(spec.scenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < spec.scenes.length; i++)
                Container(
                  key: Key('unit-anim-dot-$i'),
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= _index
                        ? LxColors.subjectColor('chemistry')
                        : LxColors.starOff,
                  ),
                ),
            ],
          ),
          if (spec.safetyStates.contains(scene.state))
            Container(
              key: const Key('unit-anim-safety'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: LxColors.explainBg,
              child: Text(spec.safetyText, style: const TextStyle(color: ink)),
            ),
          const SizedBox(height: 8),
          SizedBox(
            key: const Key('unit-anim-stage'),
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              painter: UnitStagePainter(_index, spec.scenes.length),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            scene.caption,
            key: const Key('unit-anim-caption'),
            style: const TextStyle(color: ink, fontSize: 16),
          ),
          // C-IN-81 重开：窄屏四个按钮一行放不下，「完成」超出右边，改成可换行。
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              LxButton.secondary(
                key: const Key('unit-anim-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: widget.embedded ? '上一幕' : '上一步',
              ),
              LxButton.secondary(
                key: const Key('unit-anim-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: widget.embedded ? '重播' : '重看',
              ),
              LxButton.secondary(
                key: const Key('unit-anim-next'),
                expand: false,
                onPressed: last ? null : () => _goto(_index + 1),
                label: widget.embedded ? '下一幕' : '下一步',
              ),
              if (last && !widget.embedded)
                LxButton.primary(
                  key: const Key('unit-anim-done'),
                  expand: false,
                  onPressed: () => widget.onFinished?.call(),
                  label: '完成',
                ),
            ],
          ),
        ],
      ),
    );
  }
}
