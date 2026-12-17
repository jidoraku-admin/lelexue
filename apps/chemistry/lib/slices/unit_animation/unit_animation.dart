import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// CX-02：第 2–7 单元新动画的分镜数据结构与通用播放组件（占位，决定 0052）。
/// 分镜台词等内容在 assets/data/animations/ 下的数据文件里（C-IN-21，H-8），代码不写死。
/// 分镜依据 docs/product/chemistry-units2-7-animation-scripts.md；
/// 动画键约定 `u<单元号>_01`，资源键 `chemistry.<animKey>`（0023 第 5 条，经 S-12 封装）。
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

  AnimationKey get key => AnimationKey('chemistry.$animKey');
  int get totalSeconds => scenes.fold(0, (a, s) => a + s.seconds);
}

/// 从动画数据文件（assets/data/animations/uN_01.json）解析一段单元动画脚本。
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
    throw const FormatException('动画脚本字段类型不正确');
  }
  final list = <UnitScene>[];
  for (final s in scenes) {
    if (s is! Map<String, dynamic> ||
        s['state'] is! String ||
        s['seconds'] is! int ||
        s['caption'] is! String) {
      throw const FormatException('动画脚本 scenes 的元素不合法');
    }
    list.add(
      UnitScene(s['state'] as String, s['seconds'] as int, s['caption'] as String),
    );
  }
  return UnitAnimationSpec(
    animKey: animKey,
    title: title,
    scenes: list,
    safetyStates: states.cast<String>().toSet(),
    safetyText: text,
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

/// 占位动画：分镜字幕加进度点，无闪烁；可跳过、可重看、可上一步/下一步。
class UnitAnimation extends StatefulWidget {
  const UnitAnimation({
    super.key,
    required this.spec,
    this.onFinished,
    this.service,
  });
  final UnitAnimationSpec spec;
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
    const ink = Color(0xFF333333);
    return Container(
      color: const Color(0xFFFFF8EE),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(spec.title, style: const TextStyle(color: ink)),
              TextButton(
                key: const Key('unit-anim-skip'),
                onPressed: () {
                  _goto(spec.scenes.length - 1);
                  widget.onFinished?.call();
                },
                child: const Text('跳过'),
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
                        ? const Color(0xFF5BA4D9)
                        : const Color(0xFFE0E0E0),
                  ),
                ),
            ],
          ),
          if (spec.safetyStates.contains(scene.state))
            Container(
              key: const Key('unit-anim-safety'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: const Color(0xFFFFE0B2),
              child: Text(spec.safetyText, style: const TextStyle(color: ink)),
            ),
          const SizedBox(height: 12),
          Text(
            scene.caption,
            key: const Key('unit-anim-caption'),
            style: const TextStyle(color: ink, fontSize: 16),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                key: const Key('unit-anim-prev'),
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                child: const Text('上一步'),
              ),
              TextButton(
                key: const Key('unit-anim-replay'),
                onPressed: () => _goto(0),
                child: const Text('重看'),
              ),
              TextButton(
                key: const Key('unit-anim-next'),
                onPressed: last ? null : () => _goto(_index + 1),
                child: const Text('下一步'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
