import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/textbook_activity.dart';
import 'en_tile.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'textbook_activity_figures.dart';
import 'word_icon.dart';

/// 课本小活动（EN-T-511）：听做（listen_do）、数数身体部位（count_parts）、单双数（odd_even）。
/// 都是课本里的活动：不要求掌握、不考拼写，只做选择；答错不扣分，可以再选。
/// 题目数据在单元数据同目录 textbook_activities.json，页面只做展示，进度在 [ActivityRound]。
class TextbookActivityPage extends StatefulWidget {
  const TextbookActivityPage({
    super.key,
    required this.assetPath,
    required this.activity,
    this.seed = 0,
    this.onResult,
  });

  final String assetPath;

  /// listen_do / count_parts / odd_even
  final String activity;
  final int seed;
  final void Function(int firstTryCorrect, int total)? onResult;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}textbook_activities.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<TextbookActivityPage> createState() => _TextbookActivityPageState();
}

class _TextbookActivityPageState extends State<TextbookActivityPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(TextbookActivityPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  ActivityRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _message;
  String? _wrongId;
  bool _finished = false;

  static const _titles = {
    'listen_do': '听做小活动',
    'count_parts': '数一数',
    'odd_even': '单数与双数',
  };

  @override
  void initState() {
    super.initState();
    // 每次进来换一组题（seed 为 0 时随机；测试里传固定 seed）。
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
    final qs = activityQuestionsFromJson(
      data,
      TextbookActivityPage.unitKeyFor(widget.assetPath),
      widget.activity,
      seed: _seed++,
    );
    _round = qs.isEmpty ? null : ActivityRound(qs);
    _message = null;
    _wrongId = null;
    _finished = false;
    if (_round != null) _sayCurrent();
  }

  void _sayCurrent() {
    final q = _round!.current;
    final text = q.prompt;
    if (text.isNotEmpty) _speech.speak(text);
  }

  void _pick(ActivityOption o) {
    final r = _round!;
    final ok = r.pick(o.id);
    setState(() {
      if (ok) {
        _wrongId = null;
        _message = '答对了！';
      } else {
        _wrongId = o.id;
        _message = _wrongHint(r.current);
      }
    });
    if (ok && widget.activity == 'odd_even' && r.current.kind == 'sort') {
      _speech.speak(r.current.answer);
    }
  }

  /// 答错的提示：单双数的补数列、找单双数题给对症的话（EN-T-688），其余沿用通用提示。
  String _wrongHint(ActivityQuestion q) {
    if (widget.activity == 'odd_even') {
      if (q.kind == 'seq') {
        final sq = [
          for (final v in (q.raw['seq'] as List)) (v as num?)?.toInt(),
        ];
        final g = sq.indexOf(null);
        final left = g > 0 ? sq[g - 1] : null;
        final right = g < sq.length - 1 ? sq[g + 1] : null;
        final near = [
          if (left != null) '左边是 $left',
          if (right != null) '右边是 $right',
        ].join('、');
        final ansOdd = (int.tryParse(q.answer) ?? 0).isOdd;
        final sameParity = q.options
            .where((o) => (int.tryParse(o.id) ?? 0).isOdd == ansOdd)
            .length;
        final more = sameParity > 1
            ? '选项里有 $sameParity 个${ansOdd ? '单' : '双'}数，要看哪个跟左右数接得上。'
            : '';
        return '再想想：缺口$near，数列每次加 2（倒着数就是减 2），隔一个数写下去。$more';
      }
      if (q.kind == 'pick') {
        final parity = '${q.raw['parity']}';
        if (parity.startsWith('not-')) {
          final word = parity == 'not-odd' ? 'odd' : 'even';
          return '再想想：先在三个数里找出哪两个是 $word，剩下那个就是「不是 $word」的。';
        }
        return '再想想：1、3、5、7、9 是 odd，2、4、6、8、10 是 even，先分清再选。';
      }
    }
    return '再想想，不扣分，可以再选。';
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (!r.next()) {
        _finished = true;
      } else {
        _message = null;
        _wrongId = null;
      }
    });
    if (!_finished) _sayCurrent();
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
        void close() => Navigator.of(context).maybePop();
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有这个活动')),
          );
        }
        if (_finished) {
          return EnglishSettlement(
            onResult: widget.onResult,
            key: const ValueKey('activity-result'),
            firstTryCorrect: r.firstTry,
            total: r.total,
            learned: _learned(r),
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final q = r.current;
        return LessonScaffold(
          subject: 'english',
          title: _titles[widget.activity] ?? '课本小活动',
          phase: 1,
          step: r.index + 1,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: widget.activity),
          body: SingleChildScrollView(
            child: Column(
              key: ValueKey('activity-q-${q.id}'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _instruction(q),
                  key: const ValueKey('activity-instruction'),
                  textAlign: TextAlign.center,
                  style: enTileStyle(fontSize: 17),
                ),
                const SizedBox(height: 8),
                _promptRow(q),
                const SizedBox(height: 8),
                Center(child: _visual(q, r)),
                const SizedBox(height: 12),
                _options(q, r),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _message!,
                      key: const ValueKey('activity-notice'),
                      textAlign: TextAlign.center,
                      style: enTileStyle(fontSize: 16),
                    ),
                  ),
                if (r.answered)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Center(
                      child: EnTile(
                        key: const ValueKey('activity-next'),
                        label: r.isLast ? '完成' : '下一题',
                        onTap: _next,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _instruction(ActivityQuestion q) => switch (widget.activity) {
    'listen_do' => '听指令，点一点是哪个动物',
    'count_parts' => '数一数，选出有几个',
    _ =>
      q.kind == 'seq'
          ? '补齐数列：缺的是哪个数？'
          : q.kind == 'pick'
          ? q.zh
          // 规则不再一直印在题面上（会变成照抄），选错一次后才提示（EN-T-662）。
          : _wrongId == null
          ? '这个数是 odd（单数）还是 even（双数）？'
          : '提示：1、3、5、7、9 是 odd（单数）；2、4、6、8、10 是 even（双数）',
  };

  /// 听做小活动接共通字幕（EN-T-467）：每题听满两遍后才可看字。
  final Map<String, int> _plays = {};

  Widget _promptRow(ActivityQuestion q) {
    final show = widget.activity == 'count_parts' ? q.prompt : '';
    final canShowText = widget.activity == 'listen_do' && q.prompt.isNotEmpty;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (q.prompt.isNotEmpty)
          TextButton.icon(
            key: const ValueKey('activity-listen'),
            onPressed: () {
              setState(() => _plays[q.id] = (_plays[q.id] ?? 0) + 1);
              _speech.speak(q.prompt);
            },
            icon: const Icon(Icons.volume_up),
            label: Text(show.isEmpty ? '听一听' : show),
          ),
        if (canShowText)
          AudioCaption(
            text: q.prompt,
            playedCount: _plays[q.id] ?? 0,
            settings: englishCaptions,
            resetKey: q.id,
          ),
      ],
    );
  }

  Widget _visual(ActivityQuestion q, ActivityRound r) {
    switch (widget.activity) {
      case 'listen_do':
        // 先听再点；答错一次后才给中文提示，答对后看小动物做动作。
        if (!r.answered) {
          return Text(
            r.current.raw['zh'] != null && r.wrongInItem > 0 ? q.zh : '？',
            key: const ValueKey('activity-hint'),
            style: enTileStyle(fontSize: 22),
          );
        }
        return _ActionDemo(
          key: ValueKey('activity-demo-${q.id}'),
          animal: q.answer,
          action: q.raw['action'] as String? ?? '',
          actionZh: q.raw['actionZh'] as String? ?? '',
          zh: q.zh,
        );
      case 'count_parts':
        final who = q.raw['who'] as String? ?? '';
        final part = q.raw['part'] as String? ?? '';
        final groups = (q.raw['groups'] as num?)?.toInt() ?? 1;
        return Column(
          children: [
            Text(q.zh, style: enTileStyle(fontSize: 15)),
            const SizedBox(height: 6),
            if (who == 'children')
              ChildrenFigure(count: groups)
            else if (who == 'things')
              // 课本「How many apples?」式数数：把东西一个个摆出来数（EN-T-686）。
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < groups; i++)
                    wordArtPicture(part, size: 44),
                ],
              )
            else
              PartsFigure(who: who, part: part),
          ],
        );
      default:
        if (q.kind == 'seq') {
          final seq = [
            for (final v in (q.raw['seq'] as List))
              v == null ? null : (v as num).toInt(),
          ];
          return SequenceStrip(
            seq: seq,
            filled: r.answered ? int.tryParse(q.answer) : null,
          );
        }
        if (q.kind == 'pick') return const SizedBox(height: 8);
        return Column(
          children: [
            Text(
              '${q.raw['number']}',
              key: const ValueKey('activity-number'),
              style: enTileStyle(fontSize: 64, fontWeight: FontWeight.bold),
            ),
            Text(q.zh, style: enTileStyle(fontSize: 15)),
          ],
        );
    }
  }

  Widget _options(ActivityQuestion q, ActivityRound r) {
    final animals = widget.activity == 'listen_do';
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final o in q.options)
          animals
              ? _AnimalCard(
                  key: ValueKey('activity-option-${o.id}'),
                  animal: o.id,
                  wrong: _wrongId == o.id,
                  right: r.answered && o.id == q.answer,
                  onTap: r.answered ? null : () => _pick(o),
                )
              : _ChoiceButton(
                  key: ValueKey('activity-option-${o.id}'),
                  option: o,
                  wrong: _wrongId == o.id,
                  right: r.answered && o.id == q.answer,
                  onTap: r.answered ? null : () => _pick(o),
                ),
      ],
    );
  }

  List<SettlementLearnedItem> _learned(ActivityRound r) {
    final seen = <String>{};
    final out = <SettlementLearnedItem>[];
    for (final q in r.questions) {
      switch (widget.activity) {
        case 'listen_do':
          if (seen.add(q.answer)) {
            out.add(SettlementLearnedItem(title: q.prompt, explanation: q.zh));
          }
        case 'count_parts':
          final key = q.raw['part'] as String? ?? q.id;
          if (seen.add(key)) {
            out.add(
              SettlementLearnedItem(
                title: q.prompt,
                explanation: q.zh.replaceFirst('数一数：', ''),
              ),
            );
          }
        default:
          if (seen.add(q.kind)) {
            out.add(
              q.kind == 'sort'
                  ? const SettlementLearnedItem(
                      title: 'odd / even',
                      explanation: 'odd 是单数，even 是双数',
                    )
                  : q.kind == 'pick'
                  ? const SettlementLearnedItem(
                      title: 'one、three、five、seven、nine',
                      explanation:
                          '这些是 odd（单数）；two、four、six、eight、ten 是 even（双数）',
                    )
                  : const SettlementLearnedItem(
                      title: '补数列',
                      explanation: '单数、双数的数列每次加 2，一个隔一个补齐',
                    ),
            );
          }
      }
    }
    return out;
  }
}

class _AnimalCard extends StatelessWidget {
  const _AnimalCard({
    super.key,
    required this.animal,
    required this.wrong,
    required this.right,
    required this.onTap,
  });

  final String animal;
  final bool wrong;
  final bool right;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = right
        ? Colors.green
        : wrong
        ? Colors.red
        : Colors.blue;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: color, width: right || wrong ? 3 : 1),
    );
    return SizedBox(
      width: 96,
      child: Material(
        color: Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          enableFeedback: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                wordArtPicture(animal, size: 52),
                const SizedBox(height: 4),
                Text(animal, style: enTileStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    super.key,
    required this.option,
    required this.wrong,
    required this.right,
    required this.onTap,
  });

  final ActivityOption option;
  final bool wrong;
  final bool right;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = right
        ? Colors.green
        : wrong
        ? Colors.red
        : Colors.blue;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: color, width: right || wrong ? 3 : 1),
    );
    return SizedBox(
      width: 120,
      child: Material(
        color: Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          enableFeedback: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  option.label,
                  style: enTileStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                if (option.sub.isNotEmpty)
                  Text(option.sub, style: enTileStyle(fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 答对后：小动物把动作做一遍（只当配图，不考动作词）。
class _ActionDemo extends StatefulWidget {
  const _ActionDemo({
    super.key,
    required this.animal,
    required this.action,
    required this.actionZh,
    required this.zh,
  });

  final String animal;
  final String action;
  final String actionZh;
  final String zh;

  @override
  State<_ActionDemo> createState() => _ActionDemoState();
}

class _ActionDemoState extends State<_ActionDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: widget.action == 'run' || widget.action == 'swim'
              ? Offset(bounceFor(widget.action, _c.value), 0)
              : Offset(0, bounceFor(widget.action, _c.value)),
          child: child,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            wordArtPicture(widget.animal, size: 72),
            const SizedBox(width: 8),
            Icon(
              actionIcon(widget.action),
              size: 40,
              color: const Color(0xFFFB8C00),
              semanticLabel: widget.actionZh,
            ),
          ],
        ),
      ),
      Text(widget.zh, style: enTileStyle(fontSize: 18)),
    ],
  );
}
