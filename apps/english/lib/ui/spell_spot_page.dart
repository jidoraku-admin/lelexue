import '../feedback_entry.dart';

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../domain/spell_spot_adapter.dart';
import '../domain/spell_spot_round.dart';
import 'english_settlement.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 找拼写错（EN-T-394 ④）：一个词里有一个字母写错了，点出它，改正后下一题。
/// 点错只提示，不扣分、不限时；页面只做展示，判定在 [SpellSpotRound]。
class SpellSpotPage extends StatefulWidget {
  const SpellSpotPage({super.key, required this.assetPath, this.seed = 0});

  /// 单元数据，如 assets/data/pep/unit4.json。
  final String assetPath;
  final int seed;

  @override
  State<SpellSpotPage> createState() => _SpellSpotPageState();
}

class _SpellSpotPageState extends State<SpellSpotPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(widget.assetPath)
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  SpellSpotRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _notice;
  bool _finished = false;
  bool _fixed = false;
  int _firstTry = 0;
  bool _qMissed = false;

  /// 本题已点错的次数；手指提示只在点错后或停顿后出现（EN-T-479），不再一开始就指着答案。
  int _qMisses = 0;
  bool _idle = false;
  String _fixedZh = '';

  /// 已找到错字母、还没选对正确字母的那一题（EN-T-646：先找错，再改对）。
  SpellSpotItem? _pending;
  Timer? _idleTimer;

  /// 停顿多久后出手指提示。
  static const Duration idleHintAfter = SpellSpotPageIdle.after;

  @override
  void initState() {
    super.initState();
    // 没指定种子时每次进来随机，不再每次都是同样的 8 个词（EN-T-678）。
    _seed = widget.seed != 0
        ? widget.seed
        : DateTime.now().millisecondsSinceEpoch % 100000 + 1;
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _armIdle() {
    _idleTimer?.cancel();
    _idle = false;
    _idleTimer = Timer(idleHintAfter, () {
      if (mounted) setState(() => _idle = true);
    });
  }

  void _start(Map<String, dynamic> data) {
    final items = spellSpotItemsFromJson(data, seed: _seed);
    _round = items == null
        ? null
        : SpellSpotRound(items: items, questions: 8, seed: _seed);
    _seed++;
    _notice = null;
    _finished = false;
    _fixed = false;
    _firstTry = 0;
    _qMissed = false;
    _qMisses = 0;
    _pending = null;
    _armIdle();
  }

  void _choose(String letter) {
    final it = _pending;
    if (it == null) return;
    setState(() {
      if (letter == it.word[it.wrongIndex]) {
        _pending = null;
        _fixedZh = it.zh;
        _fixed = true;
        _notice = null;
        _qMisses = 0;
        if (!_qMissed) _firstTry++;
        _qMissed = false;
      } else {
        _qMissed = true;
        _notice = '不是它。想一想，这个词怎么拼？';
      }
    });
  }

  /// 「三个拼法选哪个拼对了」：选对算过这一题（和改正字母一样记首次答对）。
  void _pickForm(String form) {
    final r = _round!;
    final cur = r.current;
    if (cur == null || _fixed || _pending != null) return;
    setState(() {
      if (form == cur.word) {
        _idleTimer?.cancel();
        _fixedZh = cur.zh;
        r.tap(cur.wrongIndex);
        _fixed = true;
        _notice = null;
        _qMisses = 0;
        if (!_qMissed) _firstTry++;
        _qMissed = false;
      } else {
        _qMissed = true;
        _notice = '再看看，哪一个每个字母都对？';
      }
    });
  }

  void _tap(int i) {
    final r = _round!;
    if (_pending != null) return;
    final cur = r.current;
    final zhNow = cur?.zh ?? '';
    final res = r.tap(i);
    setState(() {
      _notice = res == SpotMove.wrong ? '这个字母没错，再看看别的。' : null;
      if (res == SpotMove.wrong) {
        _qMissed = true;
        _qMisses++;
        _armIdle();
      }
      if (res == SpotMove.right) {
        _idleTimer?.cancel();
        _fixedZh = zhNow;
        _pending = cur;
        _qMisses = 0;
      }
    });
  }

  void _next() => setState(() {
    _fixed = false;
    if (_round!.isFinished) {
      _finished = true;
    } else {
      _armIdle();
    }
  });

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
        void close() => Navigator.of(context).maybePop();
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可玩的找拼写错，敬请期待')),
          );
        }
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('spell-spot-result'),
            firstTryCorrect: _firstTry,
            total: r.total,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(title: w, explanation: '正确拼写是 $w'),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        // 刚改正的那题：r 已前进，展示刚学的正确词。
        final pend = _pending;
        final String shown = _fixed
            ? r.learned.last
            : (pend?.shown ?? r.current!.shown);
        final picture = _fixed
            ? r.learned.last
            : (pend?.word ?? r.current!.word);
        // 手指提示：本题点错过，或停了一会儿没动，才指出错字母。
        final hinted = !_fixed && (_qMisses >= 1 || _idle) ? r.hint : null;
        final fingerAt = hinted;
        final pickMode =
            !_fixed && pend == null && r.current != null && r.isPickAt(r.done);
        final zh = _fixed || pend != null ? _fixedZh : (r.current?.zh ?? '');
        return LessonScaffold(
          subject: 'english',
          title: '找拼写错',
          phase: 1,
          step: r.done,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'spell_spot'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                pend != null
                    ? '找到了！它应该改成哪个字母？'
                    : pickMode
                    ? '三种拼法里，哪一个每个字母都对？'
                    : '有一个字母写错了，点出它。',
                key: const ValueKey('spell-spot-prompt'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Center(child: wordArtPicture(picture, size: 64)),
              if (zh.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    zh,
                    key: const ValueKey('spell-spot-zh'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 18,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              if (pickMode)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final f in r.current!.pickForms)
                      LxButton.secondary(
                        key: ValueKey('spell-spot-opt-pick-$f'),
                        label: f,
                        expand: false,
                        onPressed: () => _pickForm(f),
                      ),
                  ],
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      SizedBox(
                        width: 44,
                        height: 52,
                        child: FingerHint(
                          show: fingerAt == i,
                          child: OutlinedButton(
                            key: ValueKey('spell-spot-letter-$i'),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              side: BorderSide(
                                width: hinted == i || pend?.wrongIndex == i
                                    ? 3
                                    : 1,
                                color: _fixed
                                    ? Colors.green
                                    : pend?.wrongIndex == i
                                    ? Colors.red
                                    : hinted == i
                                    ? Colors.orange
                                    : Colors.blue,
                              ),
                            ),
                            onPressed: _fixed || pend != null
                                ? null
                                : () => _tap(i),
                            child: Text(
                              shown[i],
                              style: TextStyle(
                                fontFamily: LxTheme.fontFamily,
                                fontSize: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _notice!,
                    key: const ValueKey('spell-spot-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (pend != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      for (final o in pend.options)
                        LxButton.secondary(
                          key: ValueKey('spell-spot-opt-$o'),
                          label: o,
                          expand: false,
                          onPressed: () => _choose(o),
                        ),
                    ],
                  ),
                ),
              if (_fixed)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: LxButton.primary(
                    key: const ValueKey('spell-spot-next'),
                    label: r.isFinished ? '改对了，看结果' : '改对了，下一题',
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

/// 找拼写错停顿多久后出手指提示（测试里引用）。
class SpellSpotPageIdle {
  const SpellSpotPageIdle._();
  static const Duration after = Duration(seconds: 10);
}
