import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import 'asset_paths.dart';

/// 一章剧情正文（CH-03-g：章号取自数据，不写死）。
class StoryChapter {
  const StoryChapter({
    required this.chapter,
    required this.lesson,
    required this.lines,
    this.voiceStale = false,
    this.voicePending = const {},
  });

  factory StoryChapter.fromJson(Map<String, dynamic> json) => StoryChapter(
    chapter: json['chapter'] as int,
    lesson: json['lesson'] as String,
    lines: (json['lines'] as List).cast<String>(),
    voiceStale: json['voiceStale'] == true,
    voicePending: {
      for (final n in (json['voicePending'] as List? ?? const [])) n as int,
    },
  );

  final int chapter;
  final String lesson;
  final List<String> lines;

  /// 剧情文字已重写、配音待重新生成（决定 0080）：为 true 时暂不播放旧配音。
  /// 重新生成并入库后在章数据里去掉该字段。
  final bool voiceStale;

  /// 配音未通过核对、暂不播放的句号（从 1 起）。
  final Set<int> voicePending;
}

/// 剧情资源键，按章号生成；先带包前缀（hub 依赖引用），再不带。
List<String> storyAssetKeys(
  int chapter, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-story-ch$chapter.json',
  edition: edition,
  volume: volume,
);

Future<StoryChapter> loadStoryChapter(
  int chapter, [
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in storyAssetKeys(chapter, edition: edition, volume: volume)) {
    try {
      final raw = await b.loadString(key);
      return StoryChapter.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}
