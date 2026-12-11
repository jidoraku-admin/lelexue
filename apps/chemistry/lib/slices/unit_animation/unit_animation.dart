import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// CX-02：第 2–7 单元新动画的分镜数据与通用播放组件（占位，决定 0052）。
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

/// 第二单元：氧气的助燃性与制取（u2_01，52 秒，安全提示条常驻）。
const UnitAnimationSpec u2OxygenSpec = UnitAnimationSpec(
  animKey: 'u2_01',
  title: '氧气的助燃性与制取',
  safetyStates: {'S0', 'S1', 'S2', 'S3', 'S4', 'S5', 'END'},
  safetyText: '安全提示：滴加试剂要慢，不用火焰做实验示范',
  scenes: [
    UnitScene('S0', 6, '氧博士：收集氧气前，先想想它的密度和溶解性。'),
    UnitScene('S1', 8, '氧气能支持燃烧，所以带火星的木条会复燃。'),
    UnitScene('S2', 8, '过氧化氢遇到二氧化锰，会放出氧气。'),
    UnitScene('S3', 8, '气体把水挤出去，瓶里就收集到氧气了。'),
    UnitScene('S4', 8, '二氧化锰加快了反应，自己的质量没有变，它是催化剂。'),
    UnitScene('S5', 8, '记住三件事：助燃、制氧的办法、催化剂。'),
    UnitScene('END', 6, '氧博士：下次可以换一种装置，再验证一遍。'),
  ],
);

/// 第三单元：分子在不停运动（u3_01，52 秒，S3 安全提示条）。
const UnitAnimationSpec u3MoleculeSpec = UnitAnimationSpec(
  animKey: 'u3_01',
  title: '分子在不停运动',
  safetyStates: {'S3'},
  safetyText: '安全提示：热水小心烫',
  scenes: [
    UnitScene('S0', 6, '我们用放大镜，看看看不见的小粒子。'),
    UnitScene('S1', 8, '花香飘到鼻子里，是因为分子在不停地运动。'),
    UnitScene('S2', 8, '红墨水慢慢散开，说明分子会从一处跑到另一处。'),
    UnitScene('S3', 8, '温度越高，分子运动越快。'),
    UnitScene('S4', 8, '分子之间有间隔，所以混合后体积会变小一点。'),
    UnitScene('S5', 8, '小粒子在动，粒子之间有空隙。'),
    UnitScene('END', 6, '下次闻到香味，想想是谁在运动。'),
  ],
);

/// 第四单元：自来水怎样变干净（u4_01，54 秒，S4 安全提示条）。
const UnitAnimationSpec u4WaterSpec = UnitAnimationSpec(
  animKey: 'u4_01',
  title: '自来水怎样变干净',
  safetyStates: {'S4'},
  safetyText: '安全提示：蒸馏加热时要注意安全，不用火焰示范',
  scenes: [
    UnitScene('S0', 6, '河水怎样变成能喝的水？我们一步步来。'),
    UnitScene('S1', 8, '先静置，大颗粒会沉到底部。'),
    UnitScene('S2', 10, '过滤要一贴二低三靠，滤纸上留下不溶的杂质。'),
    UnitScene('S3', 8, '活性炭能吸附色素和异味。'),
    UnitScene('S4', 8, '蒸馏得到的水最纯，加热时要注意安全。'),
    UnitScene('S5', 8, '沉降、过滤、吸附、蒸馏，净化程度一步比一步高。'),
    UnitScene('END', 6, '现在你可以自己搭一个小净水器了。'),
  ],
);

/// 第五单元：质量守恒与供氧器（u5_01，52 秒，S2 安全提示条）。
const UnitAnimationSpec u5MassSpec = UnitAnimationSpec(
  animKey: 'u5_01',
  title: '质量守恒与供氧器',
  safetyStates: {'S2'},
  safetyText: '安全提示：不直接闻气体，不用火焰做示范',
  scenes: [
    UnitScene('S0', 6, '反应前后，东西的总质量会变吗？我们称一称。'),
    UnitScene('S1', 8, '在密闭容器里反应，天平始终是平的。'),
    UnitScene('S2', 8, '敞口的时候，气体跑掉了，天平才会偏。'),
    UnitScene('S3', 10, '反应时分子拆成原子，原子重新组合，种类和个数都没变。'),
    UnitScene('S4', 6, '所以方程式两边，每种原子数要相等。'),
    UnitScene('S5', 8, '原子的种类、数目、质量不变，总质量就不变。'),
    UnitScene('END', 6, '想想看：简易供氧器里，质量跑去哪了？'),
  ],
);

/// 第六单元：二氧化碳的性质与制取（u6_01，54 秒，安全提示条常驻）。
const UnitAnimationSpec u6CarbonDioxideSpec = UnitAnimationSpec(
  animKey: 'u6_01',
  title: '二氧化碳的性质与制取',
  safetyStates: {'S0', 'S1', 'S2', 'S3', 'S4', 'S5', 'END'},
  safetyText: '安全提示：不直接闻气体，不用火焰做示范',
  scenes: [
    UnitScene('S0', 6, '二氧化碳看不见，我们用实验认识它。'),
    UnitScene('S1', 8, '大理石遇到稀盐酸，会不断放出二氧化碳。'),
    UnitScene('S2', 8, '二氧化碳比空气重，所以用向上排空气法收集。'),
    UnitScene('S3', 8, '石灰水变浑浊，就证明是二氧化碳。'),
    UnitScene('S4', 8, '二氧化碳不支持燃烧，也不自己燃烧，还比空气重。'),
    UnitScene('S5', 10, '性质决定用途：可以灭火，也可以做汽水。'),
    UnitScene('END', 6, '根据气体的性质，你已经能选对装置了。'),
  ],
);

/// 第七单元：燃烧条件与灭火（u7_01，54 秒，安全提示条常驻，无火焰素材）。
const UnitAnimationSpec u7CombustionSpec = UnitAnimationSpec(
  animKey: 'u7_01',
  title: '燃烧条件与灭火',
  safetyStates: {'S0', 'S1', 'S2', 'S3', 'S4', 'S5', 'END'},
  safetyText: '安全提示：遇到火情要远离并报警',
  scenes: [
    UnitScene('S0', 6, '燃烧是怎么发生的？今天只看原理，不动手点火。'),
    UnitScene('S1', 10, '三个条件同时满足，才会燃烧，缺一不可。'),
    UnitScene('S2', 8, '盖上锅盖，隔绝氧气，火就灭了。'),
    UnitScene('S3', 8, '浇水降温，温度低于着火点，燃烧停止。'),
    UnitScene('S4', 8, '把可燃物移走，也能灭火。'),
    UnitScene('S5', 8, '破坏任意一个条件，就能灭火。'),
    UnitScene('END', 6, '遇到火情先远离、再报警，别逞强。'),
  ],
);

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
