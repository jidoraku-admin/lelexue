/// 知识点动画讲解 002：告别（WBS 7.7，EN-T-037，泳道英语-203）。
///
/// 依据：docs/product/english-u1-concept-anim-002.md 与
/// docs/data/english-u1-concept-anim-002-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕、播放器与验收检查；可跳过、可重看、不计分、不写入掌握度。
library;

import 'story_player.dart';

/// 单段时长范围（0043：约 30–60 秒）。
const Duration conceptMinDuration = Duration(seconds: 30);
const Duration conceptMaxDuration = Duration(seconds: 60);

/// 第 4 镜（Bye!）的补充提示，由播放器显示。
const String conceptBye002Hint = 'Bye. 更随意，和朋友说很自然。';

/// 分镜：总长 45 秒；第 1 镜无台词（只有中文提示）。
const StorySegment concept002Segment = StorySegment(
  title: '告别',
  cues: [
    SubtitleCue(
      shot: 'c2-1',
      duration: Duration(seconds: 5),
      zh: '要分开的时候，怎么说？',
    ),
    SubtitleCue(
      shot: 'c2-2',
      duration: Duration(seconds: 9),
      en: 'Goodbye!',
      zh: '再见！',
    ),
    SubtitleCue(
      shot: 'c2-3',
      duration: Duration(seconds: 8),
      en: 'Goodbye, Tuantuan.',
      zh: '再见，团团。',
    ),
    SubtitleCue(
      shot: 'c2-4',
      duration: Duration(seconds: 8),
      en: 'Bye!',
      zh: '拜拜！',
    ),
    SubtitleCue(
      shot: 'c2-5',
      duration: Duration(seconds: 10),
      en: 'Hello! Hi! Goodbye! Bye!',
      zh: '见面说 Hello. / Hi.，分开说 Goodbye. / Bye.',
    ),
    SubtitleCue(
      shot: 'c2-6',
      duration: Duration(seconds: 5),
      en: 'Goodbye! Bye!',
      zh: '再见！拜拜！',
    ),
  ],
);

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

/// 创建告别动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept002Player({String playerName = ''}) =>
    StoryPlayer(const [concept002Segment], playerName: playerName);
