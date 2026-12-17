import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-69-e（T3）：第 4～10 章剧情、配图与配音稿核对，原 story_ch4～ch10 七个测试
/// 合并为按章清单遍历的参数化测试。章清单取自数据目录里的 chinese-story-chN.json，
/// 新增章只放数据，不再新增测试文件。
void main() {
  final dataDir = Directory('../../docs/data');
  final chapters = dataDir
      .listSync()
      .map((e) => RegExp(r'chinese-story-ch(\d+)\.json$').firstMatch(e.path))
      .whereType<RegExpMatch>()
      .map((m) => int.parse(m.group(1)!))
      .where((n) => n >= 4)
      .toList()
    ..sort();
  final lists = jsonDecode(
    File('../../docs/data/chinese-g3a-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final tableChars =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);

  test('章清单覆盖第 4～10 章', () {
    expect(chapters, [4, 5, 6, 7, 8, 9, 10]);
  });

  for (final n in chapters) {
    group('第 $n 章', () {
      final docs = File('../../docs/data/chinese-story-ch$n.json');
      final asset = File('$testVolumeDir/chinese-story-ch$n.json');
      final story = jsonDecode(docs.readAsStringSync()) as Map<String, dynamic>;
      final lines = (story['lines'] as List).cast<String>();

      test('docs 与 assets 正文逐字节一致，章号 $n，6 行', () {
        expect(asset.readAsStringSync(), docs.readAsStringSync());
        expect(story['chapter'], n);
        expect(lines.length, 6);
      });

      test('正文用字属字表或豁免名单', () {
        // 正文可用字：字表 + 本章补充常用字（决定 0080）。
        final allowed = tableChars + (story['commonChars'] as String);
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
          File('../../docs/data/chinese-story-ch$n-voice-manifest.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        final v = (m['lines'] as List).cast<Map<String, dynamic>>();
        expect(v.length, lines.length);
        for (var i = 0; i < lines.length; i++) {
          expect(v[i]['text'], lines[i].replaceAll('{玩家}', '小朋友'));
          expect(
            File('$testVolumeDir/art/story/ch$n/$n-${i + 1}.svg').existsSync(),
            isTrue,
          );
        }
      });
    });
  }
}
