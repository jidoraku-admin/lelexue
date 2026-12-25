import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../chem_settlement.dart';
import '../report_entry.dart';
import 'safety_slides.dart';

/// 第一单元「实验安全」讲解：一次一张幻灯，每张一幅示意画 + 一条规则，
/// 看完再做一组「应该／不能」小测，最后进结算页（星级按首次答对）。
/// 一律写成只在老师指导下做实验，不鼓励在家操作。
class U1SafetyPage extends StatefulWidget {
  const U1SafetyPage({super.key});

  @override
  State<U1SafetyPage> createState() => _U1SafetyPageState();
}

enum _Stage { slides, quiz, result }

class _U1SafetyPageState extends State<U1SafetyPage> {
  _Stage _stage = _Stage.slides;
  int _slide = 0;
  int _q = 0;
  bool? _picked; // 本题选的「应该这样做」
  int _firstTry = 0;

  void _restart() => setState(() {
    _stage = _Stage.slides;
    _slide = 0;
    _q = 0;
    _picked = null;
    _firstTry = 0;
  });

  void _next() => setState(() {
    if (_slide < safetySlides.length - 1) {
      _slide++;
    } else {
      _stage = _Stage.quiz;
    }
  });

  void _answer(bool ok) {
    if (_picked != null) return;
    setState(() {
      _picked = ok;
      if (ok == safetySlides[_q].quizOk) _firstTry++;
    });
  }

  void _nextQuestion() => setState(() {
    if (_q < safetySlides.length - 1) {
      _q++;
      _picked = null;
    } else {
      _stage = _Stage.result;
    }
  });

  @override
  Widget build(BuildContext context) {
    final result = _stage == _Stage.result;
    return LessonScaffold(
      subject: 'chemistry',
      title: 'U1 实验安全讲解',
      report: ChemReportButton(targetId: 'U1 实验安全讲解'),
      phase: _stage == _Stage.slides ? 0 : 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: result
          ? ChemSettlement(
              firstTryCorrect: _firstTry,
              total: safetySlides.length,
              learned: [
                for (final s in safetySlides)
                  SettlementLearnedItem(
                    title: s.title,
                    explanation: '${s.rule}${s.why}',
                  ),
              ],
              onReplay: _restart,
            )
          : _stage == _Stage.slides
          ? _slides()
          : _quiz(),
    );
  }

  Widget _dots(int current) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Row(
      key: const Key('safety-dots'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < safetySlides.length; i++)
          Container(
            width: i == current ? 22 : 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: i <= current ? LxColors.brandStart : LxColors.starOff,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
      ],
    ),
  );

  static const _notice = '仅作教材实验示意：只在老师指导下做实验，不要在家自己尝试。';

  Widget _slides() {
    final s = safetySlides[_slide];
    final last = _slide == safetySlides.length - 1;
    return Column(
      children: [
        _dots(_slide),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${_slide + 1}/${safetySlides.length}  ${s.title}',
                  key: Key('safety-slide-$_slide'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: CustomPaint(
                    key: Key('safety-art-${s.id}'),
                    painter: SafetyScenePainter(s.id),
                  ),
                ),
                const SizedBox(height: 12),
                LxCard(
                  child: Text(
                    s.rule,
                    key: const Key('safety-rule'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: LxColors.text,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '为什么：${s.why}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: LxColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  key: const Key('safety-notice'),
                  padding: const EdgeInsets.all(8),
                  color: LxColors.explainBg,
                  child: const Text(
                    _notice,
                    style: TextStyle(color: LxColors.text),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            children: [
              if (_slide > 0) ...[
                LxButton.secondary(
                  key: const Key('safety-prev'),
                  expand: false,
                  label: '上一张',
                  onPressed: () => setState(() => _slide--),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: LxButton.primary(
                  key: const Key('safety-next'),
                  label: last ? '开始小测' : '下一张',
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quiz() {
    final s = safetySlides[_q];
    final picked = _picked;
    final right = picked != null && picked == s.quizOk;
    return Column(
      children: [
        _dots(_q),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '小测 ${_q + 1}/${safetySlides.length}：这样做对吗？',
                  key: Key('safety-quiz-$_q'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                LxCard(
                  child: Text(
                    s.quiz,
                    key: const Key('safety-quiz-text'),
                    style: const TextStyle(fontSize: 18, color: LxColors.text),
                  ),
                ),
                const SizedBox(height: 12),
                ChoiceTile(
                  subject: 'chemistry',
                  label: '应该这样做',
                  state: _tileState(true, s),
                  onTap: picked == null ? () => _answer(true) : null,
                ),
                const SizedBox(height: 8),
                ChoiceTile(
                  subject: 'chemistry',
                  label: '不能这样做',
                  state: _tileState(false, s),
                  onTap: picked == null ? () => _answer(false) : null,
                ),
                if (picked != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    right ? '答对了。${s.why}' : '再记一记：${s.rule}',
                    key: const Key('safety-quiz-result'),
                    style: const TextStyle(fontSize: 16, color: LxColors.text),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: LxButton.primary(
            key: const Key('safety-quiz-next'),
            label: _q == safetySlides.length - 1 ? '看结果' : '下一题',
            onPressed: picked == null ? null : _nextQuestion,
          ),
        ),
      ],
    );
  }

  ChoiceState _tileState(bool option, SafetySlide s) {
    final picked = _picked;
    if (picked == null) return ChoiceState.normal;
    if (option == s.quizOk) return ChoiceState.correct;
    if (option == picked) return ChoiceState.selected;
    return ChoiceState.normal;
  }
}
