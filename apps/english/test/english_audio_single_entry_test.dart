import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-700：英语所有出声路径必须经 playEnglishAsset，否则 hub 里会先请求
/// /assets/assets/audio/*（404，Web 上不抛错、静默没声音）。
void main() {
  test('lib 内除 english_assets.dart 外不直接用 AssetSource/AudioCache 播放', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('data/english_assets.dart')) continue;
      final text = f.readAsStringSync();
      if (text.contains('AssetSource(') || text.contains('AudioCache(')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
