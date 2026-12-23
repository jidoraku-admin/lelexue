import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-58：教材外词回潮防线（0085、0087）。八上数据文件不得再出现超出教材的口径。
void main() {
  const banned = <String>[
    '估读',
    '排水法',
    '凹液面',
    '液面最低处',
    '像相对',
    '折射率',
    '沸点随气压',
  ];

  test('八上数据文件不含教材外禁词', () {
    final dir = Directory('assets/pep/g8a/data');
    final hits = <String>[];
    for (final f in dir.listSync().whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final text = f.readAsStringSync();
      for (final w in banned) {
        if (text.contains(w)) hits.add('${f.path}: $w');
      }
    }
    expect(hits, isEmpty);
  });
}
