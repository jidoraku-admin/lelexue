import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_003.dart';
import 'story_player_page.dart';

/// 知识点动画 003「打招呼」页（WBS 7.8，EN-T-038）：可跳过、可重看，不计分。
/// 场景图在 assets/art/concept/003/；配音在 assets/voice/concept/003/（决定 0068），并配双语字幕。
class ConceptAnimation003Page extends StatelessWidget {
  const ConceptAnimation003Page({super.key, this.playerName = ''});

  final String playerName;

  /// 第 4 镜（Hi!）在树下场景，其余在小路场景。
  static String artPath(String shot) => shot == 'c3-4'
      ? 'assets/art/concept/003/bg-tree.svg'
      : 'assets/art/concept/003/bg-path.svg';

  /// 配音路径（manifest 中 c3-2～c3-6 有配音，c3-1 无）；音频由 0068 工作流入库，
  /// 缺文件时播放器捕获异常，只显示字幕。
  static String? voicePath(String shot) =>
      shot == 'c3-1' ? null : 'voice/concept/003/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '打招呼',
    playerName: playerName,
    segments: const [concept003Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
