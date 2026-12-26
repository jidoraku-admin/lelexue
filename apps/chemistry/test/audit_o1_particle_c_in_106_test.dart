import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-106 O1：电解水粒子台文案不写体积比（决定 0085 待决 4）。
void main() {
  test('particle-u04-water-ratio 文案不含体积比/倍数', () {
    final raw = File('assets/rj/g9a/data/chemistry_particle_tasks.json')
        .readAsStringSync();
    final tasks = (jsonDecode(raw) as Map)['tasks'] as List;
    final t = tasks.firstWhere((e) => e['id'] == 'particle-u04-water-ratio');
    final text = jsonEncode(t);
    expect(text.contains('体积比'), isFalse);
    expect(text.contains('2∶1'), isFalse);
    expect(text.contains('2 倍'), isFalse);
  });
}
