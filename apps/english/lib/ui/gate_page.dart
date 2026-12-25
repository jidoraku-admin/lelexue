import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

import 'english_settlement.dart';
import 'lx_loading_view.dart';

import '../domain/gate_round.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/transform_question.dart';
import 'transform_card.dart';

/// 机关门页面（WBS 8.3，英语-26）：把 GateRound 接到句型转换题库与界面。
/// 每位守卫一道 2★ 句型转换题，答对放行，用完次数则拦下；通过数达标则门开。
class GatePage extends StatefulWidget {
  const GatePage({super.key, required this.assetPath, this.bankSource});

  final String assetPath;

  /// 测试可直接传入题库原文；为空时按 assetPath 读取。
  final String? bankSource;

  /// unit1.json → question_bank/unit1_transform.json。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_transform.json';
  }

  @override
  State<GatePage> createState() => _GatePageState();
}

class _GatePageState extends State<GatePage> {
  GateRound? _round;
  bool _loaded = false;
  JudgeVerdict? _verdict;
  int _cardSeed = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var bank = <TransformQuestion>[];
    try {
      final src =
          widget.bankSource ??
          await englishBundle.loadString(
            GatePage.bankPathFor(widget.assetPath),
          );
      bank = parseTransformBank(src);
    } catch (_) {
      // 该单元没有句型题库：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _round = GateRound(bank);
      _loaded = true;
    });
  }

  void _submit({String? text, List<String> chosen = const []}) {
    final v = _round!.submit(text: text, chosen: chosen);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
      _verdict = v;
      _cardSeed++; // 换新卡片，清空上一次的输入。
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('机关门'),
        actions: [englishReportButton(gameId: 'gate')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.questions.isEmpty
          ? const Center(key: Key('gate-empty'), child: Text('这个单元暂时没有机关门'))
          : r.finished
          ? _result(r)
          : _guard(r),
    );
  }

  Widget _guard(GateRound r) {
    final q = r.currentQuestion!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '守卫 ${r.currentIndex + 1} / ${r.questions.length}',
          key: const Key('gate-progress'),
        ),
        Row(
          children: [
            for (final s in r.states)
              Icon(
                s == GateGuardState.passed
                    ? Icons.check_circle
                    : s == GateGuardState.blocked
                    ? Icons.cancel
                    : Icons.shield,
              ),
          ],
        ),
        if (_verdict == JudgeVerdict.wrong)
          Text('再试一次：${q.explanation}', key: const Key('gate-retry')),
        TransformCard(
          key: ValueKey('${q.id}-$_cardSeed'),
          source: q.stem,
          hint: '',
          tokens: q.tokens,
          onSubmitText: (s) => _submit(text: s),
          onSubmitSequence: (c) => _submit(chosen: c),
        ),
      ],
    );
  }

  /// 统一结算页：乐乐、星级随通过守卫数、学到内容点开看句型讲解。
  Widget _result(GateRound r) => EnglishSettlement(
    key: const Key('gate-result'),
    firstTryCorrect: r.passedCount,
    total: r.questions.length,
    learned: [
      for (final q in r.questions)
        SettlementLearnedItem(
          title: q.stem,
          explanation: q.explanation.isEmpty ? q.stem : q.explanation,
        ),
    ],
    replayLabel: '再闯一次',
    onReplay: () => setState(() {
      _round = GateRound(r.questions);
      _verdict = null;
      _cardSeed++;
    }),
    onBack: () => Navigator.of(context).maybePop(),
  );
}
