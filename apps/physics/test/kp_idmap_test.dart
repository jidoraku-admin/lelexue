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
      // 分层：A 类为核心（要会用、会算、会做），B、C 为了解（问到一次即可）。
      expect(e['tier'], e['class'] == 'A' ? 'core' : 'know', reason: id);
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
}
