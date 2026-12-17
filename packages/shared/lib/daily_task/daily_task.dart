/// 今日小任务数据类型（S-50-b）。依据 docs/architecture/shared/daily-task.md 第 3 节。
///
/// 纯 Dart，不含 Flutter。学科负责出题与一组长度；hub 只做展示、选科与跳转。
library daily_task;

import '../core/core.dart';

/// 学科给出的一组今日任务。
class DailyTaskOffer {
  const DailyTaskOffer({
    required this.subject,
    required this.title,
    required this.knowledgePointCount,
    required this.estimatedMinutes,
    required this.taskKey,
  });

  final SubjectCode subject;

  /// 任务名，如「今天学 4 个单词」。
  final String title;

  /// 小学 3–5，初中 1–2（由 [isValidFor] 校验）。
  final int knowledgePointCount;

  /// 约 5，范围 3–6。
  final int estimatedMinutes;

  /// 学科自定的稳定标识，≤32 字符。
  final String taskKey;

  static const int maxTaskKeyLength = 32;
  static const int minMinutes = 3;
  static const int maxMinutes = 6;

  /// hub 侧范围校验（设计第 9 节）。[stage] 为 null 时放宽到 1–5（学科用起步学段）。
  bool isValidFor(Stage? stage) {
    if (title.trim().isEmpty) return false;
    if (taskKey.isEmpty || taskKey.length > maxTaskKeyLength) return false;
    if (estimatedMinutes < minMinutes || estimatedMinutes > maxMinutes) {
      return false;
    }
    final (lo, hi) = switch (stage) {
      Stage.primary => (3, 5),
      Stage.junior || Stage.senior => (1, 2),
      null => (1, 5),
    };
    return knowledgePointCount >= lo && knowledgePointCount <= hi;
  }
}

/// 一组做完后学科回报的结果。
class DailyTaskResult {
  DailyTaskResult({
    required this.subject,
    required this.taskKey,
    required List<String> learnedNames,
  }) : learnedNames = List.unmodifiable(
          learnedNames.where((n) => n.trim().isNotEmpty).take(maxLearnedNames),
        );

  final SubjectCode subject;
  final String taskKey;

  /// 本组学会的知识点名，最多 3 个。
  final List<String> learnedNames;

  static const int maxLearnedNames = 3;
}
