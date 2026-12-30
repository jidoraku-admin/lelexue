import '../domain/item_result.dart';
import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/sentence_tap_round.dart';
import 'en_one_row.dart';
import 'en_tile.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 点词成句（EN-T-398）：听句子，按顺序点掉落的词卡拼成整句，下面配中文意思。
/// 有重听和提示，不计时、不扣分、没有排行榜和广告；第一句用一只手指加发光圈教会玩法。
/// 页面只做展示；判定在 [SentenceTapRound]。数据在单元数据同目录 sentence_tap.json。
class SentenceTapPage extends StatefulWidget {
  const SentenceTapPage({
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
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}sentence_tap.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<SentenceTapPage> createState() => _SentenceTapPageState();
}

class _SentenceTapPageState extends State<SentenceTapPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(SentenceTapPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  SentenceTapRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _message;
  int? _shake;
  int? _glow;
  bool _finished = false;
  int _firstTry = 0;
  final List<ItemResult> _items = [];

  @override
  void initState() {
    super.initState();
    // 每次进来换一批题（seed 为 0 时随机；测试里传固定 seed）。
    _seed = widget.seed != 0
        ? widget.seed
        : DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  void _start(Map<String, dynamic> data) {
    final items = sentenceTapItemsFromJson(
      data,
      SentenceTapPage.unitKeyFor(widget.assetPath),
      seed: _seed++,
      lesson: widget.lesson,
    );
    _round = items.isEmpty ? null : SentenceTapRound(items: items, seed: _seed);
    _message = null;
    _shake = null;
    _glow = null;
    _firstTry = 0;
    _items.clear();
    _finished = false;
    if (_round != null) _speech.speak(_round!.current.en);
  }

  void _tap(int card) {
    final r = _round!;
    if (r.itemDone || r.used[card]) return;
    final ok = r.tap(card);
    setState(() {
      _glow = null;
      _shake = ok ? null : card;
      if (ok) {
        _message = r.itemDone ? '拼对了！听听整句。' : null;
      } else {
        _message = '不是这个词，再听一遍想一想。可以再点，不限次数。';
        if (r.autoHint) _glow = r.nextCard;
      }
    });
    if (ok && r.itemDone) _speech.speak(r.current.en);
  }

  void _hint() {
    final r = _round!;
    setState(() {
      _glow = r.hint();
      _message = _glow == null ? null : '发光的词就是下一个。';
    });
  }

  void _next() {
    final r = _round!;
    if (r.wrongInItem == 0) _firstTry++;
    _items.add(ItemResult(r.current.en, firstTry: r.wrongInItem == 0));
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _message = null;
        _shake = null;
        _glow = null;
      }
    });
    if (!_finished) _speech.speak(r.current.en);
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
            body: const Center(child: Text('这个单元还没有可拼的句子，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            onResult: widget.onResult,
            onEmbeddedFinish: widget.onFinished,
            key: const ValueKey('sentence-tap-result'),
            firstTryCorrect: _firstTry,
            total: r.items.length,
            items: _items,
            learned: [
              for (final s in r.learned)
                SettlementLearnedItem(title: s.en, explanation: s.zh),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final item = r.current;
        // 第一句还没点过任何词：用手指加发光圈教会玩法。
        final teach = r.index == 0 && r.placed == 0 && r.wrongInItem == 0;
        final glow = _glow ?? (teach ? r.nextCard : null);
        return LessonScaffold(
          subject: 'english',
          title: '点词成句',
          phase: 1,
          step: (r.index + 1).clamp(1, r.total),
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'sentence_tap', questionId: r.current.id),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '听句子，按顺序点词卡',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 18,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('sentence-tap-listen'),
                      onPressed: () => _speech.speak(item.en),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('重听'),
                    ),
                    TextButton.icon(
                      key: const ValueKey('sentence-tap-hint'),
                      onPressed: r.itemDone ? null : _hint,
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text('提示'),
                    ),
                  ],
                ),
                Text(
                  item.zh,
                  key: const ValueKey('sentence-tap-zh'),
                  textAlign: TextAlign.center,
                  style: enTileStyle(fontSize: 16),
                ),
                Container(
                  key: const ValueKey('sentence-tap-built'),
                  constraints: const BoxConstraints(minHeight: 56),
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                  child: Text(
                    r.built.join(' '),
                    textAlign: TextAlign.center,
                    style: enTileStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                EnOneRow(
                  labels: r.cards,
                  style: enTileStyle(fontSize: 20),
                  chipPadding: 36,
                  minChipWidth: 56,
                  gap: 10,
                  children: [
                    // 已点掉的牌原位留空（占位不显示），其余牌位置不变，点哪个就是哪个（EN-T-406）。
                    for (var i = 0; i < r.cards.length; i++)
                      Visibility(
                        key: ValueKey('sentence-tap-slot-${r.index}-$i'),
                        visible: !r.used[i],
                        maintainSize: true,
                        maintainState: true,
                        maintainAnimation: true,
                        child: _DropCard(
                          key: ValueKey('sentence-tap-card-${r.index}-$i'),
                          word: r.cards[i],
                          delay: i,
                          glow: glow == i,
                          finger: teach && glow == i,
                          shake: _shake == i,
                          onTap: () => _tap(i),
                        ),
                      ),
                  ],
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _message!,
                      key: const ValueKey('sentence-tap-notice'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (r.itemDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LxButton.primary(
                      key: const ValueKey('sentence-tap-next'),
                      label: r.isFinished ? '看结果' : '下一句',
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

/// 一张掉落的词卡：进场时从上方落下，发光时描边加粗，教学时叠一只手指。
class _DropCard extends StatelessWidget {
  const _DropCard({
    super.key,
    required this.word,
    required this.delay,
    required this.glow,
    required this.finger,
    required this.shake,
    required this.onTap,
  });

  final String word;
  final int delay;
  final bool glow;
  final bool finger;
  final bool shake;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final card = Material(
      color: shake ? color.errorContainer : color.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              // 描边宽度固定，发光与否不改牌的大小，其余牌不会跟着挪位（EN-T-406）。
              color: glow ? Colors.amber : Colors.transparent,
              width: 4,
            ),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.7),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Text(
            word,
            textAlign: TextAlign.center,
            style: enTileStyle(fontSize: 20),
          ),
        ),
      ),
    );
    final stacked = finger
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              card,
              const Positioned(
                right: -6,
                bottom: -18,
                child: Icon(Icons.touch_app, size: 32, color: Colors.orange),
              ),
            ],
          )
        : card;
    // 从舞台上方真正掉下来：落差大、逐张错开、落地回弹。
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 900 + 180 * delay),
      curve: Curves.bounceOut,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -220 * (1 - t)),
          child: child,
        ),
      ),
      child: stacked,
    );
  }
}
