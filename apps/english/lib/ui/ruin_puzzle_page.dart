import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show SortResult;
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/ruin_puzzle_adapter.dart';
import '../domain/ruin_puzzle_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 拼修复（R7）：把碎片句拖回正确顺序，修好遗迹里的一段话；拼错可重拼、不扣分。
/// 页面只做展示；进度与判定在 [RuinPuzzleRound]，引擎与界面用共通 SortEngine / SortOrderView。
/// 数据在单元数据同目录 ruin_puzzle.json。
class RuinPuzzlePage extends StatefulWidget {
  const RuinPuzzlePage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}ruin_puzzle.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<RuinPuzzlePage> createState() => _RuinPuzzlePageState();
}

class _RuinPuzzlePageState extends State<RuinPuzzlePage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(RuinPuzzlePage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  RuinPuzzleRound? _round;
  Map<String, dynamic>? _data;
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

  void _start(Map<String, dynamic> data) {
    final passages = ruinPassagesFromJson(
      data,
      RuinPuzzlePage.unitKeyFor(widget.assetPath),
    );
    _round = passages.isEmpty
        ? null
        : RuinPuzzleRound(passages: passages, seed: _seed++);
    _message = null;
    _finished = false;
    _firstTry = 0;
  }

  Future<void> _readAll(RuinPassage p) async {
    for (final c in p.chunks) {
      await _speech.speak(c);
    }
  }

  void _afterSubmit(SortResult result) {
    final r = _round!;
    // EN-T-505：错一次再按提示拼对仍算对（原来错一次整段就 0 分，一课只有一段时整局 0 星）。
    final clean = r.wrongInItem <= 1;
    final ok = r.noteResult(result.completed);
    if (ok && clean) _firstTry++;
    setState(() {
      _message = ok
          ? '修好了！听听整段。'
          : r.justSimplified
          ? '换个简单点的：第一块已经帮你摆到最上面（可以再拖动）。'
          : r.lockedPositions.isEmpty
          ? '还没拼对，没有碎片在对的位置。再试一次，不扣分。'
          : '还没拼对，第 ${r.lockedPositions.join('、')} 块位置对了，已经锁住。再试一次，不扣分。';
    });
    if (ok) _readAll(r.current);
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
        if (_data == null) {
          _data = snap.data;
          _start(_data!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可修复的遗迹，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('ruin-puzzle-result'),
            firstTryCorrect: _firstTry,
            total: r.learned.length,
            learned: [
              for (final p in r.learned)
                SettlementLearnedItem(
                  title: p.title,
                  explanation: p.zh.isNotEmpty ? '${p.text}\n${p.zh}' : p.text,
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final p = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '拼修复',
          phase: 1,
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'ruin_puzzle', questionId: r.current.id),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '遗迹石板「${p.title}」碎了，把碎片拖回正确的顺序',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 18,
                  ),
                ),
                SortOrderView(
                  key: ValueKey('ruin-puzzle-${r.index}-${r.engine.hashCode}'),
                  engine: r.engine,
                  submitLabel: '检查',
                  resetLabel: '重来',
                  onSubmitted: _afterSubmit,
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _message!,
                      key: const ValueKey('ruin-puzzle-notice'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (r.itemDone && p.zh.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(p.zh, textAlign: TextAlign.center),
                  ),
                if (r.itemDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LxButton.primary(
                      key: const ValueKey('ruin-puzzle-next'),
                      label: r.isFinished ? '看结果' : '下一段',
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
