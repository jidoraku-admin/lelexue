/// 知识点动画讲解 005：自我介绍（WBS 7.10，EN-T-040，泳道英语-206）。
///
/// 依据：docs/product/english-u1-concept-anim-005.md 与
/// docs/data/english-u1-concept-anim-005-voice.json（字幕时间轴）；决定 0043。
/// 纯逻辑：分镜字幕与播放器；验收检查复用 concept_animation_002 的 validateConcept。
/// 可跳过、可重看、不计分、不写入掌握度；玩家名只在本地替换，不上传不写日志。
library;

import 'story_player.dart';

/// 第 4 镜的补充提示，由播放器显示。
const String conceptIntro005Hint = "I'm 后面放自己的名字；问对方叫什么，在上一个动画学过。";

/// 分镜：总长 50 秒；第 1 镜无台词（只有中文提示）；第 6 镜玩家名由播放器替换。
const StorySegment concept005Segment = StorySegment(
  title: '自我介绍',
  cues: [
    SubtitleCue(
      shot: 'c5-1',
      duration: Duration(seconds: 5),
      zh: '想告诉别人自己是谁，怎么说？',
    ),
    SubtitleCue(
      shot: 'c5-2',
      duration: Duration(seconds: 8),
      en: "I'm Xiaoli.",
      zh: '我是小栗。',
    ),
    SubtitleCue(
      shot: 'c5-3',
      duration: Duration(seconds: 8),
      en: "I'm Tuantuan.",
      zh: '我是团团。',
    ),
    SubtitleCue(
      shot: 'c5-4',
      duration: Duration(seconds: 9),
      en: "I'm Ayuan.",
      zh: '我是阿圆。',
    ),
    SubtitleCue(
      shot: 'c5-5',
      duration: Duration(seconds: 9),
      en: "I'm ___.",
      zh: '我是……（换成自己的名字）',
    ),
    SubtitleCue(
      shot: 'c5-6',
      duration: Duration(seconds: 6),
      en: "I'm ___.",
      zh: '我是___。',
    ),
    SubtitleCue(
      shot: 'c5-7',
      duration: Duration(seconds: 5),
      en: "I'm Xiaoli. / I'm Tuantuan. / I'm Ayuan.",
      zh: '我是小栗。/ 我是团团。/ 我是阿圆。',
    ),
  ],
);

/// 创建自我介绍动画播放器；只含本段，可随时跳过，不计分。
StoryPlayer createConcept005Player({String playerName = ''}) =>
    StoryPlayer(const [concept005Segment], playerName: playerName);
