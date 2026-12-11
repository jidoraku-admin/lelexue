/// 知识点动画讲解 001：问候时段（WBS 7.6，EN-T-036，泳道英语-202）。
///
/// 依据：docs/product/english-u1-concept-anim-001.md 与
/// docs/data/english-u1-concept-anim-001-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕、播放器与验收检查；可跳过、可重看、不计分、不写入掌握度。
library;

import 'story_player.dart';

/// 单段时长范围（0043：约 30–60 秒）。
const Duration concept001MinDuration = Duration(seconds: 30);
const Duration concept001MaxDuration = Duration(seconds: 60);

/// 第 5 镜（Good night!）的补充提示，由播放器显示。
const String concept001NightHint = 'Good night 用于睡前道别。';

/// 分镜：总长 50 秒；第 1 镜无台词（只有中文提示）。
const StorySegment concept001Segment = StorySegment(
  title: '问候时段',
  cues: [
    SubtitleCue(shot: 'c1-1', duration: Duration(seconds: 5), zh: '一天有四个时段。'),
    SubtitleCue(
      shot: 'c1-2',
      duration: Duration(seconds: 9),
      en: 'Good morning!',
      zh: '早上好！',
    ),
    SubtitleCue(
      shot: 'c1-3',
      duration: Duration(seconds: 9),
      en: 'Good afternoon!',
      zh: '下午好！',
    ),
    SubtitleCue(
      shot: 'c1-4',
      duration: Duration(seconds: 9),
      en: 'Good evening!',
      zh: '晚上好！',
    ),
    SubtitleCue(
      shot: 'c1-5',
      duration: Duration(seconds: 9),
      en: 'Good night!',
      zh: '晚安！',
    ),
    SubtitleCue(
      shot: 'c1-6',
      duration: Duration(seconds: 9),
      en: 'Good morning, good afternoon, good evening, good night.',
      zh: '早上好，下午好，晚上好，晚安。',
    ),
  ],
);

/// 规格验收；返回问题列表，空表示通过。
List<String> validateConcept001(
  StorySegment segment, {
  bool skippable = true,
  bool restReminderDismissible = true,
}) {
  final issues = <String>[];
  final total = segment.total;
  if (total < concept001MinDuration || total > concept001MaxDuration) {
    issues.add('总时长 ${total.inSeconds} 秒，需在 30–60 秒');
  }
  if (!skippable) issues.add('必须可跳过');
  if (!restReminderDismissible) issues.add('休息提示必须可关闭');
  for (final c in segment.cues) {
    if (c.zh.isEmpty) issues.add('${c.shot} 缺中文字幕');
  }
  return issues;
}

/// 创建问候时段动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept001Player({String playerName = ''}) =>
    StoryPlayer(const [concept001Segment], playerName: playerName);
