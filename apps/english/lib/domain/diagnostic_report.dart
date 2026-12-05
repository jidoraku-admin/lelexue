/// 学习时长与首次诊断页（WBS 18.2，英语-104）：领域逻辑。
///
/// 依据 docs/product/english-user-attraction.md §2.3：
/// - 诊断结果是家长报告的第一页：「孩子目前在哪里、接下来学什么」；
/// - 不打分、不排名，只给「起点」与「建议」，因此本页不含分数与正确率；
/// - 另含学习时长（秒，累计）。
/// 界面接入待做。
library;

import 'diagnostic.dart';

/// 家长报告第一页的数据。
class DiagnosticReportPage {
  const DiagnosticReportPage({
    required this.where,
    required this.next,
    required this.studySeconds,
    required this.answered,
    required this.stoppedEarly,
  });

  /// 「孩子目前在哪里」。
  final String where;

  /// 「接下来学什么」。
  final String next;

  /// 累计学习时长（秒）。
  final int studySeconds;

  /// 诊断中作答的题数（不是分数）。
  final int answered;

  /// 中途停下或超时：页面提示结果仅供参考。
  final bool stoppedEarly;

  /// 学习时长，按整分钟向下取整，展示用。
  int get studyMinutes => studySeconds ~/ 60;
}

/// 由诊断结果生成第一页。
///
/// [bandNames] 把难度档映射为册次名称（如 0 → 三年级上册）；
/// [nextTopic] 为该档起点后的第一个学习目标（如 Unit 1 Greetings）。
/// 档位无映射时用「第 N 档」兜底，避免空文案。
DiagnosticReportPage buildDiagnosticReportPage(
  DiagnosticResult result, {
  required Map<int, String> bandNames,
  required String nextTopic,
  int studySeconds = 0,
}) {
  final name = bandNames[result.startBand] ?? '第 ${result.startBand + 1} 档';
  return DiagnosticReportPage(
    where: '目前从「$name」开始',
    next: '接下来学：$nextTopic',
    studySeconds: studySeconds < 0 ? 0 : studySeconds,
    answered: result.answered,
    stoppedEarly: result.stoppedEarly,
  );
}
