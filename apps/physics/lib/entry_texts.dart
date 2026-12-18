// 入口页提示文案（PH-IN-24）：<册根>/data/entry-ui.json，代码不写死文案。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'core/physics_assets.dart';

const entryTextKeys = [
  'levelsLoadFailed',
  'questionsLoadFailed',
  'bossClosed',
];

/// 解析入口页文案；缺键抛 [FormatException]。
Map<String, String> parseEntryTexts(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('入口页文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('入口页文案缺少 texts');
  for (final k in entryTextKeys) {
    if (t[k] is! String) throw FormatException('入口页文案缺少 $k');
  }
  return {for (final k in entryTextKeys) k: t[k] as String};
}

Future<Map<String, String>> loadEntryTexts({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async => parseEntryTexts(await read(physicsData('entry-ui.json')));

/// 按键显示入口页文案；读取前或失败时显示空串。
class EntryText extends StatelessWidget {
  const EntryText(this.textKey, {super.key});

  final String textKey;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>>(
    future: loadEntryTexts(),
    builder: (context, t) => Text(t.hasData ? t.data![textKey]! : ''),
  );
}
