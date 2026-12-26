import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/choose_question.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/recognize_round.dart';
import 'english_settlement.dart';
import 'word_icon.dart';

/// 1★ 认词·看图选词界面（WBS 8.2，英语-25）：把 [RecognizeRound] 的回合规则接到界面。
///
/// 一张静态图加 3–4 个候选词，每题只答一次，无倒计时；
/// 答对道具渐亮一次（[RecognizeRound.correctGlowMs]），
/// 答错高亮正确答案 [RecognizeRound.wrongRevealMs] 毫秒后进入下一题。
/// 图用正确答案词的图标（word_icon.dart），有插画后在 [pictureFor] 替换。
class RecognizePage extends StatefulWidget {
  const RecognizePage({
    super.key,
    required this.questions,
    this.pictureFor,
    this.onFinished,
  });

  final List<ChooseQuestion> questions;

  /// 自定义题图；缺省用正确答案词的图标。
  final Widget Function(ChooseQuestion q)? pictureFor;

  /// 回合结束回调：是否过关、答对数、题数。
  final void Function(bool passed, int correct, int total)? onFinished;

  @override
  State<RecognizePage> createState() => _RecognizePageState();
}

class _RecognizePageState extends State<RecognizePage> {
  late RecognizeRound _round = RecognizeRound(widget.questions);
  Timer? _timer;
  bool _locked = false;
  int? _reveal;
  int? _chosen;
  bool? _lastOk;
  bool _glow = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _choose(int index) {
    if (_locked || _round.finished) return;
    final verdict = _round.submit(index);
    if (verdict == JudgeVerdict.invalid) return;
    final ok = verdict == JudgeVerdict.correct;
    setState(() {
      _locked = true;
      _reveal = _round.lastRevealIndex;
      _chosen = index;
      _lastOk = ok;
      _glow = ok;
    });
    final ms = ok ? RecognizeRound.correctGlowMs : RecognizeRound.wrongRevealMs;
    _timer = Timer(Duration(milliseconds: ms), _advance);
  }

  void _advance() {
    if (!mounted) return;
    setState(() {
      _locked = false;
      _reveal = null;
      _chosen = null;
      _lastOk = null;
      _glow = false;
    });
    if (_round.finished) {
      widget.onFinished?.call(
        _round.passed,
        _round.correctCount,
        _round.questions.length,
      );
    }
  }

  Widget _picture(ChooseQuestion q) {
    final custom = widget.pictureFor;
    if (custom != null) return custom(q);
    final word = q.options[q.answerIndex];
    return AnimatedContainer(
      key: const Key('rec-picture'),
      duration: const Duration(milliseconds: RecognizeRound.correctGlowMs),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _glow ? LxColors.explainBg : LxColors.background,
        border: Border.all(color: LxColors.tileEdge, width: 2),
      ),
      child: wordPicture(word, size: 96),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_round.questions.isEmpty) {
      return const Center(child: Text('暂无看图选词题'));
    }
    if (_round.finished && !_locked) {
      // 统一结算页：每题只答一次，答对数即首次正确数。
      return EnglishSettlement(
        key: const Key('rec-done'),
        firstTryCorrect: _round.correctCount,
        total: _round.questions.length,
        learned: [
          for (final q in _round.questions)
            SettlementLearnedItem(
              title: q.options[q.answerIndex],
              explanation: q.explanation.isEmpty
                  ? '${q.options[q.answerIndex]}：${q.stem}'
                  : q.explanation,
            ),
        ],
        onReplay: () =>
            setState(() => _round = RecognizeRound(widget.questions)),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    // 作答后 _round 已推进，展示刚答的那一题直到提示结束。
    final shown = _locked ? _round.currentIndex - 1 : _round.currentIndex;
    final q = _round.questions[shown];
    // 居中、限宽（EN-T-515）：手机上不再偏左，宽屏也不拉得过长。
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              Text(
                '第 ${shown + 1} / ${_round.questions.length} 题',
                key: const Key('rec-progress'),
              ),
              const SizedBox(height: 16),
              _picture(q),
              const SizedBox(height: 8),
              // 中文意思答完题才出现：先看图选词，不把答案摆在图下面（EN-T-515）。
              SizedBox(
                height: 24,
                child: _lastOk == null
                    ? null
                    : Text(q.stem, key: const Key('rec-meaning')),
              ),
              SizedBox(
                height: 48,
                child: _lastOk == null
                    ? null
                    : Text(
                        _lastOk!
                            ? '答对了！'
                            : '✗ 答错了，正确答案是 ${q.options[q.answerIndex]}',
                        key: const Key('rec-feedback'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: LxTheme.fontFamily,
                          fontWeight: FontWeight.w700,
                          color: _lastOk!
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFC62828),
                        ),
                      ),
              ),
              for (var i = 0; i < q.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: DecoratedBox(
                    key: i == _chosen && _lastOk == false
                        ? Key('rec-wrong-$i')
                        : null,
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: i == _chosen && _lastOk == false
                          ? Border.all(color: const Color(0xFFC62828), width: 3)
                          : null,
                    ),
                    child: ChoiceTile(
                      key: Key('rec-option-$i'),
                      subject: 'english',
                      label: q.options[i],
                      state: (i == _reveal || (_lastOk == true && i == _chosen))
                          ? ChoiceState.correct
                          : (i == _chosen
                                ? ChoiceState.selected
                                : ChoiceState.normal),
                      onTap: _locked ? null : () => _choose(i),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
