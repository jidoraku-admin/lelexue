import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/guess_sort_adapter.dart';
import '../domain/guess_sort_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 分拣篮（R8）：把词拖进（或点）正确的篮子并听读音；放错回弹，可重来，不扣分。
/// 页面只做展示；进度与判定在 [GuessSortRound]。数据在单元数据同目录 guess_sort.json。
class GuessSortPage extends StatefulWidget {
  const GuessSortPage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}guess_sort.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<GuessSortPage> createState() => _GuessSortPageState();
}

class _GuessSortPageState extends State<GuessSortPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(GuessSortPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  GuessSortRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _message;
  bool _finished = false;
  int _firstTry = 0;
  int _placed = 0;

  /// 本组每个篮子里已经放进去的词；连对数（一次放对，错一次清零）。
  final Map<String, List<String>> _inBasket = {};
  int _streak = 0;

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
    final sets = sortSetsFromJson(
      data,
      GuessSortPage.unitKeyFor(widget.assetPath),
    );
    _round = sets.isEmpty ? null : GuessSortRound(sets: sets, seed: _seed++);
    _message = null;
    _finished = false;
    _firstTry = 0;
    _placed = 0;
    _inBasket.clear();
    _streak = 0;
  }

  void _drop(String groupId) {
    final r = _round!;
    if (r.setDone) return;
    final t = r.thing;
    final clean = r.wrongInItem == 0;
    final ok = r.place(groupId);
    if (ok) {
      _placed++;
      if (clean) {
        _firstTry++;
        _streak++;
      } else {
        _streak = 0;
      }
      (_inBasket[groupId] ??= []).add(t.word);
    } else {
      _streak = 0;
    }
    setState(() {
      _message = ok
          ? '${_streak >= 2 ? '连对 $_streak 个！' : '对了！'}${t.hint}'
          : r.justShownAnswer
          ? '换个简单点的：正确的篮子已经亮起来了。'
          : '没放对，东西弹回来了。再试一次，不扣分。';
    });
    if (ok) _speech.speak(t.word);
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _message = null;
        _inBasket.clear();
      }
    });
  }

  Widget _basket(GuessSortRound r, SortBasket g) {
    final hinted = r.showAnswer && !r.setDone && r.thing.group == g.id;
    return Expanded(
      child: DragTarget<String>(
        onAcceptWithDetails: (_) => _drop(g.id),
        builder: (context, cand, _) => GestureDetector(
          key: ValueKey('guess-sort-basket-${g.id}'),
          onTap: r.setDone ? null : () => _drop(g.id),
          child: Container(
            margin: const EdgeInsets.all(6),
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: hinted || cand.isNotEmpty
                  ? const Color(0xFFFFE9A8)
                  : const Color(0xFFEFF3FF),
              border: Border.all(
                width: hinted ? 3 : 1.5,
                color: hinted ? const Color(0xFFE59A00) : Colors.blueGrey,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  g.label,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // 放进来的词留在篮子里，一眼看到这个篮子已经装了什么。
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  children: [
                    for (final w in _inBasket[g.id] ?? const <String>[])
                      Text(
                        w,
                        key: ValueKey('guess-sort-in-${g.id}-$w'),
                        style: TextStyle(
                          fontFamily: LxTheme.fontFamily,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String word) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Colors.blueGrey, width: 1.5),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        wordArtPicture(word, size: 56),
        Text(
          word,
          style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 26),
        ),
      ],
    ),
  );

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
            body: const Center(child: Text('这个单元还没有分拣篮，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('guess-sort-result'),
            firstTryCorrect: _firstTry,
            total: _placed,
            learned: [
              // 三组里同一个词可能出现多次，结算只列一次。
              for (final t in {for (final t in r.learned) t.word: t}.values)
                SettlementLearnedItem(
                  title: t.word,
                  explanation: t.hint.isNotEmpty
                      ? t.hint
                      : (t.zh.isNotEmpty ? '${t.word}：${t.zh}' : t.word),
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final s = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '分拣篮',
          phase: 1,
          step: r.setIndex + 1,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'guess_sort'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '第 ${r.setIndex + 1} / ${r.total} 组：${s.title}',
                key: const ValueKey('guess-sort-round'),
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
              ),
              const SizedBox(height: 12),
              if (!r.setDone)
                Center(
                  child: Draggable<String>(
                    data: r.thing.id,
                    feedback: Material(
                      color: Colors.transparent,
                      child: _chip(r.thing.word),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.3,
                      child: _chip(r.thing.word),
                    ),
                    child: GestureDetector(
                      onTap: () => _speech.speak(r.thing.word),
                      child: KeyedSubtree(
                        key: const ValueKey('guess-sort-thing'),
                        child: _chip(r.thing.word),
                      ),
                    ),
                  ),
                ),
              if (!r.setDone)
                const Text('点词听读音，再拖进（或点）正确的篮子', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Row(children: [for (final g in s.groups) _basket(r, g)]),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _message!,
                    key: const ValueKey('guess-sort-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (r.setDone)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LxButton.primary(
                    key: const ValueKey('guess-sort-next'),
                    label: r.isFinished ? '看结果' : '下一组',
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
