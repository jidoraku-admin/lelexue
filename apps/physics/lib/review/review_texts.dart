// 复习界面文案（PH-IN-24）：<册根>/data/review-ui.json，代码不写死文案。
import 'dart:convert';

import '../core/physics_assets.dart';

const reviewTextKeys = [
  'title',
  'empty',
  'cardTitle',
  'right',
  'wrong',
  'next',
  'done',
  'cardResult',
  'recycleEntry',
  'recycleTitle',
  'recycleDone',
  'recycleHint',
  'recycleProgress',
  'pairTitle',
  'pairHint',
  'pairWrong',
  'pairDone',
  'pairContinue',
  'loadFailed',
];

class ReviewTexts {
  const ReviewTexts(this._t);

  final Map<String, String> _t;

  String operator [](String key) => _t[key]!;

  /// 取文案并替换占位符（花括号包住变量名）。
  String fill(String key, Map<String, Object> vars) {
    var s = _t[key]!;
    vars.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}

/// 解析复习界面文案；缺键抛 [FormatException]。
ReviewTexts parseReviewTexts(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('复习界面文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('复习界面文案缺少 texts');
  for (final k in reviewTextKeys) {
    if (t[k] is! String) throw FormatException('复习界面文案缺少 $k');
  }
  return ReviewTexts({for (final k in reviewTextKeys) k: t[k] as String});
}

Future<ReviewTexts> loadReviewTexts({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async => parseReviewTexts(await read(physicsData('review-ui.json')));
