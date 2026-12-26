import '../../content/chemistry_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_guide.dart';
import '../chemistry_result.dart';
import '../../content/chemistry_unit1_match_content.dart';
import '../../scoring/chemistry_scoring.dart';
import '../report_entry.dart';

/// 第一单元「仪器配对」：先点一件仪器，再点它的用途，完成配对。
///
/// 无时间限制，不计时、不扣分。判定由共通玩法框架 [MatchEngine] 完成（S-09 接口），
/// 界面保持仪器在左、用途在右的两列；每件仪器的第一次配对计为一次作答，
/// 经框架 onAnswer 回调进入 [ChemistryScoring.recordAnswer] 记录 1★ 掌握草稿。
/// 答错时由本页从自己的数据取出正确用途与原理解释（引擎不返回正确答案）。
class U1MatchPage extends StatefulWidget {
  const U1MatchPage({
    super.key,
    required this.scoring,
    required this.unit,
    this.title = '仪器配对：仪器与用途',
  });

  final ChemistryScoring scoring;
  final U1MatchUnit unit;
  final String title;

  @override
  State<U1MatchPage> createState() => _U1MatchPageState();
}

class _U1MatchPageState extends State<U1MatchPage> {
  int _roundIndex = 0;
  int? _selected;

  /// 本轮已配对的仪器：仪器下标 → 所选用途下标。
  final Map<int, int> _paired = {};

  /// 最近一次作答的仪器下标，用于显示反馈。
  int? _lastInstrument;
  int _correctCount = 0;
  int _newMasteryCount = 0;
  bool _finished = false;

  MatchEngine? _engine;
  List<GameItem> _instrumentItems = const [];
  List<GameItem> _useItems = const [];
  bool _lastReached = false;

  @override
  void initState() {
    super.initState();
    _startEngine();
  }

  @override
  void dispose() {
    _engine?.dispose();
    super.dispose();
  }

  /// 为当前轮建一个 MatchEngine：第 i 件仪器与其正确用途共用 id「<轮>-<i>」，
  /// 化学的原理解释放进 hint。
  void _startEngine() {
    _engine?.dispose();
    final round = _round;
    final uses = <GameItem?>[for (final _ in round.uses) null];
    final instruments = <GameItem>[];
    final pairs = <(GameItem, GameItem)>[];
    for (var i = 0; i < round.instruments.length; i++) {
      final id = '$_roundIndex-$i';
      final inst = GameItem(
        id: id,
        prompt: round.instruments[i],
        hint: round.explanations[i],
      );
      final useIdx = round.correctUseIndexes[i];
      final use = GameItem(id: id, prompt: round.uses[useIdx]);
      instruments.add(inst);
      uses[useIdx] = use;
      pairs.add((inst, use));
    }
    _instrumentItems = instruments;
    _useItems = [
      for (var j = 0; j < uses.length; j++)
        uses[j] ?? GameItem(id: '$_roundIndex-x$j', prompt: round.uses[j]),
    ];
    _engine = MatchEngine()
      ..start(MatchConfig(onAnswer: _onAnswer, pairs: pairs));
  }

  void _onAnswer(GameAnswer answer) {
    _lastReached = widget.scoring.recordAnswer(
      knowledgePointId: widget.unit.knowledgePointId,
      level: 1,
      correct: answer.correct,
      answeredAt: DateTime.now().toUtc(),
    );
  }

  int _cardIndex(GameItem item) =>
      _engine!.cards.indexWhere((c) => identical(c.item, item));

  List<U1MatchRoundData> get _rounds => widget.unit.rounds;

  U1MatchRoundData get _round => _rounds[_roundIndex];

  bool get _roundDone => _paired.length == _round.instruments.length;

  void _selectInstrument(int i) {
    if (_paired.containsKey(i)) return;
    final engine = _engine!;
    // 改选仪器：若引擎里已有选中牌，先点同一张取消。
    final prev = engine.selectedIndex;
    if (prev != null) engine.select(prev);
    engine.select(_cardIndex(_instrumentItems[i]));
    setState(() => _selected = i);
  }

  void _pickUse(int useIndex) {
    final i = _selected;
    if (i == null || _paired.containsKey(i)) return;
    _lastReached = false;
    _engine!.select(_cardIndex(_useItems[useIndex]));
    final reached = _lastReached;
    setState(() {
      _paired[i] = useIndex;
      _selected = null;
      _lastInstrument = i;
      if (judgeU1Match(_round, i, useIndex).correct) _correctCount++;
      if (reached) _newMasteryCount++;
    });
  }

  void _nextRound() {
    if (_roundIndex + 1 >= _rounds.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _roundIndex++;
        _paired.clear();
        _selected = null;
        _lastInstrument = null;
      });
      _startEngine();
    }
  }

  int get _totalAttempts =>
      _rounds.fold(0, (sum, r) => sum + r.instruments.length);

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      report: ChemReportButton(targetId: widget.title),
      onClose: () => Navigator.of(context).maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary() : _buildRound(),
      ),
    );
  }

  Widget _buildRound() {
    final round = _round;
    final last = _lastInstrument;
    final feedbackVisible = last != null;
    final judgement = feedbackVisible
        ? judgeU1Match(round, last, _paired[last]!)
        : null;
    final lastCorrect = judgement?.correct ?? false;

    final scroll = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '向导提醒：$guideSafetyLine',
            key: const Key('guide-safety'),
            style: const TextStyle(color: LxColors.text),
          ),
          const SizedBox(height: 12),
          if (_roundIndex == 0) ...[
            Text(
              '向导：$guideOpeningLine',
              key: const Key('guide-opening'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            '第 ${_roundIndex + 1} / ${_rounds.length} 轮：先点仪器，再点它的用途',
            style: const TextStyle(fontSize: 14, color: LxColors.text),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildInstruments(round)),
              const SizedBox(width: 12),
              Expanded(child: _buildUses(round)),
            ],
          ),
          const SizedBox(height: 12),
          if (feedbackVisible) ...[
            Text(
              lastCorrect
                  ? '答对了。'
                  : '再想想。正确答案是：${round.uses[judgement!.correctUseIndex]}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: LxColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              judgement!.explanation,
              key: const Key('match-explanation'),
              style: const TextStyle(color: LxColors.text),
            ),
            if (!lastCorrect) ...[
              const SizedBox(height: 4),
              Text(
                '向导：$guideMatchWrongLine',
                key: const Key('guide-wrong'),
                style: const TextStyle(color: LxColors.text),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
    // 「下一轮」固定在底部，不必滚到反馈下面才找得到。
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: scroll),
        if (_roundDone) ...[
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('next-round'),
            onPressed: _nextRound,
            label: _roundIndex + 1 >= _rounds.length ? '查看结果' : '下一轮',
          ),
        ],
      ],
    );
  }

  Widget _buildInstruments(U1MatchRoundData round) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < round.instruments.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('instrument-$i'),
              subject: 'chemistry',
              label: round.instruments[i],
              state: _paired.containsKey(i)
                  ? ChoiceState.correct
                  : _selected == i
                  ? ChoiceState.selected
                  : ChoiceState.normal,
              onTap: _paired.containsKey(i) ? null : () => _selectInstrument(i),
            ),
          ),
      ],
    );
  }

  bool _useMatched(int j) => _engine!.isMatched(_cardIndex(_useItems[j]));

  Widget _buildUses(U1MatchRoundData round) {
    final canPick = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var j = 0; j < round.uses.length; j++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('use-$j'),
              subject: 'chemistry',
              label: round.uses[j],
              state: _useMatched(j) ? ChoiceState.correct : ChoiceState.normal,
              onTap: canPick && !_useMatched(j) ? () => _pickUse(j) : null,
            ),
          ),
      ],
    );
  }

  Widget _buildSummary() {
    return ChemistryResult(
      correct: _correctCount,
      total: _totalAttempts,
      learnedCount: _newMasteryCount,
      guideLine: guideClearedLine,
      learned: [
        for (final r in _rounds)
          for (var i = 0; i < r.instruments.length; i++)
            SettlementLearnedItem(
              title: r.instruments[i],
              explanation: r.explanations[i],
            ),
      ],
    );
  }
}

/// 从资源包读取数据后进入配对页；读取失败时显示错误，不崩溃。
class U1MatchLoader extends StatelessWidget {
  const U1MatchLoader({super.key, required this.scoring, this.bundle});

  final ChemistryScoring scoring;

  /// 为空时使用应用资源包（测试中可注入）。
  final AssetBundle? bundle;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<U1MatchUnit>(
      future: loadU1MatchUnit(bundle ?? chemistryBundle),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LessonScaffold(
            subject: 'chemistry',
            title: '仪器配对',
            report: ChemReportButton(targetId: '仪器配对'),
            onClose: () => Navigator.of(context).maybePop(),
            body: const Center(
              child: Text(
                '题目数据读取失败，请稍后再试。',
                style: TextStyle(color: LxColors.text),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return LessonScaffold(
            subject: 'chemistry',
            title: '仪器配对',
            report: ChemReportButton(targetId: '仪器配对'),
            onClose: () => Navigator.of(context).maybePop(),
            body: const Padding(
              padding: EdgeInsets.all(16),
              child: LxSkeleton(height: 160, delay: Duration.zero),
            ),
          );
        }
        return U1MatchPage(scoring: scoring, unit: snapshot.data!);
      },
    );
  }
}
