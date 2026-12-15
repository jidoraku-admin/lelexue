import 'package:material_ui/material_ui.dart';

import '../data/concept_animations.dart';

/// 概念动画播放页（CH-60-a，脚本见 CH-29-a～g；视觉健康 0043）。
///
/// - 按分镜时长顺序播放，字幕深灰 #333333 配暖白 #FFF8EE；
/// - 常驻「跳过」（右上，直达 END）、「暂停/继续」、「重看」（回 S0），可点分镜跳转；
/// - 分镜切换只做一次不超过 0.5 秒的淡入，无闪烁；[reduceMotion] 为真时改为静态（0043 第 6 条）；
/// - 休息提示不在此实现，沿用共通防沉迷提醒（0043 第 5 条）。
class ConceptAnimationPage extends StatefulWidget {
  const ConceptAnimationPage({
    super.key,
    required this.animation,
    this.reduceMotion = false,
    this.onTryIt,
  });

  final ConceptAnimation animation;

  /// 未成年人模式默认降低动效强度：切换不做淡入。
  final bool reduceMotion;

  /// END 的「去试试」按钮；为空则只关闭本页。
  final VoidCallback? onTryIt;

  static const Color captionColor = Color(0xFF333333);
  static const Color captionBackground = Color(0xFFFFF8EE);

  @override
  State<ConceptAnimationPage> createState() => _ConceptAnimationPageState();
}

class _ConceptAnimationPageState extends State<ConceptAnimationPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.animation.totalSeconds),
  )..addListener(_onTick);

  int _shot = 0;
  bool _paused = false;

  List<AnimShot> get _shots => widget.animation.shots;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  int _shotAt(double seconds) {
    var t = 0;
    for (var i = 0; i < _shots.length; i++) {
      t += _shots[i].seconds;
      if (seconds < t) return i;
    }
    return _shots.length - 1;
  }

  void _onTick() {
    final i = _shotAt(_c.value * widget.animation.totalSeconds);
    if (i != _shot) setState(() => _shot = i);
  }

  double _startOf(int shot) {
    var t = 0;
    for (var i = 0; i < shot; i++) {
      t += _shots[i].seconds;
    }
    return t / widget.animation.totalSeconds;
  }

  void _jump(int shot) {
    _c.value = _startOf(shot);
    setState(() => _shot = shot);
    if (!_paused) _c.forward();
  }

  void _toggle() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _c.stop();
    } else {
      _c.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _shots[_shot];
    final last = _shot == _shots.length - 1;
    final finished = _c.isCompleted;
    return Scaffold(
      appBar: AppBar(
        title: Text('看动画：${widget.animation.title}'),
        actions: [
          TextButton(
            key: const ValueKey('anim-skip'),
            onPressed: last ? null : () => _jump(_shots.length - 1),
            child: const Text('跳过'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3E4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('anim-scene-${s.name}'),
                  tween: Tween(begin: widget.reduceMotion ? 1 : 0, end: 1),
                  duration: widget.reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  builder: (context, v, child) =>
                      Opacity(opacity: v, child: child),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.name,
                        key: const ValueKey('anim-shot-name'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.scene,
                        key: const ValueKey('anim-scene'),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '叠加：${s.overlay}',
                        key: const ValueKey('anim-overlay'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              key: const ValueKey('anim-caption-box'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: ConceptAnimationPage.captionBackground,
              child: Text(
                s.caption,
                key: const ValueKey('anim-caption'),
                style: const TextStyle(
                  color: ConceptAnimationPage.captionColor,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _shots.length; i++)
                  ChoiceChip(
                    key: ValueKey('anim-jump-${_shots[i].name}'),
                    label: Text(_shots[i].name.split(' ').first),
                    selected: i == _shot,
                    onSelected: (_) => _jump(i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!finished)
                  TextButton(
                    key: const ValueKey('anim-pause'),
                    onPressed: _toggle,
                    child: Text(_paused ? '继续' : '暂停'),
                  ),
                TextButton(
                  key: const ValueKey('anim-replay'),
                  onPressed: () {
                    _paused = false;
                    _jump(0);
                  },
                  child: const Text('重看'),
                ),
                if (last)
                  ElevatedButton(
                    key: const ValueKey('anim-try'),
                    onPressed: () {
                      Navigator.of(context).maybePop();
                      widget.onTryIt?.call();
                    },
                    child: const Text('去试试'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
