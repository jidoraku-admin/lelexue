// 质量守恒的原因（课本 P121，书页 114）：氢气与氧气点燃生成水，原子重新组合，种类和个数不变。
import 'package:material_ui/material_ui.dart';

import '../rearrange_figure.dart';
import '../reactions.dart';

Widget figU05L1S3(BuildContext context) => RearrangeFigure(spec: h2BurnSpec());
