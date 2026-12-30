// CH-72：外框改共通 v2 LessonScaffold，「去试试」改 LxButton，分镜跳转条改 ChoiceTile。
import 'package:material_ui/material_ui.dart';

import 'package:shared/widgets/widgets.dart'
    show ChoiceState, ChoiceTile, LessonScaffold, LxButton, LxColors;

import '../data/concept_animations.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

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

  static const Color captionColor = LxColors.text;
  static const Color captionBackground = LxColors.explainBg;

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

  /// 取界面叠加里「」中的字，作为画面里字种子上的字。
  static List<String> _charsOf(String overlay) => [
    for (final m in RegExp('「(.+?)」').allMatches(overlay)) m.group(1)!,
  ];

  /// 本镜叠加里没写字时，沿用前面最近一镜里的字，画面上不再出现占位的「字」。
  List<String> _charsFor(int i) {
    for (var k = i; k >= 0; k--) {
      final c = _charsOf(_shots[k].overlay);
      if (c.isNotEmpty) return c;
    }
    return const [];
  }

  int _shotAt(double seconds) {
    var t = 0;
    for (var i = 0; i < _shots.length; i++) {
      t += _shots[i].seconds;
      if (seconds + 1e-6 < t) return i;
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
    return LessonScaffold(
      subject: 'chinese',
      title: '看动画：${widget.animation.title}',
      report: chineseReportButton(
        targetId: 'concept_animation',
        kind: FeedbackTargetKind.video,
      ),
      phase: 0,
      step: _shot + 1,
      total: _shots.length,
      onClose: () => Navigator.of(context).maybePop(),
      // 标题栏右侧只有 48 px 宽：整只按钮放不下，会挤成一个看不见字的白圆；改成紧凑文字按钮。
      trailing: TextButton(
        key: const ValueKey('anim-skip'),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: LxColors.text,
        ),
        onPressed: last ? null : () => _jump(_shots.length - 1),
        child: const Text(
          '跳过',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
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
                  color: LxColors.correctBg,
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
                  child: _AnimScene(
                    key: ValueKey('anim-art-${s.name}'),
                    index: _shot,
                    count: _shots.length,
                    chars: _charsFor(_shot),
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
            // 一行排开：手机宽 360 时原来每格固定 72 px 会折成两行，把画面挤得只剩一条。
            Row(
              children: [
                for (var i = 0; i < _shots.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceTile(
                        key: ValueKey('anim-jump-${_shots[i].name}'),
                        subject: 'chinese',
                        label: i == _shots.length - 1 ? '完' : '${i + 1}',
                        state: i == _shot
                            ? ChoiceState.selected
                            : ChoiceState.normal,
                        onTap: () => _jump(i),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // 暂停、重看并排（原来各占一整行）。
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!finished) ...[
                  SizedBox(
                    width: 96,
                    child: LxButton.secondary(
                      key: const ValueKey('anim-pause'),
                      label: _paused ? '继续' : '暂停',
                      onPressed: _toggle,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                SizedBox(
                  width: 96,
                  child: LxButton.secondary(
                    key: const ValueKey('anim-replay'),
                    label: '重看',
                    onPressed: () {
                      _paused = false;
                      _jump(0);
                    },
                  ),
                ),
                if (last) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    child: LxButton.primary(
                      key: const ValueKey('anim-try'),
                      label: '去试试',
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        widget.onTryIt?.call();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 画面演示：用图形绘出小芽、字种子、拼音牌与小树，不显示镜头编号和制作说明。
class _AnimScene extends StatelessWidget {
  const _AnimScene({
    super.key,
    required this.index,
    required this.count,
    required this.chars,
  });

  final int index;
  final int count;
  final List<String> chars;

  @override
  Widget build(BuildContext context) {
    final seeds = chars.isEmpty ? const ['字'] : chars.take(3).toList();
    final last = index == count - 1;
    // 随镜头推进：先落种子，再亮拼音牌，最后种子挂回枝头。
    final cardsLit = index >= 2;
    return CustomPaint(
      painter: _ScenePainter(index: index, count: count),
      child: SizedBox.expand(
        child: Align(
          alignment: Alignment(0, last ? -0.3 : 0.1),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final ch in seeds)
                // 词语字数多时卡片随字数变宽，字不被截。
                IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        constraints: const BoxConstraints(minWidth: 64),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LxColors.explainBg,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(color: LxColors.sun, width: 2),
                        ),
                        child: Text(
                          ch,
                          style: const TextStyle(
                            fontSize: 32,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 28,
                        decoration: BoxDecoration(
                          color: cardsLit ? LxColors.sun : LxColors.starOff,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: LxColors.outline),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.index, required this.count});
  final int index;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.8, size.width, size.height * 0.2),
      Paint()..color = LxColors.correctBg,
    );
    // 小树
    final tx = size.width * 0.86;
    canvas.drawRect(
      Rect.fromLTWH(tx - 6, size.height * 0.52, 12, size.height * 0.3),
      Paint()..color = LxColors.textSecondary,
    );
    canvas.drawCircle(
      Offset(tx, size.height * 0.46),
      size.shortestSide * 0.14,
      Paint()..color = LxColors.correct,
    );
    // 小芽：圆脸＋两片嫩叶，随镜头在地面上向右挪动。
    final progress = count <= 1 ? 0.0 : index / (count - 1);
    final cx = size.width * (0.14 + 0.1 * progress);
    final cy = size.height * 0.68;
    final r = size.shortestSide * 0.1;
    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = LxColors.sun);
    final leaf = Paint()..color = LxColors.correct;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - r * 0.5, cy - r * 1.2),
        width: r,
        height: r * 0.6,
      ),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + r * 0.5, cy - r * 1.3),
        width: r,
        height: r * 0.6,
      ),
      leaf,
    );
    final eye = Paint()..color = LxColors.text;
    canvas.drawCircle(Offset(cx - r * 0.35, cy - r * 0.1), r * 0.1, eye);
    canvas.drawCircle(Offset(cx + r * 0.35, cy - r * 0.1), r * 0.1, eye);
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.index != index || old.count != count;
}
