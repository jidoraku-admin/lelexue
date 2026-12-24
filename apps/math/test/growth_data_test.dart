import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _load(String name) =>
    json.decode(File('assets/pep/g3a/growth/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('册功力预算：单元涨幅 + 结业 = 段数 × 每段功力（只增不扣）', () {
    final v = (_load('rank-ladder.json')['volumes'] as List).single as Map;
    final gains = (v['unitGains'] as Map).values.cast<int>();
    expect(gains.every((g) => g >= 0), isTrue);
    expect(
      gains.reduce((a, b) => a + b) + (v['finishBonus'] as int),
      (v['finishSegments'] as int) * 100,
    );
  });

  test('古籍页每单元一页、知识点前缀正确、考场只允许无限重考', () {
    final pages = _load('codex-pages.json')['pages'] as List;
    expect(pages.length, 7);
    for (final p in pages) {
      expect((p['summary'] as List).isNotEmpty, isTrue);
      expect((p['summary'] as List).length <= 6, isTrue);
      for (final k in p['kps'] as List) {
        expect((k as String).startsWith('math.g3.v1.${p['unitId']}.'), isTrue);
      }
    }
    final rules = _load('exam-rules.json');
    expect(rules['unitExam']['default']['retake'], 'unlimited');
    expect(rules['volumeFinal']['retake'], 'unlimited');
  });
}
