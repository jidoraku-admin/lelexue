import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-50（语文-157）：第 4 章（第 2 单元）剧情、配图与配音稿核对。
void main() {
  final docs = File('../../docs/data/chinese-story-ch4.json');
  final asset = File('assets/data/chinese-story-ch4.json');
  final story = jsonDecode(docs.readAsStringSync()) as Map<String, dynamic>;
  final lists = jsonDecode(
    File('../../docs/data/chinese-g3a-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final tableChars =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);
  final commonList =
      (jsonDecode(
            File('../../docs/data/chinese-story-common-chars.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['chars']
          as String;
  final common = story['commonChars'] as String;
  // 正文可用字：字表 + 本章补充常用字（决定 0080）。
  final allowed = tableChars + common;
  final lines = (story['lines'] as List).cast<String>();

  test('docs 与 assets 正文逐字节一致，章号 4，6 行', () {
    expect(asset.readAsStringSync(), docs.readAsStringSync());
    expect(story['chapter'], 4);
    expect(lines.length, 6);
  });

  test('补充常用字属于共用名单，且不与字表重复', () {
    expect(common.split('').every(commonList.contains), isTrue);
    expect(common.split('').where(tableChars.contains), isEmpty);
  });

  test('正文用字属字表、补充常用字或豁免名单', () {
    var t = lines.join('\n');
    for (final e in (story['exempt'] as List)) {
      t = t.replaceAll(e as String, '');
    }
    t = t.replaceAll(RegExp(r'[，。！？：；、“”\s]'), '');
    final bad = t.runes
        .map(String.fromCharCode)
        .where((c) => !allowed.contains(c))
        .toList();
    expect(bad, isEmpty);
  });

  test('配音稿与正文逐行一致，且每镜有一张静图', () {
    final m = jsonDecode(
      File('../../docs/data/chinese-story-ch4-voice-manifest.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final v = (m['lines'] as List).cast<Map<String, dynamic>>();
    expect(v.length, lines.length);
    for (var i = 0; i < lines.length; i++) {
      expect(v[i]['text'], lines[i].replaceAll('{玩家}', '小朋友'));
      expect(File('assets/art/story/ch4/4-${i + 1}.svg').existsSync(), isTrue);
    }
  });
}
