import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// C1-08-j：加热试管安全动画的资源键。学科只用键，经 S-12 封装播放（0023 第 5 条）。
AnimationKey get heatTubeKey =>
    AnimationKey(chemistryAnimationKeyValue('c1.heat_tube'));

/// 登记该动画；引擎缺失或加载失败时回退 widget（本期占位，0052）。
AnimationService buildHeatTubeAnimationService() {
  final s = DefaultAnimationService();
  s.register(
    heatTubeKey,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 加热试管安全动画的分镜（占位，决定 0052）。
/// 时长与字幕依据 docs/product/chemistry-unit1-animation-scripts.md 第 5 节。
class HeatTubeScene {
  const HeatTubeScene(this.state, this.seconds, this.caption, this.visual);
  final String state;
  final int seconds;
  final String caption;
  final String visual;
}

const List<HeatTubeScene> heatTubeScenes = [
  HeatTubeScene('S0', 6, '给试管加热，先记住四件事。', '试管、试管夹、酒精灯（剪影）'),
  HeatTubeScene(
    'S1',
    8,
    '液体不超过试管容积的三分之一，太多加热时容易溅出来。',
    '试管三等分刻度；液面停在第一格，标记「1/3」',
  ),
  HeatTubeScene('S2', 8, '试管夹从底部向上套，夹在离管口约三分之一的地方。', '试管夹由下向上套，夹在离管口约 1/3 处'),
  HeatTubeScene(
    'S3',
    8,
    '试管口斜向上，不要对着自己，也不要对着别人。',
    '试管约 45 度，管口朝向空白处；小人剪影旁虚线「禁止」',
  ),
  HeatTubeScene(
    'S4',
    8,
    '先让试管来回移动、均匀受热，再对准液体部分加热。',
    '热源（文字「外焰」）；示意线：先预热，再对准液体',
  ),
  HeatTubeScene(
    'S5',
    10,
    '记住四件事：少装液体、夹稳试管、管口朝安全方向、先预热。加热完毕，先等它冷却。',
    '1 三分之一 / 2 夹中上部 / 3 口朝上方 / 4 先预热；试管放回试管架：等它冷却',
  ),
  HeatTubeScene('END', 6, '加热前先想想，液体够三分之一了吗？', '去练习试试'),
];

/// 占位动画：文字与色块示意，无火焰、无烟雾、无溅出、无闪烁；安全提示条常驻。
class HeatTubeAnimation extends StatefulWidget {
  const HeatTubeAnimation({
    super.key,
    this.onFinished,
    this.service,
    this.embedded = false,
  });

  /// 嵌在「学」的一屏里时为真：按钮改叫「上一幕/下一幕/重播」，与外层「上一屏/下一屏」区分。
  final bool embedded;

  /// 动画服务；默认使用 [buildHeatTubeAnimationService]。
  final AnimationService? service;

  /// 点「跳过」后回调。
  final VoidCallback? onFinished;

  @override
  State<HeatTubeAnimation> createState() => _HeatTubeAnimationState();
}

class _HeatTubeAnimationState extends State<HeatTubeAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildHeatTubeAnimationService()).create(
      heatTubeKey,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    setState(() => _index = i.clamp(0, heatTubeScenes.length - 1));
    if (i <= 0) _handle.play(); // 重看
  }

  @override
  Widget build(BuildContext context) {
    final scene = heatTubeScenes[_index];
    final last = _index == heatTubeScenes.length - 1;
    return Container(
      color: LxColors.explainBg,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              LxButton.secondary(
                key: const Key('heat-tube-skip'),
                expand: false,
                onPressed: () {
                  _goto(heatTubeScenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Container(
            key: const Key('heat-tube-visual'),
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            alignment: Alignment.center,
            color: LxColors.subjectColor('chemistry'),
            child: Text(
              scene.visual,
              style: const TextStyle(color: LxColors.text),
            ),
          ),
          Container(
            key: const Key('heat-tube-safety'),
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(6),
            color: LxColors.explainBg,
            child: const Text(
              '安全提示：仅作示意，请在老师指导下实验；不要无人看护加热',
              style: TextStyle(color: LxColors.text),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            scene.caption,
            key: const Key('heat-tube-caption'),
            style: const TextStyle(color: LxColors.text, fontSize: 16),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              LxButton.secondary(
                key: const Key('heat-tube-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: widget.embedded ? '上一幕' : '上一步',
              ),
              LxButton.secondary(
                key: const Key('heat-tube-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: widget.embedded ? '重播' : '重看',
              ),
              LxButton.secondary(
                key: const Key('heat-tube-next'),
                expand: false,
                onPressed: last ? null : () => _goto(_index + 1),
                label: widget.embedded ? '下一幕' : '下一步',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
