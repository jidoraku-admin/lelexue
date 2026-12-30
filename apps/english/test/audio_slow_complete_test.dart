import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 每个能发音的词句都要有常速、也要有慢速档（用户最早报的问题就是「慢读没声音」）。
void main() {
  test('索引里每个词句都有常速文件和慢速文件，慢速键齐全', () {
    final idx = (jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>).cast<String, String>();
    final noSlow = <String>[];
    final noFile = <String>[];
    for (final e in idx.entries) {
      if (!File('assets/audio/${e.value}').existsSync()) {
        noFile.add('${e.key} -> ${e.value}');
      }
      if (e.key.startsWith('slow|')) continue;
      if (!idx.containsKey('slow|${e.key}')) noSlow.add(e.key);
    }
    expect(noFile, isEmpty, reason: '索引指向的音频文件不存在');
    expect(noSlow, isEmpty, reason: '这些词句没有慢速档，点慢速按钮不会出声');
  });
}
