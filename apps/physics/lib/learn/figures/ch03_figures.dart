// 第 3 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 3 章配图的人改本文件（避免多人改同一个文件）；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'ch03_boiling.dart';
import 'ch03_kitchen.dart';
import 'ch03_melting.dart';
import 'ch03_sublimation.dart';
import 'ch03_thermometer.dart';

final Map<String, Widget Function()> ch03CodeFigures = {
  // 3.1 温度
  'ch03_hand_feel': () => const Ch03HandFeelFigure(),
  'ch03_thermo_read': () => const Ch03ThermoReadFigure(),
  'ch03_thermo_scale': () => const Ch03ThermoScaleFigure(),
  'ch03_thermo_use': () => const Ch03ThermoUseFigure(),
  'ch03_bottle_thermo': () => const Ch03BottleThermoFigure(),
  // 3.2 熔化和凝固
  'ch03_ice_wax': () => const Ch03IceWaxFigure(),
  'ch03_melt_setup': () => const Ch03MeltSetupFigure(),
  'ch03_melt_setup_ice': () => const Ch03MeltSetupFigure(content: '冰和水'),
  'ch03_melt_curves': () => const Ch03MeltCurvesFigure(),
  'ch03_melting_points': () => const Ch03MeltingPointsFigure(),
  // 3.3 汽化和液化
  'ch03_boil_bubbles': () => const Ch03BoilBubblesFigure(),
  'ch03_boil_hold': () => const Ch03BoilHoldFigure(),
  'ch03_evap_boil': () => const Ch03EvapBoilFigure(),
  'ch03_boil_off': () => const Ch03BoilOffFigure(),
  // 3.4 升华和凝华
  'ch03_frost_camphor': () => const Ch03FrostCamphorFigure(),
  'ch03_iodine': () => const Ch03IodineFigure(),
  'ch03_six_changes': () => const Ch03SixChangesFigure(),
  'ch03_frost_window': () => const Ch03FrostWindowFigure(),
  // 3.5 厨房里的物态变化
  'ch03_kitchen': () => const Ch03KitchenFigure(),
  'ch03_kitchen_ask': () => const Ch03KitchenFigure(ask: true),
  'ch03_six_changes_kitchen': () =>
      const Ch03SixChangesFigure(initial: 3, kitchen: true),
  'ch03_pot_lid': () => const Ch03PotLidFigure(),
};
