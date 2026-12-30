// PH-IN-210：知识点编码映射（教材序号 ref ↔ physics.g8.v1.uNN.kNNN）。
// 运行时副本必须和 docs/data 源文件逐字节一致，映射一对一、覆盖 kp-map 全部点。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final rt = File('assets/pep/g8a/data/kp-idmap.json');
  final src = File('../../docs/data/physics-g8a-kp-idmap.json');
  final kpmap = File('../../docs/data/physics-g8a-lesson-kp-map.json');

  test('运行时副本与 docs/data 源文件逐字节一致', () {
    expect(rt.readAsBytesSync(), src.readAsBytesSync());
  });

  test('一对一、编码格式正确、单元与章一致、覆盖 kp-map 全部点', () {
    final m = jsonDecode(rt.readAsStringSync()) as Map<String, dynamic>;
    final list = (m['map'] as List).cast<Map<String, dynamic>>();
    final pat = RegExp(r'^physics\.g8\.v1\.u0([1-6])\.k(\d{3})$');
    final mapIds = <String>{};
    final serviceIds = <String>{};
    for (final e in list) {
      final id = e['serviceId'] as String;
      final match = pat.firstMatch(id);
      expect(match, isNotNull, reason: id);
      expect(
        mapIds.add(e['mapId'] as String),
        isTrue,
        reason: '重复 ${e['mapId']}',
      );
      expect(serviceIds.add(id), isTrue, reason: '合并 $id');
      expect(['A', 'B', 'C'], contains(e['class']));
      // 章号一致：1.1.1 必须落在 u01。
      expect(
        (e['mapId'] as String).split('.').first,
        '${int.parse(match!.group(1)!)}',
      );
      // 教材点从 k010 起编，避开装备/Boss 考点占用的 k001–k009（growth.dart）和散列段 k100 起。
      final k = int.parse(match.group(2)!);
      expect(k >= 10 && k < 100, isTrue, reason: id);
    }
    final km = jsonDecode(kpmap.readAsStringSync()) as Map<String, dynamic>;
    final refs = <String>{
      for (final c in km['chapters'] as List)
        for (final l in (c as Map)['lessons'] as List)
          for (final p in ((l as Map)['points'] as List? ?? const []))
            (p as Map)['ref'] as String,
    };
    expect(mapIds, refs);
  });
  test('PH-IN-201～204 补齐的 14 点：服务编码按各章最大 k 号续编，类别 A/B/C 定稿', () {
    final m = jsonDecode(rt.readAsStringSync()) as Map<String, dynamic>;
    final byRef = {
      for (final e in (m['map'] as List).cast<Map<String, dynamic>>())
        e['mapId'] as String: e,
    };
    const want = {
      '1.1.10': ['physics.g8.v1.u01.k037', 'C'],
      '1.1.11': ['physics.g8.v1.u01.k038', 'A'],
      '1.3.10': ['physics.g8.v1.u01.k039', 'B'],
      '2.1.9': ['physics.g8.v1.u02.k047', 'A'],
      '2.1.10': ['physics.g8.v1.u02.k048', 'C'],
      '2.1.11': ['physics.g8.v1.u02.k049', 'C'],
      '2.2.10': ['physics.g8.v1.u02.k050', 'C'],
      '3.1.9': ['physics.g8.v1.u03.k051', 'C'],
      '3.4.8': ['physics.g8.v1.u03.k052', 'C'],
      '4.2.8': ['physics.g8.v1.u04.k042', 'A'],
      '4.3.6': ['physics.g8.v1.u04.k043', 'A'],
      '4.5.6': ['physics.g8.v1.u04.k044', 'C'],
      '5.2.7': ['physics.g8.v1.u05.k040', 'C'],
      '5.3.5': ['physics.g8.v1.u05.k041', 'A'],
    };
    want.forEach((ref, v) {
      expect(byRef[ref]?['serviceId'], v[0], reason: ref);
      expect(byRef[ref]?['class'], v[1], reason: ref);
    });
  });
}
