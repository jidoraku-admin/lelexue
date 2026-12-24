import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _load(String n) =>
    jsonDecode(File('assets/data/pep/growth/$n').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test(
    '册预算相等：Σ unitGains + finishBonus == finishSegments × powerPerSegment',
    () {
      final v = (_load('rank-ladder.json')['volumes'] as List).single as Map;
      final gains = (v['unitGains'] as Map).values.cast<int>();
      expect(gains.every((e) => e >= 0), isTrue);
      expect(
        gains.fold<int>(0, (a, b) => a + b) + (v['finishBonus'] as int),
        (v['finishSegments'] as int) * 100,
      );
    },
  );

  test('考场只增不扣：可重考、不计时、不排名', () {
    final raw = File('assets/data/pep/growth/exam-rules.json')
        .readAsStringSync();
    final r = jsonDecode(raw) as Map;
    expect(((r['unitExam'] as Map)['default'] as Map)['retake'], 'unlimited');
    expect((r['volumeFinal'] as Map)['retake'], 'unlimited');
    for (final k in ['timeLimit', 'penalty', 'ranking', 'rank_compare']) {
      expect(raw.contains(k), isFalse);
    }
  });

  test('古籍页每单元一页，kps 与单元数据一致', () {
    final pages = _load('codex-pages.json')['pages'] as List;
    expect(pages.length, 6);
    for (var i = 1; i <= 6; i++) {
      final u = jsonDecode(
        File('assets/data/pep/unit$i.json').readAsStringSync(),
      ) as Map;
      final ids = (u['knowledgePoints'] as List).map((k) => k['id']).toSet();
      final p = pages[i - 1] as Map;
      expect(p['unitId'], 'u${i.toString().padLeft(2, '0')}');
      expect((p['kps'] as List).toSet(), ids);
      expect(p['summary'] as List, isNotEmpty);
    }
  });

  test('无个人信息键', () {
    for (final n in [
      'rank-ladder.json',
      'exam-rules.json',
      'codex-pages.json',
      'theme.json',
    ]) {
      final raw = File('assets/data/pep/growth/$n').readAsStringSync();
      for (final k in [
        'realName',
        'photo',
        'avatarUrl',
        'phone',
        'birthday',
        'school',
      ]) {
        expect(raw.contains('"$k"'), isFalse, reason: '$n $k');
      }
    }
  });
}
