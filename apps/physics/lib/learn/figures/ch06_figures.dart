// 第 6 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 6 章配图的人改本文件（避免多人改同一个文件）；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'ch06_balance.dart';
import 'ch06_cylinder.dart';
import 'ch06_density.dart';

final Map<String, Widget Function()> ch06CodeFigures = {
  // 6.1 质量
  'ch06_compare_cotton': () => const Ch06BalanceCompareFigure(withWood: false),
  'ch06_balance_parts': () => const Ch06BalancePartsFigure(),
  'ch06_balance_read': () => const Ch06BalanceReadFigure(),
  'ch06_mass_unit': () => const Ch06MassUnitFigure(),
  'ch06_balance_level': () => const Ch06BalanceLevelFigure(),
  // 6.2 密度
  'ch06_compare_wood': () => const Ch06BalanceCompareFigure(withWood: true),
  'ch06_mv_graph': () => const Ch06MassVolumeGraph(),
  'ch06_cubes_density': () => const Ch06UnitCubesFigure(
    count: 10,
    columns: 5,
    title: '质量 20 g，体积 10 cm³',
    readout: '把 20 g 平均分到 10 个小格，想一想：每 1 cm³ 分到几克？',
  ),
  'ch06_density_table': () => const Ch06DensityTableFigure(),
  // 6.3 测量液体和固体的密度
  'ch06_measure_scene': () => const Ch06MeasureSceneFigure(),
  'ch06_displacement': () => const Ch06DisplacementFigure(),
  'ch06_displacement_ask': () => const Ch06DisplacementFigure(ask: true),
  'ch06_cylinder_sight': () => const Ch06CylinderSightFigure(),
  // 6.4 密度的应用
  'ch06_application_scene': () => const Ch06ApplicationSceneFigure(),
  'ch06_samples': () => const Ch06SamplesFigure(),
  'ch06_blocks_volume': () => const Ch06BlocksFigure(),
  'ch06_cubes_oil': () => const Ch06UnitCubesFigure(
    count: 50,
    columns: 10,
    title: '油的体积 50 cm³',
    readout: '密度 0.8 g/cm³，就是每一小格油的质量是 0.8 g。一共 50 格，想一想怎么算？',
    liquid: true,
  ),
  'ch06_materials': () => const Ch06MaterialsFigure(),
  'ch06_blocks_mass': () => const Ch06BlocksFigure(sameMass: true),
};
