// EN-T-700：hub 形态下英语配音第一次请求就用包前缀，不再先 404。
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';

class _ManifestBundle extends CachingAssetBundle {
  _ManifestBundle(this.keys);
  final List<String> keys;
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final m = <String, Object>{
        for (final k in keys)
          k: [
            {'asset': k},
          ],
      };
      return const StandardMessageCodec().encodeMessage(m)!;
    }
    throw FlutterError('missing $key');
  }
}

void main() {
  setUp(EnglishAssetBundle.resetOrder);

  test('hub 形态：首次即包前缀', () async {
    final b = _ManifestBundle([
      'packages/lelexue_english/assets/audio/audio_index.json',
    ]);
    expect(
      await englishAudioPrefix(bundle: b),
      'packages/lelexue_english/assets/',
    );
  });

  test('独立运行：默认 assets/ 前缀', () async {
    final b = _ManifestBundle(['assets/audio/audio_index.json']);
    expect(await englishAudioPrefix(bundle: b), 'assets/');
  });
}
