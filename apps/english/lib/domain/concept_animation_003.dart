/// 知识点动画讲解 003：打招呼（WBS 7.8，EN-T-038，泳道英语-204）。
///
/// 依据：docs/product/english-u1-concept-anim-003.md 与
/// docs/data/english-u1-concept-anim-003-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕、播放器与验收检查；可跳过、可重看、不计分、不写入掌握度。
library;

import 'story_player.dart';

/// 单段时长范围（0043：约 30–60 秒）。
const Duration concept003MinDuration = Duration(seconds: 30);
const Duration concept003MaxDuration = Duration(seconds: 60);

/// 第 4 镜（Hi!）的补充提示，由播放器显示。
const String conceptHi003Hint = 'Hi. 更随意，和朋友说很自然。';

/// 分镜：总长 45 秒；第 1 镜无台词（只有中文提示）。
const StorySegment concept003Segment = StorySegment(
  title: '打招呼',
  cues: [
    SubtitleCue(
      shot: 'c3-1',
      duration: Duration(seconds: 5),
      zh: '见到别人，怎么打招呼？',
    ),
    SubtitleCue(
      shot: 'c3-2',
      duration: Duration(seconds: 9),
      en: 'Hello!',
      zh: '你好！',
    ),
    SubtitleCue(
      shot: 'c3-3',
      duration: Duration(seconds: 8),
      en: 'Hello, Xiaoli.',
      zh: '你好，小栗。',
    ),
    SubtitleCue(
      shot: 'c3-4',
      duration: Duration(seconds: 8),
      en: 'Hi!',
      zh: '嗨！',
    ),
    SubtitleCue(
      shot: 'c3-5',
      duration: Duration(seconds: 10),
      en: 'Hello! Hi! Goodbye! Bye!',
      zh: '见面说 Hello. / Hi.，分开说 Goodbye. / Bye.',
    ),
    SubtitleCue(
      shot: 'c3-6',
      duration: Duration(seconds: 5),
      en: 'Hello! Hi!',
      zh: '你好！嗨！',
    ),
  ],
);

/// 规格验收；返回问题列表，空表示通过。
List<String> validateConcept003(
  StorySegment segment, {
  bool skippable = true,
  bool restReminderDismissible = true,
}) {
  final issues = <String>[];
  final total = segment.total;
  if (total < concept003MinDuration || total > concept003MaxDuration) {
    issues.add('总时长 ${total.inSeconds} 秒，需在 30–60 秒');
  }
  if (!skippable) issues.add('必须可跳过');
  if (!restReminderDismissible) issues.add('休息提示必须可关闭');
  for (final c in segment.cues) {
    if (c.zh.isEmpty) issues.add('${c.shot} 缺中文字幕');
  }
  return issues;
}

/// 创建打招呼动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept003Player({String playerName = ''}) =>
    StoryPlayer(const [concept003Segment], playerName: playerName);
