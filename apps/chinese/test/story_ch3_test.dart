import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-03-a3：第 3 章正文用字须属字表（或豁免名单），并覆盖本章全部生字（0039 裁-8）。
void main() {
  final story = jsonDecode(
    File('../../docs/data/chinese-story-ch3.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lists = jsonDecode(
    File('../../docs/data/chinese-g3a-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final tableChars =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);
  final common = story['commonChars'] as String;
  // 正文可用字：字表 + 本章补充常用字（决定 0080）。
  final allowed = tableChars + common;
  final punct = RegExp(r'[，。！？：；、“”\s]');

  String body() {
    var t = (story['lines'] as List).join('\n');
    for (final e in (story['exempt'] as List)) {
      t = t.replaceAll(e as String, '');
    }
    return t.replaceAll(punct, '');
  }

  test('正文用字全部属字表或豁免名单', () {
    final bad = body().runes
        .map(String.fromCharCode)
        .where((c) => !allowed.contains(c))
        .toSet();
    expect(bad, isEmpty);
  });

  test('本章生字全部在正文出现', () {
    final text = (story['lines'] as List).join();
    final missing = (story['newChars'] as String)
        .split('')
        .where((c) => !text.contains(c))
        .toList();
    expect(missing, isEmpty);
  });
}
