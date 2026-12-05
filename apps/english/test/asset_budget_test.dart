import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/asset_budget.dart';

void main() {
  test('真实资源在预算内，且没有未被索引引用的音频', () {
    final r = checkAssetBudget(Directory('assets'));
    expect(r.oversizedFiles, isEmpty);
    expect(r.overTotal, isFalse);
    expect(r.unreferencedAudio, isEmpty);
  });

  test('超出总量与单文件上限、未引用音频会被报告', () {
    final dir = Directory.systemTemp.createTempSync('budget');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory('${dir.path}/audio').createSync();
    File('${dir.path}/audio/audio_index.json')
        .writeAsStringSync('{"a": "a.wav"}');
    File('${dir.path}/audio/a.wav').writeAsBytesSync(List.filled(10, 0));
    File('${dir.path}/audio/big.wav').writeAsBytesSync(List.filled(200, 0));
    final r = checkAssetBudget(
      dir,
      budget: const AssetBudget(totalBytes: 100, perFileBytes: 100),
    );
    expect(r.oversizedFiles, ['audio/big.wav']);
    expect(r.unreferencedAudio, ['big.wav']);
    expect(r.overTotal, isTrue);
    expect(r.ok, isFalse);
  });
}
