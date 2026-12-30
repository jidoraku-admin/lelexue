// CH-240：知识点编码映射（zh.g3a… ↔ chinese.g3.v1.uNN.kNNN）。
// 运行时副本必须和 docs/data 源文件逐字节一致，映射一对一、考试点与课后题点都在。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final rt = File('assets/tongbian/g3a/kp-idmap.json');
  final src = File('../../docs/data/chinese-g3a-kp-idmap.json');

  test('运行时副本与 docs/data 源文件逐字节一致', () {
    expect(rt.readAsBytesSync(), src.readAsBytesSync());
  });

  test('一对一、编码格式正确、单元考试点全部有映射', () {
    final m = jsonDecode(rt.readAsStringSync()) as Map<String, dynamic>;
    final list = (m['map'] as List).cast<Map<String, dynamic>>();
    final pat = RegExp(r'^chinese\.g3\.v1\.u0[1-8]\.k\d{3}$');
    final mapIds = <String>{};
    final serviceIds = <String>{};
    for (final e in list) {
      expect(
        pat.hasMatch(e['serviceId'] as String),
        isTrue,
        reason: '${e['serviceId']}',
      );
      expect(
        mapIds.add(e['mapId'] as String),
        isTrue,
        reason: '重复 ${e['mapId']}',
      );
      expect(
        serviceIds.add(e['serviceId'] as String),
        isTrue,
        reason: '合并 ${e['serviceId']}',
      );
      expect(['A', 'B', 'C'], contains(e['class']));
    }
    final examIds = <String>{};
    for (var u = 1; u <= 8; u++) {
      final f = File('assets/exam/chinese-g3a-unit0$u-kp-list.json');
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final k in d['knowledgePoints'] as List) {
        examIds.add((k as Map)['id'] as String);
      }
    }
    // 考试清单已改用服务端码（S-82）：每个点都在映射的 serviceId 里。
    expect(serviceIds.containsAll(examIds), isTrue);
    expect(examIds.length, 93);
  });
}
