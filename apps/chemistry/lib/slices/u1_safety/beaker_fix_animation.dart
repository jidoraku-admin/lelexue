import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// C1-08-g：烧杯固定与垫陶土网动画的资源键。学科只用键，经 S-12 封装播放（0023 第 5 条）。
AnimationKey get beakerFixKey =>
    AnimationKey(chemistryAnimationKeyValue('c1.beaker_fix'));

/// 登记该动画；引擎缺失或加载失败时回退 widget（本期占位，0052）。
AnimationService buildBeakerFixAnimationService() {
  final s = DefaultAnimationService();
  s.register(
    beakerFixKey,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 烧杯固定与垫陶土网动画的分镜（占位，决定 0052）。
/// 时长与字幕依据 docs/product/chemistry-unit1-animation-scripts.md 第 4 节。
class BeakerFixScene {
  const BeakerFixScene(this.state, this.seconds, this.caption, this.visual);
  final String state;
  final int seconds;
  final String caption;
  final String visual;
}

const List<BeakerFixScene> beakerFixScenes = [
  BeakerFixScene('S0', 6, '烧杯要加热，先把准备做好。', '铁架台、铁圈、陶土网、烧杯（剪影）'),
  BeakerFixScene('S1', 8, '烧杯底大，直接加热会受热不均，容易破裂。', '烧杯直接放在热源上：受热不均（静态裂纹示意）'),
  BeakerFixScene('S2', 8, '先把铁圈固定在合适的高度，要让酒精灯外焰能够到。', '铁圈固定在铁架台上'),
  BeakerFixScene('S3', 8, '铁圈上先放陶土网，再放烧杯，受热就均匀了。', '陶土网在铁圈上，烧杯在网中央：均匀受热'),
  BeakerFixScene('S4', 8, '液体不要装太满，不超过容积的一半。手不要靠近热源，加热完等它冷却再动。', '外焰；液体不超过一半'),
  BeakerFixScene('S5', 8, '记住顺序：固定、垫网、再放烧杯。', '1 固定铁圈 → 2 垫陶土网 → 3 再放烧杯'),
  BeakerFixScene('END', 6, '加热前先想想，垫网了吗？', '去练习试试'),
];

/// 占位动画：文字与色块示意，无火焰、无碎裂、无闪烁；安全提示条常驻。
class BeakerFixAnimation extends StatefulWidget {
  const BeakerFixAnimation({super.key, this.onFinished, this.service});

  /// 动画服务；默认使用 [buildBeakerFixAnimationService]。
  final AnimationService? service;

  /// 点「跳过」后回调。
  final VoidCallback? onFinished;

  @override
  State<BeakerFixAnimation> createState() => _BeakerFixAnimationState();
}

class _BeakerFixAnimationState extends State<BeakerFixAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildBeakerFixAnimationService()).create(
      beakerFixKey,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    setState(() => _index = i.clamp(0, beakerFixScenes.length - 1));
    if (i <= 0) _handle.play(); // 重看
  }

  @override
  Widget build(BuildContext context) {
    final scene = beakerFixScenes[_index];
    final last = _index == beakerFixScenes.length - 1;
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
                key: const Key('beaker-fix-skip'),
                expand: false,
                onPressed: () {
                  _goto(beakerFixScenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Container(
            key: const Key('beaker-fix-visual'),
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
            key: const Key('beaker-fix-safety'),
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
            key: const Key('beaker-fix-caption'),
            style: const TextStyle(color: LxColors.text, fontSize: 16),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              LxButton.secondary(
                key: const Key('beaker-fix-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: '上一步',
              ),
              LxButton.secondary(
                key: const Key('beaker-fix-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: '重看',
              ),
              LxButton.secondary(
                key: const Key('beaker-fix-next'),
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
