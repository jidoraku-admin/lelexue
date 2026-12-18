// 通用界面文案（PH-IN-24）：<册根>/data/common-ui.json，代码不写死文案。
import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'physics_assets.dart';

/// 解析通用文案中的某一键；缺键抛 [FormatException]。
String parseCommonText(String raw, String key) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('通用界面文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map || t[key] is! String) {
    throw FormatException('通用界面文案缺少 $key');
  }
  return t[key] as String;
}

Future<String> loadCommonText(
  String key, {
  Future<String> Function(String asset) read = loadPhysicsString,
}) async => parseCommonText(await read(physicsData('common-ui.json')), key);

/// 「关卡数据读取失败」提示：文案读自数据，读不到时留空。
class LevelLoadFailedText extends StatelessWidget {
  const LevelLoadFailedText({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: loadCommonText('levelLoadFailed'),
    builder: (context, s) => Text(s.data ?? ''),
  );
}
