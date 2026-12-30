// 探究（课本 P118–P119，书页 111–112）：铜粉加热（密闭）、铁钉与硫酸铜溶液，反应前后称总质量。
import 'package:material_ui/material_ui.dart';

import 'balance_model.dart';
import 'balance_switcher.dart';

Widget figU05L1S5(BuildContext context) => const BalanceSwitcher(
  cases: [caseCopper, caseIronNail],
  labels: ['铜粉加热', '铁钉与硫酸铜溶液'],
);
