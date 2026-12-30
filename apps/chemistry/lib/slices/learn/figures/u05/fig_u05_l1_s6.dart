// 实验 5-1（课本 P120，书页 113）：碳酸钠与盐酸反应，敞口称示数变小，密闭称不变。
import 'package:material_ui/material_ui.dart';

import 'balance_figure.dart';
import 'balance_model.dart';

Widget figU05L1S6(BuildContext context) =>
    const BalanceFigure(kase: caseCarbonate, initialAfter: true);
