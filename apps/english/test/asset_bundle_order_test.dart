import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';

// S-76-e：hub 中资源只在包路径下，首次包路径成功后，后续不再先请求裸路径（避免控制台 404）。
class _Fake extends CachingAssetBundle {
  final calls = <String>[];
  @override
  Future<ByteData> load(String key) async {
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
}
