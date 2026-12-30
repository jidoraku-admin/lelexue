import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';

// S-76-e：hub 中资源只在包路径下，首次包路径成功后，后续不再先请求裸路径（避免控制台 404）。
class _Fake extends CachingAssetBundle {
  final calls = <String>[];
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') throw StateError('no manifest'); // 不记入请求
    calls.add(key);
    if (!key.startsWith('packages/lelexue_english/')) {
      throw StateError('missing $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }
}

void main() {
  test('包路径首次成功后改为包路径优先', () async {
    EnglishAssetBundle.resetOrder();
    final fake = _Fake();
    final b = EnglishAssetBundle(fake);
    await b.load('assets/a.json');
    expect(fake.calls, [
      'assets/a.json',
      'packages/lelexue_english/assets/a.json',
    ]);
    fake.calls.clear();
    await b.load('assets/b.json');
    expect(fake.calls, ['packages/lelexue_english/assets/b.json']);
    EnglishAssetBundle.resetOrder();
  });

  test('资源清单里只有包路径（hub 形态）：第一个请求就用包路径，没有裸路径 404', () async {
    EnglishAssetBundle.resetOrder();
    final calls = <String>[];
    final manifest = const StandardMessageCodec().encodeMessage(
      <String, Object>{
        'packages/lelexue_english/assets/audio/audio_index.json': <Object>[
          <String, Object>{
            'asset': 'packages/lelexue_english/assets/audio/audio_index.json',
          },
        ],
      },
    )!;
    final fake = _Manifest(calls, manifest);
    final b = EnglishAssetBundle(fake);
    await b.load('assets/audio/audio_index.json');
    expect(calls, ['packages/lelexue_english/assets/audio/audio_index.json']);
    EnglishAssetBundle.resetOrder();
  });

  test('资源清单里有裸路径（独立运行）：照旧先读裸路径', () async {
    EnglishAssetBundle.resetOrder();
    final calls = <String>[];
    final manifest = const StandardMessageCodec().encodeMessage(
      <String, Object>{
        'assets/audio/audio_index.json': <Object>[
          <String, Object>{'asset': 'assets/audio/audio_index.json'},
        ],
      },
    )!;
    final b = EnglishAssetBundle(_Manifest(calls, manifest));
    await b.load('assets/audio/audio_index.json');
    expect(calls, ['assets/audio/audio_index.json']);
    EnglishAssetBundle.resetOrder();
  });
}

class _Manifest extends CachingAssetBundle {
  _Manifest(this.calls, this.manifest);
  final List<String> calls;
  final ByteData manifest;
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') return manifest;
    calls.add(key);
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }
}
