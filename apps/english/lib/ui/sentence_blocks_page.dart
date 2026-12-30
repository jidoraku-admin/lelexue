import 'package:lelexue_english/ui/en_tile.dart';

import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/sentence_blocks_adapter.dart';
import '../domain/sentence_blocks_round.dart';
import 'en_sentence_build_view.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 句子积木（R2）：拖词块拼成整句，拼对听整句朗读，顺序错句子读不通。
/// 页面只做展示；进度与判定在 [SentenceBlocksRound]，引擎与界面用共通 DragBuildEngine / DragBuildView。
class SentenceBlocksPage extends StatefulWidget {
  const SentenceBlocksPage({
    super.key,
    required this.assetPath,
    this.seed = 0,
    this.pattern,
  });

  /// 重点句型逐条深链：只练与该句型相符的句子（可含「___」）。
  final String? pattern;

  final String assetPath;
  final int seed;

  @override
  State<SentenceBlocksPage> createState() => _SentenceBlocksPageState();
}

class _SentenceBlocksPageState extends State<SentenceBlocksPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(widget.assetPath)
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  SentenceBlocksRound? _round;
  Map<String, dynamic>? _unit;
  int _seed = 0;
  String? _message;
  bool _finished = false;
  int _firstTry = 0;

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

  void _start(Map<String, dynamic> unit) {
    final p = widget.pattern;
    final items = p == null
        ? sentenceBlocksItemsFromUnitJson(unit, seed: _seed++)
        : sentenceBlocksItemsForPattern(unit, p, seed: _seed++);
    _round = items.isEmpty
        ? null
        : SentenceBlocksRound(items: items, seed: _seed);
    _message = null;
    _finished = false;
    _firstTry = 0;
  }

  void _afterSubmit(BuildResult result) {
    final r = _round!;
    final clean = r.wrongInItem == 0;
    final ok = r.noteResult(result.completed);
    if (ok && clean) _firstTry++;
    setState(() {
      _message = ok
          ? '拼对了！${r.builtSentence}  听听整句。'
          : r.justSimplified
          ? '换个简单点的：第一块已经帮你摆好。'
          : '顺序不对，句子读不通。再试一次，对的块已经留着。';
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
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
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
            body: const Center(child: Text('这个单元还没有可拼的句子，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('sentence-blocks-result'),
            firstTryCorrect: _firstTry,
            total: r.learned.length,
            learned: [
              for (final s in r.learned)
                SettlementLearnedItem(
                  title: s.sentence,
                  explanation: s.zh.isNotEmpty ? s.zh : s.sentence,
                ),
            ],
            onReplay: () => setState(() => _start(_unit!)),
            onBack: close,
          );
        }
        final item = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '句子积木',
          phase: 1,
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'sentence_blocks'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '把词块拖进空格，拼成一句话',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
              ),
              if (item.zh.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    item.zh,
                    key: const ValueKey('sentence-blocks-zh'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 18,
                    ),
                  ),
                ),
              TextButton.icon(
                key: const ValueKey('sentence-blocks-listen'),
                onPressed: () => _speech.speak(item.audioId),
                icon: const Icon(Icons.volume_up),
                label: const Text('听整句'),
              ),
              EnDragScope(
                child: EnSentenceBuildView(
                  key: ValueKey(
                    'sentence-blocks-${r.index}-${r.engine.hashCode}',
                  ),
                  engine: r.engine,
                  submitLabel: '检查',
                  undoLabel: '撤回',
                  clearLabel: '清空',
                  onSubmitted: _afterSubmit,
                ),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_message!, textAlign: TextAlign.center),
                ),
              if (r.itemDone)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LxButton.primary(
                    key: const ValueKey('sentence-blocks-next'),
                    label: r.isFinished ? '看结果' : '下一句',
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
