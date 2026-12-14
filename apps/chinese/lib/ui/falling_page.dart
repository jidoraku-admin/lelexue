// CH-09-a：限时选择（下落选择）界面。
//
// 挂载共通框架 FallingChoiceEngine（0039 裁-4）：条目依次从上方落下，
// 点击即「接住」，由引擎判定命中、误接；目标条目落地未接住算漏接。
// 下落时长为学科内配置（fallDuration，数值表属 CH-09-b），框架只出对错与用时。

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

class FallingPage extends StatefulWidget {
  const FallingPage({
    super.key,
    required this.config,
    required this.question,
    this.fallDuration = const Duration(seconds: 6),
    this.random,
    this.onExit,
    this.onComplete,
  });

  final FallingChoiceConfig config;

  /// 题干，例如「选出偏旁为扌的字」。
  final String question;

  /// 单个条目从顶到底的时长。
  final Duration fallDuration;

  /// 测试时注入以固定出现顺序。
  final Random? random;

  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<FallingPage> createState() => _FallingPageState();
}

class _FallingPageState extends State<FallingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: widget.fallDuration,
  )..addStatusListener(_onStatus);

  late FallingChoiceEngine _engine;
  late List<GameItem> _queue;
  int _index = 0;
  String _feedback = '点一点落下来的字';

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    _engine = FallingChoiceEngine()..start(widget.config);
    _queue = [...widget.config.targets, ...widget.config.distractors]
      ..shuffle(widget.random);
    _index = 0;
    _feedback = '点一点落下来的字';
    _ctrl.forward(from: 0);
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted) return;
    final item = _queue[_index];
    final before = _engine.lives;
    _engine.miss(item);
    setState(() {
      if (_engine.lives < before) _feedback = '漏掉了：${item.prompt}';
      _next();
    });
  }

  void _next() {
    if (_engine.finished || _index + 1 >= _queue.length) {
      _index = _queue.length;
      _ctrl.stop();
      return;
    }
    _index++;
    _ctrl.forward(from: 0);
  }

  void _catch() {
    if (_over) return;
    final item = _queue[_index];
    final ok = _engine.catchItem(item);
    setState(() {
      _feedback = ok ? '接住了！' : '再看看题干';
      _next();
    });
    // 接住全部目标字即通关（漏接用完生命不算通关，可重玩）。
    if (_engine.won) widget.onComplete?.call();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _over => _index >= _queue.length || _engine.finished;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('限时选择'),
        leading: widget.onExit == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: '返回',
                onPressed: widget.onExit,
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              widget.question,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '生命 ${_engine.lives}，已接住 ${_engine.caughtCount}/${widget.config.targets.length}',
              key: const ValueKey('falling-status'),
            ),
            Text(_feedback, key: const ValueKey('falling-feedback')),
            const SizedBox(height: 8),
            Expanded(child: _over ? _result() : _field()),
          ],
        ),
      ),
    );
  }

  Widget _field() {
    final item = _queue[_index];
    return LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => Stack(
          children: [
            Positioned(
              top: (box.maxHeight - 72) * _ctrl.value,
              left: (box.maxWidth - 72) / 2,
              child: Material(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: ValueKey('fall-${item.id}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: _catch,
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: Center(
                      child: Text(
                        item.prompt,
                        style: const TextStyle(fontSize: 36),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_engine.won ? '全部接住，太棒了！' : '这一轮结束了，再来一次吧'),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const ValueKey('falling-restart'),
            onPressed: () => setState(_begin),
            child: const Text('再玩一次'),
          ),
        ],
      ),
    );
  }
}
