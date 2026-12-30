// 核心/了解分层与分组：副本与源文件一致；核心点恰好各在一组，了解点不在组里；每组 ≤3 点且同章。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final rt = File('assets/pep/g8a/data/kp-tiers.json');
  final src = File('../../docs/data/physics-g8a-kp-tiers.json');
  final idmap = File('assets/pep/g8a/data/kp-idmap.json');

  test('运行时副本与 docs/data 源文件逐字节一致', () {
    expect(rt.readAsBytesSync(), src.readAsBytesSync());
  });

  test('核心点恰好在一组里，了解点不在组里', () {
    final t = jsonDecode(rt.readAsStringSync()) as Map<String, dynamic>;
    final map = (jsonDecode(idmap.readAsStringSync())['map'] as List)
        .cast<Map<String, dynamic>>();
    final core = {
      for (final e in map)
        if (e['class'] == 'A') e['serviceId'] as String,
    };
    final aware = {
      for (final e in map)
        if (e['class'] != 'A') e['serviceId'] as String,
    };
    expect((t['aware'] as List).cast<String>().toSet(), aware);
    final seen = <String>{};
    for (final g in (t['groups'] as Map<String, dynamic>).values) {
      final ms = ((g as Map)['members'] as List).cast<String>();
      expect(ms.length, inInclusiveRange(1, 3));
      expect(ms.map((m) => m.split('.')[3]).toSet().length, 1, reason: '$ms');
      for (final m in ms) {
        expect(seen.add(m), isTrue, reason: '重复 $m');
      }
    }
    expect(seen, core);
  });
}
