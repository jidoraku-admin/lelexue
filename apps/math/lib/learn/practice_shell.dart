// 练习页外壳（MA-46-b，MA-RV-79 定稿第 3 节）：练习中随时可点「回到学习」重看本课，
// 回来后练习进度不丢（学习页压在练习页之上，返回即继续）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../feedback/math_feedback.dart';
import 'learn_data.dart';
import 'learn_page.dart';

class PracticeShell extends StatefulWidget {
  const PracticeShell({
    super.key,
    required this.title,
    required this.body,
    required this.learn,
    required this.onLearned,
    this.gameId,
    this.unitNo,
    this.lessonNo,
    this.phase = 1,
  });

  final String title;
  final Widget body;

  /// 本课学习数据；读不到（null）时不显示「回到学习」。
  final Future<LearnLesson?> learn;
  final VoidCallback onLearned;

  /// 玩法 id 与位置（纠错评价入口用，MA-100）。
  final String? gameId;
  final int? unitNo;
  final int? lessonNo;

  /// 顶部学练闯进度：1＝练，2＝闯（从「闯」进入的关用 2）。
  final int phase;

  @override
  State<PracticeShell> createState() => _PracticeShellState();
}

class _PracticeShellState extends State<PracticeShell> {
  LearnLesson? _lesson;

  @override
  void initState() {
    super.initState();
    widget.learn.then(
      (l) {
        if (mounted && l != null) setState(() => _lesson = l);
      },
      onError: (_) {
        // 学习数据读不到只隐藏入口，练习不受影响。
      },
    );
  }

  void _back() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LearnPage(
          title: '学一学',
          lesson: _lesson!,
          onLearned: widget.onLearned,
          phase: widget.phase,
          onBackToQuestion: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'math',
      // MA-185 ⑥：窄屏（≤360 宽）顶栏放不下「（1★）」，只留关名，免得被截成「…」。
      title: MediaQuery.sizeOf(context).width <= 380
          ? widget.title.replaceAll(RegExp(r'（[^）]*）'), '')
          : widget.title,
      phase: widget.phase,
      onClose: () => Navigator.of(context).maybePop(),
      report: MathFeedback.forGame(
        gameId: widget.gameId ?? widget.title,
        unit: widget.unitNo,
        lesson: widget.lessonNo,
      ),
      trailing: _lesson == null
          ? null
          : LxIconButton(
              key: const Key('practice-back-to-learn'),
              icon: Icons.menu_book_rounded,
              tooltip: '回到学习',
              onPressed: _back,
            ),
      body: widget.body,
    );
  }
}
