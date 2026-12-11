/// 知识点动画讲解 006：互相介绍（WBS 7.11，EN-T-041，泳道英语-207）。
///
/// 依据：docs/product/english-u1-concept-anim-006.md 与
/// docs/data/english-u1-concept-anim-006-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕、播放器与验收检查；可跳过、可重看、不计分、不写入掌握度。
library;

import 'story_player.dart';

/// 单段时长范围（0043：约 30–60 秒）。
const Duration concept006MinDuration = Duration(seconds: 30);
const Duration concept006MaxDuration = Duration(seconds: 60);

/// 第 5 镜的补充提示，由播放器显示。
const String conceptOrder006Hint = '先叫对方的名字，再说自己是谁。';

/// 分镜：总长 50 秒；第 1 镜无台词；第 7 镜玩家名由播放器本地替换（不上传）。
const StorySegment concept006Segment = StorySegment(
  title: '互相介绍',
  cues: [
    SubtitleCue(
      shot: 'c6-1',
      duration: Duration(seconds: 5),
      zh: '第一次见面，怎么互相介绍？',
    ),
    SubtitleCue(
      shot: 'c6-2',
      duration: Duration(seconds: 7),
      en: 'Hi, Tuantuan.',
      zh: '嗨，团团。',
    ),
    SubtitleCue(
      shot: 'c6-3',
      duration: Duration(seconds: 7),
      en: "I'm Xiaoli.",
      zh: '我是小栗。',
    ),
    SubtitleCue(
      shot: 'c6-4',
      duration: Duration(seconds: 9),
      en: "Hi, Xiaoli. I'm Tuantuan.",
      zh: '嗨，小栗。我是团团。',
    ),
    SubtitleCue(
      shot: 'c6-5',
      duration: Duration(seconds: 9),
      en: "Hi, ___. I'm ___.",
      zh: '嗨，___。我是___。',
    ),
    SubtitleCue(
      shot: 'c6-6',
      duration: Duration(seconds: 8),
      en: "Hi, Tuantuan. I'm Ayuan.",
      zh: '嗨，团团。我是阿圆。',
    ),
    SubtitleCue(
      shot: 'c6-7',
      duration: Duration(seconds: 5),
      en: "Hi, Xiaoli. I'm ___.",
      zh: '嗨，小栗。我是___。',
    ),
  ],
);

/// 规格验收；返回问题列表，空表示通过。
List<String> validateConcept006(
  StorySegment segment, {
  bool skippable = true,
  bool restReminderDismissible = true,
}) {
  final issues = <String>[];
  final total = segment.total;
  if (total < concept006MinDuration || total > concept006MaxDuration) {
    issues.add('总时长 ${total.inSeconds} 秒，需在 30–60 秒');
  }
  if (!skippable) issues.add('必须可跳过');
  if (!restReminderDismissible) issues.add('休息提示必须可关闭');
  for (final c in segment.cues) {
    if (c.zh.isEmpty) issues.add('${c.shot} 缺中文字幕');
  }
  return issues;
}

/// 创建互相介绍动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept006Player({String playerName = ''}) =>
    StoryPlayer(const [concept006Segment], playerName: playerName);
