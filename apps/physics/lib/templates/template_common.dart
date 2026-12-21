// 第二轮模板公共骨架（PH-IN-39，依 round2/briefs/r1-templates.md §1）。
// 无界面依赖，供 T1–T6 共用。原创内容。

/// practice：练习版；readOnly：嵌入学习屏，不判定、不回调成果。
enum TemplateMode { practice, readOnly }

/// 一次「做成了」的结果，只含非个人信息。
class TemplateResult {
  const TemplateResult({
    required this.templateId,
    required this.sceneId,
    required this.hit,
    this.misses = 0,
  });

  /// 't1' ~ 't6'。
  final String templateId;
  final String sceneId;
  final bool hit;

  /// 本场景连续没做成的次数，用于自动降档（0081 第⑤条）。
  final int misses;
}

typedef TemplateDone = void Function(TemplateResult r);

abstract class TemplateData {
  String get id;

  /// 文案键表，缺键抛 FormatException。
  Map<String, String> get texts;
}

/// 连续没做成 2 次降一档（与 tierAfterMisses 同口径），不低于 [minTier]。
int tierAfterMissesGeneric(int tier, int misses, {int minTier = 0}) =>
    (misses >= 2 && tier > minTier) ? tier - 1 : tier;

/// 从 JSON 根取出 texts 并按键表校验；缺键抛 FormatException。
Map<String, String> parseTexts(Object? root, List<String> keys, String label) {
  final raw = root is Map ? root['texts'] : null;
  if (raw is! Map) throw FormatException('$label：缺少 texts');
  final texts = {
    for (final e in raw.entries)
      if (e.value is String) e.key as String: e.value as String,
  };
  for (final k in keys) {
    if ((texts[k] ?? '').isEmpty) throw FormatException('$label：texts 缺少 $k');
  }
  return texts;
}
