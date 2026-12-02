import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_guide.dart';
import '../../content/chemistry_unit1_match_content.dart';
import '../../scoring/chemistry_scoring.dart';

/// 第一单元「仪器配对」：先点一件仪器，再点它的用途，完成配对。
///
/// 无时间限制，不计时、不扣分。每件仪器的第一次配对计为一次作答，
/// 经 [ChemistryScoring.recordAnswer] 记录 1★ 掌握草稿。答错时给出正确配对与一条原理解释。
class U1MatchPage extends StatefulWidget {
  const U1MatchPage({
    super.key,
    required this.scoring,
    this.rounds = u1MatchRounds,
    this.title = 'U1 仪器配对 仪器与用途',
  });

  final ChemistryScoring scoring;
  final List<U1MatchRoundData> rounds;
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

  U1MatchRoundData get _round => widget.rounds[_roundIndex];

  bool get _roundDone => _paired.length == _round.instruments.length;

  void _selectInstrument(int i) {
    if (_paired.containsKey(i)) return;
    setState(() => _selected = i);
  }

  void _pickUse(int useIndex) {
    final i = _selected;
    if (i == null || _paired.containsKey(i)) return;
    final round = _round;
    final correct = useIndex == round.correctUseIndexes[i];
    final reached = widget.scoring.recordAnswer(
      knowledgePointId: u1MatchKnowledgePointId,
      level: 1,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
    );
    setState(() {
      _paired[i] = useIndex;
      _selected = null;
      _lastInstrument = i;
      if (correct) _correctCount++;
      if (reached) _newMasteryCount++;
    });
  }

  void _nextRound() {
    if (_roundIndex + 1 >= widget.rounds.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _roundIndex++;
        _paired.clear();
        _selected = null;
        _lastInstrument = null;
      });
    }
  }

  int get _totalAttempts =>
      widget.rounds.fold(0, (sum, r) => sum + r.instruments.length);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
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
    final lastCorrect = feedbackVisible &&
        _paired[last] == round.correctUseIndexes[last];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_roundIndex == 0) ...[
            Text('向导：$guideOpeningLine', key: const Key('guide-opening')),
            const SizedBox(height: 12),
          ],
          Text(
            '第 ${_roundIndex + 1} / ${widget.rounds.length} 轮：先点仪器，再点它的用途',
            style: const TextStyle(fontSize: 14),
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
                  : '再想想。正确答案是：${round.uses[round.correctUseIndexes[last]]}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              round.explanations[last],
              key: const Key('match-explanation'),
            ),
            if (!lastCorrect) ...[
              const SizedBox(height: 4),
              Text('向导：$guideWrongLine', key: const Key('guide-wrong')),
            ],
            const SizedBox(height: 12),
          ],
          if (_roundDone)
            ElevatedButton(
              key: const Key('next-round'),
              onPressed: _nextRound,
              child: Text(
                _roundIndex + 1 >= widget.rounds.length ? '查看结果' : '下一轮',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInstruments(U1MatchRoundData round) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < round.instruments.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              key: Key('instrument-$i'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _selected == i
                    ? const Color(0xFFD6E9F8)
                    : null,
              ),
              onPressed: _paired.containsKey(i) ? null : () => _selectInstrument(i),
              child: Text(round.instruments[i]),
            ),
          ),
      ],
    );
  }

  Widget _buildUses(U1MatchRoundData round) {
    final canPick = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var j = 0; j < round.uses.length; j++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              key: Key('use-$j'),
              onPressed: canPick ? () => _pickUse(j) : null,
              child: Text(round.uses[j]),
            ),
          ),
      ],
    );
  }

  Widget _buildSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '本轮答对 $_correctCount / $_totalAttempts',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('本次新达到掌握门槛：$_newMasteryCount 个（掌握草稿待数据平台发布）'),
        const SizedBox(height: 12),
        Text('向导：$guideClearedLine', key: const Key('guide-cleared')),
        const Spacer(),
        ElevatedButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('返回'),
        ),
      ],
    );
  }
}
