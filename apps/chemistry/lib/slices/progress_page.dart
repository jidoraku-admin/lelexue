import 'package:material_ui/material_ui.dart';

import 'package:shared/core/core.dart';

import '../scoring/chemistry_scoring.dart';

/// 进度页（设计稿第 4.6 节：家长可看到学生掌握了哪些知识点）。
///
/// 只读：状态依据掌握事件（答题达到掌握门槛），不依据学习时长。
/// 进度按知识点存入学科进度存储（课星级由知识点进度推出），重启后仍在。
class ProgressPage extends StatelessWidget {
  const ProgressPage({
    super.key,
    required this.scoring,
    this.masteryEvents = const [],
    this.persistent = false,
  });

  final ChemistryScoring scoring;

  /// 进度是否保存在本机（hub 注入持久化存储时为真）。
  final bool persistent;

  /// 数据平台返回的本学生化学掌握事件（C1-07-b，D-18d）。
  /// 事件里出现的（知识点，星级）显示已掌握；只认本学生、化学学科的事件。
  final List<MasteryChanged> masteryEvents;

  @override
  Widget build(BuildContext context) {
    final units = <String, List<ChemistryKnowledgePoint>>{};
    for (final kp in chemistryKnowledgePoints) {
      units.putIfAbsent(kp.unitTitle, () => []).add(kp);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('学习进度')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in units.entries) ...[
            Text(
              entry.key,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final kp in entry.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _KnowledgePointRow(
                  kp: kp,
                  scoring: scoring,
                  events: masteryEvents,
                ),
              ),
            const SizedBox(height: 8),
          ],
          Text(
            persistent
                ? '进度依据掌握事件（答题达到掌握标准），不依据学习时长。进度保存在本机，下次打开仍在。'
                : '进度依据掌握事件（答题达到掌握标准），不依据学习时长。',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          const Text('这是虚拟实验，不替代课堂与实验室操作。', style: TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class _KnowledgePointRow extends StatelessWidget {
  const _KnowledgePointRow({
    required this.kp,
    required this.scoring,
    required this.events,
  });

  final ChemistryKnowledgePoint kp;
  final ChemistryScoring scoring;
  final List<MasteryChanged> events;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kp.title, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final level in const [1, 2, 3])
              Text(
                '${_levelLabel[level]}：${_statusOf(level)}',
                style: const TextStyle(fontSize: 14),
              ),
          ],
        ),
      ],
    );
  }

  String _statusOf(int level) {
    final fromEvent = events.any(
      (e) =>
          e.subject == SubjectCode.chemistry &&
          e.userId == scoring.userId &&
          e.knowledgePointId == kp.id &&
          e.level == level,
    );
    return fromEvent || scoring.isMastered(kp.id, level) ? '已掌握' : '未掌握';
  }
}

const Map<int, String> _levelLabel = {1: '1★ 识别', 2: '2★ 应用', 3: '3★ 迁移'};

class ChemistryKnowledgePoint {
  const ChemistryKnowledgePoint({
    required this.id,
    required this.unitTitle,
    required this.title,
  });

  final String id;
  final String unitTitle;
  final String title;
}

/// 进度页展示的知识点（与设计稿第 4.0 节、第 4 节一致）。
const List<ChemistryKnowledgePoint> chemistryKnowledgePoints = [
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u01.k001',
    unitTitle: '第一单元 走进化学世界',
    title: '物质的变化和性质（物理变化与化学变化）',
  ),
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u01.k002',
    unitTitle: '第一单元 走进化学世界',
    title: '化学实验与科学探究（仪器与基本操作）',
  ),
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u02.k001',
    unitTitle: '第二单元 空气和氧气',
    title: '氧气的收集',
  ),
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u02.k002',
    unitTitle: '第二单元 空气和氧气',
    title: '过氧化氢制氧',
  ),
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u02.k003',
    unitTitle: '第二单元 空气和氧气',
    title: '氧气的检验',
  ),
  ChemistryKnowledgePoint(
    id: 'chemistry.g9.v1.u02.k004',
    unitTitle: '第二单元 空气和氧气',
    title: '木炭、铁丝在氧气中燃烧',
  ),
];
