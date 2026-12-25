import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-107：三合一「图」卡用 SVG，不用 emoji（无 emoji 字体时会空白）。
void main() {
  test('每个三合一组都有对应的 SVG 图卡文件', () {
    final d = jsonDecode(
      File('assets/rj/g9a/data/chemistry_triple_match.json').readAsStringSync(),
    );
    final ids = <String>{
      for (final l in d['levels'] as List)
        for (final g in l['groups'] as List) g['id'] as String,
    };
    expect(ids, isNotEmpty);
    for (final id in ids) {
      final f = File('assets/rj/g9a/images/triple/$id.svg');
      expect(f.existsSync(), isTrue, reason: '缺图卡 $id.svg');
      expect(f.readAsStringSync(), contains('<svg'));
    }
  });
}
