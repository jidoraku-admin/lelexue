// 第 6 单元 R5「分数条拼板」练习页（MA-61）。
// 加法：点格子把两条接起来涂出总份数；减法：点已涂的格子拿走几份；比较：两条并排看谁长再选符号。
// 无倒计时、无排名、答错不扣分；反馈只说「多了/少了/再看看」，不说答案份数。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'fraction_ops_judge.dart';

String fractionOpsFeedback(
  FractionOpsItem item, {
  int? shaded,
  FractionCompare? choice,
}) {
  if (item.mode == FractionOpsMode.compare) {
    return judgeFractionCompare(item, choice) ? '选对啦！' : '再看看，两条哪条涂得更长？';
  }
  final s = shaded ?? 0;
  final r = judgeFractionShade(item, s);
  if (r.correct) return '摆对啦！';
  if (s == 0) return '先点一点格子试试吧。';
  return r.tooMany ? '涂得有点多了，再调一调。' : '涂得有点少了，再调一调。';
}

class FractionOpsPracticeLoader extends StatelessWidget {
  const FractionOpsPracticeLoader({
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
              key: Key('fops-load-error'),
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
        return FractionOpsPracticePage(
          items: parseFractionOpsItems(snap.data!),
          groupSize: parseFractionOpsGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class FractionOpsPracticePage extends StatefulWidget {
  const FractionOpsPracticePage({
    super.key,
    required this.items,
    this.groupSize = fractionOpsDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<FractionOpsItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<FractionOpsPracticePage> createState() => _FractionOpsPageState();
}

class _FractionOpsPageState extends State<FractionOpsPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  late Set<int> _shaded = _initialShaded();
  FractionCompare? _choice;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  FractionOpsItem get _item => widget.items[_index];

  Set<int> _initialShaded() {
    if (_index >= widget.items.length) return <int>{};
    return {for (var i = 0; i < _item.startShaded; i++) i};
  }

  void _toggleCell(int i) {
    if (_solved) return;
    setState(() {
      if (!_shaded.remove(i)) _shaded.add(i);
      _checked = false;
      _feedback = null;
    });
  }

  void _pick(FractionCompare c) {
    if (_solved) return;
    setState(() {
      _choice = c;
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final correct = item.mode == FractionOpsMode.compare
        ? judgeFractionCompare(item, _choice)
        : judgeFractionShade(item, _shaded.length).correct;
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = correct;
      _feedback = fractionOpsFeedback(
        item,
        shaded: _shaded.length,
        choice: _choice,
      );
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _choice = null;
      _shaded = _initialShaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return Center(
        child: LxCard(
          key: const Key('fops-rest'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '这一组做完啦！答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
                key: const Key('fops-summary'),
              ),
              const SizedBox(height: 8),
              const Text('视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。'),
            ],
          ),
        ),
      );
    }
    final item = _item;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text('第 ${_index + 1} / $_count 题', key: const Key('fops-progress')),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('fops-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          if (item.mode == FractionOpsMode.compare)
            ..._compareBoard(item)
          else
            _shadeBoard(item),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('fops-feedback')),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('fops-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('fops-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
          const SizedBox(height: 12),
          if (_solved)
            LxButton.primary(
              key: const Key('fops-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          else
            LxButton.primary(
              key: const Key('fops-check'),
              label: '摆好了',
              onPressed: _check,
            ),
        ],
      ),
    );
  }

  /// 一条分数条：[filled] 为涂色格子集合；[onTap] 为空则只读。
  Widget _strip(
    String keyPrefix,
    int cells,
    Set<int> filled, {
    void Function(int)? onTap,
  }) {
    return Row(
      key: Key('$keyPrefix-strip'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < cells; i++)
          GestureDetector(
            key: Key('$keyPrefix-cell-$i'),
            onTap: onTap == null ? null : () => onTap(i),
            child: Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: filled.contains(i) ? LxColors.brandAccent : null,
                border: Border.all(color: LxColors.brandAccent),
              ),
            ),
          ),
      ],
    );
  }

  /// 带标注的分数条：条下写「名字：份数/分母」，让拼板和题干对得上。
  Widget _labeled(String keyPrefix, int d, int n, String name) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _strip(keyPrefix, d, _firstN(n)),
        Text('$name：$n/$d', key: Key('$keyPrefix-label')),
      ],
    );
  }

  Set<int> _firstN(int n) => {for (var i = 0; i < n; i++) i};

  /// 加减：上面是参照条（只读），下面是自己涂的结果条。
  Widget _shadeBoard(FractionOpsItem item) {
    final d = item.denominator;
    return Column(
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _labeled('fops-a', d, item.a, '第一条'),
            if (item.mode == FractionOpsMode.add)
              _labeled('fops-b', d, item.b, '第二条'),
          ],
        ),
        const SizedBox(height: 12),
        Text(item.mode == FractionOpsMode.add ? '涂出接起来的份数：' : '点涂色的格子，把它拿走：'),
        const SizedBox(height: 4),
        _strip('fops-result', d, _shaded, onTap: _toggleCell),
        const SizedBox(height: 4),
        Text('现在涂了 ${_shaded.length} 份', key: const Key('fops-count')),
      ],
    );
  }

  /// 比较：两条并排，再选大于/小于/等于。
  List<Widget> _compareBoard(FractionOpsItem item) {
    final d = item.denominator;
    const names = {
      FractionCompare.greater: '上面长',
      FractionCompare.less: '下面长',
      FractionCompare.equal: '一样长',
    };
    return [
      _strip('fops-left', d, _firstN(item.a)),
      const SizedBox(height: 8),
      _strip('fops-right', d, _firstN(item.b)),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        children: [
          for (final c in FractionCompare.values)
            _choice == c
                ? LxButton.primary(
                    key: Key('fops-choice-${c.name}'),
                    label: names[c]!,
                    expand: false,
                    onPressed: _solved ? null : () => _pick(c),
                  )
                : LxButton.secondary(
                    key: Key('fops-choice-${c.name}'),
                    label: names[c]!,
                    expand: false,
                    onPressed: _solved ? null : () => _pick(c),
                  ),
        ],
      ),
    ];
  }
}
