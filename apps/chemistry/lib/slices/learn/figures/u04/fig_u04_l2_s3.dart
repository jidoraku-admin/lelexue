// 实验 4-4：氢气燃烧生成水（课本，书页待核）：微观上氢分子、氧分子分成原子，再组合成水分子。
import 'package:material_ui/material_ui.dart';

import '../reactions.dart';
import '../rearrange_figure.dart';

Widget figU04L2S3(BuildContext context) => RearrangeFigure(spec: h2BurnSpec());
