// CH-138 第一阶段：碎片拼词页。上方列出目标词，下面散着碎片，拼好一个划掉一个；
// 拼完一组停在结算页，列出这一局学到的词（再玩一次换一组／退出）。无倒计时、体力、排行榜。

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../audio/frag_sfx.dart';
import '../domain/fragment_word_session.dart';
import '../feedback_entry.dart';
import 'tap_guide.dart';

class FragmentWordPage extends StatefulWidget {
  const FragmentWordPage({
    super.key,
    required this.words,
    required this.onAnswer,
    this.title = '碎片拼词',
    this.explanations = const {},
    this.onComplete,
  });

  /// 本单元课本里的词（已去重）。
  final List<String> words;

  /// 词 → 课本解析，结算页点词展开。
  final Map<String, String> explanations;
  final AnswerReporter onAnswer;
  final String title;
  final VoidCallback? onComplete;

  @override
  State<FragmentWordPage> createState() => _FragmentWordPageState();
}

class _FragmentWordPageState extends State<FragmentWordPage> {
  int _round = 0;
  late FragmentWordSession _s = _make();
  bool _bounce = false;
  String _bounceText = '';
  bool _guide = true;
  final _sfx = FragSfxPlayer();

  @override
  void dispose() {
    _sfx.dispose();
    super.dispose();
  }

  FragmentWordSession _make() => FragmentWordSession(
    pickFragmentWords(widget.words, _round),
    widget.onAnswer,
  );

  void _tap(int i) {
    setState(() {
      _guide = false;
      final tried = _s.pickedText + _s.fragments[i];
      final o = _s.tap(i);
      _bounce = o == FragmentOutcome.bounced;
      if (_bounce) _bounceText = tried;
      final cue = fragSfxFor(o);
      if (cue != null) _sfx.play(cue);
      if (o == FragmentOutcome.struck && _s.isDone) widget.onComplete?.call();
    });
  }

  void _again() => setState(() {
    _round++;
    _s = _make();
    _bounce = false;
  });

  Widget _chip(String t, {bool on = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: LxColors.background,
      border: Border.all(
        color: on ? LxColors.text : LxColors.outline,
        // 宽度固定，选中只换颜色，碎片尺寸不变（CH-141）。
        width: 3,
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(t, style: const TextStyle(fontSize: 24, color: LxColors.text)),
  );

  @override
  Widget build(BuildContext context) {
    final total = _s.targets.length;
    if (_s.isDone) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'fragment_word',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: total,
        total: total,
        onClose: () => Navigator.of(context).maybePop(),
        body: SettlementPanel(
          key: const ValueKey('frag-result'),
          completed: true,
          firstTryCorrect: (total - _s.bounceCount).clamp(0, total),
          total: total,
          rewardText: '这一局你拼出了 $total 个词',
          learned: [
            for (final w in _s.targets)
              SettlementLearnedItem(
                title: w,
                explanation: widget.explanations[w] ?? '「$w」是本单元课本里的词语。',
              ),
          ],
          onReplay: _again,
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title,
      report: chineseReportButton(
        targetId: 'fragment_word',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _s.struckCount,
      total: total,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '点碎片，拼出上面的词',
            textAlign: TextAlign.center,
            style: TextStyle(color: LxColors.textSecondary),
          ),
          // CH-141：引导手势占位固定 48px，点第一块后消失也不推动版面。
          SizedBox(
            height: 48,
            child: _guide ? const TapGuide(label: '点一下碎片') : null,
          ),
          const SizedBox(height: 12),
          LxCard(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final w in _s.targets)
                  Text(
                    w,
                    key: ValueKey('frag-target-$w'),
                    style: TextStyle(
                      fontSize: 24,
                      color: _s.isStruck(w)
                          ? LxColors.textSecondary
                          : LxColors.text,
                      decoration: _s.isStruck(w)
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _s.pickedText.isEmpty ? '·' : _s.pickedText,
            key: const ValueKey('frag-picked'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, color: LxColors.text),
          ),
          // CH-141：退回提示占位固定，出现与否都不推动下面的碎片。
          SizedBox(
            height: 28,
            child: Center(
              child: _bounce
                  ? Text(
                      '「$_bounceText」不是上面的词，碎片退回去了，再试试',
                      key: ValueKey('frag-bounce'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: LxColors.textSecondary),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final i in _s.shownOrder)
                if (!_s.isUsed(i))
                  GestureDetector(
                    key: ValueKey('frag-piece-$i'),
                    onTap: () => _tap(i),
                    child: _chip(_s.fragments[i], on: _s.picked.contains(i)),
                  ),
            ],
          ),
          const SizedBox(height: 12),
          Visibility(
            visible: _s.picked.isNotEmpty,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: LxButton.secondary(
              key: const ValueKey('frag-undo'),
              label: '撤回一个',
              onPressed: () => setState(_s.undo),
            ),
          ),
        ],
      ),
    );
  }
}
