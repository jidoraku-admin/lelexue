import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-50（语文-157）第 2 单元（第 4 章）：正文用字、与 u2-u8 定稿一致、配音清单逐行对应。
void main() {
  Map<String, dynamic> read(String p) =>
      jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
  final story = read('../../docs/data/chinese-story-ch4.json');
  final assetCopy = read('assets/data/chinese-story-ch4.json');
  final u2 = (read('../../docs/data/chinese-story-u2-u8.json')['units'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((u) => u['unit'] == 2);
  final manifest = read('../../docs/data/chinese-story-ch4-voice-manifest.json');
  final lists = read('../../docs/data/chinese-g3a-char-lists.json');
  final allowed = (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);

  test('资源副本与 docs 一致，正文与 u2-u8 定稿一致', () {
    expect(assetCopy, story);
    expect(story['chapter'], 4);
    expect(story['lines'], u2['lines']);
  });

  test('正文用字属字表或豁免名单', () {
    var t = (story['lines'] as List).join('\n');
    for (final e in (story['exempt'] as List)) {
      t = t.replaceAll(e as String, '');
    }
    t = t.replaceAll(RegExp(r'[，。！？：；、“”\s]'), '');
    final bad = t.runes
        .map(String.fromCharCode)
        .where((c) => !allowed.contains(c))
        .toSet();
    expect(bad, isEmpty);
  });

  test('配音清单与正文逐行对应，文件名规范', () {
    final lines = (manifest['lines'] as List).cast<Map<String, dynamic>>();
    expect(lines.length, (story['lines'] as List).length);
    for (var i = 0; i < lines.length; i++) {
      expect(lines[i]['id'], 'ch4-${(i + 1).toString().padLeft(2, '0')}');
      expect(lines[i]['file'], '${lines[i]['id']}.wav');
      expect(
        (story['lines'] as List)[i].toString().replaceAll('{玩家}', '小朋友'),
        lines[i]['text'],
      );
    }
    expect(manifest['status'], 'audio-pending');
  });

  test('每行一张配图 4-N.svg', () {
    for (var i = 1; i <= (story['lines'] as List).length; i++) {
      expect(File('assets/art/story/ch4/4-$i.svg').existsSync(), isTrue);
    }
  });
}
