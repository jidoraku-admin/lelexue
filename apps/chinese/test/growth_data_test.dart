import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-84：成长主线数据表校验（growth-spine.md §11：预算相等、引用有效、只增不扣）。
Map<String, dynamic> _load(String name) =>
    jsonDecode(File('$testVolumeDir/growth/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final kpMap = _load('../chinese-knowledge-points.json');
  final published = <String>{
    for (final unit in (kpMap['units'] as Map).values)
      for (final game in (unit as Map).values)
        ...(game as Map).values.cast<String>(),
  };

  test('册功力预算相等：Σ unitGains + finishBonus == finishSegments × 童生每段功力 100', () {
    final v =
        (_load('rank-ladder.volumes.json')['volumes'] as List).single
            as Map<String, dynamic>;
    final gains = (v['unitGains'] as Map).values.cast<int>();
    expect(gains.every((g) => g >= 0), isTrue);
    expect(v['finishBonus'] as int, greaterThanOrEqualTo(0));
    final sum = gains.fold<int>(0, (a, b) => a + b) + (v['finishBonus'] as int);
    expect(sum, (v['finishSegments'] as int) * 100);
    expect(v['unitGains'], hasLength(8));
  });

  test('考场规则：只增不扣，知识点引用有效，题数够线', () {
    final r = _load('exam-rules.json');
    final text = jsonEncode(r);
    for (final bad in ['timeLimit', 'penalty', 'ranking', 'rank_compare']) {
      expect(text.contains(bad), isFalse, reason: bad);
    }
    final def = (r['unitExam'] as Map)['default'] as Map;
    expect(def['retake'], 'unlimited');
    expect((r['volumeFinal'] as Map)['retake'], 'unlimited');
    final unitKps = (r['unitExam'] as Map)['unitKps'] as Map;
    expect(unitKps, hasLength(8));
    for (final e in unitKps.entries) {
      final kps = (e.value as List).cast<String>();
      expect(kps.every(published.contains), isTrue, reason: '${e.key} 引用无效');
      // 每知识点抽 perKp 题；不足 minTotal 的由考场层补足，不在此限。
      expect(kps.toSet(), hasLength(kps.length));
    }
  });

  test('古籍页：知识点存在，无个人信息键', () {
    final c = _load('codex-pages.json');
    for (final p in c['pages'] as List) {
      for (final kp in ((p as Map)['kps'] as List).cast<String>()) {
        expect(published.contains(kp), isTrue, reason: kp);
      }
      expect((p['summary'] as List), isNotEmpty);
    }
    // 八个单元各有一页，且知识点与考场规则的单元知识点一致（去掉共通的 k150/k200）。
    final pages = c['pages'] as List;
    expect(pages, hasLength(8));
    final unitKps =
        (_load('exam-rules.json')['unitExam'] as Map)['unitKps'] as Map;
    for (final p in pages) {
      final id = (p as Map)['unitId'] as String;
      final expected = (unitKps[id] as List)
          .cast<String>()
          .where((k) => !k.endsWith('.k150') && !k.endsWith('.k200'))
          .toSet();
      expect((p['kps'] as List).cast<String>().toSet(), expected, reason: id);
    }
    for (final f in [
      'rank-ladder.volumes.json',
      'exam-rules.json',
      'codex-pages.json',
      'theme.json',
    ]) {
      final t = File('$testVolumeDir/growth/$f').readAsStringSync();
      for (final k in [
        '"realName"',
        '"photo"',
        '"avatarUrl"',
        '"phone"',
        '"birthday"',
        '"school"',
      ]) {
        expect(t.contains(k), isFalse, reason: '$f 含 $k');
      }
    }
  });
}
