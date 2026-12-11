import 'package:material_ui/material_ui.dart';

import '../domain/concept_animation_002.dart';
import 'story_player_page.dart';

/// 知识点动画 002「告别」页（WBS 7.7，EN-T-037）：可跳过、可重看，不计分。
/// 场景图在 assets/art/concept/002/；配音待 0068 CI 生成，现仅双语字幕。
class ConceptAnimation002Page extends StatelessWidget {
  const ConceptAnimation002Page({super.key, this.playerName = ''});

  final String playerName;

  /// 第 4 镜（Bye!）在树枝场景，其余在小路场景。
  static String artPath(String shot) => shot == 'c2-4'
      ? 'assets/art/concept/002/bg-branch.svg'
      : 'assets/art/concept/002/bg-road.svg';

  /// 配音路径（manifest 中 c2-2～c2-6 有配音，c2-1 无）；音频由 0068 工作流入库，
  /// 缺文件时播放器捕获异常，只显示字幕。
  static String? voicePath(String shot) =>
      shot == 'c2-1' ? null : 'voice/concept/002/$shot.mp3';

  @override
  Widget build(BuildContext context) => StoryPlayerPage(
    title: '告别',
    playerName: playerName,
    segments: const [concept002Segment],
    artPathOf: artPath,
    voiceOf: voicePath,
  );
}
