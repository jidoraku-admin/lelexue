// 假册资源注入（换册自动测试用）：假册只存在于 test/fixtures/fake_volume，不进 pubspec、不进产品包。
// 读取规则：`assets/editions.json` 换成含假册的版本；`assets/tst/g8a/**` 先找假册文件，
// 缺的界面文案文件（*-ui.json）回落到八年级上册同名文件；其他资源照常从磁盘读。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const fakeEdition = 'tst';
const fakeVolume = 'g8a';
const _fakeRoot = 'assets/$fakeEdition/$fakeVolume/';
const _fixtureRoot = 'test/fixtures/fake_volume/';

String fakeEditionsJson() {
  final real = jsonDecode(File('assets/editions.json').readAsStringSync())
      as Map<String, dynamic>;
  (real['editions'] as List).add({
    'code': fakeEdition,
    'name': '试验版（假）',
    'grades': [
      {
        'grade': 8,
        'name': '八年级',
        'stage': 'junior',
        'volumes': [
          {
            'code': fakeVolume,
            'name': '上册（假）',
            'catalog': '$fakeEdition/$fakeVolume/data/catalog.json',
            'status': 'published',
          },
        ],
      },
    ],
  });
  return jsonEncode(real);
}

Uint8List? _bytesFor(String key) {
  if (key == 'assets/editions.json') {
    return Uint8List.fromList(utf8.encode(fakeEditionsJson()));
  }
  if (key.startsWith(_fakeRoot)) {
    final rest = key.substring(_fakeRoot.length);
    final fixture = File('$_fixtureRoot$_fakeRoot$rest');
    if (fixture.existsSync()) return fixture.readAsBytesSync();
    if (rest.endsWith('-ui.json') || rest == 'learn/ui.json') {
      final fallback = File('assets/pep/g8a/$rest');
      if (fallback.existsSync()) return fallback.readAsBytesSync();
    }
    return null;
  }
  if (key.startsWith('AssetManifest') || key == 'FontManifest.json') return null;
  final f = File(key);
  return f.existsSync() ? f.readAsBytesSync() : null;
}

/// 在当前测试里装上假册资源；测试结束自动卸载。
void installFakeVolumeAssets(TestWidgetsFlutterBinding binding) {
  binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (
    ByteData? message,
  ) async {
    final key = Uri.decodeFull(
      utf8.decode(
        message!.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes),
      ),
    );
    final bytes = _bytesFor(key);
    if (bytes == null) return null;
    return ByteData.sublistView(bytes);
  });
  addTearDown(
    () => binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', null),
  );
}
