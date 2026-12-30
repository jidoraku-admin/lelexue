// 实验 5-2（课本 P120，书页 113）：镁条在空气中燃烧，生成物比镁条重，因为氧气参加了反应。
import 'package:material_ui/material_ui.dart';

import 'balance_figure.dart';
import 'balance_model.dart';

Widget figU05L1S7(BuildContext context) =>
    const BalanceFigure(kase: caseMagnesium, initialAfter: true);
