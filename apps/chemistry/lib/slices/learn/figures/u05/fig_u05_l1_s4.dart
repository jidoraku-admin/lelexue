// 有气体参加或生成要在密闭容器里称（课本 P120，书页 113）：碳酸钠与盐酸（气体生成）、
// 镁条燃烧（气体参加），可切换敞口和密闭。
import 'package:material_ui/material_ui.dart';

import 'balance_model.dart';
import 'balance_switcher.dart';

Widget figU05L1S4(BuildContext context) => const BalanceSwitcher(
  cases: [caseCarbonate, caseMagnesium],
  labels: ['碳酸钠与盐酸（生成气体）', '镁条燃烧（气体参加）'],
  initialAfter: true,
);
