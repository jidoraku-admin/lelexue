// 学习关与知识卡册的界面文案（PH-IN-24）：<册根>/learn/ui.json，代码不写死文案。
import 'dart:convert';

import '../core/physics_assets.dart';

const learnTextKeys = [
  'lessonTitle',
  'progress',
  'replayHint',
  'prev',
  'next',
  'done',
  'checkOk',
  'keypointsTitle',
  'cardEarned',
  'doneTitle',
  'doneBody',
  'donePractice',
  'trySim',
  'albumTitle',
  'albumLocked',
  'albumEmpty',
];

class LearnTexts {
  const LearnTexts(this._t);

  final Map<String, String> _t;

  String operator [](String key) => _t[key]!;

  /// 取文案并替换占位符（花括号包住变量名）。
  String fill(String key, Map<String, Object> vars) {
    var s = _t[key]!;
    vars.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}

/// 解析界面文案；缺键抛 [FormatException]。
LearnTexts parseLearnTexts(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } catch (e) {
    throw FormatException('学习界面文案格式错误：$e');
  }
  final t = root is Map ? root['texts'] : null;
  if (t is! Map) throw const FormatException('学习界面文案缺少 texts');
  for (final k in learnTextKeys) {
    if (t[k] is! String) throw FormatException('学习界面文案缺少 $k');
  }
  return LearnTexts({for (final k in learnTextKeys) k: t[k] as String});
}

Future<LearnTexts> loadLearnTexts({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async => parseLearnTexts(await read(physicsLearn('ui.json')));
