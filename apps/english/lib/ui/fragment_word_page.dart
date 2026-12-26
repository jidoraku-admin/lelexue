import 'package:flutter/services.dart' show SystemSound, SystemSoundType;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/fragment_word_round.dart';
import '../domain/lesson_scope.dart';
import '../domain/unit.dart';
import '../feedback_entry.dart';
import 'english_settlement.dart';
import 'en_tile.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';

/// 碎片拼词（EN-T-396 第一阶段）：上方词表，下面散着碎片，点碎片按顺序拼词，
/// 拼好一个划掉一个。不限时、不扣分、不会输。第一次开局用发光圈教会点哪一片。
/// 判定在 [FragmentWordRound]，词来自课本单元词表。
class FragmentWordPage extends StatefulWidget {
  const FragmentWordPage({super.key, required this.assetPath, this.lesson});

  final String assetPath;

  /// 课号（从 1 起）：只用本课和已学过各课的词；空则取整个单元（EN-T-473）。
  final int? lesson;

  @override
  State<FragmentWordPage> createState() => _FragmentWordPageState();
}

class _FragmentWordPageState extends State<FragmentWordPage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );
  final SpeechPlayer _speech = SpeechPlayer();
  FragmentWordRound? _round;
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
    final words = fragmentWordsFrom([
      ...unitWordsForLesson(unit, widget.lesson),
    ]);
    if (words == null) {
      _round = null;
      return;
    }
    // 每次再来一组，从词表里轮转着取下一批 6 个词（本课词在前，不够用已学课的补）。
    final off = (_turn * 6) % words.length;
    final rotated = [...words.skip(off), ...words.take(off)];
    _turn++;
    _round = FragmentWordRound(words: rotated);
    _wrongInRow = 0;
    _firstTry = 0;
    _wordWrong = false;
    _finished = false;
    _message = null;
    _speech.speak(_round!.current.word);
  }

  void _countWord() {
    if (!_wordWrong) _firstTry++;
    _wordWrong = false;
  }

  void _pick(int i) {
    final r = _round!;
    final before = r.current;
    final m = r.pick(i);
    // 点对一片给一声轻响；点错不出声，不惩罚。
    if (m != FragmentMove.ignored && m != FragmentMove.wrong) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      switch (m) {
        case FragmentMove.ignored:
          break;
        case FragmentMove.wrong:
          _wrongInRow++;
          _wordWrong = true;
          _message = '换一片试试。';
        case FragmentMove.accepted:
          _wrongInRow = 0;
          _message = null;
        case FragmentMove.wordDone:
          _wrongInRow = 0;
          _countWord();
          _message = '拼好了：${before.word}';
          _speech.speak(r.current.word);
        case FragmentMove.finished:
          _countWord();
          _speech.speak(before.word);
          _finished = true;
      }
    });
  }

  /// 已拼出的字母 + 剩下字母数的空格（一个字母一个空，blue 是 4 格，不再固定 3 格）。
  static String _blanks(FragmentWordRound r) {
    final total = r.current.word.trim().length;
    final left = total - r.built.length;
    if (left <= 0) return r.built;
    final blanks = List.filled(left, '＿').join(' ');
    return r.built.isEmpty ? blanks : '${r.built} $blanks';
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
            body: const Center(child: Text('这个单元还没有可拼的词，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('fragment-word-result'),
            firstTryCorrect: _firstTry,
            total: r.totalWords,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(title: w.word, explanation: w.zh),
            ],
            onReplay: () => setState(() => _start(_unit!)),
            onBack: close,
          );
        }
        // 教学发光圈：本局第一个词的第一片，或连错两次后。
        final glow = (r.doneWords == 0 && r.built.isEmpty) || _wrongInRow >= 2
            ? r.hint
            : null;
        return LessonScaffold(
          subject: 'english',
          title: '碎片拼词',
          phase: 1,
          step: r.doneWords,
          total: r.totalWords,
          onClose: close,
          report: englishReportButton(gameId: 'fragment_word'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                key: const ValueKey('fragment-word-list'),
                alignment: WrapAlignment.center,
                spacing: 12,
                children: [
                  for (final w in r.words)
                    Text(
                      w.zh,
                      style: TextStyle(
                        fontFamily: LxTheme.fontFamily,
                        fontSize: 18,
                        decoration: r.learned.contains(w)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  _blanks(r),
                  key: const ValueKey('fragment-word-built'),
                  style: enTileStyle(fontSize: 32, letterSpacing: 2),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('fragment-word-listen'),
                onPressed: () => _speech.speak(r.current.word),
                icon: const Icon(Icons.volume_up),
                label: const Text('听一听'),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < r.pool.length; i++)
                    _chip(r, i, glowing: glow == i),
                ],
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!, textAlign: TextAlign.center),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(FragmentWordRound r, int i, {required bool glowing}) {
    final used = r.isUsed(i);
    return FingerHint(
      show: glowing,
      child: EnTile(
        key: ValueKey('fragment-chip-$i'),
        label: r.pool[i],
        fontSize: 26,
        onTap: used ? null : () => _pick(i),
      ),
    );
  }
}
