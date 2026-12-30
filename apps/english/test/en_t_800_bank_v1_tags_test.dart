import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';

/// EN-T-800/802：题库每道题都标了 v1 知识点（knowledgePointsV1），都在 kp-idmap 里，格式与服务端一致；
/// 旧的 pep 号（knowledgePoints）保留作旧标识。
void main() {
  test('题库每题都有合格的 v1 知识点标注', () {
    final idmap = jsonDecode(
      File('assets/data/pep/kp-idmap.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final known = {
      for (final e in idmap['map'] as List) e['serviceId'] as String,
    };
    var n = 0;
    for (final f in Directory('assets/data/pep/question_bank').listSync()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final q in (d['questions'] as List? ?? const [])) {
        n++;
        final id = q['id'];
        final v1 = (q['knowledgePointsV1'] as List?)?.cast<String>();
        expect(v1, isNotNull, reason: '$id 没标 v1 知识点');
        expect(v1, isNotEmpty, reason: id);
        for (final c in v1!) {
          expect(kKnowledgeCodePattern.hasMatch(c), isTrue, reason: '$id $c');
          expect(known.contains(c), isTrue, reason: '$id $c 不在 kp-idmap');
        }
        expect(q['knowledgePoints'], isNotEmpty, reason: '$id 旧号被删');
      }
    }
    expect(n, 458); // 424 + 补项目与 Self-check、chant、them、go 等点的 34 题
  });
}
