import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/learn_content.dart';
import '../domain/unit.dart';
import '../domain/vocab_card.dart';
import '../domain/word_drag_adapter.dart';
import '../domain/word_drag_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';
import 'word_shadow_view.dart';

/// 词卡拖拼（R1）：听到词、拖块拼出来，拼对的块越多图标越「长」越大。
/// 页面只做展示；进度与判定在 [WordDragRound]，引擎与界面用共通 DragBuildEngine / DragBuildView。
class WordDragPage extends StatefulWidget {
  const WordDragPage({
    super.key,
    required this.assetPath,
    this.seed = 0,
    this.revealDuration = const Duration(milliseconds: 2500),
    this.autoNextDelay = const Duration(milliseconds: 3500),
    this.onResult,
    this.onFinished,
    this.lesson,
  });

  /// 课号（从 1 起）：只拼本课的词；空则取整个单元。
  final int? lesson;

  /// 作为课内练步骤打开时，结算页出现后回传（首次答对数，总数）。
  final void Function(int firstTryCorrect, int total)? onResult;

  /// 练一练（EN-T-494）里嵌套玩：结束时把成绩交给外层，不再显示本局结算页。
  final void Function(GameOutcome outcome)? onFinished;

  final String assetPath;
  final int seed;

  /// 整词亮相时长（EN-T-463）；测试里可设为 0 跳过。
  final Duration revealDuration;

  /// 拼完展示图与例句后自动进入下一个词的等待时长。
  final Duration autoNextDelay;

  @override
  State<WordDragPage> createState() => _WordDragPageState();
}

class _WordDragPageState extends State<WordDragPage> {
  late final Future<Unit> _future = const UnitRepository()
      .load(widget.assetPath)
      .then((u) async {
        await loadLearnContent(u.code);
        return u;
      });
  final SpeechPlayer _speech = SpeechPlayer();
  WordDragRound? _round;
  Unit? _unit;
  int _seed = 0;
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
    _finished = false;
    if (_round != null) _speech.speak(_round!.current.audioId);
  }

  void _afterSolved() => setState(() {});

  VocabCard? _cardFor(String word) {
    final c = learnContentForUnit(_unit!.code);
    if (c == null) return null;
    for (final v in c.vocab) {
      if (v.en == word) return v;
    }
    return null;
  }

  void _next() {
    final r = _round!;
    if (!r.wordDone) return;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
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
            onEmbeddedFinish: widget.onFinished,
            key: const ValueKey('word-drag-result'),
            firstTryCorrect: r.firstTryCorrect,
            total: r.learned.length,
            items: r.itemResults,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(
                  title: w.word,
                  explanation: w.zh.isEmpty ? w.word : '${w.word}：${w.zh}',
                ),
            ],
            replayLabel: '再来一组',
            onReplay: () => setState(() => _start(_unit!)),
            onBack: close,
          );
        }
        final item = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '词卡拖拼',
          phase: 1,
          step: (r.index + 1).clamp(1, r.total),
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'word_drag', questionId: item.id),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WordShadowView(
                  key: ValueKey('word-drag-${r.index}-${r.engine.hashCode}'),
                  round: r,
                  speech: _speech,
                  card: _cardFor(item.word),
                  revealDuration: widget.revealDuration,
                  autoNextDelay: widget.autoNextDelay,
                  onSolved: _afterSolved,
                  onAutoNext: _next,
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
