import 'package:material_ui/material_ui.dart';

import '../feedback/feedback_sound.dart';
import '../feedback/feedback_tones.dart';
import 'ui_kit.dart';

/// 对错反馈视听（S-73-b）。答对：绿色对勾弹跳＋短音；答错：中性色卡片抖动＋低音，并说明为什么。
/// 静音（或无声音后端）时额外显示「声音已关闭」小标，声音有可见替代；
/// 系统要求减少动画时关闭动效，仍保留图标与文字。
class AnswerFeedback extends StatefulWidget {
  const AnswerFeedback({
    super.key,
    required this.correct,
    this.why,
    this.sound,
    this.correctWord = '答对了',
    this.wrongWord = '再想想',
  });

  final bool correct;

  /// 答错时的原因说明（一句话）；答对时可放补充。
  final String? why;
  final FeedbackSound? sound;

  FeedbackSound? get _sound => sound ?? FeedbackSound.instance;
  final String correctWord;
  final String wrongWord;

  @override
  State<AnswerFeedback> createState() => _AnswerFeedbackState();
}

class _AnswerFeedbackState extends State<AnswerFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  bool _silent = true;

  @override
  void initState() {
    super.initState();
    final s = widget._sound;
    _silent = s == null || !s.settings.audible;
    _c.forward();
    _play();
  }

  Future<void> _play() async {
    final s = widget._sound;
    if (s == null) return;
    final ok = await s.play(
      widget.correct ? FeedbackTone.correct : FeedbackTone.wrong,
    );
    if (!mounted) return;
    setState(() => _silent = !ok);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = widget.correct;
    final color = ok ? Colors.green.shade800 : Colors.orange.shade900;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final word = ok ? widget.correctWord : widget.wrongWord;
    final why = widget.why;
    final label = why == null ? word : '$word。$why';
    return Semantics(
      liveRegion: true,
      label: label,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = reduce ? 1.0 : _c.value;
            return Transform.translate(
              offset: Offset(ok ? 0.0 : _shake(t), 0),
              child: Transform.scale(
                scale: ok ? _bounce(t) : 1.0,
                child: child,
              ),
            );
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: UiTokens.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(UiTokens.cardRadius),
              border: Border.all(color: color, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ok ? Icons.check_circle : Icons.lightbulb_outline,
                      color: color,
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      word,
                      style: TextStyle(
                        fontSize: UiTokens.buttonFont,
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_silent) ...[
                      const SizedBox(width: 12),
                      Icon(Icons.volume_off, size: 18, color: color),
                      Text(
                        ' 声音已关闭',
                        key: const Key('feedback-silent-hint'),
                        style: TextStyle(fontSize: 12, color: color),
                      ),
                    ],
                  ],
                ),
                if (why != null) ...[
                  const SizedBox(height: 6),
                  Text(why, style: TextStyle(fontSize: 16, color: color)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 弹跳：放大到约 1.25 再回落到 1。
  static double _bounce(double t) => 1 + 0.25 * (t < 0.5 ? t * 2 : (1 - t) * 2);

  /// 抖动：衰减的左右摆动，结束回到 0。
  static double _shake(double t) =>
      t >= 1 ? 0 : (1 - t) * 10 * ((t * 24).floor().isEven ? 1 : -1);
}
