// 第 3 单元 B4「条块搭长度」练习页（MA-13，#3）。
// MA-103②：条块按真实长度比例画（1 毫米 : 1 厘米 : 1 分米 = 1 : 10 : 100），点托盘里的条块加到拼板，点拼板上的条块撤回；
// 拼板自动换行、最多 10 根，「检查」按钮固定在拼板下方，不会被条块顶出屏幕。只记第一次提交的掌握度。
// 无倒计时、无扣分；答错只说长了或短了，不显示正确摆法与换算结果。
// MA-198「量具房」：同一课里各题换五种玩法（拼量、先估后量、换条、比长短、限块数），见 length_judge.dart 的 LengthMode。
// 页面刷新全部走 setState（点按/读屏语义点按都能玩），不依赖指针抬手事件。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'build_button_theme.dart';
import 'math_settlement.dart';
import 'length_judge.dart';
import 'math_verdict.dart';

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
  final span = item.spanMm * 1.3;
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
  final r = judgeLength(item, parts);
  if (r.overLimit) return '长度对了，可是块数用多了，换大一点的条块试试。';
  return r.totalMm > item.targetMm ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
}

/// 比长短等分步题：[target] 为这一步要拼的毫米数。
String lengthStepFeedback(LengthItem item, List<String> parts, int target) {
  if (parts.isEmpty) return '先放几根条块试试吧。';
  if (parts.any((b) => !item.allowedUnits.contains(b))) {
    return '这一题的条块不能这样选哦。';
  }
  final t = judgeTotal(parts, target, item.allowedUnits).totalMm;
  return t > target ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
}

/// 换条题答错提示：长度不对先说长短，长度对了说条块还没换成要求的样子。
String lengthExchangeFeedback(LengthItem item, List<String> parts) {
  if (parts.isEmpty) return '先放几根条块试试吧。';
  final t = judgeTotal(parts, item.targetMm, ['mm', 'cm', 'dm']).totalMm;
  if (t > item.targetMm) return '拼得有点长了，再调一调。';
  if (t < item.targetMm) return '拼得有点短了，再调一调。';
  return '长度够了，可是条块还没换成题目要的样子，试试上面的换条按钮。';
}

const Map<String, String> _unitShort = {'mm': '毫米', 'cm': '厘米', 'dm': '分米'};

/// 换条按钮上的字：并＝十根小的换一根大的，拆＝一根大的换十根小的。
String lengthExchangeLabel(String rule) {
  final ends = rule.split('>');
  final a = ends[0];
  final b = ends[1];
  return lengthUnitMm[a]! < lengthUnitMm[b]!
      ? '10 根${_unitShort[a]}条 并成 1 根${_unitShort[b]}条'
      : '1 根${_unitShort[a]}条 拆成 10 根${_unitShort[b]}条';
}

/// 数据文件里的 groupSize（每组题数，默认 5；练习与「闯」都按这一组出，题多时「闯」从后面接着出）。
int lengthGroupSizeOf(String source) {
  try {
    final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
    if (g is int && g > 0) return g;
  } catch (_) {}
  return 5;
}

/// 估一估、点谁更长、换条用的选择按钮：自带共通中文字体（不靠宿主主题），语义上是可点按的按钮。
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      foregroundColor: LxColors.text,
      side: const BorderSide(color: LxColors.outline, width: 2),
      textStyle: const TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    child: Text(label),
  );
}

class LengthPracticeLoader extends StatelessWidget {
  const LengthPracticeLoader({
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
          groupSize: lengthGroupSizeOf(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class LengthPracticePage extends StatefulWidget {
  const LengthPracticePage({
    super.key,
    required this.items,
    this.groupSize = 5,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<LengthItem> items;

  /// 一组做几题（同一课题多时只做前这些，避免一盘做太久）。
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（MA-303）。
  final VoidCallback? onBackToLearn;

  @override
  State<LengthPracticePage> createState() => _LengthPracticePageState();
}

class _LengthPracticePageState extends State<LengthPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _completed = false;
  bool _missed = false; // 最近一次检查是错的（提示 hint 只在这时出现）
  String? _feedback;
  List<String> _placed = [];

  // estimate：选到合理的估计后才开放条块。
  bool _estimateOk = false;

  // compare：0 拼第一件、1 拼第二件、2 点出更长的、3 拼出差。
  int _stage = 0;
  final List<List<String>> _doneBoards = [];

  List<LengthItem> get _items => widget.items.length > widget.groupSize
      ? widget.items.sublist(0, widget.groupSize)
      : widget.items;

  LengthItem get _item => _items[_index];

  bool get _trayOpen => _item.mode != LengthMode.estimate || _estimateOk;

  int get _stageTarget => switch (_stage) {
    0 => _item.targetMm,
    1 => _item.compareTarget?.mm ?? _item.targetMm,
    _ => _item.differenceMm,
  };

  void _add(String unit) {
    if (_completed || !_trayOpen || _placed.length >= lengthMaxSlots) return;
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

  void _exchange(String rule) {
    if (_completed) return;
    final out = applyExchange(_placed, rule);
    setState(() {
      if (out == null) {
        _feedback =
            lengthUnitMm[rule.split('>')[0]]! <
                lengthUnitMm[rule.split('>')[1]]!
            ? '这种条块还不够 10 根，先多放几根。'
            : '板上没有这种条块可拆，或者拆完放不下，先撤回几根。';
      } else {
        _placed = out;
        _feedback = null;
      }
    });
  }

  void _pickEstimate(int i) {
    if (_estimateOk) return;
    setState(() {
      if (i == _item.estimateAnswer) {
        _estimateOk = true;
        _missed = false;
        _feedback = null;
      } else {
        // MA-303：估错也算错：记一次失误（影响星数），并出 ✗ 和回去看讲解。
        _record(false);
        _missed = true;
        _feedback = '再想想：这件东西大概有多长？换一个估计试试。';
      }
    });
  }

  void _pickLonger(bool first) {
    if (_stage != 2) return;
    setState(() {
      if (first == _item.longerIsFirst) {
        _stage = 3;
        _placed = [];
        _feedback = '对，是它更长。最后拼出它们差的那一段。';
      } else {
        _feedback = '再比一比两条的长短。';
      }
    });
  }

  void _record(bool ok) {
    if (_recorded) return;
    _recorded = true;
    _tracker.record(_item.knowledgePointId, ok);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  void _submit() {
    final item = _item;
    if (_placed.isEmpty) {
      setState(() => _feedback = lengthFeedback(item, _placed));
      return;
    }
    switch (item.mode) {
      case LengthMode.exchange:
        final ok = judgeExchange(item, _placed);
        _record(ok);
        setState(() {
          _completed = ok;
          _missed = !ok;
          _feedback = ok
              ? '换对啦！条块和长度都对。'
              : lengthExchangeFeedback(item, _placed);
        });
      case LengthMode.compare:
        final ok = judgeTotal(_placed, _stageTarget, item.allowedUnits).correct;
        _record(ok);
        setState(() {
          _missed = !ok;
          if (!ok) {
            _feedback = lengthStepFeedback(item, _placed, _stageTarget);
          } else if (_stage == 3) {
            _completed = true;
            _feedback = '拼对啦！两件物品比完了。';
          } else {
            _doneBoards.add(List.of(_placed));
            _placed = [];
            _stage++;
            _feedback = _stage == 2 ? '都拼好了，比一比。' : '拼对了，再拼另一件。';
          }
        });
      case LengthMode.measure:
      case LengthMode.estimate:
      case LengthMode.limit:
        final ok = judgeLength(item, _placed).correct;
        _record(ok);
        setState(() {
          _completed = ok;
          _missed = !ok;
          _feedback = ok ? '拼对啦！长度正好。' : lengthFeedback(item, _placed);
        });
    }
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _completed = false;
      _missed = false;
      _feedback = null;
      _placed = [];
      _estimateOk = false;
      _stage = 0;
      _doneBoards.clear();
    });
  }

  Widget _tray(LengthItem item, double scale) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final u in item.allowedUnits)
          InkWell(
            key: Key('length-add-$u'),
            onTap: () => _add(u),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LengthBar(unit: u, scale: scale),
                  const SizedBox(width: 6),
                  Flexible(child: Text(lengthBarLabel[u]!)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// 要量的物品：按真实长度画一根带名字的条，旁边没有数字（估一估时不给答案）。
  Widget _objectBar(LengthObject o, int mm, double scale) {
    final w = mm * scale;
    return Column(
      key: Key('length-object-${o.name}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // MA-300：物品图标用 Material 图标（emoji 不在打包字体里，断网会变方框）。
            if (lengthObjectIcon(o.icon) != null) ...[
              Icon(lengthObjectIcon(o.icon), size: 20, color: LxColors.text),
              const SizedBox(width: 4),
            ],
            Text(o.name),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: w < 6 ? 6 : w,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE3A3),
            border: Border.all(color: const Color(0xFFB07A00)),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }

  Widget _board(double scale, {int? alignMm}) {
    return Container(
      key: const Key('length-board'),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      child: Stack(
        children: [
          if (alignMm != null)
            Positioned(
              left: alignMm * scale,
              top: 0,
              bottom: 0,
              child: Container(
                key: const Key('length-align-line'),
                width: 2,
                color: const Color(0x55B07A00),
              ),
            ),
          Wrap(
            runSpacing: 4,
            children: [
              for (var i = 0; i < _placed.length; i++)
                Semantics(
                  button: true,
                  label: '撤回这根${_unitShort[_placed[i]]}条',
                  child: InkWell(
                    key: Key('length-placed-$i'),
                    onTap: () => _removeAt(i),
                    child: LengthBar(unit: _placed[i], scale: scale),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String get _stagePrompt {
    final item = _item;
    final a = item.object?.name ?? '第一件';
    final b = item.compareTarget?.name ?? '第二件';
    return switch (_stage) {
      0 => '① 先拼出「$a」的长度。',
      1 => '② 再拼出「$b」的长度。',
      2 => '③ 哪一件更长？点一下。',
      _ => '④ 它们差多少？拼出差的那一段。',
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      return mathSettlement(
        prefix: 'length',
        tracker: _tracker,
        learned: mathLearnedItems([
          for (final it in _items) (title: it.prompt, hint: it.hint),
        ]),
      );
    }
    final item = _item;
    final hint = _missed && !_completed ? item.hint : null;
    final isCompare = item.mode == LengthMode.compare;
    final picking = isCompare && _stage == 2;
    return MathPinnedActions(
      horizontal: 16,
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / ${_items.length} 题',
            key: const Key('length-progress'),
          ),
          const SizedBox(height: 4),
          Text(
            item.prompt,
            key: const Key('length-prompt'),
            style: const TextStyle(fontSize: 18),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      content: BuildButtonTheme(
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = lengthScaleForAll(_items, box.maxWidth - 8);
            return SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.mode == LengthMode.estimate &&
                      item.object != null) ...[
                    _objectBar(item.object!, item.targetMm, scale),
                    const SizedBox(height: 8),
                    if (!_estimateOk) ...[
                      const Text('先估一估，它大约有多长？'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < item.estimateOptions.length; i++)
                            _ChoiceButton(
                              key: Key('length-estimate-$i'),
                              onPressed: () => _pickEstimate(i),
                              label: item.estimateOptions[i],
                            ),
                        ],
                      ),
                    ] else
                      Text(
                        _completed
                            ? '你估的：${item.estimateOptions[item.estimateAnswer!]}　量出的：${lengthText(item.targetMm)}'
                            : '你估的：${item.estimateOptions[item.estimateAnswer!]}。再动手量一量。',
                        key: const Key('length-estimate-result'),
                      ),
                    const SizedBox(height: 8),
                  ] else if (item.mode == LengthMode.measure &&
                      item.object != null) ...[
                    _objectBar(item.object!, item.targetMm, scale),
                    const SizedBox(height: 8),
                  ],
                  if (isCompare) ...[
                    Text(_stagePrompt, key: const Key('length-stage')),
                    const SizedBox(height: 6),
                    for (var i = 0; i < _doneBoards.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          key: Key('length-done-$i'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i == 0
                                  ? (item.object?.name ?? '第一件')
                                  : (item.compareTarget?.name ?? '第二件'),
                            ),
                            Wrap(
                              runSpacing: 2,
                              children: [
                                for (final u in _doneBoards[i])
                                  LengthBar(unit: u, scale: scale),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (picking) ...[
                    Wrap(
                      spacing: 12,
                      children: [
                        _ChoiceButton(
                          key: const Key('length-pick-a'),
                          onPressed: () => _pickLonger(true),
                          label: '${item.object?.name ?? '第一件'}更长',
                        ),
                        _ChoiceButton(
                          key: const Key('length-pick-b'),
                          onPressed: () => _pickLonger(false),
                          label: '${item.compareTarget?.name ?? '第二件'}更长',
                        ),
                      ],
                    ),
                  ] else if (_trayOpen) ...[
                    Text(
                      item.mode == LengthMode.limit
                          ? '点一下条块放到拼板上（最多用 ${item.maxPieces} 块）：'
                          : '点一下条块放到拼板上（条块长短是真实比例）：',
                      key: const Key('length-tray-label'),
                    ),
                    const SizedBox(height: 6),
                    _tray(item, scale),
                    if (item.mode == LengthMode.exchange) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final r in item.exchange)
                            _ChoiceButton(
                              key: Key('length-exchange-$r'),
                              onPressed: _completed ? null : () => _exchange(r),
                              label: lengthExchangeLabel(r),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    _board(
                      scale,
                      alignMm:
                          item.mode == LengthMode.measure && item.object != null
                          ? item.targetMm
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _placed.length >= lengthMaxSlots
                          ? '拼板放满了，点一根条块可以撤回。'
                          : '点拼板上的条块可以撤回。',
                    ),
                  ],
                  if (_feedback != null) ...[
                    const SizedBox(height: 8),
                    MathEnsureVisible(
                      child: (_missed || _completed)
                          ? MathVerdict(
                              ok: !_missed,
                              child: Text(
                                _feedback!,
                                key: const Key('length-feedback'),
                              ),
                            )
                          : Text(_feedback!, key: const Key('length-feedback')),
                    ),
                  ],
                  if (_missed && !_completed)
                    MathWrongHelp(
                      hint: hint,
                      hintKey: const Key('length-hint'),
                      onBackToLearn: widget.onBackToLearn,
                      backKey: const Key('length-learn'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: BuildButtonTheme(
        child: _completed
            ? LxButton.primary(
                key: const Key('length-next'),
                onPressed: _next,
                label: _index + 1 < _items.length ? '下一题' : '完成',
              )
            : Row(
                children: [
                  Expanded(
                    child: TextButton(
                      key: const Key('length-clear'),
                      onPressed: picking || !_trayOpen || _placed.isEmpty
                          ? null
                          : () => setState(() {
                              _placed = [];
                              _feedback = null;
                            }),
                      child: const Text('清空'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('length-check'),
                      onPressed: picking || !_trayOpen ? null : _submit,
                      child: const Text('检查'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// 数据里的物品图标键 → Material 图标；没写或不认识就不画图标。
IconData? lengthObjectIcon(String key) => switch (key) {
  'clip' => Icons.attach_file,
  'pencil' => Icons.edit,
  'eraser' => Icons.cleaning_services,
  'box' => Icons.inventory_2_outlined,
  _ => null,
};
