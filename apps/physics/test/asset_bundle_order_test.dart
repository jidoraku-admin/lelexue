import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';

// S-76-e：hub 中资源只在包路径下，首次包路径成功后，后续不再先请求裸路径（避免控制台 404）。
class _Fake extends CachingAssetBundle {
  final calls = <String>[];
  @override
  Future<ByteData> load(String key) async {
    calls.add(key);
    if (!key.startsWith('packages/lelexue_physics/')) {
      throw StateError('missing $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }
}

void main() {
  test('包路径首次成功后改为包路径优先', () async {
    PhysicsAssetBundle.resetOrder();
    final fake = _Fake();
    final b = PhysicsAssetBundle(fake);
    await b.load('assets/a.json');
    expect(fake.calls, [
      'assets/a.json',
      'packages/lelexue_physics/assets/a.json',
    ]);
    fake.calls.clear();
    await b.load('assets/b.json');
    expect(fake.calls, ['packages/lelexue_physics/assets/b.json']);
    PhysicsAssetBundle.resetOrder();
  });

  test('资源清单只在根目录：包路径优先后也不请求包路径下的清单（不再 404）', () async {
    PhysicsAssetBundle.resetOrder();
    final fake = _RootManifest();
    final b = PhysicsAssetBundle(fake);
    await b.load('assets/a.json'); // 先成功一次包路径，进入包路径优先
    fake.calls.clear();
    await b.load('AssetManifest.bin.json');
    expect(fake.calls, ['AssetManifest.bin.json']);
    PhysicsAssetBundle.resetOrder();
  });
}

class _RootManifest extends CachingAssetBundle {
  final calls = <String>[];
  @override
  Future<ByteData> load(String key) async {
    calls.add(key);
    final ok =
        key.startsWith('packages/lelexue_physics/assets/') ||
        key == 'AssetManifest.bin.json';
    if (!ok) throw StateError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('ok')));
  }
}
