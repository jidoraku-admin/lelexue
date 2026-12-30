// 物理入口页（章列表）的界面文案（PH-IN-24）：<册根>/data/hub-ui.json，代码不写死文案。
import 'dart:convert';

import 'core/physics_assets.dart';

const hubTextKeys = [
  'title',
  'level',
  'levelUp',
  'album',
  'progress',
  'loadFailed',
  'chapterLocked',
  'badge',
  'bossPassed',
  'levelReadFailed',
  'learnStep',
  'doneSuffix',
  'clearedSuffix',
  'lockedPrevSuffix',
  'learnFirstSuffix',
  'reviewLabel',
  'reviewSection',
  'trySimTitle',
  'trySimDone',
  'lampLearn',
  'lampPractice',
  'lampDare',
  'lessonSteps',
  'unitLearned',
  'statusDone',
  'statusLocked',
  'settleRecogPass',
  'settleRecogFail',
  'settleAppPass',
  'settleAppFail',
  'firstClearLabel',
  'badgePreviewLabel',
  'lampMascotLabel',
  'speedUnitAliasesMps',
  'speedUnitAliasesKmh',
  'listSeparator',
  'firstPageTitleSuffix',
  'titleJoiner',
  'bulletPrefix',
  'lessonNumberedTitle',
];

class HubTexts {
  const HubTexts(this._t);

  final Map<String, String> _t;

  /// 已加载的入口页文案；未加载为 null（入口读取后缓存，测试在启动时注入）。
  static HubTexts? cached;

  String operator [](String key) => _t[key]!;

  /// 取文案并替换占位符（花括号包住变量名）。
  String fill(String key, Map<String, Object> vars) {
    var s = _t[key]!;
    vars.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}

/// 标题各段之间的连接符（数据 titleJoiner；未加载时退回空格）。
String get hubTitleJoiner => HubTexts.cached?['titleJoiner'] ?? ' ';

/// 列表项前缀（数据 bulletPrefix；未加载时为空）。
String get hubBullet => HubTexts.cached?['bulletPrefix'] ?? '';

/// 解析入口页文案；缺键抛 [FormatException]。
HubTexts parseHubTexts(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('入口页文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('入口页文案缺少 texts');
  for (final k in hubTextKeys) {
    if (t[k] is! String) throw FormatException('入口页文案缺少 $k');
  }
  return HubTexts({for (final k in hubTextKeys) k: t[k] as String});
}

Future<HubTexts> loadHubTexts({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async {
  final t = parseHubTexts(await read(physicsData('hub-ui.json')));
  HubTexts.cached = t;
  return t;
}
