import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/unit_files.dart';

/// WBS 1.1（英语-01）：知识点编码格式、序号连续、两份数据一致。
/// 编码保持 `english.g3.v1.u01.k001`（单元两位、序号三位），不改成 `u1`。
void main() {
  final code = RegExp(r'^english\.g3\.v1\.u(\d{2})\.k(\d{3})$');
  const files = <String, String>{
    'unit1.json': 'Unit 1',
    'unit2.json': 'Unit 2',
    'unit3.json': 'Unit 3',
    'unit4.json': 'Unit 4',
    'unit5.json': 'Unit 5',
    'unit6.json': 'Unit 6',
  };

  for (final entry in files.entries) {
    final unit = loadUnitFile(entry.key);
    final unitNo = int.parse(entry.value.split(' ').last);

    group('${entry.value} 编码', () {
      test('格式正确，单元段与文件一致', () {
        for (final p in unit.knowledgePoints) {
          final m = code.firstMatch(p.id);
          expect(m, isNotNull, reason: '${p.id} 格式不符');
          expect(int.parse(m!.group(1)!), unitNo, reason: '${p.id} 单元段不符');
        }
      });

      test('序号从 001 起连续', () {
        final seqs = unit.knowledgePoints
            .map((p) => int.parse(code.firstMatch(p.id)!.group(2)!))
            .toList();
        expect(seqs, List.generate(seqs.length, (i) => i + 1));
      });

      test('与 docs/data 知识点清单的编码、名称一致', () {
        final doc = jsonDecode(
          File('../../docs/data/english-g3a-knowledge-points.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        final list =
            (doc['units'] as Map<String, dynamic>)[entry.value] as List;
        expect(
          unit.knowledgePoints.map((p) => '${p.id}|${p.name}').toList(),
          list.map((e) => '${e['id']}|${e['name']}').toList(),
        );
      });
    });
  }
}
