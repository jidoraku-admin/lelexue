import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-50（语文-157）：第 10 章（第 8 单元）剧情、配图与配音稿核对。
void main() {
  final docs = File('../../docs/data/chinese-story-ch10.json');
  final asset = File('$testVolumeDir/chinese-story-ch10.json');
  final story = jsonDecode(docs.readAsStringSync()) as Map<String, dynamic>;
  final lists = jsonDecode(
    File('../../docs/data/chinese-g3a-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  // 正文可用字：字表 + 本章补充常用字（决定 0080）。
  final allowed =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String) +
      (story['commonChars'] as String);
  final lines = (story['lines'] as List).cast<String>();

  test('docs 与 assets 正文逐字节一致，章号 10，6 行', () {
    expect(asset.readAsStringSync(), docs.readAsStringSync());
    expect(story['chapter'], 10);
    expect(lines.length, 6);
  });

  test('正文用字属字表或豁免名单', () {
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
      File('../../docs/data/chinese-story-ch10-voice-manifest.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final v = (m['lines'] as List).cast<Map<String, dynamic>>();
    expect(v.length, lines.length);
    for (var i = 0; i < lines.length; i++) {
      expect(v[i]['text'], lines[i].replaceAll('{玩家}', '小朋友'));
      expect(
        File('$testVolumeDir/art/story/ch10/10-${i + 1}.svg').existsSync(),
        isTrue,
      );
    }
  });
}
