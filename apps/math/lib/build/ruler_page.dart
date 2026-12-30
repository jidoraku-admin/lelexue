// 第 3 单元 R3a「刻度尺量长度」练习页（MA-61）。
// 学生拖端点滑块量出物体长度；切换单位时刻度与读数同步变化。
// 无倒计时、无排名、答错不扣分；反馈只说「长了／短了」，不给数值。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'ruler_judge.dart';
import 'math_verdict.dart';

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
      return mathSettlement(
        prefix: 'ruler',
        tracker: _tracker,
        learned: mathLearnedItems([
          for (var i = 0; i < _count; i++)
            (title: widget.items[i].prompt, hint: widget.items[i].hint),
        ]),
        // MA-301：结算页「回到课」是回课页（退出本页），不是再开一层「学」页叠在结算上。
        onBack: widget.onBackToLearn == null
            ? null
            : () => Navigator.of(context).maybePop(),
      );
    }
    final item = _item;
    final unitMm = rulerUnitMm[_curUnit]!;
    final step = unitMm; // 一次加减一个当前单位
    // MA-300：「量好了/下一题」固定在底栏（原先跟在内容后面，360×640 上提示一出现就被推出屏）。
    final header = Text(
      '第 ${_index + 1} / $_count 题',
      key: const Key('ruler-progress'),
    );
    final content = Column(
      children: [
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
            // MA-301：360 宽下「厘米+小数」读数一行放不下会溢出，允许收缩换行。
            Flexible(
              child: Text(
                '端点读数：${rulerReading(_marked, _curUnit)}',
                key: const Key('ruler-reading'),
                textAlign: TextAlign.center,
              ),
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
          MathEnsureVisible(
            child: (_solved || _checked)
                ? MathVerdict(
                    ok: _solved,
                    child: Text(_feedback!, key: const Key('ruler-feedback')),
                  )
                : Text(_feedback!, key: const Key('ruler-feedback')),
          ),
          if (!_solved && _checked && item.hint != null)
            Text(
              '视视提示：${item.hint}（现在用${rulerUnitName[_curUnit]}量，一格是 ${rulerReading(rulerUnitMm[_curUnit]!, _curUnit)}）',
              key: const Key('ruler-hint'),
            ),
          if (!_solved && _checked && widget.onBackToLearn != null)
            MathEnsureVisible(
              child: LxButton.secondary(
                key: const Key('ruler-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
            ),
        ],
      ],
    );
    final actions = _solved
        ? LxButton.primary(
            key: const Key('ruler-next'),
            onPressed: _next,
            label: _index + 1 < _count ? '下一题' : '完成',
          )
        : LxButton.primary(
            key: const Key('ruler-check'),
            label: '量好了',
            onPressed: _check,
          );
    // MA-300：矮屏上操作按钮固定在底栏（提示出现也不被推出屏）；高屏沿用原排法，按钮紧跟内容。
    if (MediaQuery.sizeOf(context).height >= 700) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            header,
            const SizedBox(height: 8),
            content,
            const SizedBox(height: 12),
            actions,
          ],
        ),
      );
    }
    return MathPinnedActions(
      key: ValueKey('ruler-q$_index'),
      header: header,
      content: content,
      actions: actions,
    );
  }

  /// 刻度条：被量物体画在尺上方；毫米尺每毫米一条短线、每 10 毫米一条长线并标数字；
  /// 其余单位每个单位一条长线标数字。端点标记与刻度同一坐标。
  Widget _ruler(RulerItem item, int unitMm) {
    final labelMm = unitMm == 1 ? 10 : unitMm;
    // 尺子较长时毫米尺只给每 50 毫米标数字，避免数字挤成一团；10 毫米处仍画长线。
    var numStep = (unitMm == 1 && item.rulerMm > 150) ? 5 : 1;
    final ticks = item.rulerMm ~/ labelMm;
    final minor = item.rulerMm <= 300;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double x(int mm) => w * mm / item.rulerMm;
        // 数字牌宽 30；相邻数字间距不足 30 像素时隔一个标一个（MA-107④），避免数字挤在一起。
        const labelW = 30.0;
        while (numStep < ticks && x(labelMm) * numStep < labelW) {
          numStep *= 2;
        }
        return SizedBox(
          key: const Key('ruler-board'),
          height: 96,
          width: w,
          child: Stack(
            children: [
              Positioned(
                key: const Key('ruler-object-bar'),
                left: 0,
                top: 4,
                height: 16,
                width: x(item.objectMm),
                child: const ColoredBox(color: LxColors.brandAccent),
              ),
              Positioned(
                left: x(_marked) - 1,
                top: 0,
                height: 56,
                width: 2,
                child: const ColoredBox(color: Colors.redAccent),
              ),
              if (minor && unitMm <= 10)
                for (var mm = 0; mm <= item.rulerMm; mm++)
                  if (mm % labelMm != 0)
                    Positioned(
                      left: x(mm),
                      top: 40,
                      height: 8,
                      width: 1,
                      child: const ColoredBox(color: Colors.black38),
                    ),
              for (var i = 0; i <= ticks; i++) ...[
                Positioned(
                  left: x(i * labelMm),
                  top: 40,
                  height: 16,
                  width: 1,
                  child: const ColoredBox(color: Colors.black87),
                ),
                if (i % numStep == 0)
                  Positioned(
                    // 数字牌居中对准刻度线，两端夹在尺内，右端数字不被截。
                    left: (x(i * labelMm) - labelW / 2).clamp(0.0, w - labelW),
                    top: 60,
                    width: labelW,
                    child: Text(
                      '${i * labelMm ~/ unitMm}',
                      key: Key('ruler-tick-$i'),
                      textAlign: i == 0
                          ? TextAlign.left
                          : (i == ticks ? TextAlign.right : TextAlign.center),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
