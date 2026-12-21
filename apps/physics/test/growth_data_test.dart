import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _load(String name) =>
    jsonDecode(File('assets/pep/g8a/growth/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('册预算：Σ unitGains + finishBonus == finishSegments × powerPerSegment',
      () {
    final v = (_load('rank-ladder.json')['volumes'] as List).single as Map;
    const powerPerSegment = 120; // 秀才，见 growth-spine §6.2
    final gains = (v['unitGains'] as Map).values.cast<int>();
    expect(gains.every((g) => g >= 0), isTrue);
    expect(gains.length, 6);
    expect(gains.reduce((a, b) => a + b) + (v['finishBonus'] as int),
        (v['finishSegments'] as int) * powerPerSegment);
  });

  test('装备与古籍页引用的知识点都真实存在于题库', () {
    final bank = Directory('assets/pep/g8a/data')
        .listSync()
        .whereType<File>()
        .map((f) => f.readAsStringSync())
        .join();
    final kps = <String>{
      for (final g in _load('gear-table.json')['gear'] as List)
        (g as Map)['knowledgePointId'] as String,
      for (final p in _load('codex-pages.json')['pages'] as List)
        ...((p as Map)['kps'] as List).cast<String>(),
    };
    for (final kp in kps) {
      expect(bank.contains(kp), isTrue, reason: kp);
    }
  });

  test('能力只引用已有装备；考场只接受无限重考', () {
    final gearIds = {
      for (final g in _load('gear-table.json')['gear'] as List)
        (g as Map)['gearId']
    };
    for (final a in _load('ability-table.json')['abilities'] as List) {
      for (final r in (a as Map)['requires'] as List) {
        expect(gearIds.contains((r as Map)['gearId']), isTrue);
      }
    }
    final rules = _load('exam-rules.json');
    expect(((rules['unitExam'] as Map)['default'] as Map)['retake'],
        'unlimited');
    expect((rules['volumeFinal'] as Map)['retake'], 'unlimited');
  });
}
