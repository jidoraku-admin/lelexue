// 两个最常用的「原子重新组合」演示数据（课本 P121，书页 114：氢气与氧气点燃生成水；
// 电解水 P99，书页 92：水分解成氢气和氧气）。
import 'dart:ui' show Offset;

import '../micro_models.dart';
import 'rearrange_model.dart';

/// 水分子里氢原子相对氧原子的偏移（pm，球相切，夹角 104.5°），摆在中心的上方向下方。
MolSpec _h2() => MolSpec.diatomic('H', 'H');
MolSpec _o2() => MolSpec.diatomic('O', 'O');
MolSpec _h2o() => MolSpec.water();

/// 2H₂ + O₂ → 2H₂O：氢分子、氧分子 → 分成原子 → 重新组合成水分子。
RearrangeSpec h2BurnSpec() => RearrangeSpec(
  title: '氢气在氧气中燃烧',
  equation: '2H₂ + O₂ ＝ 2H₂O',
  condition: '点燃',
  stageLabels: const ['反应前', '分成原子', '重新组合'],
  stageNotes: const [
    '反应前：2 个氢分子（4 个氢原子）、1 个氧分子（2 个氧原子）。',
    '点燃后，分子分成了原子：4 个氢原子、2 个氧原子，一个也没少。',
    '原子重新组合成 2 个水分子：还是 4 个氢原子、2 个氧原子，原子种类和个数都没变。',
  ],
  stages: [
    [
      MolPlacement(_h2(), const Offset(-430, 0)),
      MolPlacement(_o2(), const Offset(0, 0)),
      MolPlacement(_h2(), const Offset(430, 0)),
    ],
    [
      MolPlacement(MolSpec.atom('H'), const Offset(-520, -120)),
      MolPlacement(MolSpec.atom('H'), const Offset(-340, 120)),
      MolPlacement(MolSpec.atom('O'), const Offset(-90, -40)),
      MolPlacement(MolSpec.atom('O'), const Offset(90, 40)),
      MolPlacement(MolSpec.atom('H'), const Offset(340, -120)),
      MolPlacement(MolSpec.atom('H'), const Offset(520, 120)),
    ],
    [
      MolPlacement(_h2o(), const Offset(-230, -30)),
      MolPlacement(_h2o(), const Offset(230, -30)),
    ],
  ],
);

/// 2H₂O → 2H₂ + O₂：水分子 → 分成原子 → 重新组合成氢分子和氧分子。
RearrangeSpec waterSplitSpec() => RearrangeSpec(
  title: '水通电分解',
  equation: '2H₂O ＝ 2H₂ + O₂',
  condition: '通电',
  stageLabels: const ['反应前', '分成原子', '重新组合'],
  stageNotes: const [
    '反应前：2 个水分子，共 4 个氢原子、2 个氧原子。',
    '通电后，水分子分成了原子：4 个氢原子、2 个氧原子，一个也没少。',
    '原子重新组合成 2 个氢分子和 1 个氧分子：原子的种类和个数都没变，分子变了，是化学变化。',
  ],
  stages: [
    [
      MolPlacement(_h2o(), const Offset(-230, -30)),
      MolPlacement(_h2o(), const Offset(230, -30)),
    ],
    [
      MolPlacement(MolSpec.atom('H'), const Offset(-340, 120)),
      MolPlacement(MolSpec.atom('H'), const Offset(-520, -120)),
      MolPlacement(MolSpec.atom('O'), const Offset(-90, -40)),
      MolPlacement(MolSpec.atom('O'), const Offset(90, 40)),
      MolPlacement(MolSpec.atom('H'), const Offset(340, -120)),
      MolPlacement(MolSpec.atom('H'), const Offset(520, 120)),
    ],
    [
      MolPlacement(_h2(), const Offset(-430, 0)),
      MolPlacement(_o2(), const Offset(0, 0)),
      MolPlacement(_h2(), const Offset(430, 0)),
    ],
  ],
);
