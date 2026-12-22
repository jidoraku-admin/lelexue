// 第 7 单元 R7「搭配树」练习页（MA-61，T11）。
// 学生逐个点出每一种搭配（两组对象的格子；比赛场次是两队连线），再按「摆好了」。
// 无倒计时、无排名、答错不扣分；反馈只说「还差」或「有不对的」，不说差几种、不说哪种。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'pairing_judge.dart';

String pairingFeedback(PairingItem item, Set<(int, int)> chosen) {
  final r = judgePairing(item, chosen);
  if (r.correct) return '一种不漏，数全啦！';
  if (chosen.isEmpty) return '先点一点，摆出一种搭配吧。';
  if (r.invalid > 0) return '有的搭配不太对，再看看。';
  return '还有没摆出来的搭配，按顺序再找找看。';
}

class PairingPracticeLoader extends StatelessWidget {
  const PairingPracticeLoader({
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
              key: Key('pairing-load-error'),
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
        return PairingPracticePage(
          items: parsePairingItems(snap.data!),
          groupSize: parsePairingGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class PairingPracticePage extends StatefulWidget {
  const PairingPracticePage({
    super.key,
    required this.items,
    this.groupSize = pairingDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<PairingItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<PairingPracticePage> createState() => _PairingPracticePageState();
}

class _PairingPracticePageState extends State<PairingPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  final Set<(int, int)> _chosen = {};

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  PairingItem get _item => widget.items[_index];

  void _toggle(int i, int j) {
    if (_solved) return;
    final p = _item.normalize((i, j));
    if (p == null) return;
    setState(() {
      if (!_chosen.remove(p)) _chosen.add(p);
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final r = judgePairing(item, _chosen);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = r.correct;
      _feedback = pairingFeedback(item, _chosen);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _chosen.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return Center(
        child: LxCard(
          key: const Key('pairing-rest'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '这一组做完啦！答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
                key: const Key('pairing-summary'),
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
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('pairing-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('pairing-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          Text('已摆出 ${_chosen.length} 种', key: const Key('pairing-count')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (item.mode == PairingMode.product)
                for (var i = 0; i < item.groupA.length; i++)
                  for (var j = 0; j < item.groupB.length; j++)
                    _cell(i, j, '${item.groupA[i]} + ${item.groupB[j]}')
              else
                for (var i = 0; i < item.groupA.length; i++)
                  for (var j = i + 1; j < item.groupA.length; j++)
                    _cell(i, j, '${item.groupA[i]} 对 ${item.groupA[j]}'),
            ],
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('pairing-feedback')),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('pairing-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('pairing-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
          const SizedBox(height: 12),
          if (_solved)
            LxButton.primary(
              key: const Key('pairing-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          else
            LxButton.primary(
              key: const Key('pairing-check'),
              label: '摆好了',
              onPressed: _check,
            ),
        ],
      ),
    );
  }

  Widget _cell(int i, int j, String label) {
    final on = _chosen.contains((i, j));
    return InkWell(
      key: Key('pairing-cell-$i-$j'),
      onTap: _solved ? null : () => _toggle(i, j),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            Text(
              on ? '已摆' : '点一点',
              key: Key('pairing-mark-$i-$j'),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
