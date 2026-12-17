// CH-66-b：每课「学习关」数据模型与门槛口径（设计见 docs/product/chinese-learn-first-design.md 第 2、3 节）。
//
// 完成记录写在原单元进度 completedSteps 的 `lesson<N>.learn` 内，不新建存储；
// `chineseLessonSteps` 不含 learn，因此课星级、单元完成判定不变。
import 'lesson_progress.dart';

/// 学习关步骤名（不进入 [chineseLessonSteps]）。
const String chineseLearnStep = 'learn';

/// 一屏学习内容：type 为 intro|char|word|skill|check。
class LearnScreen {
  const LearnScreen({
    required this.type,
    required this.text,
    this.chars = const [],
    this.hint,
    this.options = const [],
    this.answerIndex,
    this.replayScreen,
  });

  final String type;
  final String text;
  final List<String> chars;
  final String? hint;
  final List<String> options;
  final int? answerIndex;

  /// 小检查答错时重放的屏序（0 起）。
  final int? replayScreen;

  bool get isCheck => type == 'check' && options.isNotEmpty;

  factory LearnScreen.fromJson(Map<String, dynamic> j) => LearnScreen(
    type: j['type'] as String,
    text: j['text'] as String,
    chars: ((j['chars'] as List?) ?? const []).cast<String>(),
    hint: j['hint'] as String?,
    options: ((j['options'] as List?) ?? const []).cast<String>(),
    answerIndex: j['answerIndex'] as int?,
    replayScreen: j['replayScreen'] as int?,
  );
}

/// 一课的学习数据。
class LessonLearn {
  const LessonLearn({
    required this.lesson,
    required this.title,
    required this.screens,
    required this.keyPoints,
  });

  final int lesson;
  final String title;
  final List<LearnScreen> screens;
  final List<String> keyPoints;

  factory LessonLearn.fromJson(Map<String, dynamic> j) => LessonLearn(
    lesson: j['lesson'] as int,
    title: (j['title'] as String?) ?? '',
    screens: [
      for (final s in (j['screens'] as List).cast<Map<String, dynamic>>())
        LearnScreen.fromJson(s),
    ],
    keyPoints: ((j['keyPoints'] as List?) ?? const []).cast<String>(),
  );
}

/// 单元的学习数据。
class UnitLearn {
  const UnitLearn({required this.unit, required this.lessons});

  final int unit;
  final List<LessonLearn> lessons;

  factory UnitLearn.fromJson(Map<String, dynamic> j) => UnitLearn(
    unit: j['unit'] as int,
    lessons: [
      for (final l in (j['lessons'] as List).cast<Map<String, dynamic>>())
        LessonLearn.fromJson(l),
    ],
  );

  LessonLearn? forLesson(int lesson) {
    for (final l in lessons) {
      if (l.lesson == lesson) return l;
    }
    return null;
  }
}

/// 某课是否已学：有 `learn` 记录，或老用户该课已有任一掌握步骤完成（视为已学）。
bool lessonLearned(Set<String> done, int lesson) =>
    done.contains(lessonStepKey(lesson, chineseLearnStep)) ||
    chineseLessonSteps.any((s) => lessonStepDone(done, lesson, s));

/// 练习是否需要先学：该课有学习数据、未学过、且未全部解锁。
bool practiceNeedsLearn({
  required bool hasLearnData,
  required Set<String> done,
  required int lesson,
  required bool unlockAll,
}) => hasLearnData && !unlockAll && !lessonLearned(done, lesson);

/// 小检查答错时应重放的屏序（缺省回上一屏）；答对返回 null。
/// 答错只重放、不扣分不卡人，页面在两次答错后也放行。
int? checkReplayTarget(LearnScreen s, int chosen, int currentIndex) {
  if (chosen == s.answerIndex) return null;
  return s.replayScreen ?? (currentIndex > 0 ? currentIndex - 1 : 0);
}

/// CH-66-e：课站点「学、练、闯」三盏灯是否点亮（单元地图展示用）。
/// 学：已学（口径同 [lessonLearned]）；练：至少完成一个掌握步骤；闯：六个掌握步骤全部完成。
class LessonLights {
  const LessonLights({
    required this.learn,
    required this.practice,
    required this.challenge,
  });

  final bool learn;
  final bool practice;
  final bool challenge;

  int get lit => (learn ? 1 : 0) + (practice ? 1 : 0) + (challenge ? 1 : 0);
}

LessonLights lessonLightsOf(Set<String> done, int lesson) => LessonLights(
  learn: lessonLearned(done, lesson),
  practice: chineseLessonSteps.any((s) => lessonStepDone(done, lesson, s)),
  challenge: chineseLessonSteps.every((s) => lessonStepDone(done, lesson, s)),
);
