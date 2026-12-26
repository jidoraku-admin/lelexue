import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CH-165 unit7 sfw21_1~12 选项全部取自教材 P88 六个词组', () {
    final d = jsonDecode(
        File('assets/tongbian/g3a/chinese-unit7.json').readAsStringSync());
    const p88 = {
      '轻轻柔柔的呢喃细语',
      '雄伟的乐曲',
      '充满力量的声音',
      '热闹的音乐会',
      '轻快的山中小曲',
      '波澜壮阔的海洋大合唱',
    };
    final found = <Map<String, dynamic>>[];
    void walk(dynamic o) {
      if (o is Map<String, dynamic>) {
        final id = o['id'];
        if (id is String && id.startsWith('sfw21_')) found.add(o);
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(d);
    expect(found.length, 12);
    for (final it in found) {
      final opts = (it['options'] as List).cast<String>();
      expect(opts.length, 3);
      expect(opts.toSet().length, 3);
      expect(p88.containsAll(opts), isTrue, reason: it['id'] as String);
      expect(it['answerIndex'], inInclusiveRange(0, 2));
    }
  });
}
