import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'english_settlement.dart';
import 'lx_loading_view.dart';

import 'package:shared/widgets/settlement_panel.dart'
    show SettlementLearnedItem;

import '../domain/dialogue_question.dart';
import '../domain/dialogue_round.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import 'dialogue_card.dart';

/// 对话分支页面（WBS 8.5，英语-28）：把 DialogueRound 接到补全对话题库与 DialogueCard。
/// 选对对话顺利，选错可再选，次数用完走入岔路；顺利句数达标则聊天成功。
class DialogueBranchPage extends StatefulWidget {
  const DialogueBranchPage({
    super.key,
    required this.assetPath,
    this.bankSource,
  });

  final String assetPath;

  /// 测试可直接传入题库原文；为空时按 assetPath 读取。
  final String? bankSource;

  /// unit1.json → question_bank/unit1_complete_dialogue.json。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_complete_dialogue.json';
  }

  @override
  State<DialogueBranchPage> createState() => _DialogueBranchPageState();
}

class _DialogueBranchPageState extends State<DialogueBranchPage> {
  DialogueRound? _round;
  bool _loaded = false;
  JudgeVerdict? _verdict;
  int _cardSeed = 0;

  /// 已聊过的句子：对方说的、我回的、对方接的；岔路句标出对方没听懂。
  final List<_Said> _log = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var bank = <DialogueQuestion>[];
    try {
      final src =
          widget.bankSource ??
          await englishBundle.loadString(
            DialogueBranchPage.bankPathFor(widget.assetPath),
          );
      bank = parseDialogueBank(src);
    } catch (_) {
      // 该单元没有对话题库：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _round = DialogueRound(bank);
      _loaded = true;
    });
  }

  void _choose(int index) {
    final idx = _round!.currentIndex;
    final q = _round!.currentQuestion!;
    final v = _round!.submit(index);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
      if (v == JudgeVerdict.correct) {
        _log.add(_Said(q, q.options[index], smooth: true));
      } else if (_round!.states[idx] == DialogueTurnState.detour) {
        // 次数用完：这一句走入岔路，对话继续，直接给出该说的话。
        _log.add(_Said(q, q.options[q.answerIndex], smooth: false));
      }
      _verdict = v;
      _cardSeed++; // 换新卡片，选项重新可选。
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('对话分支'),
        actions: [englishReportButton(gameId: 'dialogue_branch')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.questions.isEmpty
          ? const Center(key: Key('branch-empty'), child: Text('这个单元暂时没有对话'))
          : r.finished
          ? _result(r)
          : _turn(r),
    );
  }

  Widget _turn(DialogueRound r) {
    final q = r.currentQuestion!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final l in _log) _bubbles(l),
        Text(
          '第 ${r.currentIndex + 1} / ${r.questions.length} 句',
          key: const Key('branch-progress'),
        ),
        Row(
          children: [
            for (final s in r.states)
              Icon(
                s == DialogueTurnState.smooth
                    ? Icons.check_circle
                    : s == DialogueTurnState.detour
                    ? Icons.alt_route
                    : Icons.chat_bubble_outline,
              ),
          ],
        ),
        if (_verdict == JudgeVerdict.wrong)
          Text('对方没听懂，再试一次：${q.explanation}', key: const Key('branch-retry')),
        DialogueCard(
          key: ValueKey('${q.id}-$_cardSeed'),
          lineBefore: q.lineBefore,
          lineAfter: q.lineAfter,
          options: q.options,
          onChoose: _choose,
        ),
      ],
    );
  }

  /// 聊天记录：对方先说，我回一句；顺利则对方接话，走岔路则对方一脸疑惑。
  Widget _bubbles(_Said l) => Padding(
    key: Key('branch-log-${l.q.id}'),
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('对方：${l.q.lineBefore}'),
        Align(alignment: Alignment.centerRight, child: Text('我：${l.said}')),
        Text(
          l.smooth ? '对方：${l.q.lineAfter}' : '对方没听懂，换个话题（该说：${l.said}）',
          key: Key(
            l.smooth ? 'branch-smooth-${l.q.id}' : 'branch-detour-${l.q.id}',
          ),
        ),
      ],
    ),
  );

  Widget _result(DialogueRound r) => EnglishSettlement(
    key: const Key('branch-result'),
    firstTryCorrect: r.smoothCount,
    total: r.questions.length,
    learned: [
      for (final q in r.questions)
        SettlementLearnedItem(
          title: q.options[q.answerIndex],
          explanation: q.explanation.isEmpty
              ? q.options[q.answerIndex]
              : q.explanation,
        ),
    ],
    replayLabel: '再聊一次',
    onReplay: () => setState(() {
      _round = DialogueRound(_round!.questions);
      _log.clear();
      _verdict = null;
    }),
    onBack: () => Navigator.of(context).maybePop(),
  );
}

class _Said {
  const _Said(this.q, this.said, {required this.smooth});
  final DialogueQuestion q;
  final String said;
  final bool smooth;
}
