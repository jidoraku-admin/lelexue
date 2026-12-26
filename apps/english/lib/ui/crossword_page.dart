import 'package:flutter/services.dart' show SystemSound, SystemSoundType;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/crossword_round.dart';
import '../domain/lesson_scope.dart';
import '../domain/unit.dart';
import '../feedback_entry.dart';
import 'english_settlement.dart';
import 'en_tile.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';

/// 交叉填字（EN-T-396 第二阶段）：看中文意思，点字母盘把单词填进格子，横竖词共用字母。
/// 不限时、不会输；点错只提示，结算按「首次答对的词数」给星。第一局用发光圈教会点哪个字母。判定在 [CrosswordRound]。
class CrosswordPage extends StatefulWidget {
  const CrosswordPage({super.key, required this.assetPath, this.lesson});

  final String assetPath;

  /// 课号（从 1 起）：只用本课和已学过各课的词；空则取整个单元（EN-T-473）。
  final int? lesson;

  @override
  State<CrosswordPage> createState() => _CrosswordPageState();
}

class _CrosswordPageState extends State<CrosswordPage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );
  final SpeechPlayer _speech = SpeechPlayer();
  CrosswordRound? _round;
  Unit? _unit;
  int _turn = 0;
  int _wrongInRow = 0;
  bool _finished = false;
  int _firstTry = 0;
  bool _wordWrong = false;
  String? _message;

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  void _start(Unit unit) {
    final placed = crosswordFrom([
      ...unitWordsForLesson(unit, widget.lesson),
    ], offset: _turn * 3);
    _turn++;
    _round = placed == null ? null : CrosswordRound(placed);
    _wrongInRow = 0;
    _firstTry = 0;
    _wordWrong = false;
    _finished = false;
    _message = null;
  }

  void _countWord() {
    if (!_wordWrong) _firstTry++;
    _wordWrong = false;
  }

  void _put(String ch) {
    final r = _round!;
    final before = r.current;
    final m = r.put(ch);
    if (m != CrossMove.ignored && m != CrossMove.wrong) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      switch (m) {
        case CrossMove.ignored:
          break;
        case CrossMove.wrong:
          _wrongInRow++;
          _wordWrong = true;
          _message = '换一个字母试试。';
        case CrossMove.accepted:
          _wrongInRow = 0;
          _message = null;
        case CrossMove.wordDone:
          _wrongInRow = 0;
          _countWord();
          _message = '拼好了：${before.word.word}';
          _speech.speak(before.word.word);
        case CrossMove.finished:
          _countWord();
          _speech.speak(before.word.word);
          _finished = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Unit>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('加载失败：${snap.error}'));
        }
        if (!snap.hasData) return const LxLoadingView();
        if (_unit == null) {
          _unit = snap.data;
          _start(_unit!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可排的交叉填字，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('crossword-result'),
            firstTryCorrect: _firstTry,
            total: r.placed.length,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(title: w.word, explanation: w.zh),
            ],
            onReplay: () => setState(() => _start(_unit!)),
            onBack: close,
          );
        }
        final next = r.nextCell;
        final showGlow =
            (r.learned.isEmpty && r.filled.isEmpty) || _wrongInRow >= 2;
        final glowLetter = showGlow && next != null ? r.letters[next] : null;
        return LessonScaffold(
          subject: 'english',
          title: '交叉填字',
          phase: 1,
          step: r.learned.length,
          total: r.placed.length,
          onClose: close,
          report: englishReportButton(gameId: 'crossword'),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  key: const ValueKey('crossword-clues'),
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  children: [
                    for (var i = 0; i < r.placed.length; i++)
                      TextButton(
                        key: ValueKey('crossword-clue-$i'),
                        onPressed: () => setState(() => r.select(i)),
                        child: Text(
                          '${i + 1}. ${r.placed[i].across ? "横" : "竖"} ${r.placed[i].word.zh}',
                          style: enTileStyle(
                            fontSize: 18,
                            fontWeight: i == r.active ? FontWeight.bold : null,
                            decoration: r.isWordDone(i)
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
                TextButton.icon(
                  key: const ValueKey('crossword-listen'),
                  onPressed: () => _speech.speak(r.current.word.word),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('听一听'),
                ),
                const SizedBox(height: 8),
                Center(child: _grid(r, next)),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ch in r.tray)
                      FingerHint(
                        show: glowLetter == ch,
                        child: EnTile(
                          key: ValueKey('crossword-letter-$ch'),
                          label: ch,
                          onTap: () => _put(ch),
                        ),
                      ),
                  ],
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_message!, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _grid(CrosswordRound r, (int, int)? next) {
    var rows = 0;
    var cols = 0;
    for (final c in r.letters.keys) {
      if (c.$1 + 1 > rows) rows = c.$1 + 1;
      if (c.$2 + 1 > cols) cols = c.$2 + 1;
    }
    const size = 32.0;
    // 每个词的首格标线索序号，对应上面的「1. 横 …」「2. 竖 …」。
    final starts = <(int, int), int>{};
    for (var i = 0; i < r.placed.length; i++) {
      starts.putIfAbsent((r.placed[i].row, r.placed[i].col), () => i + 1);
    }
    return SizedBox(
      key: const ValueKey('crossword-grid'),
      width: cols * size,
      height: rows * size,
      child: Stack(
        children: [
          for (final e in r.letters.entries)
            Positioned(
              left: e.key.$2 * size,
              top: e.key.$1 * size,
              child: Container(
                key: ValueKey('crossword-cell-${e.key.$1}-${e.key.$2}'),
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(
                    width: e.key == next ? 3 : 1,
                    color: e.key == next
                        ? const Color(0xFFFFC107)
                        : const Color(0xFF9E9E9E),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (starts.containsKey(e.key))
                      Positioned(
                        left: 2,
                        top: 0,
                        child: Text(
                          '${starts[e.key]}',
                          key: ValueKey('crossword-no-${e.key.$1}-${e.key.$2}'),
                          style: enTileStyle(fontSize: 10),
                        ),
                      ),
                    Text(
                      r.filled.contains(e.key) ? e.value : '',
                      style: enTileStyle(fontSize: 20),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
