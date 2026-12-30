import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';

/// kp-idmap 里全部合法的服务端知识点编码（C-IN-310）。
final Set<String> idmapServiceIds = {
  for (final e
      in (jsonDecode(
                File('assets/rj/g9a/data/kp-idmap.json').readAsStringSync(),
              )['map']
              as List)
          .cast<Map<String, dynamic>>())
    e['serviceId'] as String,
};

/// C-IN-316 细分后：每题的知识点必须是 idmap 里的编码，且都在 [unit]（如 'u02'）单元内；
/// 题总数不少于旧粗编码时代的要求（[oldPoints] 个粗点 × 最少作答数），即细分没有丢题。
/// 每个细点各有几题，由 chemistry_kp_coverage_test 与 docs/planning/mastery-audit/chemistry-kp-coverage.md 管。
void expectRetaggedKps(
  Iterable<Question> qs, {
  required String unit,
  required int oldPoints,
}) {
  final list = qs.toList();
  for (final q in list) {
    expect(idmapServiceIds, contains(q.knowledgePointId), reason: q.id);
    expect(q.knowledgePointId, contains('.$unit.'), reason: q.id);
  }
  expect(
    list.length,
    greaterThanOrEqualTo(oldPoints * ChemistryScoring.minAttempts),
  );
}
