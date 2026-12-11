import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_006.dart';
import 'story_player_page.dart';

/// 知识点动画 006「互相介绍」页（WBS 7.11，EN-T-041）：可跳过、可重看，不计分。
/// 场景图在 assets/art/concept/006/；配音音频入库前仅显示双语字幕。
/// 玩家名只在本地替换（第 7 镜），不上传、不写日志。
class ConceptAnimation006Page extends StatelessWidget {
  const ConceptAnimation006Page({super.key, this.playerName = ''});

  final String playerName;

  /// 7 镜共用栗子镇广场场景。
  static String artPath(String shot) => 'assets/art/concept/006/bg-plaza.svg';

  /// 配音路径；manifest 只含 c6-2～c6-6，c6-1 与 c6-7 无配音
  /// （第 7 镜玩家名不预录）。缺文件时播放器捕获异常，只显示字幕。
  static const _silentShots = {'c6-1', 'c6-7'};
  static String? voicePath(String shot) =>
      _silentShots.contains(shot) ? null : 'voice/concept/006/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '互相介绍',
    playerName: playerName,
    segments: const [concept006Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
