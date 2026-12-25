import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import '../domain/choose_question.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/ruin_round.dart';
import '../domain/spaced_review.dart';
import 'choose_card.dart';
import 'english_settlement.dart';

import 'package:shared/widgets/settlement_panel.dart';

/// 遗迹修复页面（WBS 8.7，英语-30）：把 RuinRound 接到选择题库与 ChooseCard。
/// 每处遗迹对应一组复习题（每题只答一次），正确率 ≥ 80% 即修复成功。
class RuinPage extends StatefulWidget {
  const RuinPage({
    super.key,
    required this.assetPath,
    this.bankSource,
    this.today,
    this.questionsPerRuin = 3,
  });

  final String assetPath;

  /// 测试可直接传入题库原文；为空时按 assetPath 读取。
  final String? bankSource;

  /// 测试可固定日期；为空取当天。
  final DateTime? today;

  final int questionsPerRuin;

  /// unit1.json → question_bank/unit1_choose.json。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_choose.json';
  }

  @override
  State<RuinPage> createState() => _RuinPageState();
}

class _RuinPageState extends State<RuinPage> {
  RuinRound? _round;
  bool _loaded = false;
  int _cardSeed = 0;
  int _answered = 0;
  int _lit = 0;
  List<ChooseQuestion> _bank = const [];
  String? _hint;
  bool? _lastOk;
  final Map<String, ChooseQuestion> _byId = {};

  DateTime get _today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var bank = <ChooseQuestion>[];
    try {
      final src =
          widget.bankSource ??
          await englishBundle.loadString(
            RuinPage.bankPathFor(widget.assetPath),
          );
      bank = parseChooseBank(src);
    } catch (_) {
      // 该单元没有选择题库：显示「暂无」。
    }
    _bank = bank;
    _byId.addAll({for (final q in bank) q.id: q});
    if (!mounted) return;
    setState(() {
      _round = _buildRound(bank);
      _loaded = true;
    });
  }

  RuinRound _buildRound(List<ChooseQuestion> bank) {
    final n = widget.questionsPerRuin;
    final ruins = <Ruin>[];
    for (var i = 0; i + n <= bank.length; i += n) {
      final group = bank.sublist(i, i + n);
      ruins.add(
        Ruin(
          schedule: ReviewSchedule(
            knowledgePointId: 'ruin-${i ~/ n + 1}',
            dueDay: _today,
          ),
          questions: [
            for (final q in group)
              RuinQuestion(
                id: q.id,
                answerIndex: q.answerIndex,
                optionCount: q.options.length,
              ),
          ],
        ),
      );
    }
    return RuinRound(ruins);
  }

  void _choose(int index) {
    final r = _round!;
    final q = _byId[r.currentQuestion?.id];
    final v = r.submit(index);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
      _lastOk = v == JudgeVerdict.correct;
      if (_lastOk!) {
        _lit++;
        _hint = '答对了，点亮一块石板！';
      } else {
        _hint = q == null ? '答错了' : '答错了，正确答案：${q.options[q.answerIndex]}';
      }
      _answered++;
      _cardSeed++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    if (_loaded && r!.ruins.isNotEmpty && r.finished) {
      return EnglishSettlement(
        key: const Key('ruin-result'),
        // 每题只答一次，答对即首次答对。
        firstTryCorrect: _lit,
        total: r.totalQuestions,
        learned: [
          for (final q in _bank.take(r.totalQuestions))
            SettlementLearnedItem(
              title: q.options[q.answerIndex],
              explanation: q.explanation.isEmpty
                  ? '${q.stem} → ${q.options[q.answerIndex]}'
                  : q.explanation,
            ),
        ],
        replayLabel: '再修一轮',
        onReplay: () => setState(() {
          _round = _buildRound(_bank);
          _answered = 0;
          _lit = 0;
          _hint = null;
          _cardSeed++;
        }),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('遗迹修复'),
        actions: [englishReportButton(gameId: 'ruin')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.ruins.isEmpty
          ? const Center(key: Key('ruin-empty'), child: Text('这个单元暂时没有遗迹'))
          : _repair(r),
    );
  }

  Widget _repair(RuinRound r) {
    final q = _byId[r.currentQuestion!.id]!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '已完成题目 $_answered / ${r.totalQuestions}',
          key: const Key('ruin-progress'),
        ),
        _stones(r.totalQuestions),
        if (_hint != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _hint!,
              key: const Key('ruin-hint'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _lastOk!
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFFB26A00),
              ),
            ),
          ),
        ChooseCard(
          key: ValueKey('${q.id}-$_cardSeed'),
          stemText: q.stem,
          options: q.options,
          onChoose: _choose,
        ),
      ],
    );
  }

  Widget _stones(int total) => Wrap(
    key: const Key('ruin-stones'),
    spacing: 4,
    children: [
      for (var i = 0; i < total; i++)
        Icon(
          Icons.square_rounded,
          color: i < _lit ? const Color(0xFFF2B01E) : const Color(0xFFD9DCE5),
        ),
    ],
  );
}
