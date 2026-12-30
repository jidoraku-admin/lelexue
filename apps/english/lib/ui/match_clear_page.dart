import '../domain/item_result.dart';
import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/match_clear_adapter.dart';
import '../domain/match_clear_round.dart';
import 'en_tile.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 消除配对（R6）：相邻的中英词相连即消除，消除时读音；清空棋盘完成一组。
/// 页面只做展示；进度与判定在 [MatchClearRound]。数据在单元数据同目录 match_clear.json。
class MatchClearPage extends StatefulWidget {
  const MatchClearPage({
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
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}match_clear.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<MatchClearPage> createState() => _MatchClearPageState();
}

class _MatchClearPageState extends State<MatchClearPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(MatchClearPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  MatchClearRound? _round;
  List<({int rows, int cols, List<MatchPair> pairs})> _levels = const [];
  int _level = 0;
  int _doneBefore = 0;
  final List<String> _learnedEn = [];
  final List<String> _learnedZh = [];
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _notice;
  bool _finished = false;
  int _firstTry = 0;
  final List<ItemResult> _items = [];
  bool _missed = false;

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
    final levels = matchClearLevelsFromJson(
      data,
      MatchClearPage.unitKeyFor(widget.assetPath),
      lesson: widget.lesson,
      seed: _seed,
    );
    _levels = levels ?? const [];
    _level = 0;
    _doneBefore = 0;
    _learnedEn.clear();
    _learnedZh.clear();
    _round = null;
    if (_levels.isNotEmpty) _buildLevel();
    _seed++;
    _notice = null;
    _finished = false;
    _firstTry = 0;
    _items.clear();
    _missed = false;
  }

  void _buildLevel() {
    final l = _levels[_level];
    _round = MatchClearRound(
      pairs: l.pairs,
      rows: l.rows,
      cols: l.cols,
      seed: _seed * 7 + _level,
    );
  }

  int get _totalPairs => _levels.fold(0, (a, l) => a + l.pairs.length);

  void _tap(int i) {
    final r = _round!;
    final card = r.board[i];
    final res = r.tap(i);
    setState(() {
      if (res == MatchTap.wrong) _missed = true;
      if (res == MatchTap.cleared) {
        if (!_missed) _firstTry++;
        if (r.learned.isNotEmpty) {
          _items.add(ItemResult(r.learned.last, firstTry: !_missed));
        }
        _missed = false;
      }
      _notice = switch (res) {
        MatchTap.cleared => null,
        MatchTap.wrong =>
          r.justSimplified ? '给你一点提示：选一张牌，它的搭档会亮起来。' : '不是一对，再试试。',
        _ => null,
      };
      if (r.isFinished) {
        // 后面的关会复习前面出过的词：学到的列表里同一个词只记一次。
        for (var i = 0; i < r.learned.length; i++) {
          if (_learnedEn.contains(r.learned[i])) continue;
          _learnedEn.add(r.learned[i]);
          _learnedZh.add(r.learnedZh[i]);
        }
        _doneBefore += r.totalPairs;
        if (_level + 1 >= _levels.length) {
          _finished = true;
        } else {
          _level++;
          _buildLevel();
          _notice = '第 ${_level + 1} 关：这一盘有 ${_levels[_level].pairs.length} 对。';
        }
      }
    });
    if (res == MatchTap.cleared) _speech.speak(card.audioId);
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
            body: const Center(child: Text('这个单元还没有可玩的配对，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            onResult: widget.onResult,
            onEmbeddedFinish: widget.onFinished,
            key: const ValueKey('match-clear-result'),
            firstTryCorrect: _firstTry,
            items: _items,
            total: _totalPairs,
            learned: [
              for (var i = 0; i < _learnedEn.length; i++)
                SettlementLearnedItem(
                  title: _learnedEn[i],
                  explanation: '${_learnedEn[i]}：${_learnedZh[i]}',
                ),
            ],
            replayLabel: '再来一组',
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final hint = r.hint;
        return LessonScaffold(
          subject: 'english',
          title: '消除配对',
          phase: 1,
          step: (_doneBefore + r.clearedPairs + 1).clamp(1, _totalPairs),
          total: _totalPairs,
          onClose: close,
          report: englishReportButton(gameId: 'match_clear'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '第 ${_level + 1}/${_levels.length} 关 · 点一张牌，再点它的搭档，中英配成一对就消除。',
                key: const ValueKey('match-clear-level'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              // 整盘棋用同一个字号：按最长的词算出一个都放得下的字号，长词不单独缩小（EN-T-477）。
              LayoutBuilder(
                builder: (context, c) {
                  final font = _boardFont(r, c.maxWidth);
                  return Column(
                    children: [
                      for (var row = 0; row < r.rows; row++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              for (var col = 0; col < r.cols; col++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: _cell(
                                      r,
                                      row * r.cols + col,
                                      hint,
                                      font,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _notice!,
                    key: const ValueKey('match-clear-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 棋盘统一字号：每格宽度扣去内外边距后，按最宽的牌面算缩放，最大 16、最小 10。
  double _boardFont(MatchClearRound r, double width) {
    final cellW = width / r.cols - 4 - 6;
    var scale = 1.0;
    for (final card in r.board) {
      final tp = TextPainter(
        text: TextSpan(
          text: card.label,
          style: enTileStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (tp.width > cellW) {
        scale = scale < cellW / tp.width ? scale : cellW / tp.width;
      }
      tp.dispose();
    }
    return (16 * scale).clamp(10.0, 16.0);
  }

  Widget _cell(MatchClearRound r, int i, int? hint, double font) {
    if (r.cleared.contains(i)) return const SizedBox(height: 56);
    final card = r.board[i];
    final selected = r.selected == i;
    final hinted = hint == i;
    return SizedBox(
      height: 56,
      // 不用 OutlinedButton：宿主主题会改它的前景色/形状，线上牌面曾显示成空圆。
      // 自绘 Material+InkWell+Container，底色、边框、字色全部写死，不受主题影响。
      child: Material(
        color: selected ? const Color(0xFFE3F2FD) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            width: selected || hinted ? 3 : 1,
            color: hinted ? Colors.orange : Colors.blue,
          ),
        ),
        child: InkWell(
          key: ValueKey('match-clear-card-$i'),
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onTap: () => _tap(i),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              // 窄屏 2×6 时每格约 50px，整词按格宽缩小，不折行不截断。
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  card.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  style: enTileStyle(
                    fontSize: font,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
