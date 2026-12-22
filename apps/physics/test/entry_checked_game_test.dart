import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/template_checks.dart';

// PH-IN-39 R10：注册表接线的游戏 id 都能在 check_mapping.json 找到考验。
void main() {
  test('注册表接线的 6 个游戏在映射里都有考验', () {
    final m = parseCheckMapping(
      jsonDecode(
        File('assets/pep/g8a/data/check_mapping.json').readAsStringSync(),
      ),
    );
    for (final id in [
      'speed_track',
      'pitch_console',
      't2_light',
      'camera_studio',
      'heat_control',
      'weigh_appraise',
    ]) {
      expect(m.forGame(id), isNotEmpty, reason: id);
    }
  });
}
