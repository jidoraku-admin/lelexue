// 第一到三单元「学」页每屏配图（「改好化学第一到三单元的游戏」线程负责）。
// 键：课id#屏号（从 1 数）。

import 'figure_kit.dart';
import 'u01/fig_u01_l2_s5.dart';
import 'u01/fig_u01_l2_dispense.dart';
import 'u01/fig_u01_l2_s6.dart';
import 'u01/fig_u01_l2_s7.dart';
import 'u02/fig_u02_l1_air.dart';
import 'u02/fig_u02_l1_phosphorus.dart';
import 'u02/fig_u02_l2_burn.dart';
import 'u02/fig_u02_l3_kmno4.dart';
import 'u03/fig_u03_l1_react.dart';
import 'u03/fig_u03_l1_s3.dart';
import 'u03/fig_u03_l1_s4.dart';
import 'u03/fig_u03_l1_s6.dart';
import 'u03/fig_u03_l2_atoms.dart';
import 'u03/fig_u03_l3_crust.dart';
import 'u03/fig_u03_l3_periodic.dart';
import 'u03/fig_u03_l3_symbols.dart';

final Map<String, ScreenFigureBuilder> kFiguresU1to3 = {
  'u01.l2#5': (c) => const CylinderReadingFigure(),
  'u01.l2#6': (c) => const AlcoholLampFigure(),
  'u01.l2#14': (c) => const SolidDispenseFigure(),
  'u01.l2#15': (c) => const LiquidPourFigure(),
  'u01.l2#16': (c) => const DropperFigure(),
  'u01.l2#7': (c) => const TightnessFigure(),
  'u02.l1#2': (c) => const AirCompositionFigure(),
  'u02.l1#3': (c) => const PhosphorusAirFigure(),
  'u02.l2#3': (c) => const BurnCompareFigure(initial: BurnSubstance.charcoal),
  'u02.l2#4': (c) => const BurnCompareFigure(initial: BurnSubstance.iron),
  'u02.l2#5': (c) => const BurnCompareFigure(),
  'u02.l3#3': (c) => const Kmno4Figure(),
  'u03.l1#3': (c) => const HeatMotionFigure(),
  'u03.l1#4': (c) => const DiffusionFigure(),
  'u03.l1#5': (c) => const StageDiagramFigure(lessonId: 'u03.l1'),
  'u03.l1#6': (c) => const MolVsAtomFigure(),
  'u03.l1#7': (c) => const StageDiagramFigure(lessonId: 'u03.l1'),
  'u03.l2#2': (c) => const StageDiagramFigure(lessonId: 'u03.l2'),
  'u03.l2#3': (c) => const AtomFigure(AtomFigureMode.balance),
  'u03.l2#4': (c) => const AtomFigure(AtomFigureMode.diagram),
  'u03.l3#6': (c) => const CrustRankFigure(),
  'u03.l3#5': (c) => const PeriodicTableFigure(),
  'u03.l3#4': (c) => const ElementSymbolFigure(),
  'u03.l2#5': (c) => const AtomFigure(AtomFigureMode.ion),
};
