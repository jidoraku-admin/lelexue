import 'package:lelexue_english/ui/en_tile.dart';

import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/unit.dart';
import '../domain/word_drag_adapter.dart';
import '../domain/word_drag_round.dart';
import 'en_drag_build_view.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 词卡拖拼（R1）：听到词、拖块拼出来，拼对的块越多图标越「长」越大。
/// 页面只做展示；进度与判定在 [WordDragRound]，引擎与界面用共通 DragBuildEngine / DragBuildView。
class WordDragPage extends StatefulWidget {
  const WordDragPage({
    super.key,
    required this.assetPath,
    this.seed = 0,
    this.onResult,
    this.lesson,
  });

  /// 课号（从 1 起）：只拼本课的词；空则取整个单元。
  final int? lesson;

  /// 作为课内练步骤打开时，结算页出现后回传（首次答对数，总数）。
  final void Function(int firstTryCorrect, int total)? onResult;

  final String assetPath;
  final int seed;

  @override
  State<WordDragPage> createState() => _WordDragPageState();
}

class _WordDragPageState extends State<WordDragPage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );
  final SpeechPlayer _speech = SpeechPlayer();
  WordDragRound? _round;
  Unit? _unit;
  int _seed = 0;
  String? _message;
  bool _finished = false;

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

  void _start(Unit unit) {
    final items = wordDragItemsFromUnit(
      unit,
      seed: _seed++,
      lesson: widget.lesson,
    );
    _round = items.isEmpty ? null : WordDragRound(items: items, seed: _seed);
    _message = null;
    _finished = false;
    if (_round != null) _speech.speak(_round!.current.audioId);
  }

  void _afterSubmit(BuildResult result) {
    final r = _round!;
    final ok = r.noteResult(result.completed);
    setState(() {
      _message = ok
          ? '拼对了！'
          : r.justSimplified
          ? '换个简单点的：第一块已经帮你摆好。'
          : '再试一次，对的块已经留着。';
    });
    if (ok) _speech.speak(r.current.audioId);
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _message = null;
        _speech.speak(r.current.audioId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Unit>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('加载失败：${snap.error}'));
        if (!snap.hasData) return const LxLoadingView();
        if (_unit == null) {
          _unit = snap.data;
          _start(_unit!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可拼的词，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            onResult: widget.onResult,
            key: const ValueKey('word-drag-result'),
            firstTryCorrect: r.firstTryCorrect,
            total: r.learned.length,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(
                  title: w.word,
                  explanation: w.zh.isEmpty ? w.word : '${w.word}：${w.zh}',
                ),
            ],
            replayLabel: '下一步',
            onReplay: () => setState(() => _start(_unit!)),
            onBack: close,
          );
        }
        final item = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '词卡拖拼',
          phase: 1,
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'word_drag'),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: AnimatedScale(
                    key: const ValueKey('word-drag-icon'),
                    scale: 1.0,
                    duration: const Duration(milliseconds: 300),
                    child: wordDragHasPicture(item.iconId)
                        ? wordPicture(item.iconId, size: 96)
                        : const Icon(Icons.volume_up, size: 96),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.zh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 20,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('word-drag-listen'),
                  onPressed: () => _speech.speak(item.audioId),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('再听一遍'),
                ),
                // 固定高度、内容贴底：块多块少、出现提示或「搭建完成」，检查钮都在同一位置。
                SizedBox(
                  key: const ValueKey('word-drag-build-area'),
                  height: 340,
                  child: SingleChildScrollView(
                    reverse: true,
                    child: EnDragScope(
                      child: EnBuildView(
                        key: ValueKey(
                          'word-drag-${r.index}-${r.engine.hashCode}',
                        ),
                        engine: r.engine,
                        submitLabel: '检查',
                        undoLabel: '撤回',
                        clearLabel: '清空',
                        onSubmitted: _afterSubmit,
                      ),
                    ),
                  ),
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_message!, textAlign: TextAlign.center),
                  ),
                if (r.wordDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LxButton.primary(
                      key: const ValueKey('word-drag-next'),
                      label: r.isFinished ? '看结果' : '下一个',
                      onPressed: _next,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 词有插画或专门图标才配图；没有就不配错图（can 曾配成爱心），改用喇叭提示听音。
@visibleForTesting
bool wordDragHasPicture(String en) =>
    wordIllustration(en) != null || hasDedicatedIcon(en);
