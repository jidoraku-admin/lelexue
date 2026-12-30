// 书写三步：写、配、注（课本 P126，书页 119）；例子取课本 P127 过氧化氢分解制氧气。
import 'package:material_ui/material_ui.dart';

import 'balance_eq_figure.dart';
import 'balance_eq_model.dart';

Widget figU05L2S7(BuildContext context) =>
    const BalanceEqFigure(spec: eqPeroxide, initialPreset: 0);
