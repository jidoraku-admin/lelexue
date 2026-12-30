// 实验活动3：先查气密性，先固后液，长颈漏斗下端伸入液面以下（课本 P155，书页 148）
import 'package:material_ui/material_ui.dart';

import 'gas_prep_figure.dart';

Widget figU06A3S2(BuildContext context) => const GasPrepFigure(
  gases: [0],
  showFunnelChoice: true,
  chooseCollector: false,
);
