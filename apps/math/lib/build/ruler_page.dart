// 第 3 单元 R3a「刻度尺量长度」练习页（MA-61）。
// 学生拖端点滑块量出物体长度；切换单位时刻度与读数同步变化。
// 无倒计时、无排名、答错不扣分；反馈只说「长了／短了」，不给数值。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'ruler_judge.dart';

String rulerFeedback(RulerItem item, int markedMm) {
  if (markedMm <= 0) return '先把端点拖到物体的右端吧。';
  final r = judgeRuler(item, markedMm);
  if (r.correct) return '对准啦！量得正好。';
  return r.mark == RulerMark.tooLong ? '量长了，往回拖一点。' : '量短了，再往右拖一点。';
}

class RulerPracticeLoader extends StatelessWidget {
  const RulerPracticeLoader({
    super.key,
    required this.loadSource,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: loadSource(),
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            const Center(
              key: Key('ruler-load-error'),
              child: Text('这组题暂时打不开，先去做别的题吧。'),
            ),
          );
        }
        if (!snap.hasData) {
          return mathLoadFrame(
            context,
            const Center(
              child: LxSkeleton(delay: Duration.zero, height: 120, width: 240),
            ),
          );
        }
        return RulerPracticePage(
          items: parseRulerItems(snap.data!),
          groupSize: parseRulerGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class RulerPracticePage extends StatefulWidget {
  const RulerPracticePage({
    super.key,
    required this.items,
    this.groupSize = rulerDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<RulerItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<RulerPracticePage> createState() => _RulerPracticePageState();
}

class _RulerPracticePageState extends State<RulerPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  int _marked = 0;
  String? _unit;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  RulerItem get _item => widget.items[_index];
  String get _curUnit => _unit ?? _item.allowedUnits.first;

  void _setMark(int mm) {
    if (_solved) return;
    setState(() {
      _marked = mm.clamp(0, _item.rulerMm);
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final r = judgeRuler(item, _marked);
    if (_marked > 0 && !_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = _marked > 0;
      _solved = r.correct;
      _feedback = rulerFeedback(item, _marked);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _marked = 0;
      _unit = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return Center(
        child: LxCard(
          key: const Key('ruler-rest'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '这一组做完啦！答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
                key: const Key('ruler-summary'),
              ),
              const SizedBox(height: 8),
              const Text('视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。'),
            ],
          ),
        ),
      );
    }
    final item = _item;
    final unitMm = rulerUnitMm[_curUnit]!;
    final step = unitMm; // 一次加减一个当前单位
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text('第 ${_index + 1} / $_count 题', key: const Key('ruler-progress')),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('ruler-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 12),
          LxCard(
            key: const Key('ruler-object'),
            child: Text('${item.objectName}（左端对着 0 刻度）'),
          ),
          const SizedBox(height: 8),
          _ruler(item, unitMm),
          Slider(
            key: const Key('ruler-slider'),
            value: _marked.toDouble(),
            min: 0,
            max: item.rulerMm.toDouble(),
            divisions: item.rulerMm,
            onChanged: _solved ? null : (v) => _setMark(v.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LxButton.secondary(
                key: const Key('ruler-minus'),
                label: '−',
                expand: false,
                onPressed: _solved ? null : () => _setMark(_marked - step),
              ),
              const SizedBox(width: 12),
              Text(
                '端点读数：${rulerReading(_marked, _curUnit)}',
                key: const Key('ruler-reading'),
              ),
              const SizedBox(width: 12),
              LxButton.secondary(
                key: const Key('ruler-plus'),
                label: '+',
                expand: false,
                onPressed: _solved ? null : () => _setMark(_marked + step),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final u in item.allowedUnits)
                ChoiceChip(
                  key: Key('ruler-unit-$u'),
                  label: Text(rulerUnitName[u]!),
                  selected: _curUnit == u,
                  onSelected: (_) => setState(() => _unit = u),
                ),
            ],
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('ruler-feedback')),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('ruler-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('ruler-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
          const SizedBox(height: 12),
          if (_solved)
            LxButton.primary(
              key: const Key('ruler-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          else
            LxButton.primary(
              key: const Key('ruler-check'),
              label: '量好了',
              onPressed: _check,
            ),
        ],
      ),
    );
  }

  /// 刻度条：按当前单位每个单位一条大刻度标数字；端点标记与刻度同一坐标。
  Widget _ruler(RulerItem item, int unitMm) {
    final ticks = item.rulerMm ~/ unitMm;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double x(int mm) => w * mm / item.rulerMm;
        return SizedBox(
          key: const Key('ruler-board'),
          height: 70,
          width: w,
          child: Stack(
            children: [
              Positioned(
                left: x(_marked) - 1,
                top: 0,
                height: 40,
                width: 2,
                child: const ColoredBox(color: LxColors.brandAccent),
              ),
              for (var i = 0; i <= ticks; i++)
                Positioned(
                  left: x(i * unitMm),
                  top: 44,
                  child: Text(
                    '$i',
                    key: Key('ruler-tick-$i'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
