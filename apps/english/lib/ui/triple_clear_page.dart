import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/match_clear_round.dart' show MatchPair;
import '../domain/triple_clear_adapter.dart';
import '../domain/triple_clear_round.dart';
import 'english_settlement.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 三合一消除（EN-T-394 ①）：词、图、读音三张同组才消。
/// 页面只做展示；取牌、放回、判定在 [TripleClearRound]。数据沿用单元 match_clear.json。
class TripleClearPage extends StatefulWidget {
  const TripleClearPage({
    super.key,
    required this.assetPath,
    this.seed = 0,
    this.lesson,
  });

  final String assetPath;
  final int seed;

  /// 课号（从 1 起）：只出本课和已学过各课的词；空则整个单元。
  final int? lesson;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}match_clear.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<TripleClearPage> createState() => _TripleClearPageState();
}

class _TripleClearPageState extends State<TripleClearPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(TripleClearPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  TripleClearRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _notice;

  /// 「听不清？看文字」：点一下，所有读音牌直接写出单词（不算错，默认先听）。
  bool _soundText = false;
  bool _finished = false;

  /// 每张读音牌听过几次（EN-T-485：听满两遍后牌面显示单词，静音也能玩）。
  final Map<int, int> _listens = {};

  int get _totalListens => _listens.values.fold(0, (a, b) => a + b);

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
    final List<MatchPair>? pairs = tripleClearFromJson(
      data,
      TripleClearPage.unitKeyFor(widget.assetPath),
      lesson: widget.lesson,
      seed: _seed,
    );
    _round = pairs == null
        ? null
        : TripleClearRound(
            pairs: pairs,
            seed: _seed++,
            keepOrder: widget.lesson != null,
          );
    _listens.clear();
    _soundText = false;
    _notice = null;
    _finished = false;
  }

  void _pick(int i) {
    final r = _round!;
    final card = r.cards[i];
    final res = r.pick(i);
    setState(() {
      _notice = res == TripleMove.full ? _fullNotice : null;
      if (res == TripleMove.picked && card.kind == TripleKind.sound) {
        _listens[i] = (_listens[i] ?? 0) + 1;
      }
      if (r.isFinished) _finished = true;
    });
    if (res == TripleMove.picked || res == TripleMove.cleared) {
      _speech.speak(card.audioId);
    }
  }

  static const _fullNotice = '托盘满了：点托盘里的一张牌放回去，再取别的牌。不算失败。';

  /// 只听一遍读音牌，不取牌（牌面右上角的小喇叭）。
  void _listen(int i) {
    setState(() => _listens[i] = (_listens[i] ?? 0) + 1);
    _speech.speak(_round!.cards[i].audioId);
  }

  void _putBack(int i) {
    setState(() {
      _round!.putBack(i);
      _notice = null;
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
            body: const Center(child: Text('这个单元还没有可玩的三合一，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          final total = r.totalGroups;
          return EnglishSettlement(
            key: const ValueKey('triple-clear-result'),
            // EN-T-505：全清了就至少 1 星（不再「全做完却 0 星，别灰心」）；走弯路多只是星少。
            firstTryCorrect: tripleClearFirstTry(
              total: total,
              misses: r.misses,
            ),
            total: total,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(
                  title: w,
                  explanation: '$w：单词、图片、读音三张凑成一组',
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final hint = r.hint;
        // 没有同组牌可取（或托盘满了）时，指一张不走弯路的牌：取哪张、或放回哪张。
        final sug = hint == null ? r.suggestion : null;
        final sugPick = (sug != null && !sug.$2) ? sug.$1 : null;
        final sugBack = (sug != null && sug.$2) ? sug.$1 : null;
        return LessonScaffold(
          subject: 'english',
          title: '三合一消除',
          phase: 1,
          step: r.clearedGroups,
          total: r.totalGroups,
          onClose: close,
          report: englishReportButton(gameId: 'triple_clear'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '从下面取牌放进托盘：同一个词的单词、图片、读音三张凑齐就消除。',
                textAlign: TextAlign.center,
              ),
              if (englishCaptions.enabled)
                TextButton(
                  key: const ValueKey('triple-clear-show-text'),
                  // 共通字幕规则（S-76-a）：先听，累计听满两遍后才可看文字。
                  onPressed: englishCaptions.canReveal(_totalListens)
                      ? () => setState(() => _soundText = !_soundText)
                      : null,
                  child: Text(
                    _soundText
                        ? '收起读音牌文字'
                        : englishCaptions.canReveal(_totalListens)
                        ? '听不清？看文字'
                        : '再听 ${englishCaptions.requiredPlays - _totalListens} 遍后可看文字',
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (var p = 0; p < r.piles.length; p++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _pile(r, p, hint ?? sugPick),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('托盘 ${r.tray.length}/${r.trayCapacity}'),
              const SizedBox(height: 4),
              Wrap(
                key: const ValueKey('triple-clear-tray'),
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in r.tray)
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: _face(
                        r.cards[t],
                        key: ValueKey('triple-clear-tray-$t'),
                        index: t,
                        hinted: sugBack == t,
                        onTap: () => _putBack(t),
                      ),
                    ),
                ],
              ),
              if (_notice != null || r.tray.length >= r.trayCapacity)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _notice ?? _fullNotice,
                    key: const ValueKey('triple-clear-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _pile(TripleClearRound r, int p, int? hint) {
    final pile = r.piles[p];
    if (pile.isEmpty) return const SizedBox(height: 88);
    final top = pile.last;
    final first = r.tray.isEmpty && r.clearedGroups == 0 && p == 0;
    return Column(
      children: [
        // 牌固定成不大于 72 的正方形，窄格里也不会被压成细长条。
        LayoutBuilder(
          builder: (context, c) {
            final side = c.maxWidth < 72 ? c.maxWidth : 72.0;
            return SizedBox(
              width: side,
              height: side,
              child: FingerHint(
                show: hint == top || first,
                child: _face(
                  r.cards[top],
                  key: ValueKey('triple-clear-card-$top'),
                  index: top,
                  hinted: hint == top,
                  onTap: () => _pick(top),
                ),
              ),
            );
          },
        ),
        Text(
          '${pile.length} 张',
          style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 12),
        ),
      ],
    );
  }

  Widget _face(
    TripleCard c, {
    required Key key,
    required int index,
    required VoidCallback onTap,
    bool hinted = false,
  }) {
    final Widget content = switch (c.kind) {
      TripleKind.word => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          c.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: Color(0xFF1A1A1A),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      TripleKind.picture => wordArtPicture(c.label, size: 40),
      TripleKind.sound => _soundFace(c, index),
    };
    return OutlinedButton(
      key: key,
      style: OutlinedButton.styleFrom(
        // 方形圆角卡片：窄格里默认的胶囊形会把牌面压成细长椭圆、裁掉图和字（EN-T-477）。
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.all(2),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        side: BorderSide(
          width: hinted ? 3 : 1,
          color: hinted ? Colors.orange : Colors.blue,
        ),
      ),
      onPressed: onTap,
      // 撑满外面给的方块：提示高亮时外层是宽松约束，不撑满牌会缩成小块。
      child: SizedBox.expand(child: Center(child: content)),
    );
  }

  /// 读音牌（EN-T-485）：喇叭图标；听满两遍后牌面写出单词，静音也能凑组。
  /// 右上角小喇叭只听不取牌；整张牌点一下是取牌（同时读一遍，算听过一遍）。
  Widget _soundFace(TripleCard c, int index) {
    final n = _listens[index] ?? 0;
    final shown = n >= 2 || _soundText;
    return SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.volume_up, size: 26),
              // 听一遍后先露出首字母和字母数（c _ t），再听一遍才写出整词：
              // 分不清是哪个词时有线索可循，不用靠乱点碰运气（EN-T-515）。
              if (n == 1 && c.label.length > 1)
                Text(
                  '${c.label[0]}${' _' * (c.label.length - 1)}',
                  key: ValueKey('triple-clear-sound-mask-$index'),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Text(
                shown ? c.label : '听 $n/2',
                key: ValueKey('triple-clear-sound-label-$index'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: shown ? 13 : 11,
                  fontWeight: shown ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: InkResponse(
              key: ValueKey('triple-clear-listen-$index'),
              onTap: () => _listen(index),
              radius: 14,
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.replay, size: 14, semanticLabel: '再听一遍'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
