import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_catalog.dart';
import '../../learn/learn_data.dart';
import '../../learn/learn_progress.dart';
import '../u1_safety/heat_tube_animation.dart';
import '../u1_safety/u1_safety_page.dart';
import '../unit_animation/unit_animation.dart';

/// 学习关播放页（C-IN-12）：一屏一件事，可上一屏、可重看、可随时退出（位置自动保存）。
/// 小检查不计分；答错只回看对应屏，不出失败画面。看完「本课题要点」后收入知识卡册。
class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    required this.lesson,
    required this.title,
    required this.progress,
    this.startAt,
    this.onLearned,
  });

  final LearnLesson lesson;
  final String title;
  final LearnProgress progress;

  /// 指定起始屏（练习页「回到学习」）；null 时从上次位置继续。
  final int? startAt;
  final VoidCallback? onLearned;

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _index;
  int? _picked;
  int _checksRight = 0;
  final Set<int> _checked = {};

  List<LearnScreen> get _screens => widget.lesson.screens;
  LearnScreen get _screen => _screens[_index];

  @override
  void initState() {
    super.initState();
    final start =
        widget.startAt ?? widget.progress.positionOf(widget.lesson.shortId);
    _index = start.clamp(0, _screens.length - 1);
  }

  void _go(int i) {
    setState(() {
      _index = i.clamp(0, _screens.length - 1);
      _picked = null;
    });
    widget.progress.savePosition(widget.lesson.shortId, _index);
  }

  Future<void> _finish() async {
    await widget.progress.markLearned(widget.lesson.shortId);
    widget.onLearned?.call();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.title} · 学')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '第 ${_index + 1} / ${_screens.length} 屏',
                key: const Key('learn-progress'),
              ),
              const SizedBox(height: 12),
              if (_index == 0 && widget.lesson.goal != null) ...[
                Container(
                  key: const Key('learn-goal'),
                  padding: const EdgeInsets.all(8),
                  color: Colors.lightBlue.shade50,
                  child: Text('学习目标：${widget.lesson.goal}'),
                ),
                const SizedBox(height: 12),
              ],
              if (_screen.safety != null) ...[
                Container(
                  key: const Key('learn-safety'),
                  padding: const EdgeInsets.all(8),
                  color: Colors.orange.shade50,
                  child: Text('安全提示：${_screen.safety}'),
                ),
                const SizedBox(height: 12),
              ],
              ..._body(),
              const SizedBox(height: 16),
              _nav(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body() {
    final s = _screen;
    final spec = chemistryCatalog.animationByKey(s.animKey);
    return [
      if (spec != null && s.type == LearnScreenType.phenomenon)
        SizedBox(
          height: 320,
          child: UnitAnimation(key: ValueKey('anim-$_index'), spec: spec),
        ),
      if (s.type == LearnScreenType.labdemo && s.labId == 'u1_safety')
        SizedBox(
          height: 320,
          child: HeatTubeAnimation(key: ValueKey('lab-$_index')),
        ),
      if (s.type != LearnScreenType.keypoints &&
          s.type != LearnScreenType.check)
        Text(
          s.text,
          key: const Key('learn-text'),
          style: const TextStyle(fontSize: 20),
        ),
      if (s.type == LearnScreenType.labdemo && s.labId == 'u1_safety') ...[
        const SizedBox(height: 12),
        OutlinedButton(
          key: const Key('learn-open-labdemo'),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const U1SafetyPage())),
          child: const Text('打开可操作演示'),
        ),
      ],
      if (s.type == LearnScreenType.check) ..._check(s.check!),
      if (s.type == LearnScreenType.keypoints) ...[
        const Text(
          '本课题要点',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < s.keyPoints.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${i + 1}. ${s.keyPoints[i]}',
              key: Key('learn-keypoint-$i'),
              style: const TextStyle(fontSize: 18),
            ),
          ),
        if (_checked.isNotEmpty)
          Text(
            '本次学会了：小检查答对 $_checksRight / ${_checked.length}',
            key: const Key('learn-summary'),
          ),
      ],
    ];
  }

  List<Widget> _check(LearnCheck c) {
    return [
      Text(c.stem, style: const TextStyle(fontSize: 20)),
      const SizedBox(height: 12),
      for (var i = 0; i < c.options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            key: Key('learn-option-$i'),
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              minimumSize: const Size.fromHeight(48),
              textStyle: const TextStyle(fontSize: 18),
            ),
            onPressed: _picked == i ? null : () => _pick(c, i),
            child: Text(c.options[i]),
          ),
        ),
      if (_picked != null && _picked != c.answer)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('再想想，我们回去再看一眼。', key: Key('learn-check-wrong')),
            TextButton(
              key: const Key('learn-replay'),
              onPressed: () => _go(c.replayScreen),
              child: const Text('回看对应的一屏'),
            ),
          ],
        ),
      if (_picked == c.answer)
        const Text('答对了。', key: Key('learn-check-right')),
    ];
  }

  void _pick(LearnCheck c, int i) {
    setState(() {
      _picked = i;
      if (i == c.answer && _checked.add(_index)) _checksRight++;
      if (i != c.answer) _checked.add(_index);
    });
  }

  Widget _nav() {
    final last = _index == _screens.length - 1;
    final needAnswer =
        _screen.type == LearnScreenType.check &&
        _picked != _screen.check!.answer;
    return Row(
      children: [
        if (_index > 0)
          OutlinedButton(
            key: const Key('learn-prev'),
            onPressed: () => _go(_index - 1),
            child: const Text('上一屏'),
          ),
        const Spacer(),
        if (last)
          ElevatedButton(
            key: const Key('learn-finish'),
            onPressed: _finish,
            child: const Text('收入知识卡册'),
          )
        else
          ElevatedButton(
            key: const Key('learn-next'),
            onPressed: needAnswer ? null : () => _go(_index + 1),
            child: const Text('下一屏'),
          ),
      ],
    );
  }
}

/// 知识卡册：每学完一课得一张要点卡；[unitCards] 为本单元全部课。
class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({
    super.key,
    required this.lessons,
    required this.progress,
    required this.titleOf,
  });

  final List<LearnLesson> lessons;
  final LearnProgress progress;
  final String Function(String lessonShortId) titleOf;

  @override
  Widget build(BuildContext context) {
    final got = [
      for (final l in lessons)
        if (progress.isLearned(l.shortId)) l,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('知识卡册')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '已收集 ${got.length} / ${lessons.length} 张',
            key: const Key('album-count'),
          ),
          for (final l in got)
            Card(
              key: Key('album-card-${l.shortId}'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleOf(l.shortId),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    for (final k in l.keyPoints) Text('· $k'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
