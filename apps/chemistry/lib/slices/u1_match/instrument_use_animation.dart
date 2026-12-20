import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// C1-03-h：仪器用途动画的资源键。学科只用键，经 S-12 封装播放（0023 第 5 条）。
AnimationKey get instrumentUseKey =>
    AnimationKey(chemistryAnimationKeyValue('c1.instrument_use'));

/// 化学动画服务：登记仪器用途动画；引擎缺失或加载失败时回退 widget（本期占位，0052）。
AnimationService buildChemistryAnimationService() {
  final s = DefaultAnimationService();
  s.register(
    instrumentUseKey,
    AnimationKind.oneShot,
    preferred: AnimationEngine.lottie,
  );
  return s;
}

/// 仪器用途动画的分镜（占位，决定 0052）。
/// 时长与字幕依据 docs/product/chemistry-unit1-animation-scripts.md 第 1 节。
class InstrumentUseScene {
  const InstrumentUseScene(this.state, this.seconds, this.caption);
  final String state;
  final int seconds;
  final String caption;
}

const List<InstrumentUseScene> instrumentUseScenes = [
  InstrumentUseScene('S0', 6, '实验台上有六位帮手，我们来认识它们。'),
  InstrumentUseScene('S1', 7, '试管：少量试剂的反应容器，常温或加热都能用。'),
  InstrumentUseScene('S2', 7, '量筒：量取一定体积的液体，读数时视线与凹液面最低处相平。'),
  InstrumentUseScene('S3', 7, '集气瓶：收集和暂存少量气体，瓶口可用玻璃片盖住。'),
  InstrumentUseScene('S4', 7, '酒精灯：用来加热，用外焰加热。不能用一只灯去引燃另一只。'),
  InstrumentUseScene('S5', 7, '胶头滴管：吸取和滴加少量液体，滴加时不要伸进容器里。'),
  InstrumentUseScene('S6', 7, '烧杯：盛较多的液体，用来反应或配制溶液；加热时要垫石棉网。'),
  InstrumentUseScene('END', 6, '记住它们的用途，配对时就不会选错啦。'),
];

const List<String> _names = ['试管', '量筒', '集气瓶', '酒精灯', '胶头滴管', '烧杯'];

/// 占位动画：矩形加文字标注，按分镜逐个「点亮」仪器。无闪烁，可跳过、可重看。
class InstrumentUseAnimation extends StatefulWidget {
  const InstrumentUseAnimation({super.key, this.onFinished, this.service});

  /// 动画服务；默认使用 [buildChemistryAnimationService]。
  final AnimationService? service;

  /// 点「跳过」后回调。
  final VoidCallback? onFinished;

  @override
  State<InstrumentUseAnimation> createState() => _InstrumentUseAnimationState();
}

class _InstrumentUseAnimationState extends State<InstrumentUseAnimation> {
  int _index = 0;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _handle = (widget.service ?? buildChemistryAnimationService()).create(
      instrumentUseKey,
    );
    _handle.play();
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _goto(int i) {
    setState(() => _index = i.clamp(0, instrumentUseScenes.length - 1));
    if (i <= 0) _handle.play(); // 重看
  }

  @override
  Widget build(BuildContext context) {
    final scene = instrumentUseScenes[_index];
    final last = _index == instrumentUseScenes.length - 1;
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
                key: const Key('instrument-use-skip'),
                expand: false,
                onPressed: () {
                  _goto(instrumentUseScenes.length - 1);
                  widget.onFinished?.call();
                },
                label: '跳过',
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < _names.length; i++)
                Container(
                  key: Key('instrument-$i'),
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (last || i < _index)
                        ? const Color(0xFF5BA4D9)
                        : const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _names[i],
                    style: const TextStyle(color: Color(0xFF333333)),
                  ),
                ),
            ],
          ),
          if (scene.state == 'S4')
            Container(
              key: const Key('instrument-use-safety'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: const Color(0xFFFFE0B2),
              child: const Text(
                '安全提示：用外焰加热，不用一只灯引燃另一只',
                style: TextStyle(color: Color(0xFF333333)),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            scene.caption,
            key: const Key('instrument-use-caption'),
            style: const TextStyle(color: Color(0xFF333333), fontSize: 16),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LxButton.secondary(
                key: const Key('instrument-use-prev'),
                expand: false,
                onPressed: _index > 0 ? () => _goto(_index - 1) : null,
                label: '上一步',
              ),
              LxButton.secondary(
                key: const Key('instrument-use-replay'),
                expand: false,
                onPressed: () => _goto(0),
                label: '重看',
              ),
              LxButton.secondary(
                key: const Key('instrument-use-next'),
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
