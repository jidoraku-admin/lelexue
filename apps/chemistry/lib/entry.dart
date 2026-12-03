import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'config.dart';
import 'content/chemistry_guide.dart';
import 'content/question.dart';
import 'content/chemistry_unit1_content.dart';
import 'content/chemistry_unit1_level2_content.dart';
import 'content/chemistry_unit1_level3_content.dart';
import 'content/chemistry_unit2_level2_content.dart';
import 'content/chemistry_unit1_drop_content.dart';
import 'content/chemistry_unit1_drop_level2_content.dart';
import 'content/chemistry_unit1_drop_level3_content.dart';
import 'content/chemistry_unit2_level3_content.dart';
import 'scoring/chemistry_scoring.dart';
import 'scoring/review_queue.dart';
import 'slices/e1_collect_method/e1_page.dart';
import 'slices/e2_h2o2_oxygen/e2_page.dart';
import 'slices/e3_oxygen_test/e3_page.dart';
import 'slices/e4_charcoal_iron/e4_page.dart';
import 'slices/progress_page.dart';
import 'slices/quiz_page.dart';
import 'slices/review/review_page.dart';
import 'slices/u1_drop_select/u1_drop_select_page.dart';
import 'slices/u1_match/u1_match_page.dart';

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
              MaterialPageRoute(
                builder: (_) => ProgressPage(scoring: _scoring),
              ),
            ),
            child: const Text('学习进度'),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => U1DropSelectPage(
                  scoring: _scoring,
                  questions: u1DropQuestions,
                ),
              ),
            ),
            child: const Text('U1 下落选择 物理变化与化学变化'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              final questions = await loadU1DropLevel2(rootBundle);
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => U1DropSelectPage(
                    scoring: _scoring,
                    questions: questions,
                    title: 'U1 下落选择 应用 物理变化与化学变化',
                  ),
                ),
              );
            },
            child: const Text('U1 下落选择 应用 物理变化与化学变化（2★）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              final questions = await loadU1DropLevel3(rootBundle);
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => U1DropSelectPage(
                    scoring: _scoring,
                    questions: questions,
                    title: 'U1 下落选择 迁移 物理变化与化学变化',
                  ),
                ),
              );
            },
            child: const Text('U1 下落选择 迁移 物理变化与化学变化（3★）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => U1MatchLoader(scoring: _scoring),
              ),
            ),
            child: const Text('U1 仪器配对 仪器与用途'),
          ),
          const SizedBox(height: 24),
          // 3★ 间隔复习：只有到期且间隔已配置时才出现（config.dart 未配置时为空）。
          for (final question in dueReviewQuestions(
            scoring: _scoring,
            pool: _unit1ReviewPool,
            now: DateTime.now().toUtc(),
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context)
                    .push(
                      MaterialPageRoute(
                        builder: (_) => ReviewPage(question: question, scoring: _scoring),
                      ),
                    )
                    .then((_) => setState(() {})),
                child: const Text('复查（3★）'),
              ),
            ),
          const SizedBox(height: 24),
          for (final item in _unit2Level2Entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QuizPage(
                      title: item.title,
                      questions: u2Level2Questions
                          .where(
                            (q) => q.knowledgePointId == item.knowledgePointId,
                          )
                          .toList(),
                      scoring: _scoring,
                      safetyNotice: item.safetyNotice,
                      guideOpening: unit2OpeningLine,
                      guideCleared: unit2ClearedLine,
                    ),
                  ),
                ),
                child: Text(item.title),
              ),
            ),
          const SizedBox(height: 24),
          for (final item in _unit2Level3Entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QuizPage(
                      title: item.title,
                      questions: u2Level3Questions
                          .where(
                            (q) => q.knowledgePointId == item.knowledgePointId,
                          )
                          .toList(),
                      scoring: _scoring,
                      safetyNotice: item.safetyNotice,
                      guideOpening: unit2OpeningLine,
                      guideCleared: unit2ClearedLine,
                    ),
                  ),
                ),
                child: Text(item.title),
              ),
            ),
        ],
      ),
    );
  }
}

/// 第一单元可用于 3★ 复习的题库（复习题只从第一单元题库取，0035 第 7 条）。
final List<Question> _unit1ReviewPool = [
  ...u1aQuestions,
  ...u1bQuestions,
  ...u1aLevel2Questions,
  ...u1bLevel2Questions,
  ...u1aLevel3Questions,
  ...u1bLevel3Questions,
];

/// 第二单元 2★ 入口（每个知识点一页，安全提示按实验设置）。
class _Unit2Entry {
  const _Unit2Entry({
    required this.title,
    required this.knowledgePointId,
    required this.safetyNotice,
  });

  final String title;
  final String knowledgePointId;
  final String safetyNotice;
}

/// 第二单元 3★ 迁移入口（每个知识点一页，题目为新语境，安全提示与 2★ 一致）。
const List<_Unit2Entry> _unit2Level3Entries = [
  _Unit2Entry(
    title: 'U2 迁移 氧气的收集（3★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    safetyNotice: '收集结束后，先移出导管再熄灭热源，防止水倒吸。',
  ),
  _Unit2Entry(
    title: 'U2 迁移 过氧化氢制氧（3★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    safetyNotice: '注意滴加速度，防止冲出。',
  ),
  _Unit2Entry(
    title: 'U2 迁移 氧气的检验（3★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    safetyNotice: '木条用后熄灭，不用明火。',
  ),
  _Unit2Entry(
    title: 'U2 迁移 木炭、铁丝在氧气中燃烧（3★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    safetyNotice: '铁丝燃烧时瓶底放少量水或细沙，不直视强光。',
  ),
];

const List<_Unit2Entry> _unit2Level2Entries = [
  _Unit2Entry(
    title: 'U2 应用 氧气的收集（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    safetyNotice: '收集结束后，先移出导管再熄灭热源，防止水倒吸。',
  ),
  _Unit2Entry(
    title: 'U2 应用 过氧化氢制氧（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    safetyNotice: '注意滴加速度，防止冲出。',
  ),
  _Unit2Entry(
    title: 'U2 应用 氧气的检验（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    safetyNotice: '木条用后熄灭，不用明火。',
  ),
  _Unit2Entry(
    title: 'U2 应用 木炭、铁丝在氧气中燃烧（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    safetyNotice: '铁丝燃烧时瓶底放少量水或细沙，不直视强光。',
  ),
];
