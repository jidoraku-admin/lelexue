// EN-T-224：hub 内资源只在 packages/lelexue_english/ 前缀下时，英语仍能读到数据。
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';
import 'package:lelexue_english/data/unit_index.dart';

/// 模拟 hub：只认带包前缀的键。
class _HubOnlyBundle extends CachingAssetBundle {
  _HubOnlyBundle(this.files);
  final Map<String, String> files;
  final List<String> asked = [];

  @override
  Future<ByteData> load(String key) async {
    asked.add(key);
    final v = files[key];
    if (v == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(v)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('原路径读不到时改按 packages/lelexue_english/ 读取', () async {
    final hub = _HubOnlyBundle({
      'packages/lelexue_english/assets/audio/audio_index.json': 'hi',
    });
    final s = await EnglishAssetBundle(hub)
        .loadString('assets/audio/audio_index.json');
    expect(s, 'hi');
    final asked = hub.asked.where((k) => k != 'AssetManifest.bin').toList();
    expect(asked.first, 'assets/audio/audio_index.json');
    expect(asked.last, englishPackagedKey('assets/audio/audio_index.json'));
  });

  test('包路径也读不到时抛错，不吞掉', () async {
    final bundle = EnglishAssetBundle(_HubOnlyBundle({}));
    expect(bundle.loadString('assets/x.json'), throwsA(isA<FlutterError>()));
  });

  test('独立运行（无前缀）仍可读 unit 索引', () async {
    expect(await const UnitIndex().load(), isNotEmpty);
  });
}
