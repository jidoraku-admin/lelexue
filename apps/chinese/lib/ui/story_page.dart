// CH-72：外框改共通 v2 LessonScaffold，继续按钮改 LxButton。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxButton, LxColors;

import '../audio/guarded_play.dart';
import '../data/asset_paths.dart';
import '../data/story_loader.dart';
import '../feedback_entry.dart';

/// 剧情配音播放（CH-03-f）：播放失败走 AudioFailureReporter（日志加提示），不再静默。
class StoryVoice {
  /// 测试环境没有音频插件时可关闭。
  static bool enabled = true;

  AudioPlayer? _player;

  Future<void> play(
    int chapter,
    int line, {
    bool stale = false,
    Set<int> pending = const {},
    String edition = defaultChineseEdition,
    String volume = defaultChineseVolume,
  }) async {
    if (!enabled || stale || pending.contains(line + 1)) return;
    final dir = chineseVolumeDir(edition: edition, volume: volume);
    final file =
        '$dir/voice/ch$chapter/ch$chapter-${(line + 1).toString().padLeft(2, '0')}.mp3';
    final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
    await playGuarded(p, '剧情配音 第$chapter章第${line + 1}句', file);
  }

  void dispose() => _player?.dispose();
}

/// 剧情界面：逐句推进，{玩家} 占位符替换为 [playerName]。
class StoryPage extends StatefulWidget {
  const StoryPage({
    super.key,
    required this.chapter,
    this.title,
    this.playerName = '小朋友',
    this.onFinished,
    this.then,
    this.edition = defaultChineseEdition,
    this.volume = defaultChineseVolume,
  });

  /// 版本、册编码，决定配音与插画所在的 `assets/<版本>/<册>/`，缺省当前册。
  final String edition;
  final String volume;

  final StoryChapter chapter;

  /// 页头标题（由入口按目录数据给出）；为空时显示章号。
  final String? title;
  final String playerName;

  /// 资源包名：hub 引用时为 lelexue_chinese；测试中可设为 null 读本包资源。
  static String? artPackage = 'lelexue_chinese';
  final VoidCallback? onFinished;

  /// 读完最后一句后接着进入的练习页（如词卡拖拼）；为空则直接关闭本页。
  final Widget Function()? then;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

String? get _artPackage => StoryPage.artPackage;

class _StoryPageState extends State<StoryPage> {
  int _index = 0;
  final StoryVoice _voice = StoryVoice();

  @override
  void initState() {
    super.initState();
    _voice.play(
      widget.chapter.chapter,
      0,
      stale: widget.chapter.voiceStale,
      pending: widget.chapter.voicePending,
      edition: widget.edition,
      volume: widget.volume,
    );
  }

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  bool get _last => _index == widget.chapter.lines.length - 1;

  void _next() {
    if (_last) {
      widget.onFinished?.call();
      final next = widget.then;
      if (next != null) {
        Navigator.of(context)
            .pushReplacement(MaterialPageRoute<void>(builder: (_) => next()));
      } else {
        Navigator.of(context).maybePop();
      }
    } else {
      setState(() => _index++);
      _voice.play(
        widget.chapter.chapter,
        _index,
        stale: widget.chapter.voiceStale,
        pending: widget.chapter.voicePending,
        edition: widget.edition,
        volume: widget.volume,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.chapter.lines;
    final text = lines[_index].replaceAll('{玩家}', widget.playerName);
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title ?? '第 ${widget.chapter.chapter} 章 · 剧情',
      report: chineseReportButton(
        targetId: 'story',
        kind: FeedbackTargetKind.game,
      ),
      phase: 2, // CH-262：剧情是「闯」，不是「练」
      step: _index + 1,
      total: lines.length,
      onClose: () => Navigator.of(context).maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_index + 1} / ${lines.length}',
              key: const ValueKey('story-progress'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            // 配图（CH-03-e、CH-50）：第 N 章第 k 句对应 art/story/chN/N-k.svg。
            Expanded(
              flex: 3,
              child: SvgPicture.asset(
                '${chineseVolumeDir(edition: widget.edition, volume: widget.volume)}'
                '/art/story/ch${widget.chapter.chapter}/'
                '${widget.chapter.chapter}-${_index + 1}.svg',
                key: ValueKey(
                  'story-art-${widget.chapter.chapter}-${_index + 1}',
                ),
                package: _artPackage,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              flex: 2,
              child: Text(
                text,
                key: const ValueKey('story-line'),
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.6,
                  color: LxColors.text,
                ),
              ),
            ),
            LxButton.primary(
              key: const ValueKey('story-next'),
              label: _last ? (widget.then != null ? '去用一用：词卡拖拼' : '完成') : '继续',
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }
}
