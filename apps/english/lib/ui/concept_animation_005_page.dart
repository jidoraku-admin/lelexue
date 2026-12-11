import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_005.dart';
import 'story_player_page.dart';

/// 知识点动画 005「自我介绍」页（WBS 7.10，EN-T-040）：可跳过、可重看，不计分。
/// 场景图在 assets/art/concept/005/；配音音频入库前仅显示双语字幕。
/// 玩家名只在本地替换（第 6 镜），不上传、不写日志。
class ConceptAnimation005Page extends StatelessWidget {
  const ConceptAnimation005Page({super.key, this.playerName = ''});

  final String playerName;

  /// 7 镜共用栗子镇广场场景。
  static String artPath(String shot) => 'assets/art/concept/005/bg-square.svg';

  /// 配音路径；manifest 只含 c5-2～c5-5、c5-7，c5-1 与 c5-6 无配音
  /// （第 6 镜玩家名不预录）。缺文件时播放器捕获异常，只显示字幕。
  static const _silentShots = {'c5-1', 'c5-6'};
  static String? voicePath(String shot) =>
      _silentShots.contains(shot) ? null : 'voice/concept/005/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '自我介绍',
    playerName: playerName,
    segments: const [concept005Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
