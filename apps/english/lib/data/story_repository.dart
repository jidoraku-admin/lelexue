import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/story_player.dart';

/// 从 assets/data/story_u1.json 读取 Unit 1 故事段（分镜 6.1 的 5 段 29 镜）。
/// 字幕与时长与 docs/product/english-u1-storyboard.md 一致。
class StoryRepository {
  const StoryRepository();

  static const u1Path = 'assets/data/story_u1.json';

  Future<List<StorySegment>> load([String path = u1Path]) async =>
      parse(await rootBundle.loadString(path));

  static List<StorySegment> parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final s in (j['segments'] as List).cast<Map<String, dynamic>>())
        StorySegment(
          title: s['title'] as String,
          cues: [
            for (final c in (s['cues'] as List).cast<Map<String, dynamic>>())
              SubtitleCue(
                shot: c['shot'] as String,
                duration: Duration(seconds: c['seconds'] as int),
                en: c['en'] as String,
                zh: c['zh'] as String,
              ),
          ],
        ),
    ];
  }

  /// 镜头图与配音的资源路径（图内无文字；部分镜头无配音）。
  /// 开场镜头（open-N，EN-T-018）放在 story/opening/，其余为 Unit 1 镜头。
  static String artPath(String shot) => shot.startsWith('open-')
      ? 'assets/art/story/opening/$shot.svg'
      : 'assets/art/story/u1/$shot.svg';
  static String voiceName(String shot) => 'voice/u1/$shot.mp3';
}
