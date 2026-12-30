import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// C1-04-j：物理变化与化学变化动画的资源键。学科只用键，经 S-12 封装播放（0023 第 5 条）。
AnimationKey get changeKey =>
    AnimationKey(chemistryAnimationKeyValue('c1.change'));

/// 登记该动画；引擎缺失或加载失败时回退 widget（本期占位，0052）。
AnimationService buildChangeAnimationService() {
  final s = DefaultAnimationService();
  s.register(
    changeKey,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 物理变化与化学变化动画的分镜（占位，决定 0052）。
/// 时长与字幕依据 docs/product/chemistry-unit1-animation-scripts.md 第 2 节。
class ChangeScene {
  const ChangeScene(this.state, this.seconds, this.caption, this.label);
  final String state;
  final int seconds;
  final String caption;

  /// 占位画面上的文字标注。
  final String label;
}

const List<ChangeScene> changeScenes = [
  ChangeScene('S0', 6, '变化分两类，关键看有没有新物质出现。', '还是原来的物质 / 变成新物质'),
  ChangeScene('S1', 8, '水结成冰，还是水，只是状态变了，这是物理变化。', '水 → 冰（物理变化）'),
  ChangeScene('S2', 8, '纸撕成碎片，还是纸，没有新物质，是物理变化。', '纸 → 纸片（物理变化）'),
  ChangeScene('S3', 8, '铁钉生锈，出现了红褐色的铁锈，这是新物质，是化学变化。', '铁钉 → 铁锈：新物质（化学变化）'),
  ChangeScene(
    'S4',
    8,
    '蜡烛燃烧后生成了新的物质，是化学变化。观察时不要靠近火源。',
    '点燃后：瓶壁水雾、石灰水变浑浊（化学变化）',
  ),
  ChangeScene('S5', 8, '判断的办法只有一个：看有没有生成新物质。', '有新物质吗？'),
  ChangeScene('END', 6, '下次遇到变化，先问问：有新物质吗？', '去判断试试'),
];

/// 占位动画：色块加文字标注，逐个分镜切换。无闪烁，可跳过、可重看。
/// S4 的安全提示条为常驻图层（脚本要求）。
class ChangeAnimation extends StatefulWidget {
  const ChangeAnimation({super.key, this.onFinished, this.service});

  /// 动画服务；默认使用 [buildChangeAnimationService]。
  final AnimationService? service;

  /// 点「跳过」后回调。
  final VoidCallback? onFinished;

  @override
  State<ChangeAnimation> createState() => _ChangeAnimationState();
}

class _ChangeAnimationState extends State<ChangeAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildChangeAnimationService()).create(
      changeKey,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    setState(() => _index = i.clamp(0, changeScenes.length - 1));
    if (i <= 0) _handle.play(); // 重看
  }

  @override
  Widget build(BuildContext context) {
    final scene = changeScenes[_index];
    final last = _index == changeScenes.length - 1;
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
                key: const Key('change-skip'),
                expand: false,
                onPressed: () {
                  _goto(changeScenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Container(
            key: const Key('change-stage'),
            width: double.infinity,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LxColors.subjectTint('chemistry'),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              scene.label,
              style: const TextStyle(color: LxColors.text, fontSize: 16),
            ),
          ),
          if (scene.state == 'S4')
            Container(
              key: const Key('change-safety'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: LxColors.explainBg,
              child: const Text(
                '安全提示：观察时不要靠近火源',
                style: TextStyle(color: LxColors.text),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            scene.caption,
            key: const Key('change-caption'),
            style: const TextStyle(color: LxColors.text, fontSize: 16),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              LxButton.secondary(
                key: const Key('change-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: '上一步',
              ),
              LxButton.secondary(
                key: const Key('change-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: '重看',
              ),
              LxButton.secondary(
                key: const Key('change-next'),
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
