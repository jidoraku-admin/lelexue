// CH-86 要求页 03：词牌搭路。把手牌里能接上的词拖到路的下一格：接上就铺成一段路，
// 接不上弹回（不扣分、无倒计时）；铺到终点小芽过桥。规则与会话沿用 WordChainSession。
// 连错 2 次高亮可接的牌；完成说「你接对了 N 条路」。

import 'dart:math' show Random;

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        FeedbackSheet,
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        SettlementLearnedItem;

import '../domain/word_chain_session.dart';
import 'word_road_board.dart';
import '../feedback_entry.dart';
import 'reveal_on_show.dart';
import 'chinese_settlement.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

/// 重排题序，使相邻两条路不用同一个接龙字（maxRun 默认 1）。
/// 贪心：每次取第一条不会造成超限的；取不到时按原序（数据本身无法满足）。
List<WordChainRound> orderRoadRounds(
  List<WordChainRound> rounds, {
  int maxRun = 1,
}) {
  final left = List.of(rounds);
  final out = <WordChainRound>[];
  while (left.isNotEmpty) {
    var pick = 0;
    for (var i = 0; i < left.length; i++) {
      final k = left[i].start.key;
      final run = out.reversed.takeWhile((r) => r.start.key == k).length;
      if (run < maxRun) {
        pick = i;
        break;
      }
    }
    out.add(left.removeAt(pick));
  }
  return out;
}

/// CH-136 ②：词牌搭路一次出 [count] 条路：先取本课的，不足用单元内其他课补。
List<WordChainRound> roadRoundsForPlay(
  List<WordChainRound> lesson,
  List<WordChainRound> unit, {
  int count = 5,
  Random? rng,
}) {
  // 先按接龙字各取一条（本课优先，不足用单元内的补），再用同字的补满，
  // 避免一局五条路里同一个字占三条、前后两条几乎一样。
  // 每次打开随机取：同一课再玩一局，路和顺序不再一模一样。
  // [rng] 为 null 时保持原序（测试可复现），入口传 Random() 才随机。
  List<WordChainRound> mix(List<WordChainRound> l) =>
      rng == null ? l : (List.of(l)..shuffle(rng));
  final pool = [
    ...mix(lesson),
    ...mix([
      for (final r in unit)
        if (!lesson.contains(r)) r,
    ]),
  ];
  final out = <WordChainRound>[];
  final keys = <String>{};
  // 互为反向的同一条路（秋天→秋风、秋风→秋天）只算一条：看起始词加接上的词是不是同一批。
  final seen = <String>{};
  String sig(WordChainRound r) => ([
    r.start.word,
    for (final c in r.hand)
      if (c.key == r.start.key) c.word,
  ]..sort()).join('|');
  for (final r in pool) {
    if (out.length >= count) break;
    if (!keys.contains(r.start.key) && !seen.contains(sig(r))) {
      keys.add(r.start.key);
      seen.add(sig(r));
      out.add(r);
    }
  }
  for (final r in pool) {
    if (out.length >= count) break;
    if (!out.contains(r) && !seen.contains(sig(r))) {
      seen.add(sig(r));
      out.add(r);
    }
  }
  return out;
}

class WordRoadPage extends StatefulWidget {
  const WordRoadPage({
    super.key,
    required this.rounds,
    required this.onAnswer,
    this.title = '词牌搭路',
    this.onComplete,
  });

  final List<WordChainRound> rounds;
  final AnswerReporter onAnswer;
  final String title;
  final VoidCallback? onComplete;

  @override
  State<WordRoadPage> createState() => _WordRoadPageState();
}

class _WordRoadPageState extends State<WordRoadPage> {
  late List<WordChainRound> _queue = orderRoadRounds(widget.rounds);
  int _index = 0;
  late WordChainSession _s = WordChainSession(_queue[0], widget.onAnswer);
  final List<String> _laid = [];
  int _streakWrong = 0;
  bool _bounce = false;
  int _roads = 0;
  int _firstTry = 0;
  bool _roadWrong = false;
  String _lastWrong = '';
  bool _allDone = false;

  WordChainRound get _round => _queue[_index];

  void _play(int handIndex) {
    if (_s.finished) return;
    final word = _s.hand[handIndex].item.prompt;
    setState(() {
      final ok = _s.play(handIndex);
      if (ok) {
        _laid.add(word);
        _streakWrong = 0;
        _bounce = false;
      } else {
        _streakWrong++;
        _lastWrong = word;
        _roadWrong = true;
        _bounce = true;
      }
    });
  }

  void _reset() {
    _s = WordChainSession(_round, widget.onAnswer);
    _laid.clear();
    _streakWrong = 0;
    _bounce = false;
    _roadWrong = false;
  }

  void _next() {
    setState(() {
      _roads++;
      if (!_roadWrong) _firstTry++;
      if (_index + 1 >= _queue.length) {
        _allDone = true;
        widget.onComplete?.call();
        return;
      }
      _index++;
      _reset();
    });
  }

  void _again() => setState(() {
    _queue = orderRoadRounds(List.of(widget.rounds)..shuffle());
    _index = 0;
    _roads = 0;
    _firstTry = 0;
    _allDone = false;
    _reset();
  });

  Widget _chip(String word, {bool glow = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: LxColors.background,
      border: Border.all(
        color: glow ? LxColors.text : LxColors.outline,
        width: glow ? 3 : 1,
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      word,
      style: const TextStyle(fontSize: 22, color: LxColors.text),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_allDone) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'word_road',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: _queue.length,
        total: _queue.length,
        onClose: () => Navigator.of(context).maybePop(),
        body: Column(
          children: [
            Text(
              '你接对了 $_roads 条路',
              key: const ValueKey('road-result'),
              style: const TextStyle(fontSize: 22, color: LxColors.text),
            ),
            Expanded(
              child: chineseSettlement(
                key: const ValueKey('road-settlement'),
                firstTryCorrect: _firstTry,
                total: _queue.length,
                learnedTitle: '这一局学到了什么',
                learned: [
                  for (final r in widget.rounds)
                    SettlementLearnedItem(
                      title: '「${r.start.key}」的词语接龙',
                      explanation: r.hint.isNotEmpty
                          ? r.hint
                          : '含有「${r.start.key}」的词语都能接在它后面。',
                    ),
                ],
                onForward: () => Navigator.of(context).maybePop(),
                onReplay: _again,
              ),
            ),
          ],
        ),
      );
    }
    final done = _s.finished;
    final top = _s.top.attribute;
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title,
      report: chineseReportButton(
        targetId: 'word_road',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _index,
      total: _queue.length,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '把含有「${_round.start.key}」的词拖到路上',
            key: const ValueKey('road-prompt'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: LxColors.textSecondary),
          ),
          if (_round.hint.isNotEmpty)
            Text(
              _round.hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: LxColors.textSecondary),
            ),
          const SizedBox(height: 12),
          LxCard(
            child: WordRoadBoard(
              start: _round.start.word,
              laid: _laid,
              cells: _round.linkCount,
              onDrop: _play,
              bounce: _bounce,
            ),
          ),
          const SizedBox(height: 8),
          // 讲解框在路板（题卡）下面、同宽，按钮完整可见。
          if (_bounce && !done)
            RevealOnShow(
              child: FeedbackSheet.explain(
                key: const ValueKey('road-bounce'),
                message: '「$_lastWrong」里没有「${_round.start.key}」，接不上，弹回来了，换一张试试',
                onContinue: () => setState(() => _bounce = false),
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _s.hand.length; i++)
                Draggable<int>(
                  key: ValueKey('road-card-${_s.hand[i].item.id}'),
                  data: i,
                  feedback: Material(
                    color: Colors.transparent,
                    child: _chip(_s.hand[i].item.prompt),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: _chip(_s.hand[i].item.prompt),
                  ),
                  child: GestureDetector(
                    key: ValueKey('road-tap-${_s.hand[i].item.id}'),
                    onTap: done ? null : () => _play(i),
                    child: _chip(
                      _s.hand[i].item.prompt,
                      glow: _streakWrong >= 2 && _s.hand[i].attribute == top,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (done) ...[
            const Text(
              '路铺通了，小芽过桥！',
              key: ValueKey('road-done'),
              textAlign: TextAlign.center,
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            LxButton.primary(
              key: const ValueKey('road-next-btn'),
              label: _index + 1 >= _queue.length ? '完成' : '下一条路',
              onPressed: _next,
            ),
          ],
        ],
      ),
    );
  }
}
