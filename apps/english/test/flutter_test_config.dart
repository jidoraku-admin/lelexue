import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_editions.dart';

/// 直接从磁盘读 assets/，只用于测试启动时选定缺省册，不碰全局资源包的缓存与顺序判定。
class _DiskBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(File(key).readAsBytesSync()));

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

/// 所有测试默认先选定缺省册（版本与册来自 assets/editions.json，不在代码里写死）。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 浏览器里没有磁盘可读（Web 平台洗牌测试不涉及册路径），只在本机/VM 测试里选定缺省册。
  if (!kIsWeb) await ensureEnglishVolume(bundle: _DiskBundle());
  await testMain();
}
