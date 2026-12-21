// CH-86 要求页 01：字卡拆字拼字页。拖部件到字格拼成字；拼错弹回不扣分；无计时。
// 页面持有 session 与当前字的 DragBuildEngine，随页面销毁。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        DragBuildView,
        FeedbackSheet,
        LessonScaffold,
        LxButton,
        LxColors,
        ResultScaffold;

import '../domain/char_build_adapter.dart';
import '../domain/char_build_data.dart';
import '../domain/char_build_session.dart';
import '../domain/workshop.dart' show WorkshopTier, workshopPrinciple;

class CharBuildPage extends StatefulWidget {
  const CharBuildPage({
    super.key,
    required this.items,
    required this.onAnswer,
    this.tier = WorkshopTier.standard,
    this.seed = 0,
    this.onComplete,
  });

  final List<CharBuildItem> items;
  final AnswerReporter onAnswer;
  final WorkshopTier tier;
  final int seed;
  final VoidCallback? onComplete;

  @override
  State<CharBuildPage> createState() => _CharBuildPageState();
}

enum _Phase { building, right, wrong }

class _CharBuildPageState extends State<CharBuildPage> {
  late CharBuildSession _s = CharBuildSession(
    widget.items,
    widget.onAnswer,
    tier: widget.tier,
  );
  DragBuildEngine? _engine;
  CharBuildItem? _engineItem;
  int _engineStep = -1;
  CharBuildItem? _shown;
  _Phase _phase = _Phase.building;

  @override
  void dispose() {
    _engine?.dispose();
    super.dispose();
  }

  DragBuildEngine _engineFor(CharBuildItem item) {
    if (_engineStep == _s.step && _engine != null) return _engine!;
    _engine?.dispose();
    final e = DragBuildEngine()
      ..start(
        buildCharBuildConfig(
          item,
          _s.candidatesFor(item, widget.items),
          shuffleSeed: widget.seed + _s.step,
        ),
      );
    _engineItem = item;
    _engineStep = _s.step;
    return _engine = e;
  }

  Map<String, String> _placementTexts(DragBuildEngine e) => {
    for (final p in e.placements.entries)
      p.key: e.config.parts.firstWhere((x) => x.id == p.value).label!,
  };

  void _onSubmitted(CharBuildItem item, DragBuildEngine e) {
    final out = _s.submit(item.id, _placementTexts(e));
    _shown = item;
    setState(() => _phase = out == CharBuildOutcome.correct ? _Phase.right : _Phase.wrong);
  }

  void _retry(DragBuildEngine e) {
    // 错的弹回托盘，对的留在原位；不扣分。
    final sol = _engineItem!.solution;
    final texts = _placementTexts(e);
    for (final slot in texts.keys.toList()) {
      if (texts[slot] != sol[slot]) e.remove(slot);
    }
    setState(() => _phase = _Phase.building);
  }

  void _next() {
    setState(() => _phase = _Phase.building);
    if (_s.isDone) widget.onComplete?.call();
  }

  void _again() {
    setState(() {
      _engine?.dispose();
      _engine = null;
      _engineItem = null;
      _engineStep = -1;
      _s = CharBuildSession(widget.items, widget.onAnswer, tier: widget.tier);
      _phase = _Phase.building;
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = _phase == _Phase.right ? _shown : _s.current;
    if (item == null) return _result(context);
    final e = _phase == _Phase.right
        ? _engine!
        : _engineFor(item);
    final hint = _s.highlightAnswer
        ? '提示：${item.parts.map((p) => p.text).join('、')} 就是它的部件'
        : (_s.showSlotHints ? '左边、右边各放一个部件' : null);
    return LessonScaffold(
      subject: 'chinese',
      title: '拼一拼',
      phase: 1,
      step: _s.step,
      total: _s.total,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '把部件拖到字格里，拼出一个字',
              key: const ValueKey('build-prompt'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, color: LxColors.text),
            ),
            if (hint != null)
              Text(
                hint,
                key: const ValueKey('build-hint'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: LxColors.textSecondary),
              ),
            const SizedBox(height: 12),
            if (_phase == _Phase.right) ...[
              Text(
                item.char,
                key: const ValueKey('build-char'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 96, color: LxColors.text),
              ),
              FeedbackSheet.correct(
                key: const ValueKey('build-correct'),
                message: '你拼出了「${item.char}」。${item.reason}',
              ),
              const SizedBox(height: 12),
              LxButton.primary(
                key: const ValueKey('build-next'),
                label: '下一个',
                onPressed: _next,
              ),
            ] else ...[
              DragBuildView(
                engine: e,
                submitLabel: '拼好了',
                onSubmitted: (_) => _onSubmitted(item, e),
              ),
              if (_phase == _Phase.wrong)
                FeedbackSheet.explain(
                  key: const ValueKey('build-wrong'),
                  message: '再想想，它和什么有关？',
                  title: '没关系，再试试',
                  onContinue: () => _retry(e),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final names = [for (final b in _s.built) b.char];
    final radicals = [for (final b in _s.built) b.parts.first.text];
    return LessonScaffold(
      subject: 'chinese',
      title: '拼一拼',
      phase: 1,
      step: _s.total,
      total: _s.total,
      onClose: () => Navigator.of(context).maybePop(),
      body: ResultScaffold(
        key: const ValueKey('build-result'),
        learnedNames: names,
        principle: workshopPrinciple(radicals),
        onPrimary: _again,
        onGrowth: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
