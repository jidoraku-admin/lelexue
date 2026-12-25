import 'package:flutter/widgets.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/particle_bench_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'particle_bench_page.dart';

/// 粒子台连续出题：一个入口连着做几道（由易到难，数据顺序即出题顺序），
/// 每道的作答仍各自记入掌握度，最后统一结算。
class ParticleRunPage extends StatefulWidget {
  const ParticleRunPage({super.key, required this.scoring, required this.tasks})
    : assert(tasks.length > 0);

  final ChemistryScoring scoring;
  final List<ParticleTask> tasks;

  @override
  State<ParticleRunPage> createState() => _ParticleRunPageState();
}

class _ParticleRunPageState extends State<ParticleRunPage> {
  int _index = 0;
  int _right = 0;

  void _next(bool firstTryCorrect) {
    setState(() {
      if (firstTryCorrect) _right++;
      _index++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    if (_index >= tasks.length) {
      return LessonScaffold(
        subject: 'chemistry',
        title: tasks.first.title.split('：').first,
        report: ChemReportButton(targetId: tasks.first.title.split('：').first),
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _right,
          total: tasks.length,
          learned: [
            for (final t in tasks)
              SettlementLearnedItem(title: t.title, explanation: t.explain),
          ],
        ),
      );
    }
    return ParticleBenchPage(
      key: ValueKey(tasks[_index].id),
      scoring: widget.scoring,
      task: tasks[_index],
      runLabel: '第 ${_index + 1} / ${tasks.length} 题',
      onTaskDone: _next,
    );
  }
}
