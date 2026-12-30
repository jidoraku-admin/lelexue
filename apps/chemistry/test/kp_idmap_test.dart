// C-IN-310：知识点编码映射（KP-xxx ↔ chemistry.g9.v1.uNN.kNNN）。
// 运行时副本必须和 docs/data 源文件逐字节一致，映射一对一、覆盖 kp-map 全部点。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final rt = File('assets/rj/g9a/data/kp-idmap.json');
  final src = File('../../docs/data/chemistry-g9a-kp-idmap.json');
  final kpmap = File('../../docs/data/chemistry-g9a-kp-map.json');

  test('运行时副本与 docs/data 源文件逐字节一致', () {
    expect(rt.readAsBytesSync(), src.readAsBytesSync());
  });

  test('一对一、编码格式正确、覆盖 kp-map 全部知识点', () {
    final m = jsonDecode(rt.readAsStringSync()) as Map<String, dynamic>;
    final list = (m['map'] as List).cast<Map<String, dynamic>>();
    final pat = RegExp(r'^chemistry\.g9\.v([12])\.u0[1-7]\.k\d{3}$');
    final mapIds = <String>{};
    final serviceIds = <String>{};
    for (final e in list) {
      expect(pat.hasMatch(e['serviceId'] as String), isTrue, reason: '${e['serviceId']}');
      expect(mapIds.add(e['mapId'] as String), isTrue, reason: '重复 ${e['mapId']}');
      expect(serviceIds.add(e['serviceId'] as String), isTrue, reason: '合并 ${e['serviceId']}');
      expect(['A', 'B', 'C'], contains(e['class']));
    }
    final km = jsonDecode(kpmap.readAsStringSync()) as Map<String, dynamic>;
    final kpIds = <String>{
      for (final l in km['lessons'] as List)
        for (final k in (l as Map)['kps'] as List) (k as Map)['id'] as String,
    };
    expect(mapIds, kpIds);
  });
}
