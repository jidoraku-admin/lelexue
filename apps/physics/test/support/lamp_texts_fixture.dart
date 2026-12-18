import 'dart:io';

import 'package:lelexue_physics/lamp/lamp_texts.dart';

/// 灯灯气泡文案（读 data/lamp-ui.json，测试注入用）。
final testLampTexts = parseLampTexts(
  File('assets/pep/g8a/data/lamp-ui.json').readAsStringSync(),
);
