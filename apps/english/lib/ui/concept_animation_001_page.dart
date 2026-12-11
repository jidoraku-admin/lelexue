import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_001.dart';
import 'story_player_page.dart';

/// 知识点动画讲解 001：问候时段页（WBS 7.6，EN-T-036）。
/// 复用故事播放器：可随时跳过、可重看、不计分；配音音频入库前仅显示双语字幕。
class ConceptAnimation001Page extends StatelessWidget {
  const ConceptAnimation001Page({super.key, this.playerName = ''});

  final String playerName;

  static const _base = 'assets/art/concept/001';

  /// 镜头 → 背景图：第 1、6 镜用钟面，第 2～5 镜依次为早、午、晚、夜。
  static const _shotArt = {
    'c1-1': 'clock-four.svg',
    'c1-2': 'bg-morning.svg',
    'c1-3': 'bg-afternoon.svg',
    'c1-4': 'bg-evening.svg',
    'c1-5': 'bg-night.svg',
    'c1-6': 'clock-four.svg',
  };

  static String artPath(String shot) => '$_base/${_shotArt[shot]}';

  /// 配音路径（相对 assets/）；c1-1 无配音。音频入库前播放器捕获异常，只显示字幕。
  static String? voicePath(String shot) =>
      shot == 'c1-1' ? null : 'voice/concept/001/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '问候时段',
    playerName: playerName,
    segments: const [concept001Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
