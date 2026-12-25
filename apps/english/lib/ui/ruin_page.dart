import '../feedback_entry.dart';

import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import '../domain/choose_question.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/ruin_round.dart';
import '../domain/spaced_review.dart';
import 'choose_card.dart';
import 'english_settlement.dart';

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
  final List<bool> _results = [];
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
      _results.add(_lastOk!);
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
          _results.clear();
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
                fontFamily: LxTheme.fontFamily,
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

  /// 遗迹石墙：每处遗迹一行石板；已答对的亮金，答错的留裂缝，
  /// 当前要修的是一个带「?」的缺口，一行全对时标「已修复」。
  Widget _stones(int total) {
    final per = widget.questionsPerRuin;
    Widget stone(int i) {
      final Color bg;
      final Widget child;
      if (i < _results.length) {
        final ok = _results[i];
        bg = ok ? const Color(0xFFF2B01E) : const Color(0xFFB8BCC8);
        child = Icon(
          ok ? Icons.check_rounded : Icons.close_rounded,
          size: 18,
          color: Colors.white,
        );
      } else if (i == _results.length) {
        bg = const Color(0xFFFFF3D6);
        child = const Text(
          '?',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontWeight: FontWeight.w900,
            color: Color(0xFFB26A00),
          ),
        );
      } else {
        bg = const Color(0xFFE9EBF2);
        child = const SizedBox.shrink();
      }
      return Container(
        key: Key('ruin-stone-$i'),
        width: 40,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: i == _results.length
              ? Border.all(color: const Color(0xFFF2B01E), width: 2)
              : null,
        ),
        child: child,
      );
    }

    final rows = <Widget>[];
    for (var start = 0; start < total; start += per) {
      final end = start + per < total ? start + per : total;
      final done = end <= _results.length;
      final allOk = done && _results.sublist(start, end).every((e) => e);
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              for (var i = start; i < end; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: stone(i),
                ),
              if (done)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    allOk ? '已修复' : '还有裂缝',
                    key: Key('ruin-row-${start ~/ per}'),
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Column(
      key: const Key('ruin-stones'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }
}
