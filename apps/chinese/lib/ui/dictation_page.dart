// CH-75：听写页（设计见 docs/product/chinese-dictation-and-workshop-bridge-design.md 第 1 节）。
// 每个字三步、一屏一件事：听（含该字的词，可重播）→ 写（写在自己的纸上）→ 对（翻卡自评）。
// 无计时、无分数、无正确率；不拍照、不上传；不改课星级。
// CH-72：外框改共通 v2 LessonScaffold，按钮改 LxButton。
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart'
    show
        AudioCaption,
        LessonScaffold,
        LxButton,
        LxColors,
        LxIconButton,
        SettlementLearnedItem,
        SettlementLearnedList;

import 'package:shared/feedback/caption_settings.dart';

import '../data/caption_store.dart';
import '../data/char_voice.dart';
import '../domain/dictation_session.dart';
import '../feedback_entry.dart';
import '../domain/lesson_learn.dart';
import 'char_card_view.dart';
import 'stroke_compare_view.dart';

enum _Phase { listen, write, check }

class DictationPage extends StatefulWidget {
  DictationPage({
    super.key,
    required List<CharCard> cards,
    this.onSpeak,
    this.onSpeakChar,
    this.onExit,
    this.onFinished,
    this.onCharResult,
    this.rng,
    CaptionSettings? captions,
  }) : captions = captions ?? chineseCaptions,
       cards = {for (final c in cards) c.char: c};

  /// 候选字卡（已按会写字筛好）；按 [pickDictationChars] 取至多 5 个。
  final Map<String, CharCard> cards;

  /// 读出一段文字（词）；为空时喇叭置灰。
  final void Function(String text)? onSpeak;

  /// CH-213：读出要写的那个字（本字已有单字读音文件）；与 [onSpeak] 任一有值就出喇叭。
  final void Function(String char)? onSpeakChar;
  final VoidCallback? onExit;

  /// 本组结束时回调「再看看」过的字，供错字复习存布尔标记。
  final void Function(Set<String> lookAgain)? onFinished;

  /// CH-209：每个字写完回调（字、是否第一次就写对），供计入成长。
  final void Function(String char, bool correct)? onCharResult;

  /// 单元复习传入则随机抽 5 个；课内为空，取前 5 个。
  final Random? rng;

  /// 听力字幕开关（共通 S-76-a）：听满两遍后才可看字。
  final CaptionSettings captions;

  @override
  State<DictationPage> createState() => _DictationPageState();
}

class _DictationPageState extends State<DictationPage> {
  late final List<String> _chars = pickDictationChars(
    widget.cards.keys.toList(),
    rng: widget.rng,
  );
  late List<String> _run = List.of(_chars);
  late DictationSession _s = DictationSession(_chars);
  _Phase _phase = _Phase.listen;
  bool _reported = false;

  /// 本字已听的遍数（点喇叭一次算一遍），换字清零。
  int _plays = 0;

  String _clue(String ch) => dictationClue(ch, widget.cards[ch]!.words);

  void _answer(bool correct) {
    final cur = _s.current;
    if (cur != null) widget.onCharResult?.call(cur, correct);
    setState(() {
      _s.answer(correct: correct);
      _phase = _Phase.listen;
      _plays = 0;
    });
    if (_s.isFinished && !_reported) {
      _reported = true;
      widget.onFinished?.call(_s.lookAgainChars);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _s.current;
    return LessonScaffold(
      subject: 'chinese',
      title: '听写',
      report: chineseReportButton(
        targetId: 'dictation',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: cur == null ? _s.total : _s.index,
      total: _s.total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      body: cur == null ? _finished() : _step(cur),
    );
  }

  void _restart({List<String>? only}) => setState(() {
    if (only != null) {
      _run = List.of(only);
    } else {
      _run = List.of(_chars);
    }
    _s = DictationSession(_run);
    _phase = _Phase.listen;
    _plays = 0;
    _reported = false;
  });

  /// 结算：听写不打星、不打分（设计第 1 节），只说「写对 N 个」，并把还要再练的字列出来，可直接再练这几个。
  Widget _finished() {
    final total = _s.total;
    final again = [
      for (final ch in _run)
        if (_s.lookAgainChars.contains(ch)) ch,
    ];
    final right = (total - again.length).clamp(0, total);
    return Center(
      key: const ValueKey('dictation-done'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '这组听写写完了',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: LxColors.text,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '写对 $right 个',
                key: const ValueKey('dictation-right-count'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: LxColors.text),
              ),
              if (again.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '还要再练：${again.join('  ')}',
                  key: const ValueKey('dictation-practice-again'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: LxColors.text,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                const Text(
                  '每个字都写对了，真棒！',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: LxColors.textSecondary),
                ),
              ],
              const SizedBox(height: 16),
              SettlementLearnedList(
                items: [
                  for (final ch in again.isEmpty ? _run : again) _learned(ch),
                ],
              ),
              const SizedBox(height: 24),
              if (again.isNotEmpty) ...[
                LxButton.primary(
                  key: const ValueKey('dictation-redo-wrong'),
                  label: '再练这几个字',
                  onPressed: () => _restart(only: again),
                ),
                const SizedBox(height: 12),
              ],
              LxButton.secondary(
                key: const ValueKey('dictation-replay'),
                label: '整组再写一遍',
                onPressed: _restart,
              ),
              const SizedBox(height: 12),
              LxButton.secondary(
                key: const ValueKey('dictation-back'),
                label: '回到课',
                onPressed: widget.onExit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  SettlementLearnedItem _learned(String ch) {
    final c = widget.cards[ch]!;
    final w = c.words.take(2).join('、');
    return SettlementLearnedItem(
      title: ch,
      explanation: '${c.pinyin}：${c.meaning}${w.isEmpty ? '' : '；组词：$w'}',
    );
  }

  Widget _step(String ch) {
    final n = _s.index + 1;
    final scroll = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${n > _s.total ? _s.total : n} 个 / 共 ${_s.total} 个',
            key: const ValueKey('dictation-index'),
            style: const TextStyle(color: LxColors.text),
          ),
          const SizedBox(height: 16),
          switch (_phase) {
            _Phase.listen => _listen(ch),
            _Phase.write => _write(),
            _Phase.check => _check(ch),
          },
        ],
      ),
    );
    if (_phase != _Phase.check) return scroll;
    // 「写对了/再看看」固定在底部，小屏内容长时也一眼看全，不被底栏压半截。
    return Column(
      children: [
        Expanded(child: scroll),
        Padding(padding: const EdgeInsets.only(top: 8), child: _answerRow()),
      ],
    );
  }

  Widget _listen(String ch) {
    // CH-136 ④：没有录音时改「看拼音写字」，不再出现点不了的喇叭。
    if (widget.onSpeak == null && widget.onSpeakChar == null) {
      final clue = _clue(ch);
      final hint = clue == ch ? '' : clue.replaceAll(ch, '□');
      return Column(
        children: [
          const Text(
            '看拼音，想一想是哪个字？',
            style: TextStyle(fontSize: 18, color: LxColors.text),
          ),
          Text(
            widget.cards[ch]!.pinyin,
            key: const ValueKey('dictation-pinyin'),
            style: const TextStyle(fontSize: 32, color: LxColors.text),
          ),
          if (hint.isNotEmpty)
            Text(
              hint,
              key: const ValueKey('dictation-pinyin-word'),
              style: const TextStyle(fontSize: 20, color: LxColors.text),
            ),
          LxButton.primary(
            key: const ValueKey('dictation-to-write'),
            label: '想好了',
            onPressed: () => setState(() => _phase = _Phase.write),
          ),
        ],
      );
    }
    return Column(
      children: [
        const Text(
          '听一听，是哪个字？',
          style: TextStyle(fontSize: 18, color: LxColors.text),
        ),
        LxIconButton(
          key: const ValueKey('dictation-speak'),
          tooltip: '再听一遍',
          icon: Icons.volume_up,
          onPressed: () {
            widget.onSpeak?.call(_clue(ch));
            CharVoice.rememberReading(ch, widget.cards[ch]!.pinyin);
            widget.onSpeakChar?.call(ch);
            setState(() => _plays++);
          },
        ),
        // 字幕只给含该字的词，且把答案字遮成 □，不泄露要写的字。
        AudioCaption(
          text: _clue(ch).replaceAll(ch, '□'),
          playedCount: _plays,
          settings: widget.captions,
          resetKey: '${_s.index}-$ch',
        ),
        LxButton.primary(
          key: const ValueKey('dictation-to-write'),
          label: '听好了',
          onPressed: () => setState(() => _phase = _Phase.write),
        ),
      ],
    );
  }

  Widget _write() => Column(
    children: [
      const Text(
        '写在你的纸上',
        key: ValueKey('dictation-write'),
        style: TextStyle(fontSize: 22, color: LxColors.text),
      ),
      const SizedBox(height: 16),
      LxButton.primary(
        key: const ValueKey('dictation-written'),
        label: '写好了',
        onPressed: () => setState(() => _phase = _Phase.check),
      ),
    ],
  );

  Widget _check(String ch) => Column(
    children: [
      StrokeCompareView(
        key: ValueKey('dictation-stroke-$ch'),
        card: widget.cards[ch]!,
      ),
      CharCardView(
        key: ValueKey('dictation-card-$ch'),
        card: widget.cards[ch]!,
        showStrokes: !widget.cards[ch]!.hasStrokes,
        onSpeak: widget.onSpeakChar,
      ),
    ],
  );

  Widget _answerRow() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      Expanded(
        child: LxButton.primary(
          key: const ValueKey('dictation-right'),
          label: '写对了',
          onPressed: () => _answer(true),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: LxButton.secondary(
          key: const ValueKey('dictation-again'),
          label: '再看看',
          onPressed: () => _answer(false),
        ),
      ),
    ],
  );
}
