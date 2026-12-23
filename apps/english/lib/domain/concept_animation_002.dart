/// 概念动画共用验收检查（决定 0043）。
///
/// 原 002 告别动画含教材外 Goodbye，EN-T-358 已移除其内容，只保留 003–005 复用的检查。
library;

import 'story_player.dart';

/// 单段时长范围（0043：约 30–60 秒）。
const Duration conceptMinDuration = Duration(seconds: 30);
const Duration conceptMaxDuration = Duration(seconds: 60);

/// 规格验收；返回问题列表，空表示通过。
List<String> validateConcept(
  StorySegment segment, {
  bool skippable = true,
  bool restReminderDismissible = true,
}) {
  final issues = <String>[];
  final total = segment.total;
  if (total < conceptMinDuration || total > conceptMaxDuration) {
    issues.add('总时长 ${total.inSeconds} 秒，需在 30–60 秒');
  }
  if (!skippable) issues.add('必须可跳过');
  if (!restReminderDismissible) issues.add('休息提示必须可关闭');
  for (final c in segment.cues) {
    if (c.zh.isEmpty) issues.add('${c.shot} 缺中文字幕');
  }
  return issues;
}
