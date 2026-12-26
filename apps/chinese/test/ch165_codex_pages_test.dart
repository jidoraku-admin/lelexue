// CH-165：古籍页 u05～u08 摘要不再出现教材没有的「偏旁」知识点（resolution-chinese-u5-8.md B 表）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('u05～u08 古籍页摘要无偏旁自拟内容，每页 3 条', () {
    final c = jsonDecode(
      File('assets/tongbian/g3a/growth/codex-pages.json').readAsStringSync(),
    ) as Map;
    final pages = <String, Map>{
      for (final p in c['pages'] as List)
        (p as Map)['unitId'] as String: p,
    };
    const banned = [
      '提手旁', '鸟字旁', '草字头', '金字旁', '木字旁', '三点水',
      '月字旁', '走之底', '口字旁', '足字旁', '火字旁',
    ];
    for (final u in ['u05', 'u06', 'u07', 'u08']) {
      final s = (pages[u]!['summary'] as List).cast<String>();
      expect(s, hasLength(3), reason: u);
      for (final b in banned) {
        expect(s.any((e) => e.contains(b)), isFalse, reason: '$u 含 $b');
      }
    }
    expect(pages['u07']!['summary'].toString(), contains('虫字旁'));
    expect(pages['u08']!['summary'].toString(), contains('目字旁'));
  });
}
