import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// C1-04-m：物质的性质动画的资源键。学科只用键，经 S-12 封装播放（0023 第 5 条）。
AnimationKey get propertyKey => AnimationKey(chemistryAnimationKeyValue('c1.property'));

/// 登记该动画；引擎缺失或加载失败时回退 widget（本期占位，0052）。
AnimationService buildPropertyAnimationService() {
  final s = DefaultAnimationService();
  s.register(
    propertyKey,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 物质的性质动画的分镜（占位，决定 0052）。
/// 时长与字幕依据 docs/product/chemistry-unit1-animation-scripts.md 第 3 节。
class PropertyScene {
  const PropertyScene(this.state, this.seconds, this.caption, this.label);
  final String state;
  final int seconds;
  final String caption;

  /// 占位画面上的文字标注。
  final String label;
}

const List<PropertyScene> propertyScenes = [
  PropertyScene('S0', 6, '物质有很多性质，我们先分成两类。', '看一看、量一量 / 变一变才知道'),
  PropertyScene('S1', 8, '颜色、状态，看一看就知道，不用变成别的物质。', '铁片：银白色；水：液态（物理性质）'),
  PropertyScene('S2', 8, '沸点，量一量就能测定，也不需要化学变化，是物理性质。', '刻度尺上的「沸点」（物理性质）'),
  PropertyScene('S3', 8, '铁会生锈，要经过化学变化才表现出来，是化学性质。', '铁钉 → 铁锈：变成新物质才看出来（化学性质）'),
  PropertyScene('S4', 8, '要发生化学变化才表现出来的，放进右边的盒子。', '要不要发生化学变化？'),
  PropertyScene(
    'S5',
    10,
    '可燃性也是化学性质，要点燃才能知道。点火的实验，要在老师的指导下做。',
    '蜡烛：可燃性（化学性质，不画火焰）',
  ),
  PropertyScene('END', 6, '想想：要不要变一变才知道？', '去分类试试'),
];

/// 占位动画：色块加文字标注，逐个分镜切换。无闪烁，不画火焰，可跳过、可重看。
/// S5 的安全提示条为常驻图层（脚本要求）。
class PropertyAnimation extends StatefulWidget {
  const PropertyAnimation({super.key, this.onFinished, this.service});

  /// 动画服务；默认使用 [buildPropertyAnimationService]。
  final AnimationService? service;

  /// 点「跳过」后回调。
  final VoidCallback? onFinished;

  @override
  State<PropertyAnimation> createState() => _PropertyAnimationState();
}

class _PropertyAnimationState extends State<PropertyAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildPropertyAnimationService()).create(
      propertyKey,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    setState(() => _index = i.clamp(0, propertyScenes.length - 1));
    if (i <= 0) _handle.play(); // 重看
  }

  @override
  Widget build(BuildContext context) {
    final scene = propertyScenes[_index];
    final last = _index == propertyScenes.length - 1;
    return Container(
      color: const Color(0xFFFFF8EE),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              LxButton.secondary(
                key: const Key('property-skip'),
                expand: false,
                onPressed: () {
                  _goto(propertyScenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Container(
            key: const Key('property-stage'),
            width: double.infinity,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFBFDDF2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              scene.label,
              style: const TextStyle(color: Color(0xFF333333), fontSize: 16),
            ),
          ),
          if (scene.state == 'S5')
            Container(
              key: const Key('property-safety'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: const Color(0xFFFFE0B2),
              child: const Text(
                '安全提示：点火的实验，要在老师的指导下做',
                style: TextStyle(color: Color(0xFF333333)),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            scene.caption,
            key: const Key('property-caption'),
            style: const TextStyle(color: Color(0xFF333333), fontSize: 16),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LxButton.secondary(
                key: const Key('property-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: '上一步',
              ),
              LxButton.secondary(
                key: const Key('property-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: '重看',
              ),
              LxButton.secondary(
                key: const Key('property-next'),
                expand: false,
                onPressed: last ? null : () => _goto(_index + 1),
                label: '下一步',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
