import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-34：成长主线数据校验（growth-spine §6.2、§5.2、§7.1；测试运行目录为 apps/chemistry）。
const _dir = 'assets/rj/g9a/growth/';

Map<String, dynamic> _load(String n) =>
    jsonDecode(File('$_dir$n').readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('册表：预算相等、非负、引用秀才', () {
    final v = _load('rank-volume.json')['volume'] as Map<String, dynamic>;
    final gains = (v['unitGains'] as Map).values.cast<int>();
    expect(gains.every((g) => g >= 0), isTrue);
    expect(v['finishBonus'] as int, greaterThanOrEqualTo(0));
    expect(
      gains.fold<int>(0, (a, b) => a + b) + (v['finishBonus'] as int),
      (v['finishSegments'] as int) * 120,
    );
    expect(v['titleId'], 'xiucai');
    expect(v['unitGains'], hasLength(7));
  });

  test('考场规则：只允许不限次重考，过关线合理', () {
    final r = _load('exam-rules.json');
    final d = (r['unitExam'] as Map)['default'] as Map;
    expect(d['retake'], 'unlimited');
    expect(d['passRatio'] as num, inInclusiveRange(0.1, 1));
    expect((r['volumeFinal'] as Map)['retake'], 'unlimited');
  });

  test('古籍页：每单元一页、有摘要、id 小写', () {
    final pages = (_load('codex-pages.json')['pages'] as List).cast<Map>();
    expect(pages, hasLength(7));
    for (final p in pages) {
      expect((p['summary'] as List).isNotEmpty, isTrue);
      expect(p['pageId'], matches(RegExp(r'^[a-z0-9._]+$')));
    }
  });

  test('主题数据：有院名与场景', () {
    final t = _load('theme-data.json');
    expect((t['academyName'] as String).isNotEmpty, isTrue);
    expect((t['sceneName'] as String).isNotEmpty, isTrue);
  });
}
