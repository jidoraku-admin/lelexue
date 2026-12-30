import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/dialogue_play_adapter.dart';
import '../domain/dialogue_play_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 对话摆演（R5）：扮演场景里的角色，选回应演完一段；选错场景给出另一种结果，可重选不扣分。
/// 页面只做展示；进度与判定在 [DialoguePlayRound]。数据在单元数据同目录 dialogue_play.json。
class DialoguePlayPage extends StatefulWidget {
  const DialoguePlayPage({
    super.key,
    required this.assetPath,
    this.seed = 0,
    this.onResult,
    this.onFinished,
    this.lesson,
  });

  /// 作为课内练步骤打开时，结算页出现后回传（首次答对数，总数）。
  final void Function(int firstTryCorrect, int total)? onResult;

  /// 练一练（EN-T-494）里嵌套玩：结束时把成绩交给外层，不再显示本局结算页。
  final void Function(GameOutcome outcome)? onFinished;

  /// 课号（从 1 起）：只出本课和已学过各课的内容；空则取整个单元。
  final int? lesson;

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}dialogue_play.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  /// 结果动画 id → 图标（新增 id 只需在数据里写，未知 id 用默认图标）。
  static IconData iconFor(String anim) => switch (anim) {
    'smile' => Icons.sentiment_very_satisfied,
    'clap' => Icons.celebration,
    'wave' => Icons.waving_hand,
    'confused' => Icons.sentiment_neutral,
    _ => Icons.chat_bubble_outline,
  };

  @override
  State<DialoguePlayPage> createState() => _DialoguePlayPageState();
}

class _DialoguePlayPageState extends State<DialoguePlayPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(DialoguePlayPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  DialoguePlayRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  DialogueChoice? _last;
  String? _notice;
  bool _finished = false;

  /// 本步台词已听的遍数；字幕由共通 AudioCaption 控制（听满两遍才可看字，S-76-a、EN-T-467）。
  int _listens = 0;
  int _stepNo = 0;

  void _hear() {
    final r = _round;
    if (r == null) return;
    setState(() => _listens++);
    _speech.speak(r.step.audioId);
  }

  @override
  void initState() {
    super.initState();
    _seed = widget.seed;
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  void _start(Map<String, dynamic> data) {
    final scenes = dialogueScenesFromJson(
      data,
      DialoguePlayPage.unitKeyFor(widget.assetPath),
      seed: _seed++,
      lesson: widget.lesson,
    );
    _round = scenes.isEmpty ? null : DialoguePlayRound(scenes: scenes);
    _last = null;
    _notice = null;
    _finished = false;
    _listens = 0;
    _stepNo++;
    if (_round != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _round != null) _hear();
      });
    }
  }

  void _choose(int i) {
    final r = _round!;
    final c = r.step.choices[i];
    final ok = r.choose(i);
    setState(() {
      _last = c;
      _notice = ok
          ? null
          : r.justSimplified
          ? '换个简单点的：只留两个回应。'
          : '换个回应再试试（这一步不算一次选对）。';
    });
    if (ok) _speech.speak(c.text);
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _last = null;
        _notice = null;
        _listens = 0;
        _stepNo++;
      }
    });
    if (!_finished) _hear();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('加载失败：${snap.error}'));
        if (!snap.hasData) return const LxLoadingView();
        if (_data == null) {
          _data = snap.data;
          _start(_data!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可演的场景，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            onResult: widget.onResult,
            onEmbeddedFinish: widget.onFinished,
            key: const ValueKey('dialogue-play-result'),
            firstTryCorrect: r.firstTryCorrect,
            total: r.total,
            items: r.itemResults,
            learned: [
              for (var i = 0; i < r.learned.length; i++)
                SettlementLearnedItem(
                  title: r.learned[i],
                  explanation: r.learnedResults[i],
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final step = r.step;
        return LessonScaffold(
          subject: 'english',
          title: '对话摆演',
          phase: 1,
          step: (r.done + 1).clamp(1, r.total),
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'dialogue_play'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${r.scene.title}（${r.scene.role}）',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 16),
              ),
              const SizedBox(height: 8),
              if (r.stepDone)
                Text(
                  '${step.speaker}：${step.line}',
                  key: const ValueKey('dialogue-play-line'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 22),
                )
              else
                AudioCaption(
                  key: const ValueKey('dialogue-play-audio-caption'),
                  text: '${step.speaker}：${step.line}',
                  playedCount: _listens,
                  settings: englishCaptions,
                  resetKey: '$_stepNo',
                ),
              if (dialogueHintSwatch(step.hintColor) != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: Container(
                      key: const ValueKey('dialogue-play-swatch'),
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dialogueHintSwatch(step.hintColor),
                        border: Border.all(color: Colors.black54, width: 2),
                      ),
                    ),
                  ),
                ),
              if (step.hintEyes > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(child: _BearFace(eyes: step.hintEyes)),
                ),
              TextButton.icon(
                key: const ValueKey('dialogue-play-listen'),
                onPressed: _hear,
                icon: const Icon(Icons.volume_up),
                label: const Text('再听一遍'),
              ),
              if (_last != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(DialoguePlayPage.iconFor(_last!.anim)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _last!.result,
                          key: const ValueKey('dialogue-play-result-text'),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!r.stepDone)
                for (final i in r.visible)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: LxButton.primary(
                      key: ValueKey('dialogue-play-choice-$i'),
                      label: step.choices[i].text,
                      onPressed: () => _choose(i),
                    ),
                  ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_notice!, textAlign: TextAlign.center),
                ),
              if (r.stepDone)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LxButton.primary(
                    key: const ValueKey('dialogue-play-next'),
                    label: r.isFinished ? '看结果' : '继续演',
                    onPressed: _next,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 颜色图提示用的色块（EN-T-500）；名字不认识返回 null，不画。
Color? dialogueHintSwatch(String name) => switch (name) {
  'red' => const Color(0xFFE53935),
  'blue' => const Color(0xFF1E88E5),
  'green' => const Color(0xFF43A047),
  'yellow' => const Color(0xFFFDD835),
  'orange' => const Color(0xFFFB8C00),
  'pink' => const Color(0xFFF48FB1),
  'purple' => const Color(0xFF8E24AA),
  'brown' => const Color(0xFF795548),
  'black' => const Color(0xFF212121),
  'white' => const Color(0xFFFFFFFF),
  _ => null,
};


/// 数眼睛的图：一张小熊脸，画 [eyes] 只眼睛（只用 Flutter 自带图形，不依赖图片或表情字体）。
class _BearFace extends StatelessWidget {
  const _BearFace({required this.eyes});

  final int eyes;

  @override
  Widget build(BuildContext context) {
    Widget eye() => Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black87,
      ),
    );
    return Semantics(
      label: '小熊的脸，有 $eyes 只眼睛',
      child: Container(
        key: const ValueKey('dialogue-play-bear'),
        width: 120,
        height: 88,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFC68B59),
          borderRadius: BorderRadius.circular(44),
          border: Border.all(color: Colors.brown.shade700, width: 3),
        ),
        child: Wrap(
          spacing: 10,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [for (var i = 0; i < eyes; i++) eye()],
        ),
      ),
    );
  }
}
