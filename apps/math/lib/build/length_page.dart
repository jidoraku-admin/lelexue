// 第 3 单元 B4「条块搭长度」练习页（MA-13，#3）。
// MA-103②：条块按真实长度比例画（1 毫米 : 1 厘米 : 1 分米 = 1 : 10 : 100），点托盘里的条块加到拼板，点拼板上的条块撤回；
// 拼板自动换行、最多 10 根，「检查」按钮固定在拼板下方，不会被条块顶出屏幕。只记第一次提交的掌握度。
// 无倒计时、无扣分；答错只说长了或短了，不显示正确摆法与换算结果。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'build_button_theme.dart';
import 'math_settlement.dart';
import 'length_judge.dart';

// —— 数据与判定规则在 length_judge.dart（#2758），此处只做按比例画条块与反馈文案 ——
const Map<String, String> lengthBarLabel = {
  'mm': '1 毫米条',
  'cm': '1 厘米条',
  'dm': '1 分米条',
};

/// 每毫米画多少像素：目标长度留 30% 余量，且至少能放下本题最长的可用条块。
double lengthScale(LengthItem item, double width) {
  final longest = item.allowedUnits
      .map((u) => lengthUnitMm[u]!)
      .reduce((a, b) => a > b ? a : b);
  final far = item.compareTargetMm != null && item.compareTargetMm! > item.targetMm
      ? item.compareTargetMm!
      : item.targetMm;
  final span = far * 1.3;
  return width / (span > longest ? span : longest);
}

/// 全部题共用的比例尺：取各题所需比例尺的最小值，保证每题都放得下，且同单位条块在各题同宽（MA-107②）。
double lengthScaleForAll(List<LengthItem> items, double width) {
  var best = double.infinity;
  for (final it in items) {
    final s = lengthScale(it, width);
    if (s < best) best = s;
  }
  return best;
}

const Map<String, Color> _barColor = {
  'mm': Color(0xFFE4572E),
  'cm': Color(0xFF2E86DE),
  'dm': Color(0xFF2FA36B),
};

/// 一根按比例画的条块；宽度 = 毫米数 × [scale]（过细时最少 3 像素，保证看得见）。
class LengthBar extends StatelessWidget {
  const LengthBar({super.key, required this.unit, required this.scale});

  final String unit;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final w = lengthUnitMm[unit]! * scale;
    return Container(
      width: w < 3 ? 3 : w,
      height: 28,
      decoration: BoxDecoration(
        color: _barColor[unit],
        border: Border.all(color: Colors.white, width: 0.5),
      ),
    );
  }
}

/// 答错提示：只说长了/短了/用错了条，不给数字。
String lengthFeedback(LengthItem item, List<String> parts) {
  if (parts.isEmpty) return '先放几根条块试试吧。';
  if (parts.any((b) => !item.allowedUnits.contains(b))) {
    return '这一题的条块不能这样选哦。';
  }
  return _lengthFeedbackFor(item, parts, item.targetMm);
}

String _lengthFeedbackFor(LengthItem item, List<String> parts, int targetMm) {
  final r = judgeLength(item, parts, targetMm: targetMm);
  if (item.mode == LengthMode.exchange && parts.length > 1) {
    return '还没有换成一整块条，想想 10 块厘米条能换成什么。';
  }
  if (r.overPieces) return '用的块数多了一点，换大一点的条块试试。';
  if (r.totalMm == targetMm) return '长度对了，再看看块数。';
  return r.totalMm > targetMm ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
}

/// 把毫米数说成「1 分米 2 厘米 5 毫米」。
String lengthText(int mm) {
  final dm = mm ~/ 100;
  final cm = (mm % 100) ~/ 10;
  final r = mm % 10;
  final out = [
    if (dm > 0) '$dm 分米',
    if (cm > 0) '$cm 厘米',
    if (r > 0) '$r 毫米',
  ];
  return out.isEmpty ? '0 毫米' : out.join(' ');
}

class LengthPracticeLoader extends StatelessWidget {
  const LengthPracticeLoader({
    super.key,
    required this.loadSource,
    this.onMasteryDrafts,
  });

  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: loadSource(),
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            Center(
              key: Key('length-load-error'),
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
        return LengthPracticePage(
          items: parseLengthItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
        );
      },
    );
  }
}

class LengthPracticePage extends StatefulWidget {
  const LengthPracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
  });

  final List<LengthItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<LengthPracticePage> createState() => _LengthPracticePageState();
}

class _LengthPracticePageState extends State<LengthPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _completed = false;
  String? _feedback;
  final List<String> _placed = [];

  // estimate：先估的选项；compare：0 拼第一件、1 拼第二件、2 点更长的、3 选差多少。
  int? _estimatePick;
  int _phase = 0;
  List<String> _boardA = [];

  LengthItem get _item => widget.items[_index];

  bool get _buildStage {
    final item = _item;
    return switch (item.mode) {
      LengthMode.estimate => _estimatePick != null,
      LengthMode.compare => _phase <= 1,
      _ => true,
    };
  }

  int get _stageTarget => _item.mode == LengthMode.compare && _phase == 1
      ? _item.compareTargetMm!
      : _item.targetMm;

  void _record(bool ok) {
    if (_recorded) return;
    _recorded = true;
    _tracker.record(_item.knowledgePointId, ok);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  void _pickEstimate(int i) {
    setState(() {
      _estimatePick = i;
      _feedback = null;
    });
  }

  void _pickLonger(bool first) {
    final item = _item;
    final firstIsLonger = item.targetMm > item.compareTargetMm!;
    final ok = first == firstIsLonger;
    setState(() {
      if (ok) {
        _phase = 3;
        _feedback = '对，是${firstIsLonger ? item.objectName : item.compareObjectName}更长。再看看差多少。';
      } else {
        _feedback = '再对着两条拼板比一比，哪一条更长？';
      }
    });
  }

  void _pickDiff(int i) {
    final ok = i == _item.optionAnswer;
    _record(ok);
    setState(() {
      _completed = ok;
      _feedback = ok ? '对啦，差的就是这么多。' : '再想想：两条拼板差出来的那一段有多长？';
    });
  }

  void _merge() {
    if (_completed || _placed.where((u) => u == 'cm').length < 10) return;
    setState(() {
      _placed
        ..clear()
        ..add('dm');
      _feedback = '10 块厘米条并成了 1 块分米条。';
    });
  }

  void _tapPlaced(int i) {
    if (_completed) return;
    if (_item.mode == LengthMode.exchange && _placed[i] == 'dm') {
      // 1 块分米条拆成 10 块厘米条（只在拼板上只有它时放得下）。
      if (_placed.length - 1 + 10 > lengthMaxSlots) {
        setState(() => _feedback = '拼板放不下，先撤回几块再拆。');
        return;
      }
      setState(() {
        _placed.removeAt(i);
        _placed.addAll(List.filled(10, 'cm'));
        _feedback = '1 块分米条拆成了 10 块厘米条。';
      });
      return;
    }
    _removeAt(i);
  }

  void _add(String unit) {
    if (_completed || !_buildStage || _placed.length >= lengthMaxSlots) return;
    setState(() {
      _placed.add(unit);
      _feedback = null;
    });
  }

  void _removeAt(int i) {
    if (_completed) return;
    setState(() {
      _placed.removeAt(i);
      _feedback = null;
    });
  }

  void _submit() {
    final item = _item;
    if (_placed.isEmpty) {
      setState(() => _feedback = lengthFeedback(item, _placed));
      return;
    }
    final ok = judgeLength(item, _placed, targetMm: _stageTarget).correct;
    if (item.mode == LengthMode.compare) {
      // 两件都要拼；成绩只记「差多少」那一步第一次作答。
      if (ok) {
        setState(() {
          _phase++;
          _placed.clear();
          _feedback = _phase == 1
              ? '第一件拼好了，再拼第二件。'
              : '两件都拼好了，点出更长的一件。';
        });
      } else {
        setState(
          () => _feedback = _lengthFeedbackFor(item, _placed, _stageTarget),
        );
      }
      return;
    }
    _record(ok);
    setState(() {
      _completed = ok;
      _feedback = ok
          ? (item.mode == LengthMode.estimate
                ? '量出来啦！看看你估的和量出的。'
                : '拼对啦！长度正好。')
          : lengthFeedback(item, _placed);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _completed = false;
      _feedback = null;
      _placed.clear();
      _estimatePick = null;
      _phase = 0;
      _boardA = [];
    });
  }

  Widget _board(
    double scale,
    List<String> parts,
    String keyPrefix, {
    bool interactive = true,
  }) {
    final exchange = _item.mode == LengthMode.exchange;
    return Container(
      key: Key(
        keyPrefix == 'length-placed' ? 'length-board' : '$keyPrefix-board',
      ),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      child: Wrap(
        runSpacing: 4,
        children: [
          for (var i = 0; i < parts.length; i++)
            Semantics(
              label: interactive
                  ? '拼板上的${lengthBarLabel[parts[i]]}，点一下${exchange && parts[i] == 'dm' ? '拆成 10 块厘米条' : '撤回'}'
                  : '拼板上的${lengthBarLabel[parts[i]]}',
              button: interactive,
              excludeSemantics: true,
              child: InkWell(
                key: Key('$keyPrefix-$i'),
                onTap: interactive ? () => _tapPlaced(i) : null,
                child: LengthBar(unit: parts[i], scale: scale),
              ),
            ),
        ],
      ),
    );
  }

  /// 要量的物品：按真实比例画一条带图标和名字的灰条，作为拼板的对齐参照。
  Widget _objectBar(String? icon, String? name, int mm, double scale, Key key) {
    final w = mm * scale;
    return Row(
      key: key,
      children: [
        Container(
          width: w < 3 ? 3 : w,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFB8B8C4),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text('${icon ?? ''} ${name ?? ''}')),
      ],
    );
  }

  Widget _optionButtons(
    String keyPrefix,
    List<String> options,
    void Function(int) onPick,
  ) {
    return Column(
      children: [
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: LxButton.secondary(
                key: Key('$keyPrefix-$i'),
                label: options[i],
                onPressed: () => onPick(i),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return mathSettlement(
        prefix: 'length',
        tracker: _tracker,
        learned: mathLearnedItems([
          for (final it in widget.items) (title: it.prompt, hint: it.hint),
        ]),
      );
    }
    final item = _item;
    final hint = _recorded && !_completed ? item.hint : null;
    final compare = item.mode == LengthMode.compare;
    final estimating =
        item.mode == LengthMode.estimate && _estimatePick == null;
    final exchange = item.mode == LengthMode.exchange;
    final tray = exchange ? const ['cm'] : item.allowedUnits;
    return BuildButtonTheme(
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = lengthScaleForAll(widget.items, box.maxWidth - 48);
          return MathPinnedActions(
            header: Column(
              children: [
                Text(
                  '第 ${_index + 1} / ${widget.items.length} 题',
                  key: const Key('length-progress'),
                ),
                const SizedBox(height: 4),
                Text(
                  item.prompt,
                  key: const Key('length-prompt'),
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.objectName != null && !estimating)
                  _objectBar(
                    item.objectIcon,
                    item.objectName,
                    item.targetMm,
                    scale,
                    const Key('length-object'),
                  ),
                if (compare && _phase >= 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _objectBar(
                      item.compareObjectIcon,
                      item.compareObjectName,
                      item.compareTargetMm!,
                      scale,
                      const Key('length-object-b'),
                    ),
                  ),
                if (estimating) ...[
                  Text(
                    '${item.objectIcon ?? ''} ${item.objectName ?? ''}：先估一估，大约多长？',
                  ),
                  const SizedBox(height: 8),
                  _optionButtons(
                    'length-opt',
                    item.estimateOptions,
                    _pickEstimate,
                  ),
                ] else if (_buildStage) ...[
                  const SizedBox(height: 8),
                  Text(
                    exchange
                        ? '点厘米条放到拼板上；够 10 块可以「并」成 1 分米条，点分米条可以拆开。'
                        : '点一下条块放到拼板上（条块长短是真实比例）：',
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final u in tray)
                        Semantics(
                          label: '放一块${lengthBarLabel[u]}',
                          button: true,
                          excludeSemantics: true,
                          child: InkWell(
                            key: Key('length-add-$u'),
                            onTap: () => _add(u),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  LengthBar(unit: u, scale: scale),
                                  const SizedBox(width: 6),
                                  Text(lengthBarLabel[u]!),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (item.maxPieces != null && !exchange)
                    Text(
                      '最多只能用 ${item.maxPieces} 块。已用 ${_placed.length} 块。',
                      key: const Key('length-limit'),
                    ),
                  _board(scale, _placed, 'length-placed'),
                  const SizedBox(height: 4),
                  Text(
                    _placed.length >= lengthMaxSlots
                        ? '拼板放满了，点一根条块可以撤回。'
                        : '点拼板上的条块可以撤回。',
                  ),
                  if (exchange)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: LxButton.secondary(
                        key: const Key('length-merge'),
                        label: '10 块厘米条并成 1 块分米条',
                        onPressed:
                            _placed.where((u) => u == 'cm').length >= 10 &&
                                !_completed
                            ? _merge
                            : null,
                      ),
                    ),
                ] else if (compare) ...[
                  const SizedBox(height: 8),
                  _board(scale, _boardA, 'length-a', interactive: false),
                  const SizedBox(height: 6),
                  _board(scale, _placed, 'length-b', interactive: false),
                  const SizedBox(height: 8),
                  if (_phase == 2)
                    Row(
                      children: [
                        Expanded(
                          child: LxButton.secondary(
                            key: const Key('length-longer-a'),
                            label: '${item.objectName} 更长',
                            onPressed: () => _pickLonger(true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LxButton.secondary(
                            key: const Key('length-longer-b'),
                            label: '${item.compareObjectName} 更长',
                            onPressed: () => _pickLonger(false),
                          ),
                        ),
                      ],
                    )
                  else
                    _optionButtons(
                      'length-diff',
                      item.estimateOptions,
                      _pickDiff,
                    ),
                ],
                if (item.mode == LengthMode.estimate && _completed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '你估的：${item.estimateOptions[_estimatePick!]}；量出的：${lengthText(item.targetMm)}',
                      key: const Key('length-estimate-recap'),
                    ),
                  ),
                if (_feedback != null)
                  MathEnsureVisible(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _feedback!,
                        key: const Key('length-feedback'),
                      ),
                    ),
                  ),
                if (hint != null)
                  Text('视视提示：$hint', key: const Key('length-hint')),
              ],
            ),
            actions: _completed
                ? LxButton.primary(
                    key: const Key('length-next'),
                    onPressed: _next,
                    label: _index + 1 < widget.items.length ? '下一题' : '完成',
                  )
                : _buildStage
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        key: const Key('length-clear'),
                        onPressed: _placed.isEmpty
                            ? null
                            : () => setState(() {
                                _placed.clear();
                                _feedback = null;
                              }),
                        child: const Text('清空'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        key: const Key('length-check'),
                        onPressed: _submit,
                        child: Text(compare && _phase == 0 ? '第一件拼好了' : '检查'),
                      ),
                    ],
                  )
                : const SizedBox(height: 4),
          );
        },
      ),
    );
  }
}
