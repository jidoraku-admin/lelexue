import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'config.dart';
import 'content/chemistry_unit1_content.dart';
import 'content/chemistry_unit1_level2_content.dart';
import 'content/chemistry_unit1_level3_content.dart';
import 'scoring/chemistry_scoring.dart';
import 'slices/e1_collect_method/e1_page.dart';
import 'slices/e2_h2o2_oxygen/e2_page.dart';
import 'slices/e3_oxygen_test/e3_page.dart';
import 'slices/e4_charcoal_iron/e4_page.dart';
import 'slices/quiz_page.dart';

/// hub 调用的学科入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 独立运行的 main.dart 保留，不受影响。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
}) {
  return _ChemistryEntry(userId: userId, onExit: onExit);
}

class _ChemistryEntry extends StatefulWidget {
  const _ChemistryEntry({required this.userId, required this.onExit});

  final UserId userId;
  final VoidCallback onExit;

  @override
  State<_ChemistryEntry> createState() => _ChemistryEntryState();
}

class _ChemistryEntryState extends State<_ChemistryEntry> {
  // 复习间隔由后台配置下发（lib/config.dart）；未配置时 3★ 不启用。
  late final ChemistryScoring _scoring = ChemistryScoring(
    userId: widget.userId,
    reviewInterval: chemistryReviewInterval,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·化学'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onExit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => E1Page(scoring: _scoring)),
            ),
            child: const Text('E1 氧气的收集'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => E2Page(scoring: _scoring)),
            ),
            child: const Text('E2 过氧化氢制氧'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => E3Page(scoring: _scoring)),
            ),
            child: const Text('E3 氧气的检验'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => E4Page(scoring: _scoring)),
            ),
            child: const Text('E4 木炭、铁丝在氧气中燃烧'),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 物理变化与化学变化',
                  questions: u1aQuestions,
                  scoring: _scoring,
                ),
              ),
            ),
            child: const Text('U1 物理变化与化学变化'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 仪器与基本操作',
                  questions: u1bQuestions,
                  scoring: _scoring,
                ),
              ),
            ),
            child: const Text('U1 仪器与基本操作'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 应用 物理变化与化学变化',
                  questions: u1aLevel2Questions,
                  scoring: _scoring,
                ),
              ),
            ),
            child: const Text('U1 应用 物理变化与化学变化（2★）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 应用 仪器与基本操作',
                  questions: u1bLevel2Questions,
                  scoring: _scoring,
                ),
              ),
            ),
            child: const Text('U1 应用 仪器与基本操作（2★）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 迁移 物理变化与化学变化',
                  questions: u1aLevel3Questions,
                  scoring: _scoring,
                ),
              ),
            ),
            child: const Text('U1 迁移 物理变化与化学变化（3★）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizPage(
                  title: 'U1 迁移 仪器与基本操作',
                  questions: u1bLevel3Questions,
                  scoring: _scoring,
                  safetyNotice: '加热试管时，液体不超过试管容积的三分之一，并注意加热安全。',
                ),
              ),
            ),
            child: const Text('U1 迁移 仪器与基本操作（3★）'),
          ),
        ],
      ),
    );
  }
}
