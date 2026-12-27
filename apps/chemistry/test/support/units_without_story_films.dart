import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

/// 单元清单去掉 storyFilm：单元页顶部不出「看故事」卡片。
///
/// 只拍课菜单等版面的截图测试用它，截图不随接了几部故事片变化
/// （卡片本身见 unit_story_film_test、story_film_status_test）。
/// 只截下单元清单这一个资源，其余资源照常从测试资源目录读取。
void useUnitsWithoutStoryFilms(WidgetTester tester) {
  final key = unitManifestAssetPath;
  final manifest =
      jsonDecode(File(key).readAsStringSync()) as Map<String, dynamic>;
  for (final u in (manifest['units'] as List).cast<Map<String, dynamic>>()) {
    u.remove('storyFilm');
  }
  final stripped = Uint8List.fromList(utf8.encode(jsonEncode(manifest)));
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
    if (plain == key || plain == 'packages/lelexue_chemistry/$key') {
      return Future.value(ByteData.sublistView(stripped));
    }
    return real(message);
  });
  rootBundle.evict(key);
  rootBundle.evict('packages/lelexue_chemistry/$key');
  addTearDown(() {
    // 恢复为不改写的读取，后面的用例照常读真实清单。
    messenger.setMockMessageHandler(
      'flutter/assets',
      dir == null ? null : (message) => real(message!),
    );
    rootBundle.evict(key);
    rootBundle.evict('packages/lelexue_chemistry/$key');
  });
}
