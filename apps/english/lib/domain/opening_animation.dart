/// 开场动画（WBS 4.1，EN-T-018，泳道英语-14）。
///
/// 依据：english-user-attraction.md §2.2 第 1 条（30 秒，可跳过，小乐自我介绍，
/// 宣布「单词尾巴被偷走了」）；决定 0043（闪烁每秒不超过 3 次，字幕可读，
/// 单段 30–60 秒可跳过）。纯逻辑：分镜数据、播放器与验收检查；AI 素材待 6.3/6.4 接入。
library;

import 'av_safety.dart';
import 'story_player.dart';

/// 开场单段时长范围（0043）。
const Duration openingMinDuration = Duration(seconds: 25);
const Duration openingMaxDuration = Duration(seconds: 60);

/// 每镜字幕英文与中文的最长字符数（保证可读）。
const int maxSubtitleChars = 40;

/// 开场分镜：总长 30 秒。
const StorySegment openingSegment = StorySegment(
  title: '开场',
  cues: [
    SubtitleCue(
      shot: 'open-1',
      duration: Duration(seconds: 5),
      en: "Hi, I'm Xiaole!",
      zh: '嗨，我是小乐！',
    ),
    SubtitleCue(
      shot: 'open-2',
      duration: Duration(seconds: 6),
      en: 'Welcome to Lele Island.',
      zh: '欢迎来到乐乐岛。',
    ),
    SubtitleCue(
      shot: 'open-3',
      duration: Duration(seconds: 7),
      en: 'Oh no! The word tails are gone!',
      zh: '哎呀！单词的尾巴被偷走了！',
    ),
    SubtitleCue(
      shot: 'open-4',
      duration: Duration(seconds: 6),
      en: 'Can you help me, {name}?',
      zh: '{name}，你能帮帮我吗？',
    ),
    SubtitleCue(
      shot: 'open-5',
      duration: Duration(seconds: 6),
      en: "Let's go!",
      zh: '出发吧！',
    ),
  ],
);

/// 开场动画元信息，用于验收（素材到位后填入真实闪烁频率）。
class OpeningSpec {
  const OpeningSpec({
    this.segment = openingSegment,
    this.effects = const [],
    this.skippable = true,
    this.restReminderDismissible = true,
  });
  final StorySegment segment;
  final List<EffectSpec> effects;
  final bool skippable;
  final bool restReminderDismissible;
}

/// 视觉健康与规格验收；返回问题列表，空表示通过。
List<String> validateOpening(OpeningSpec spec) {
  final issues = <String>[];
  final total = spec.segment.total;
  if (total < openingMinDuration || total > openingMaxDuration) {
    issues.add('总时长 ${total.inSeconds} 秒，需在 25–60 秒');
  }
  if (!spec.skippable) issues.add('必须可跳过');
  if (!spec.restReminderDismissible) issues.add('休息提示必须可关闭');
  for (final n in findFlashViolations(spec.effects)) {
    issues.add('动效 $n 闪烁超过每秒 $maxFlashesPerSecond 次');
  }
  for (final c in spec.segment.cues) {
    if (c.en.length > maxSubtitleChars || c.zh.length > maxSubtitleChars) {
      issues.add('${c.shot} 字幕过长');
    }
    if (c.en.isEmpty || c.zh.isEmpty) issues.add('${c.shot} 缺双语字幕');
  }
  return issues;
}

/// 创建开场播放器；只含开场一段，可随时跳过，不计分。
StoryPlayer createOpeningPlayer({String playerName = ''}) =>
    StoryPlayer(const [openingSegment], playerName: playerName);
