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
  final span = item.targetMm * 1.3;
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
  final t = judgeLength(item, parts).totalMm;
  return t > item.targetMm ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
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

  LengthItem get _item => widget.items[_index];

  void _add(String unit) {
    if (_completed || _placed.length >= lengthMaxSlots) return;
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
    final ok = judgeLength(item, _placed).correct;
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, ok);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _completed = ok;
      _feedback = ok ? '拼对啦！长度正好。' : lengthFeedback(item, _placed);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _completed = false;
      _feedback = null;
      _placed.clear();
    });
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: BuildButtonTheme(
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = lengthScaleForAll(widget.items, box.maxWidth);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    '第 ${_index + 1} / ${widget.items.length} 题',
                    key: const Key('length-progress'),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    item.prompt,
                    key: const Key('length-prompt'),
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('点一下条块放到拼板上（条块长短是真实比例）：'),
                const SizedBox(height: 6),
                Wrap(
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
                              Text(lengthBarLabel[u]!),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('length-board'),
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black26),
                  ),
                  child: Wrap(
                    runSpacing: 4,
                    children: [
                      for (var i = 0; i < _placed.length; i++)
                        InkWell(
                          key: Key('length-placed-$i'),
                          onTap: () => _removeAt(i),
                          child: LengthBar(unit: _placed[i], scale: scale),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _placed.length >= lengthMaxSlots
                      ? '拼板放满了，点一根条块可以撤回。'
                      : '点拼板上的条块可以撤回。',
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      key: const Key('length-clear'),
                      onPressed: _completed || _placed.isEmpty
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
                      onPressed: _completed ? null : _submit,
                      child: const Text('检查'),
                    ),
                  ],
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(_feedback!, key: const Key('length-feedback')),
                  ),
                ],
                if (hint != null)
                  Center(
                    child: Text('视视提示：$hint', key: const Key('length-hint')),
                  ),
                if (_completed)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Center(
                      child: LxButton.primary(
                        key: const Key('length-next'),
                        onPressed: _next,
                        label: _index + 1 < widget.items.length ? '下一题' : '完成',
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
