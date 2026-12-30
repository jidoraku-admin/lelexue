// 第 4 单元 R1「数位竖式十换一」练习页（S-64-a 试点）。
// 学生把被乘数每一位的「一组块」拖进该位，摆够乘数那么多组；某位满十块时，把十块拖进合成区换成高一位的一块。
// 进位就是这样亲手换出来的，不靠背口诀。无倒计时、无排名、答错不扣分，提示只说方向、不给答案数值。
// 与要求页③的差异：DragBuildEngine 是「一槽一件」，表示不了「一位上有 18 块、拿十块换一块」，本页直接用 Draggable/DragTarget，
// 合成记录 mergedPlaces 仍放在页面 State。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'place_value_judge.dart';

const List<String> placeValueNames = ['个位', '十位', '百位', '千位'];

/// 合成区接收的拖拽数据前缀。
const String placeValueTenPrefix = 'ten-';

/// 每一题的界面配置：显示哪些数位、哪些位能摆组块。
class PlaceValueConfig {
  const PlaceValueConfig({required this.places, required this.groupPlaces});

  /// 显示的数位数（含积可能出现的高位）。
  final int places;

  /// 被乘数不为 0 的数位，才有「一组块」可拖。
  final List<int> groupPlaces;
}

PlaceValueConfig placeValueConfigFor(PlaceValueItem item) {
  final n = item.target.length > item.blocksPerPlace.length
      ? item.target.length
      : item.blocksPerPlace.length;
  return PlaceValueConfig(
    places: n,
    groupPlaces: [
      for (var i = 0; i < item.blocksPerPlace.length; i++)
        if (item.blocksPerPlace[i] > 0 && item.multiplier > 0) i,
    ],
  );
}

/// 答错提示：只说方向，不给积的数值。
String placeValueFeedback(
  PlaceValueItem item,
  Map<int, int> placed,
  Map<int, int> groups,
  List<int> merged,
) {
  final r = judgePlaceValue(item, placed, merged);
  if (r.correct) {
    return merged.isEmpty ? '对啦！每一位都不满十，不用换。' : '对啦！十个换一个，进位就是这样来的。';
  }
  if (placed.values.any((c) => c >= 10)) return '这一位够十个了，能换吗？';
  final cfg = placeValueConfigFor(item);
  if (cfg.groupPlaces.any((p) => (groups[p] ?? 0) < item.multiplier)) {
    return '乘数是 ${item.multiplier}，每一位要摆 ${item.multiplier} 组哦，再试试。';
  }
  if (placed.values.every((c) => c == 0) && item.multiplier > 0) {
    return '先把一组块拖进对应的数位试试吧。';
  }
  return '再数一数每一位，再试试。';
}

class PlaceValuePracticeLoader extends StatelessWidget {
  const PlaceValuePracticeLoader({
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
              key: Key('place-value-load-error'),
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
        return PlaceValuePracticePage(
          items: parsePlaceValueItems(snap.data!),
          groupSize: parsePlaceValueGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class PlaceValuePracticePage extends StatefulWidget {
  const PlaceValuePracticePage({
    super.key,
    required this.items,
    this.groupSize = placeValueDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<PlaceValueItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（不累七条第 5 条）。
  final VoidCallback? onBackToLearn;

  @override
  State<PlaceValuePracticePage> createState() => _PlaceValuePracticePageState();
}

class _PlaceValuePracticePageState extends State<PlaceValuePracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  String? _feedback;
  final Map<int, int> _placed = {};
  final Map<int, int> _groups = {};
  final List<int> _merged = [];
  String? _note; // 换完一次的提示，不带「视视提示」
  int? _flash; // 刚换进一块的数位，短暂高亮

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  PlaceValueItem get _item => widget.items[_index];

  void _reset() {
    _placed.clear();
    _groups.clear();
    _merged.clear();
    _feedback = null;
    _note = null;
    _flash = null;
  }

  void _addGroup(int place) {
    if (_solved || (_groups[place] ?? 0) >= _item.multiplier) return;
    setState(() {
      _groups[place] = (_groups[place] ?? 0) + 1;
      _placed[place] = (_placed[place] ?? 0) + _item.blocksPerPlace[place];
      _feedback = null;
      _note = null;
      _flash = null;
    });
  }

  void _merge(int place) {
    if (_solved || (_placed[place] ?? 0) < 10) return;
    if (place + 1 >= placeValueMaxPlaces) return;
    setState(() {
      _placed[place] = _placed[place]! - 10;
      _placed[place + 1] = (_placed[place + 1] ?? 0) + 1;
      _merged.add(place);
      _feedback = null;
      _note =
          '十个${placeValueNames[place]}块，换成 1 个${placeValueNames[place + 1]}块！';
      _flash = place + 1;
    });
  }

  Map<int, int> _snapshot() => {
    for (var i = 0; i < placeValueConfigFor(_item).places; i++)
      i: _placed[i] ?? 0,
  };

  void _check() {
    final item = _item;
    final placed = _snapshot();
    final r = judgePlaceValue(item, placed, _merged);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _note = null;
      _solved = r.correct;
      _feedback = placeValueFeedback(item, placed, _groups, _merged);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'place-value',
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
    final cfg = placeValueConfigFor(item);
    return MathPinnedActions(
      key: ValueKey('place-value-q$_index'), // 换题时滚动回顶部
      horizontal: cfg.places >= 4 ? 12 : 24,
      content: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('place-value-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('place-value-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            '${item.multiplicand} × ${item.multiplier}',
            key: const Key('place-value-formula'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          // MA-302：合成区放在数位列的上面（手机一屏里和「拿十块去换」同屏），拖的方向是往上。
          if (item.carryPlaces.isNotEmpty) ...[
            _mergeZone(),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var p = cfg.places - 1; p >= 0; p--)
                Expanded(child: _column(item, cfg, p)),
            ],
          ),
          const SizedBox(height: 12),
          if (_note != null && _feedback == null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(child: Text(_note!, key: const Key('pv-note'))),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: Text(_feedback!, key: const Key('place-value-feedback')),
            ),
            if (!_solved && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('place-value-hint')),
            if (!_solved && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('place-value-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('place-value-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : Row(
              children: [
                // LxButton 默认铺满宽度，并排时各占一半。
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('pv-reset'),
                    label: '重新摆',
                    onPressed: () => setState(_reset),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.primary(
                    key: const Key('pv-check'),
                    label: '检查',
                    onPressed: _check,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _column(PlaceValueItem item, PlaceValueConfig cfg, int p) {
    final count = _placed[p] ?? 0;
    final canGroup =
        cfg.groupPlaces.contains(p) &&
        (_groups[p] ?? 0) < item.multiplier &&
        !_solved;
    return DragTarget<int>(
      // 拖错列也接住，告诉孩子这一组该放哪一列（不扣分）。
      onWillAcceptWithDetails: (d) => !_solved,
      onAcceptWithDetails: (d) {
        if (d.data != p) {
          setState(() {
            _feedback = null;
            _note =
                '这一组是${placeValueNames[d.data]}的块，要放进${placeValueNames[d.data]}那一列哦。';
          });
        } else if (canGroup) {
          _addGroup(p);
        }
      },
      builder: (context, candidate, rejected) => Padding(
        padding: const EdgeInsets.all(2),
        child: LxCard(
          key: Key('pv-col-$p'),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          outlineColor: (candidate.isNotEmpty || _flash == p)
              ? LxColors.brandAccent
              : null,
          child: Column(
            children: [
              Text(
                placeValueNames[p],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                // 块多时让这一格自己长高，不盖住下面的「N 块」和按钮。
                constraints: const BoxConstraints(minHeight: 96),
                child: Wrap(
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    // 满十的块捆成一束（看得见「十个」），不满十的零散放。
                    for (var t = 0; t < count ~/ 10 && t < 4; t++)
                      _tenBundle(p, t),
                    for (var k = 0; k < count % 10; k++) _block(p),
                  ],
                ),
              ),
              Text('$count 块', key: Key('pv-count-$p')),
              const SizedBox(height: 6),
              if (cfg.groupPlaces.contains(p))
                _draggable<int>(
                  key: Key('pv-group-$p'),
                  data: p,
                  enabled: canGroup,
                  label:
                      '一组 ${item.blocksPerPlace[p]} 块（已摆 ${_groups[p] ?? 0} 组）',
                  onTap: () => _addGroup(p),
                ),
              if (count >= 10 && p + 1 < placeValueMaxPlaces && !_solved)
                _draggable<String>(
                  key: Key('pv-ten-$p'),
                  data: '$placeValueTenPrefix$p',
                  enabled: true,
                  label: '拿十块去换',
                  onTap: () => _merge(p),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mergeZone() => DragTarget<String>(
    onWillAcceptWithDetails: (d) => d.data.startsWith(placeValueTenPrefix),
    onAcceptWithDetails: (d) =>
        _merge(int.parse(d.data.substring(placeValueTenPrefix.length))),
    builder: (context, candidate, rejected) => LxCard(
      key: const Key('pv-merge-zone'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      outlineColor: candidate.isNotEmpty ? LxColors.brandAccent : null,
      child: const SizedBox(
        width: double.infinity,
        child: Text(
          '合成区：满十块后，把「拿十块去换」往上拖到这里（也可以直接点它），换成高一位的一块',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  Widget _tenBundle(int p, int t) => Container(
    key: Key('pv-bundle-$p-$t'),
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: const Color(0x33FFB300),
      border: Border.all(color: const Color(0xFFFFB300), width: 2),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Wrap(
      spacing: 1,
      runSpacing: 1,
      children: [
        for (var k = 0; k < 10; k++)
          SizedBox(
            width: p == 0 ? 8 : 10,
            height: p == 0 ? 8 : 10,
            child: _block(p),
          ),
      ],
    ),
  );

  Widget _block(int p) => Container(
    width: p == 0 ? 12 : 16,
    height: p == 0 ? 12 : 16,
    decoration: BoxDecoration(
      color: p == 0
          ? LxColors.sun
          : (p == 1 ? LxColors.brandAccent : LxColors.correct),
      border: Border.all(color: LxColors.tileEdge),
    ),
  );

  Widget _draggable<T extends Object>({
    required Key key,
    required T data,
    required bool enabled,
    required String label,
    required VoidCallback onTap,
  }) {
    final chip = LxCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: enabled ? LxColors.explainBg : LxColors.background,
      child: Text(label, style: const TextStyle(fontSize: 13)),
    );
    if (!enabled) return KeyedSubtree(key: key, child: chip);
    // 只认上下拖：默认的 Draggable 一按下就开始拖，点一下就不会触发 onTap。
    return Draggable<T>(
      key: key,
      data: data,
      affinity: Axis.vertical,
      feedback: Material(type: MaterialType.transparency, child: chip),
      childWhenDragging: Opacity(opacity: 0.4, child: chip),
      child: GestureDetector(
        onTap: onTap,
        // 横着拖没有用：告诉孩子这里要上下拖（或点一下）。
        onHorizontalDragStart: (_) => setState(() {
          _feedback = null;
          _note = '这里要上下拖，也可以直接点一下。';
        }),
        child: chip,
      ),
    );
  }
}
