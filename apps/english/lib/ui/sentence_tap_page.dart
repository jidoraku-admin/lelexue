import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/sentence_tap_round.dart';
import 'lx_loading_view.dart';

/// 点词成句（EN-T-398）：听句子，按顺序点掉落的词卡拼成整句，下面配中文意思。
/// 有重听和提示，不计时、不扣分、没有排行榜和广告；第一句用一只手指加发光圈教会玩法。
/// 页面只做展示；判定在 [SentenceTapRound]。数据在单元数据同目录 sentence_tap.json。
class SentenceTapPage extends StatefulWidget {
  const SentenceTapPage({super.key, required this.assetPath, this.seed = 0});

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
    final items = sentenceTapItemsFromJson(
      data,
      SentenceTapPage.unitKeyFor(widget.assetPath),
      seed: _seed++,
    );
    _round = items.isEmpty ? null : SentenceTapRound(items: items, seed: _seed);
    _message = null;
    _shake = null;
    _glow = null;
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
        _message = '不是这个词，再听一遍想一想。不扣分。';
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
          return Scaffold(
            body: _SentenceResult(
              key: const ValueKey('sentence-tap-result'),
              sentences: r.learned,
              onAgain: () => setState(() => _start(_data!)),
              onGrowth: close,
            ),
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
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'sentence_tap'),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '听句子，按顺序点词卡',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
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
                  style: const TextStyle(fontSize: 16),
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
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < r.cards.length; i++)
                      if (!r.used[i])
                        _DropCard(
                          key: ValueKey('sentence-tap-card-${r.index}-$i'),
                          word: r.cards[i],
                          delay: i,
                          glow: glow == i,
                          finger: teach && glow == i,
                          shake: _shake == i,
                          onTap: () => _tap(i),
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
              color: glow ? Colors.amber : Colors.transparent,
              width: glow ? 4 : 0,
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
            style: const TextStyle(fontSize: 20),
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

/// 结算页：这一局拼出的句子竖排列出（英文整句 + 中文意思），不截断。
class _SentenceResult extends StatelessWidget {
  const _SentenceResult({
    super.key,
    required this.sentences,
    required this.onAgain,
    required this.onGrowth,
  });

  final List<SentenceTapItem> sentences;
  final VoidCallback onAgain;
  final VoidCallback onGrowth;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9D6), LxColors.background],
        ),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Text(
                  '这一局你拼对了 ${sentences.length} 句',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                const LxStars(count: 3, size: 40),
                const SizedBox(height: 16),
                for (final s in sentences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LxCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.en,
                            key: ValueKey('sentence-tap-result-en-${s.id}'),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: LxColors.text,
                            ),
                          ),
                          Text(
                            s.zh,
                            style: const TextStyle(
                              fontSize: 15,
                              color: LxColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                LxButton.primary(label: '再来一组', onPressed: onAgain),
                const SizedBox(height: 12),
                LxButton.secondary(label: '看看成长', onPressed: onGrowth),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
