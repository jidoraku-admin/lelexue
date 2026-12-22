// CH-88：把本科每课讲解数据（chinese-explain-clips.json，CH-85）转成共通讲解播放器（S-63-c）要的 ExplainLesson。
// 只做数据转换，不含课本原文；成片未出或未人看时，播放器自动走文字讲解兜底。
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared/explain/explain.dart';

import 'asset_paths.dart';

/// 讲解数据文件的资源键。
List<String> explainAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-explain-clips.json',
  edition: edition,
  volume: volume,
);

/// 解析为「课号 → 讲解」。每课取 lessons[].clips 引用的第一条可用片（A 片：读句想画面）的三问与片段；
/// 坏条目跳过，不抛错。课号取 lessonId 里 `-l<N>`（如 u2-l7 → 7）。
Map<int, ExplainLesson> parseChineseExplain(Map<String, dynamic> data) {
  final byId = <String, Map<String, dynamic>>{
    for (final c in (data['clips'] as List? ?? const []))
      if (c is Map && c['id'] is String)
        c['id'] as String: Map<String, dynamic>.from(c),
  };
  final out = <int, ExplainLesson>{};
  for (final l in (data['lessons'] as List? ?? const [])) {
    if (l is! Map) continue;
    final lessonId = l['lessonId'];
    final no = lessonId is String
        ? int.tryParse(RegExp(r'-l(\d+)$').firstMatch(lessonId)?.group(1) ?? '')
        : null;
    if (no == null) continue;
    for (final ref in (l['clips'] as List? ?? const [])) {
      final c = byId[ref];
      if (c == null) continue;
      final clip = c['clip'] is Map ? c['clip'] as Map : const {};
      final lesson = ExplainLesson.tryFromJson({
        'lessonId': lessonId,
        'title': '${l['title'] ?? '本课'}：讲一讲',
        'script': c['three'],
        'clips': [
          {
            'id': c['id'],
            'lessonId': lessonId,
            'scriptPath': '',
            // 占位成片不播放：videoPath 留空，文字讲解兜底。
            'videoPath': clip['filePlaceholder'] == true
                ? ''
                : (clip['file'] ?? ''),
            'durationSec': clip['maxSeconds'] ?? 0,
            'captions': c['voiceover'] ?? const [],
          },
        ],
      });
      if (lesson != null) {
        out[no] = lesson;
        break;
      }
    }
  }
  return out;
}

/// 读取并解析；没有数据或读取失败时返回空表（页面只是没有讲解块，不拦学习）。
Future<Map<int, ExplainLesson>> loadChineseExplain([
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  for (final key in explainAssetKeys(edition: edition, volume: volume)) {
    try {
      return parseChineseExplain(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const {};
}
