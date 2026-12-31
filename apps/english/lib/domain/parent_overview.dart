/// 家长基础视图：完成情况与验收结果（WBS 18.1，英语-69/90，#909）。
///
/// 应用内展示，不含付费与周报推送（R-3）。不打分、不排名，只呈现事实：
/// 掌握了几个知识点、验收是否通过、哪些知识点需要补救。界面见 parent_overview_page.dart。
library;

import 'knowledge_status.dart';
import 'progress.dart';
import 'unit.dart';
import 'unit_summary.dart';

/// 验收结果。
enum AcceptanceStatus { notAttempted, remediation, passed }

class ParentOverview {
  const ParentOverview({
    required this.unitTitle,
    required this.knowledgeTotal,
    required this.knowledgeMastered,
    required this.starsEarned,
    required this.starsTotal,
    required this.acceptance,
    required this.acceptanceAttempts,
    required this.weakPoints,
  });

  final String unitTitle;
  final int knowledgeTotal;

  /// 已达 2★ 的知识点数。
  final int knowledgeMastered;
  final int starsEarned;
  final int starsTotal;
  final AcceptanceStatus acceptance;
  final int acceptanceAttempts;

  /// 待补救的知识点名称（按知识点顺序）。
  final List<String> weakPoints;

  String get acceptanceLabel => switch (acceptance) {
    AcceptanceStatus.notAttempted => '尚未验收',
    AcceptanceStatus.remediation => '需要补一补后再验收',
    AcceptanceStatus.passed => '验收通过',
  };

  factory ParentOverview.of(Unit unit, Progress progress) {
    final summary = UnitSummary.of(unit, progress);
    final status = knowledgeStatus(
      points: unit.knowledgePoints,
      attempts: progress.attempts,
      mastered: progress.mastered.toSet(),
    );
    final done = status.where((s) => s.state == KpState.mastered2).length;
    final weakIds = progress.acceptanceRemediation.toSet();
    final weak = [
      for (final p in unit.knowledgePoints)
        if (weakIds.contains(p.id)) p.name,
    ];
    final acc = progress.acceptancePassed
        ? AcceptanceStatus.passed
        : progress.acceptanceAttempts.isEmpty
        ? AcceptanceStatus.notAttempted
        : AcceptanceStatus.remediation;
    return ParentOverview(
      unitTitle: unit.title,
      knowledgeTotal: unit.knowledgePoints.length,
      knowledgeMastered: done,
      starsEarned: summary.starsEarned,
      starsTotal: summary.starsTotal,
      acceptance: acc,
      acceptanceAttempts: progress.acceptanceAttempts.length,
      weakPoints: weak,
    );
  }
}
