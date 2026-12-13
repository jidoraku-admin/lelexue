import 'package:material_ui/material_ui.dart';

import '../data/analytics_recorder.dart';
import '../domain/choose_question.dart';
import '../domain/first_experience_events.dart';
import '../domain/first_outpost.dart';
import 'first_outpost_page.dart';
import 'opening_page.dart';

/// 首次体验流程（WBS 4.1→4.3）：开场动画（可跳过）→ 首个据点 → 点亮后埋点并回调 [onDone]。
///
/// 开场页返回（跳过后点「返回」或系统返回）即进入首个据点；埋点失败不影响流程。
class FirstExperienceFlow extends StatefulWidget {
  const FirstExperienceFlow({
    super.key,
    required this.questions,
    this.playerName = '',
    this.recorder,
    this.onDone,
    this.clock,
  });

  final List<ChooseQuestion> questions;
  final String playerName;

  /// 默认用全局 [AnalyticsRecorder.instance]。
  final AnalyticsRecorder? recorder;
  final VoidCallback? onDone;
  final DateTime Function()? clock;

  @override
  State<FirstExperienceFlow> createState() => _FirstExperienceFlowState();
}

class _FirstExperienceFlowState extends State<FirstExperienceFlow> {
  bool _outpost = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _playOpening());
  }

  Future<void> _playOpening() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => OpeningPage(playerName: widget.playerName),
      ),
    );
    if (mounted) setState(() => _outpost = true);
  }

  void _lit(FirstOutpostSession s) {
    final e = firstOutpostCompleteEvent(
      s,
      at: (widget.clock ?? DateTime.now)(),
    );
    if (e != null) {
      (widget.recorder ?? AnalyticsRecorder.instance).track(
        e.type,
        unitCode: e.unitCode,
        props: e.props,
      );
    }
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!_outpost) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('首个据点')),
      body: FirstOutpostPage(questions: widget.questions, onLit: _lit),
    );
  }
}
