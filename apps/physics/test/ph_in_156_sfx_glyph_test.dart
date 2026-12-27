// PH-IN-156：线上第八版走查——数据里不得出现打包字体缺的 ⛰（U+26F0）；音效前缀按资源清单选。
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/audio/audio_sfx_player.dart';
import 'package:lelexue_physics/audio/sfx_cues.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.keys);
  final List<String> keys;
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final m = <String, Object>{
        for (final k in keys)
          k: [
            <String, Object>{'asset': k},
          ],
      };
      return const StandardMessageCodec().encodeMessage(m)!;
    }
    throw FlutterError('no $key');
  }
}

void main() {
  test('关卡数据里没有 ⛰（U+26F0）', () {
    final bad = [
      for (final f in Directory('assets').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.json') &&
            f.readAsStringSync().contains('⛰'))
          f.path,
    ];
    expect(bad, isEmpty);
  });

  test('音效文件在 pubspec 声明的 assets/audio/ 下', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('- assets/audio/'));
    for (final p in kSfxAssets.values) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
  });

  test('独立运行用 assets/，hub 引用用 packages 前缀', () async {
    final k = kSfxAssets[SfxCue.firstCorrect]!;
    expect(await AudioSfxPlayer.resolveSfxPrefix(_Bundle([k])), 'assets/');
    expect(
      await AudioSfxPlayer.resolveSfxPrefix(
        _Bundle(['packages/lelexue_physics/$k']),
      ),
      'packages/lelexue_physics/assets/',
    );
  });
}
