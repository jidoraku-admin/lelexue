import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/story_player.dart';

/// 一镜的素材：分镜图与配音（配音可能没有，例如无台词镜头与玩家名镜头）。
class ShotAsset {
  const ShotAsset({required this.art, this.voice});
  final String art;
  final String? voice;
}

/// 故事数据：字幕分段 + 每镜素材，来自 assets/data/story_u1.json（依据分镜脚本 6.1）。
class StoryData {
  const StoryData({required this.segments, required this.assets});
  final List<StorySegment> segments;
  final Map<String, ShotAsset> assets;

  /// 解析 JSON；素材是否存在由 [hasVoice] 判断（默认认为 6.4 的镜号都有）。
  factory StoryData.fromJson(
    Map<String, dynamic> json, {
    bool Function(String shot)? hasVoice,
  }) {
    final segments = <StorySegment>[];
    final assets = <String, ShotAsset>{};
    for (final s in (json['segments'] as List).cast<Map<String, dynamic>>()) {
      final cues = <SubtitleCue>[];
      for (final c in (s['cues'] as List).cast<Map<String, dynamic>>()) {
        final shot = c['shot'] as String;
        final en = (c['en'] as String?) ?? '';
        cues.add(
          SubtitleCue(
            shot: shot,
            duration: Duration(seconds: c['sec'] as int),
            en: en,
            zh: (c['zh'] as String?) ?? '',
          ),
        );
        // 玩家名镜头不预生成音频（只显示字幕）；无英文台词也无配音。
        final voiced =
            en.isNotEmpty &&
            !en.contains('___') &&
            (hasVoice?.call(shot) ?? true);
        assets[shot] = ShotAsset(
          art: 'assets/art/story/u1/$shot.svg',
          voice: voiced ? 'voice/u1/$shot.mp3' : null,
        );
      }
      segments.add(StorySegment(title: s['title'] as String, cues: cues));
    }
    return StoryData(segments: segments, assets: assets);
  }

  static Future<StoryData> loadU1() async {
    final raw = await rootBundle.loadString('assets/data/story_u1.json');
    return StoryData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
