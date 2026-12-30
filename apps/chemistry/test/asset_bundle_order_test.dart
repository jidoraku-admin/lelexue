import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';

// S-76-e：hub 中资源只在包路径下，首次包路径成功后，后续不再先请求裸路径（避免控制台 404）。
class _Fake extends CachingAssetBundle {
  final calls = <String>[];
  @override
  Future<ByteData> load(String key) async {
    calls.add(key);
    if (!key.startsWith('packages/lelexue_chemistry/')) {
      throw StateError('missing $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }
}

void main() {
  test('包路径首次成功后改为包路径优先', () async {
    ChemistryAssetBundle.resetOrder();
    final fake = _Fake();
    final b = ChemistryAssetBundle(fake);
    await b.load('assets/a.json');
    // 清单（AssetManifest）读不到时才回到先试再退；清单读取本身不算。
    List<String> data() =>
        fake.calls.where((c) => !c.startsWith('AssetManifest')).toList();
    expect(data(), [
      'assets/a.json',
      'packages/lelexue_chemistry/assets/a.json',
    ]);
    fake.calls.clear();
    await b.load('assets/b.json');
    expect(data(), ['packages/lelexue_chemistry/assets/b.json']);
    ChemistryAssetBundle.resetOrder();
  });

  test('打包清单里只有包路径时，第一次就直接读包路径（不先 404 一次）', () async {
    final asked = <String>[];
    final b = ChemistryAssetBundle(
      _ManifestBundle(asked, ['packages/lelexue_chemistry/assets/c.json']),
    );
    ChemistryAssetBundle.resetOrder();
    expect(await b.loadString('assets/c.json'), 'ok');
    expect(asked.where((c) => c.endsWith('c.json')).toList(), [
      'packages/lelexue_chemistry/assets/c.json',
    ]);
    ChemistryAssetBundle.resetOrder();
  });
}

class _ManifestBundle extends AssetBundle {
  _ManifestBundle(this.asked, this.keys);
  final List<String> asked;
  final List<String> keys;
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object>{
        for (final k in keys)
          k: <Object>[
            <String, Object>{'asset': k},
          ],
      })!;
    }
    asked.add(key);
    if (!keys.contains(key)) throw StateError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) async => parser(await load(key));
}
