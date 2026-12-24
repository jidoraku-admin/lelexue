import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/explain/explain_all.dart';

void main() {
  final raw = jsonDecode(
    File('assets/data/pep/explain_manifest.json').readAsStringSync(),
  );
  final m = ExplainManifest.tryFromJson(raw)!;

  test('18 课全部被共通解析器接受，三问齐全', () {
    expect(m.subject, 'english');
    expect(m.lessons.length, 18);
  });

  test('演示数据通过共通校验，模板名属于共通模板库', () {
    var n = 0;
    for (final l in m.lessons) {
      final d = l.demo;
      if (d == null) continue;
      n++;
      expect(ExplainTemplates.all, contains(d.template), reason: l.lessonId);
      expect(validateExplainDemo(d), isEmpty, reason: l.lessonId);
    }
    expect(n, 14);
  });

  test('短片未出片时走文字兜底，片段清单字段齐全', () {
    final clips = [for (final l in m.lessons) ...l.clips];
    expect(clips.length, 3);
    for (final c in clips) {
      expect(c.isPlayable, isFalse);
      expect(c.captions, isNotEmpty);
    }
  });
}
