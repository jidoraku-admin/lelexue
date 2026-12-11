import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_001.dart';
import 'story_player_page.dart';

/// 知识点动画 001：问候时段播放页（WBS 7.6，EN-T-036）。
/// 复用故事播放器：可跳过、可重看、不计分；配音音频入库前仅显示双语字幕。
class ConceptAnimation001Page extends StatelessWidget {
  const ConceptAnimation001Page({super.key, this.playerName = ''});

  final String playerName;

  /// 镜头 → 背景/钟面素材（assets/art/concept/001/）。
  static const Map<String, String> _art = {
    'c1-1': 'clock-four.svg',
    'c1-2': 'bg-morning.svg',
    'c1-3': 'bg-afternoon.svg',
    'c1-4': 'bg-evening.svg',
    'c1-5': 'bg-night.svg',
    'c1-6': 'clock-four.svg',
  };

  static String artPath(String shot) {
    final file = _art[shot]!;
    return 'assets/art/concept/001/$file';
  }

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: concept001Segment.title,
    playerName: playerName,
    segments: const [concept001Segment],
    artPathOf: artPath,
    voiceOf: (_) => null,
  );
}
