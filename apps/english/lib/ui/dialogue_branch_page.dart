import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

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
    final v = _round!.submit(index);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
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

  Widget _result(DialogueRound r) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(r.succeeded ? Icons.forum : Icons.alt_route, size: 64),
        Text(
          r.succeeded
              ? '聊得很顺利！顺利 ${r.smoothCount} / ${r.questions.length} 句'
              : '聊岔了：顺利 ${r.smoothCount} / ${r.questions.length}，需要 ${r.turnsNeeded}',
          key: const Key('branch-result'),
        ),
      ],
    ),
  );
}
