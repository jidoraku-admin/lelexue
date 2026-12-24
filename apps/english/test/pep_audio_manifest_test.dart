import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PEP 三上音频清单检查（EN-T-267，决定 0068、0082）。
/// 清单由 scripts/english/gen_pep_audio.py 写出；音频由 english-pep-audio 工作流生成后，
/// 清单 generated 变为 true，此后每词每句必须有正常与慢速两档音频。
void main() {
  final manifest = jsonDecode(
    File('../../docs/data/english-pep-g3a-audio-manifest.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final words = (manifest['words'] as List).cast<String>();
  final sentences = (manifest['sentences'] as List).cast<String>();
  final index = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).cast<String, String>();

  test('清单覆盖 PEP 数据中的全部词', () {
    final units = Directory('assets/data/pep')
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'unit\d\.json$').hasMatch(f.path));
    final all = {...words, ...sentences};
    for (final f in units) {
      final u = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final w in u['words'] as List) {
        final en = (w as Map)['en'] as String;
        expect(all, contains(en.trim()), reason: '${f.path} 词 $en 不在清单');
      }
    }
    expect(words, isNotEmpty);
    expect(sentences, isNotEmpty);
  });

  test('音频生成后：每词每句有正常与慢速音频，文件存在', () {
    if (manifest['generated'] != true) {
      markTestSkipped('音频尚未由 english-pep-audio 工作流生成');
      return;
    }
    for (final t in [...words, ...sentences]) {
      for (final key in [t, 'slow|$t']) {
        final file = index[key];
        expect(file, isNotNull, reason: '索引缺 $key');
        expect(
          File('assets/audio/$file').existsSync(),
          isTrue,
          reason: '缺文件 $file',
        );
      }
    }
  });
}
