// 灯灯气泡文案（PH-IN-24）：<册根>/data/lamp-ui.json，代码不写死文案。
import 'dart:convert';

import '../core/physics_assets.dart';

const lampTextKeys = [
  'askWrong',
  'correct',
  'levelPass',
  'idleHint',
  'bubbleClose',
];

class LampTexts {
  const LampTexts(this._t);

  final Map<String, String> _t;

  String operator [](String key) => _t[key]!;

  /// 换掉其中几条（如某一关自己的待机提示、答错追问），其余沿用。
  LampTexts withOverrides(Map<String, String> o) => LampTexts({..._t, ...o});

  /// 取文案并替换占位符（花括号包住变量名）。
  String fill(String key, Map<String, Object> vars) {
    var s = _t[key]!;
    vars.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}

/// 解析灯灯文案；缺键抛 [FormatException]。
LampTexts parseLampTexts(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('灯灯文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('灯灯文案缺少 texts');
  for (final k in lampTextKeys) {
    if (t[k] is! String) throw FormatException('灯灯文案缺少 $k');
  }
  return LampTexts({for (final k in lampTextKeys) k: t[k] as String});
}

Future<LampTexts> loadLampTexts({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async => parseLampTexts(await read(physicsData('lamp-ui.json')));
