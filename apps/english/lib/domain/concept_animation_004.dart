/// 知识点动画讲解 004：询问名字（WBS 7.9，EN-T-039，泳道英语-205）。
///
/// 依据：docs/product/english-u1-concept-anim-004.md 与
/// docs/data/english-u1-concept-anim-004-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕与播放器；验收检查复用 concept_animation_002 的 validateConcept。
/// 可跳过、可重看、不计分、不写入掌握度。
library;

import 'story_player.dart';

/// 第 3 镜的补充提示，由播放器显示。
const String conceptAskName004Hint =
    "问名字用 What's your name?，回答的句子在下一个动画再学。";

/// 分镜：总长 50 秒；第 1 镜无台词（只有中文提示）。
const StorySegment concept004Segment = StorySegment(
  title: '询问名字',
  cues: [
    SubtitleCue(
      shot: 'c4-1',
      duration: Duration(seconds: 5),
      zh: '想知道对方叫什么，怎么问？',
    ),
    SubtitleCue(
      shot: 'c4-2',
      duration: Duration(seconds: 6),
      en: 'Hello! / Hi!',
      zh: '你好！/ 嗨！',
    ),
    SubtitleCue(
      shot: 'c4-3',
      duration: Duration(seconds: 9),
      en: "What's your name?",
      zh: '你叫什么名字？',
    ),
    SubtitleCue(
      shot: 'c4-4',
      duration: Duration(seconds: 8),
      en: "I'm Tuantuan.",
      zh: '我是团团。',
    ),
    SubtitleCue(
      shot: 'c4-5',
      duration: Duration(seconds: 8),
      en: "What's your name?",
      zh: '你叫什么名字？',
    ),
    SubtitleCue(
      shot: 'c4-6',
      duration: Duration(seconds: 9),
      en: "What's your name? / I'm …",
      zh: "问：What's your name?；答：I'm ……",
    ),
    SubtitleCue(
      shot: 'c4-7',
      duration: Duration(seconds: 5),
      en: "What's your name?",
      zh: '你叫什么名字？',
    ),
  ],
);

/// 创建询问名字动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept004Player({String playerName = ''}) =>
    StoryPlayer(const [concept004Segment], playerName: playerName);
