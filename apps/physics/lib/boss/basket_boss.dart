// 章 Boss「归类闯关」（PH-IN-110）：把卡片放进正确的筐，答对一张让 Boss 掉一点血。
// 数据来自 assets/.../data/bossbasket-chNN.json（只换数据即可换章、换版本）；
// 页面只收「数据＋通过回调」，不读本科全局状态（决定 0093）。不计时，答错不扣经验。
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import '../boss_figure.dart';
import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';
import '../story/story_chain.dart';
import '../story/race_story.dart' show StorySegment;

/// 章 Boss 前的可选故事（0043：弹层观看，跳过或播完都不影响进度）。
typedef BossStory = ({
  Future<List<StorySegment>> Function() load,
  List<StorySegment> Function(List<StorySegment> all) pick,
  AnimationService Function() service,
  AnimationKey animationKey,
});

class BasketCard {
  const BasketCard(this.text, this.basket, this.why);
  final String text;
  final String basket;
  final String why;
}

class BasketRound {
  const BasketRound({
    required this.point,
    required this.prompt,
    required this.baskets,
    required this.cards,
    required this.learn,
  });

  /// 对应教材小节 / 知识点名称（失败时列为薄弱点）。
  final String point;
  final String prompt;

  /// 筐：id → 名称（保持数据里的顺序）。
  final Map<String, String> baskets;
  final List<BasketCard> cards;

  /// 本轮学到的一句话。
  final String learn;
}

class BasketBossData {
  const BasketBossData({
    required this.id,
    required this.title,
    required this.intro,
    required this.passRate,
    required this.rounds,
    required this.texts,
  });

  final String id;
  final String title;
  final String intro;
  final double passRate;
  final List<BasketRound> rounds;
  final Map<String, String> texts;

  int get total => rounds.fold(0, (a, r) => a + r.cards.length);
  int get passDamage => (total * passRate).ceil();

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

const basketBossTextKeys = [
  'hp',
  'round',
  'pickBasket',
  'hit',
  'miss',
  'next',
  'nextRound',
  'result',
  'failed',
  'weak',
  'retry',
  'cleared',
  'back',
  'learnedSuffix',
];

BasketBossData parseBasketBoss(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in basketBossTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  final rounds = <BasketRound>[];
  for (final r in (j['rounds'] as List).cast<Map<String, dynamic>>()) {
    final baskets = {
      for (final b in (r['baskets'] as List).cast<Map<String, dynamic>>())
        b['id'] as String: b['label'] as String,
    };
    final cards = [
      for (final c in (r['cards'] as List).cast<Map<String, dynamic>>())
        BasketCard(c['text'] as String, c['basket'] as String, c['why'] as String),
    ];
    for (final c in cards) {
      if (!baskets.containsKey(c.basket)) {
        throw FormatException('卡片「${c.text}」指向不存在的筐 ${c.basket}');
      }
    }
    // 每个筐至少有一张卡，否则这个筐是摆设。
    for (final id in baskets.keys) {
      if (!cards.any((c) => c.basket == id)) {
        throw FormatException('筐 $id 没有对应卡片');
      }
    }
    rounds.add(BasketRound(
      point: r['point'] as String,
      prompt: r['prompt'] as String,
      baskets: baskets,
      cards: cards,
      learn: r['learn'] as String,
    ));
  }
  return BasketBossData(
    id: j['id'] as String,
    title: j['title'] as String,
    intro: j['intro'] as String,
    passRate: (j['passRate'] as num).toDouble(),
    rounds: rounds,
    texts: texts,
  );
}

/// 读取数据后构造页面；读取失败给出提示，不白屏。
class BasketBossLoader extends StatefulWidget {
  const BasketBossLoader({
    super.key,
    required this.assetName,
    required this.chapter,
    this.onPassed,
    this.practice = false,
    this.story,
  });

  final BossStory? story;

  /// 如 `bossbasket-ch06.json`。
  final String assetName;
  final int chapter;
  final VoidCallback? onPassed;

  /// 练习模式：没有 Boss 和血条，做完直接结算（用于课内练习）。
  final bool practice;

  @override
  State<BasketBossLoader> createState() => _BasketBossLoaderState();
}

class _BasketBossLoaderState extends State<BasketBossLoader> {
  Future<BasketBossData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData(widget.assetName))
        .then(parseBasketBoss);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BasketBossData>(
      future: _future,
      builder: (context, s) {
        if (s.hasData) {
          return BasketBossPage(
            data: s.data!,
            chapter: widget.chapter,
            onPassed: widget.onPassed,
            practice: widget.practice,
            story: widget.story,
          );
        }
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 2,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: s.hasError
                ? const Text('关卡数据读取失败，请稍后再试。')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

enum _Phase { play, failed, cleared }

/// 本次运行里每个 Boss 打得最好的一次成绩（只升不降）：再挑战打得差，星级也不会掉。
final Map<String, List<bool>> _bestByBoss = {};

/// 测试用：清空「历史最好」记录。
void resetBasketBossBestForTest() => _bestByBoss.clear();

class BasketBossPage extends StatefulWidget {
  const BasketBossPage({
    super.key,
    required this.data,
    required this.chapter,
    this.onPassed,
    this.practice = false,
    this.story,
  });

  final BossStory? story;
  final BasketBossData data;
  final int chapter;
  final VoidCallback? onPassed;
  final bool practice;

  @override
  State<BasketBossPage> createState() => _BasketBossPageState();
}

class _BasketBossPageState extends State<BasketBossPage> {
  _Phase _phase = _Phase.play;
  int _round = 0;
  int _card = 0;
  int _attempt = 0;

  /// 当前卡片是否已作答（作答后显示对错与讲解，再点「下一张」）。
  String? _picked;
  late List<List<int>> _order = _shuffle();
  final List<bool> _results = [];
  final Set<String> _weak = {};

  List<bool> get _bestResults => _bestByBoss[_d.id] ?? _results;

  void _recordBest() {
    final best = _bestByBoss[_d.id];
    final now = _results.where((x) => x).length;
    if (best == null || now > best.where((x) => x).length) {
      _bestByBoss[_d.id] = List.of(_results);
    }
  }

  BasketBossData get _d => widget.data;
  BasketRound get _r => _d.rounds[_round];
  BasketCard get _c => _r.cards[_order[_round][_card]];
  int get _damage => _results.where((x) => x).length;

  /// 每次挑战洗一次卡片顺序（种子随挑战次数变，保证再挑战不是同一顺序）。
  List<List<int>> _shuffle() => [
        for (var i = 0; i < _d.rounds.length; i++)
          (List.generate(_d.rounds[i].cards.length, (k) => k)
            ..shuffle(math.Random(_d.id.hashCode + i * 31 + _attempt * 7))),
      ];

  Future<void> _openStory() async {
    final st = widget.story!;
    final List<StorySegment> segs;
    try {
      segs = st.pick(await st.load());
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: segs,
            service: st.service(),
            animationKey: st.animationKey,
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  void _pick(String basket) {
    if (_picked != null) return;
    final ok = basket == _c.basket;
    setState(() {
      _picked = basket;
      _results.add(ok);
      if (!ok) _weak.add(_r.point);
    });
  }

  void _next() {
    setState(() {
      _picked = null;
      if (_card + 1 < _r.cards.length) {
        _card++;
      } else if (_round + 1 < _d.rounds.length) {
        _round++;
        _card = 0;
      } else {
        final pass = widget.practice || _damage >= _d.passDamage;
        if (pass) _recordBest();
        _phase = pass ? _Phase.cleared : _Phase.failed;
        if (pass) widget.onPassed?.call();
      }
    });
  }

  void _retry() {
    setState(() {
      _attempt++;
      _phase = _Phase.play;
      _round = 0;
      _card = 0;
      _picked = null;
      _results.clear();
      _weak.clear();
      _order = _shuffle();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: _d.id,
        kind: FeedbackTargetKind.game,
        unit: 'u${widget.chapter}',
      ),
      trailing: widget.story == null
          ? null
          : LxIconButton(
              key: const Key('boss-story-open'),
              onPressed: _openStory,
              icon: Icons.auto_stories_rounded,
              tooltip: _d.texts['story'] ?? '',
            ),
      body: switch (_phase) {
        _Phase.play => _play(),
        _Phase.failed => _failed(),
        _Phase.cleared => _cleared(),
      },
    );
  }

  Widget _hpBar() {
    if (widget.practice) return const SizedBox.shrink();
    final hp = math.max(0, _d.total - _damage);
    return Column(
      children: [
        BossFigure(hp: hp, maxHp: _d.total),
        const SizedBox(height: 6),
        Text(
          _d.text('hp', {'hp': hp, 'max': _d.total, 'pass': _d.passDamage}),
          key: const Key('basket-hp'),
        ),
      ],
    );
  }

  Widget _play() {
    final ok = _picked == null ? null : _picked == _c.basket;
    final done = _picked != null;
    final last = _round + 1 == _d.rounds.length && _card + 1 == _r.cards.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _hpBar(),
        const SizedBox(height: 12),
        Text(
          _d.text('round', {
            'n': _round + 1,
            'total': _d.rounds.length,
            'point': _r.point,
          }),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (_round == 0 && _card == 0 && !done) ...[
          const SizedBox(height: 4),
          Text(_d.intro),
        ],
        const SizedBox(height: 8),
        Text(_r.prompt),
        const SizedBox(height: 12),
        Draggable<String>(
          data: _c.basket,
          maxSimultaneousDrags: done ? 0 : 1,
          feedback: Material(
            color: Colors.transparent,
            child: _cardFace(opacity: 0.85),
          ),
          childWhenDragging: Opacity(opacity: 0.3, child: _cardFace()),
          child: _cardFace(ok: ok),
        ),
        const SizedBox(height: 4),
        Text(
          _d.text('pickBasket', {
            'n': _card + 1,
            'total': _r.cards.length,
          }),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF757575)),
        ),
        const SizedBox(height: 12),
        // 筐按列排：3 个及以下一行放下，4 个以上排两列，手机上不用滚动就能看到全部筐和反馈。
        LayoutBuilder(
          builder: (context, box) {
            final n = _r.baskets.length;
            final cols = n <= 3 ? n : 2;
            final w = (box.maxWidth - 10 * (cols - 1)) / cols;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in _r.baskets.entries)
                  SizedBox(width: w, child: _basket(e.key, e.value)),
              ],
            );
          },
        ),
        if (done) ...[
          const SizedBox(height: 12),
          // 对、错两种反馈留同样的高度，下一步按钮的位置不跳。
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Text(
              ok!
                  ? _d.text('hit', {'why': _c.why})
                  : _d.text('miss', {
                      'basket': _r.baskets[_c.basket]!,
                      'why': _c.why,
                    }),
              key: const Key('basket-feedback'),
              style: TextStyle(
                color: ok ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
              ),
            ),
          ),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('basket-next'),
            onPressed: _next,
            label: last
                ? _d.text('result')
                : (_card + 1 == _r.cards.length
                      ? _d.text('nextRound')
                      : _d.text('next')),
          ),
        ],
      ],
    );
  }

  Widget _cardFace({double opacity = 1, bool? ok}) {
    final color = ok == null
        ? const Color(0xFFFFF8E1)
        : (ok ? const Color(0xFFDFF5E1) : const Color(0xFFFFE3E0));
    return Opacity(
      opacity: opacity,
      child: Container(
        key: const Key('basket-card'),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.all(14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFB300), width: 2),
        ),
        child: Text(
          _c.text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _basket(String id, String label) {
    final picked = _picked;
    final isRight = picked != null && id == _c.basket;
    final isWrongPick = picked == id && id != _c.basket;
    final color = isRight
        ? const Color(0xFFDFF5E1)
        : isWrongPick
        ? const Color(0xFFFFE3E0)
        : const Color(0xFFE3F2FD);
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => _picked == null,
      onAcceptWithDetails: (_) => _pick(id),
      builder: (context, cand, _) => GestureDetector(
        key: Key('basket-$id'),
        onTap: () => _pick(id),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              width: cand.isNotEmpty ? 3 : 1.5,
              color: cand.isNotEmpty
                  ? const Color(0xFF2962FF)
                  : const Color(0xFF90A4AE),
            ),
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  Widget _failed() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _hpBar(),
        const SizedBox(height: 12),
        Text(
          _d.text('failed', {'damage': _damage, 'pass': _d.passDamage}),
          key: const Key('basket-failed'),
        ),
        const SizedBox(height: 8),
        Text(
          _d.text('failedStars', {'need': math.max(1, _d.passDamage - _damage)}),
          key: const Key('basket-failed-stars'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(_d.text('weak', {'names': _weak.join('、')})),
        const SizedBox(height: 12),
        LxButton.primary(
          key: const Key('basket-retry'),
          onPressed: _retry,
          label: _d.text('retry'),
        ),
      ],
    );
  }

  Widget _cleared() {
    return PhysicsSettlement(
      key: const Key('basket-settlement'),
      results: List.of(_bestResults),
      summaryLine: widget.practice
          ? null
          : _d.text('cleared', {'damage': _bestResults.where((x) => x).length}),
      learned: [
        for (final r in _d.rounds)
          SettlementLearnedItem(title: r.point, explanation: r.learn),
      ],
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}
