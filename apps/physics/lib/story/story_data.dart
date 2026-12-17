// 动画故事脚本数据读取（PH-IN-24 · E2，决定 0082 第 9～12 条）：
// 分镜与台词在 assets/data/story/<id>.json，代码只留解析与读取，不含故事内容。
import 'dart:convert';

import '../core/physics_assets.dart';
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

/// 故事数据格式错误，信息中写明出错的字段。
class StoryFormatException implements Exception {
  const StoryFormatException(this.message);
  final String message;
  @override
  String toString() => 'StoryFormatException: $message';
}

/// 解析故事数据文件：根节点含 `segments` 列表。
List<StorySegment> parseStorySegments(String source) {
  final Object? root;
  try {
    root = jsonDecode(source);
  } on FormatException catch (e) {
    throw StoryFormatException('不是合法 JSON：${e.message}');
  }
  if (root is! Map<String, dynamic>) {
    throw const StoryFormatException('根节点必须是对象');
  }
  final raw = root['segments'];
  if (raw is! List || raw.isEmpty) {
    throw const StoryFormatException('缺少 segments 列表');
  }
  return [
    for (final s in raw)
      if (s is Map<String, dynamic>)
        _segment(s)
      else
        throw const StoryFormatException('segments 元素必须是对象'),
  ];
}

StorySegment _segment(Map<String, dynamic> m) {
  final id = _str(m, 'id');
  final shots = m['shots'];
  if (shots is! List || shots.isEmpty) {
    throw StoryFormatException('$id：缺少 shots 列表');
  }
  return StorySegment(id, _str(m, 'title'), _str(m, 'level'), [
    for (final s in shots)
      if (s is Map<String, dynamic>)
        StoryShot(
          _str(s, 'state'),
          _int(s, 'seconds'),
          _str(s, 'scene'),
          _str(s, 'subtitle'),
          _lamp(_str(s, 'lamp')),
        )
      else
        throw StoryFormatException('$id：shots 元素必须是对象'),
  ]);
}

LampState _lamp(String name) {
  for (final v in LampState.values) {
    if (v.name == name) return v;
  }
  throw StoryFormatException('未知的 lamp 状态：$name');
}

String _str(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! String || v.isEmpty) {
    throw StoryFormatException('$key 必须是非空字符串');
  }
  return v;
}

int _int(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! int || v < 1) throw StoryFormatException('$key 必须是正整数');
  return v;
}

/// 读取并解析某个故事数据文件。
Future<List<StorySegment>> loadStorySegments(String asset) =>
    loadPhysicsString(asset).then(parseStorySegments);
