import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_004.dart';
import 'story_player_page.dart';

/// 知识点动画 004「询问名字」页（WBS 7.9，EN-T-039）：可跳过、可重看，不计分。
/// 场景图在 assets/art/concept/004/；配音音频入库前仅显示双语字幕。
class ConceptAnimation004Page extends StatelessWidget {
  const ConceptAnimation004Page({super.key, this.playerName = ''});

  final String playerName;

  /// 第 5 镜换到街角场景，其余在广场。
  static String artPath(String shot) => shot == 'c4-5'
      ? 'assets/art/concept/004/bg-corner.svg'
      : 'assets/art/concept/004/bg-plaza.svg';

  /// 配音路径；manifest 只含 c4-2～c4-5、c4-7，c4-1 与 c4-6 无配音。
  /// 缺文件时播放器捕获异常，只显示字幕。
  static const _silentShots = {'c4-1', 'c4-6'};
  static String? voicePath(String shot) =>
      _silentShots.contains(shot) ? null : 'voice/concept/004/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '询问名字',
    playerName: playerName,
    segments: const [concept004Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
