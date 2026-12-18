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

/// 解析通用文案全部键值（供启动时缓存）。
Map<String, String> parseCommonTexts(String raw) {
  final root = jsonDecode(raw);
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('通用界面文案缺少 texts');
  return {
    for (final e in t.entries)
      if (e.value is String) e.key as String: e.value as String,
  };
}

Future<String> loadCommonText(
  String key, {
  Future<String> Function(String asset) read = loadPhysicsString,
}) async {
  final raw = await read(physicsData('common-ui.json'));
  final text = parseCommonText(raw, key);
  CommonText.cached ??= parseCommonTexts(raw);
  return text;
}

/// 通用文案控件：按键读自数据，读到前或读不到时留空。
class CommonText extends StatelessWidget {
  const CommonText(this.textKey, {super.key, this.args = const {}});

  final String textKey;

  /// 占位符代入：把文案中的 {名} 换成对应值。
  final Map<String, String> args;

  String _fill(String t) => args.entries.fold(
    t,
    (a, e) => a.replaceAll('{${e.key}}', e.value),
  );

  /// 已加载的通用文案（整份 texts）；加载后同步取值，测试在启动时注入。
  static Map<String, String>? cached;

  @override
  Widget build(BuildContext context) {
    final hit = cached?[textKey];
    if (hit != null) return Text(_fill(hit));
    return FutureBuilder<String>(
      future: loadCommonText(textKey),
      builder: (context, s) => Text(_fill(s.data ?? '')),
    );
  }
}

/// 「关卡数据读取失败」提示：文案读自数据，读不到时留空。
class LevelLoadFailedText extends CommonText {
  const LevelLoadFailedText({super.key}) : super('levelLoadFailed');
}

/// 「题目数据读取失败」提示：文案读自数据，读不到时留空。
class QuestionLoadFailedText extends CommonText {
  const QuestionLoadFailedText({super.key}) : super('questionLoadFailed');
}
