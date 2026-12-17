// 学习关播放（PH-IN-15）：一屏一件事，可暂停重看；小检查答错只重放对应屏，不出失败画面。
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import '../ch01_observation.dart';
import '../ch01_observation_page.dart';
import 'learn_data.dart';
import 'learn_sim.dart';

class LearnLessonPage extends StatefulWidget {
  const LearnLessonPage({
    super.key,
    required this.title,
    required this.lesson,
    this.initialScreen = 0,
    this.onLearned,
    this.simBuilder,
  });

  final String title;
  final LearnLesson lesson;

  /// 起始屏（练习页「回到学习」跳到对应屏）。
  final int initialScreen;

  /// 看到「本节要点」时回调一次（学完，开放练习，收入知识卡册）。
  final VoidCallback? onLearned;

  /// 按 simId 给出只读模拟页（观测页前移为学习屏；不判星、不产生掌握事件）。
  final Widget Function(String simId)? simBuilder;

  @override
  State<LearnLessonPage> createState() => _LearnLessonPageState();
}

class _LearnLessonPageState extends State<LearnLessonPage> {
  late int _i = widget.initialScreen.clamp(0, widget.lesson.screens.length - 1);
  int? _picked;
  bool _notified = false;
  bool _replayHint = false;

  LearnScreen get _s => widget.lesson.screens[_i];

  void _go(int i, {bool replay = false}) {
    setState(() {
      _replayHint = replay;
      _i = i.clamp(0, widget.lesson.screens.length - 1);
      _picked = null;
    });
    _maybeFinish();
  }

  void _maybeFinish() {
    if (_s.type == LearnScreenType.keypoints && !_notified) {
      _notified = true;
      widget.onLearned?.call();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFinish());
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.lesson.screens.length;
    final s = _s;
    final isLast = _i == total - 1;
    final checkOpen =
        s.type == LearnScreenType.check && _picked != s.check!.answer;
    return Scaffold(
      appBar: AppBar(title: Text('学：${widget.title}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '第 ${_i + 1} / $total 屏',
                  key: const Key('learn-progress'),
                ),
                const SizedBox(height: 12),
                if (_replayHint)
                  const Text('再看一遍这一屏，再来试试。', key: Key('learn-replay-hint')),
                Expanded(child: SingleChildScrollView(child: _body(s))),
                Row(
                  children: [
                    TextButton(
                      key: const Key('learn-prev'),
                      onPressed: _i > 0 ? () => _go(_i - 1) : null,
                      child: const Text('上一屏'),
                    ),
                    const Spacer(),
                    if (isLast)
                      FilledButton(
                        key: const Key('learn-done'),
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: const Text('学完了'),
                      )
                    else if (!checkOpen)
                      FilledButton(
                        key: const Key('learn-next'),
                        onPressed: () => _go(_i + 1),
                        child: const Text('下一屏'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(LearnScreen s) {
    const big = TextStyle(fontSize: 20, height: 1.5);
    switch (s.type) {
      case LearnScreenType.check:
        final c = s.check!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.stem, style: big),
            const SizedBox(height: 12),
            for (var k = 0; k < c.options.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton.tonal(
                  key: Key('learn-option-$k'),
                  onPressed: _picked == c.answer
                      ? null
                      : () {
                          if (k == c.answer) {
                            setState(() => _picked = k);
                            return;
                          }
                          // 答错只重放对应屏，不出失败画面。
                          _go(c.replayScreen, replay: true);
                        },
                  child: Text(c.options[k]),
                ),
              ),
            if (_picked == c.answer)
              const Text('答对了！', key: Key('learn-check-ok')),
          ],
        );
      case LearnScreenType.keypoints:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('本节要点', style: big),
            for (final p in s.keyPoints)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('• $p', style: big),
              ),
            const SizedBox(height: 12),
            const Text('已收入知识卡册。', key: Key('learn-card-earned')),
          ],
        );
      case LearnScreenType.card:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.formula != null)
              Text(
                s.formula!,
                key: const Key('learn-formula'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 8),
            Text(s.text, style: big),
          ],
        );
      case LearnScreenType.sim:
        final id = s.simId;
        final b = widget.simBuilder;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.text, style: big),
            if (id == 'ch01_observation') ...[
              const SizedBox(height: 12),
              const _Ch01SimEmbed(),
            ] else if (id != null && b != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('learn-open-sim'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => b(id)),
                ),
                child: const Text('动手试一试'),
              ),
            ] else if (id != null) ...[
              const SizedBox(height: 12),
              LearnSimView(key: ValueKey('sim-$_i'), simId: id),
            ],
          ],
        );
      case LearnScreenType.phenomenon:
        return Text(s.text, style: big);
    }
  }
}

/// 学习屏内嵌的第一章只读模拟（读取失败时只显示文字，不拦学习）。
class _Ch01SimEmbed extends StatelessWidget {
  const _Ch01SimEmbed();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<ObservationScenario>, Map<String, dynamic>)>(
      future: DefaultAssetBundle.of(context)
          .loadString(physicsData('ch01_observation.json'))
          .then((s) => (parseObservationScenarios(s), parseObservationUi(s))),
      builder: (context, snap) {
        if (snap.hasData && snap.data!.$1.isNotEmpty) {
          return Ch01ObservationPage(
            key: const Key('learn-sim-ch01'),
            scenario: snap.data!.$1.first,
            ui: snap.data!.$2,
            embedded: true,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
