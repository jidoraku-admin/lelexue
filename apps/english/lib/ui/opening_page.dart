import 'package:material_ui/material_ui.dart';

import '../domain/opening_animation.dart';
import 'story_player_page.dart';

/// 开场动画页（WBS 4.1，EN-T-018）：5 镜约 30 秒，可随时跳过，不计分。
/// 镜头图在 assets/art/story/opening/；配音待 6.4，现仅双语字幕。
class OpeningPage extends StatelessWidget {
  const OpeningPage({super.key, this.playerName = ''});

  final String playerName;

  static String artPath(String shot) => 'assets/art/story/opening/$shot.svg';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '开场',
    playerName: playerName,
    segments: const [openingSegment],
    artPathOf: artPath,
    voiceOf: (_) => null,
  );
}
