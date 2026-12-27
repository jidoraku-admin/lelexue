import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';

/// 单元数据去掉 storyFilm：构造「这个单元还没有片子」的测试数据。
///
/// 不依赖真实清单里还有没有待片单元，6 个单元都接上片子后这条测试也照常跑。
/// 只截下 [key] 这一个资源（含 hub 包路径），其余资源照常从测试资源目录读取。
/// 返回改写后的单元数据原文，供用例核对。
String useUnitWithoutStoryFilm(WidgetTester tester, String key) {
  final unit = jsonDecode(File(key).readAsStringSync()) as Map<String, dynamic>;
  unit.remove('storyFilm');
  final text = jsonEncode(unit);
  final stripped = Uint8List.fromList(utf8.encode(text));
  final messenger = tester.binding.defaultBinaryMessenger;

  // flutter test 设了测试资源目录时，默认就是按这个目录读资源（与框架的默认读取一致）；
  // 没设时资源由引擎提供，交回原来的通道。
  final dir = Platform.environment['UNIT_TEST_ASSETS'];
  Future<ByteData?> real(ByteData message) async {
    if (dir == null) return messenger.delegate.send('flutter/assets', message);
    final asked = utf8.decode(
      message.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes),
    );
    for (final p in ['$dir/$asked', '$dir/${Uri.decodeFull(asked)}']) {
      final f = File(p);
      if (f.existsSync()) return ByteData.sublistView(f.readAsBytesSync());
    }
    return null;
  }

  messenger.setMockMessageHandler('flutter/assets', (message) {
    final asked = utf8.decode(
      message!.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes),
    );
    final plain = Uri.decodeFull(asked);
    if (plain == key || plain == englishPackagedKey(key)) {
      return Future.value(ByteData.sublistView(stripped));
    }
    return real(message);
  });
  englishBundle.evict(key);
  addTearDown(() {
    // 恢复为不改写的读取，后面的用例照常读真实单元数据。
    messenger.setMockMessageHandler(
      'flutter/assets',
      dir == null ? null : (message) => real(message!),
    );
    englishBundle.evict(key);
  });
  return text;
}
