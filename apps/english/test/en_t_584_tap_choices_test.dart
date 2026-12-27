import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/explain/explain_all.dart';

// EN-T-584：U1 初次见面、U2 问是不是某位家人、U3 宠物问答、U6 问数量、U6 几点钟的讲解演示改用可点选模板。
void main() {
  final m = jsonDecode(
    File('assets/data/pep/explain_manifest.json').readAsStringSync(),
  ) as Map;
  Map lesson(String id) =>
      (m['lessons'] as List).cast<Map>().firstWhere((e) => e['lessonId'] == id);

  for (final id in ['u1-b', 'u2-b', 'u3-a', 'u6-b', 'u6-c']) {
    test('$id 的演示是点选题，数据合格，有对有错', () {
      final demo = lesson(id)['demo'] as Map;
      expect(demo['template'], ExplainTemplates.tapChoices);
      final spec = ExplainDemoSpec(
        template: demo['template'] as String,
        data: Map<String, dynamic>.from(demo['data'] as Map),
      );
      expect(validateExplainDemo(spec), isEmpty);
      final cs = (demo['data']['choices'] as List).cast<Map>();
      expect(cs.any((c) => c['correct'] == true), isTrue);
      expect(cs.any((c) => c['correct'] != true), isTrue, reason: '要有错项才算选');
      for (final c in cs) {
        expect((c['note'] as String).isNotEmpty, isTrue, reason: '每项点后要有说明');
      }
    });
  }
}
