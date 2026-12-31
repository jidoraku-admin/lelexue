// CH-66-b：每课「学习关」数据模型与门槛口径（设计见 docs/product/chinese-learn-first-design.md 第 2、3 节）。
//
// 完成记录写在原单元进度 completedSteps 的 `lesson<N>.learn` 内，不新建存储；
// `chineseLessonSteps` 不含 learn，因此课星级、单元完成判定不变。
import 'lesson_progress.dart';
import 'option_shuffle.dart';

/// 学习关步骤名（不进入 [chineseLessonSteps]）。
const String chineseLearnStep = 'learn';

/// CH-201：领要点卡步骤名（答对本课课后题才记；不进入 [chineseLessonSteps]，不影响星级与单元进度）。
const String chineseCardStep = 'card';

/// CH-160：一屏的配图或小演示。kind 为 art（本课配图）| cards（生字卡，可点可听）| tap（点词语看提示并朗读）。
class LearnVisual {
  const LearnVisual({
    required this.kind,
    this.prompt = '',
    this.items = const [],
  });

  final String kind;
  final String prompt;
  final List<LearnVisualItem> items;

  factory LearnVisual.fromJson(Map<String, dynamic> j) => LearnVisual(
    kind: j['kind'] as String,
    prompt: (j['prompt'] as String?) ?? '',
    items: [
      for (final i
          in ((j['items'] as List?) ?? const []).cast<Map<String, dynamic>>())
        LearnVisualItem(
          label: i['label'] as String,
          note: (i['note'] as String?) ?? '',
          say: (i['say'] as String?) ?? '',
        ),
    ],
  );
}

class LearnVisualItem {
  const LearnVisualItem({required this.label, this.note = '', this.say = ''});
  final String label;
  final String note;
  final String say;
}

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
    this.visual,
    this.speak = const [],
    this.film,
  });

  final String type;
  final String text;
  final List<String> chars;
  final String? hint;
  final List<String> options;
  final int? answerIndex;

  /// 小检查答错时重放的屏序（0 起）。
  final int? replayScreen;

  /// CH-160：配图或演示；为空表示纯文字屏（数据测试要求第一单元为 0）。
  final LearnVisual? visual;

  /// CH-160：喇叭要读的字（逐字播放私有库读音）；为空则喇叭置灰。
  final List<String> speak;

  /// 本屏配的讲解片段（本课成片里的一段，如古诗三首每首一屏）；为空表示本屏没有片段。
  final LearnFilmRef? film;

  bool get isCheck => type == 'check' && options.isNotEmpty;

  factory LearnScreen.fromJson(Map<String, dynamic> j) {
    final text = j['text'] as String;
    var options = ((j['options'] as List?) ?? const []).cast<String>();
    var answerIndex = j['answerIndex'] as int?;
    // CH-121：小检查选项按题干固定洗牌并重映射答案下标。
    if (options.length > 1 && answerIndex != null) {
      final sh = shuffleOptions(text, options, answerIndex);
      options = sh.options;
      answerIndex = sh.answerIndex;
    }
    return LearnScreen(
      type: j['type'] as String,
      text: text,
      chars: ((j['chars'] as List?) ?? const []).cast<String>(),
      hint: j['hint'] as String?,
      options: options,
      answerIndex: answerIndex,
      replayScreen: j['replayScreen'] as int?,
      visual: j['visual'] is Map
          ? LearnVisual.fromJson((j['visual'] as Map).cast<String, dynamic>())
          : null,
      speak: ((j['speak'] as List?) ?? const []).cast<String>(),
      film: j['film'] is Map
          ? LearnFilmRef.fromJson((j['film'] as Map).cast<String, dynamic>())
          : null,
    );
  }
}

/// 学页一屏引用的本课成片片段：标题与起止秒（秒数取自成片字幕）。
class LearnFilmRef {
  const LearnFilmRef({
    required this.title,
    required this.startSec,
    required this.endSec,
  });

  final String title;
  final double startSec;
  final double endSec;

  factory LearnFilmRef.fromJson(Map<String, dynamic> j) => LearnFilmRef(
    title: j['title'] as String,
    startSec: (j['startSec'] as num).toDouble(),
    endSec: (j['endSec'] as num).toDouble(),
  );
}

/// CH-75：生字卡 → 汉字工坊「单字」衔接题（可选字段 workshopQuestion；缺省不显示按钮）。
/// 题干给出偏旁，候选字含本字；reason 为字理一句（原创，数据驱动）。
class WorkshopBridge {
  const WorkshopBridge({
    required this.radical,
    required this.options,
    this.reason = '',
    this.image,
  });

  final String radical;
  final List<String> options;
  final String reason;

  /// 字理小图资源路径（缺失时只显示拼好的字加字理）。
  final String? image;

  factory WorkshopBridge.fromJson(Map<String, dynamic> j) => WorkshopBridge(
    radical: j['radical'] as String,
    options: ((j['options'] as List?) ?? const []).cast<String>(),
    reason: (j['reason'] as String?) ?? '',
    image: j['image'] as String?,
  );
}

/// CH-73：一字一页生字卡数据。strokes 为笔顺折线（每笔一组 [x,y] 点，1024 方格坐标，
/// 开源许可数据，如 Make Me a Hanzi 的 medians）；缺省时页面回退静态大字。
class CharCard {
  const CharCard({
    required this.char,
    required this.pinyin,
    required this.radical,
    required this.radicalName,
    required this.strokeCount,
    required this.structure,
    required this.meaning,
    this.words = const [],
    this.strokes = const [],
    this.workshop,
  });

  final String char;
  final String pinyin;
  final String radical;
  final String radicalName;
  final int strokeCount;
  final String structure;
  final String meaning;
  final List<String> words;
  final List<List<List<double>>> strokes;

  /// CH-75：有工坊数据时卡上出现「用部件拼一拼」。
  final WorkshopBridge? workshop;

  bool get hasStrokes => strokes.isNotEmpty;

  factory CharCard.fromJson(String char, Map<String, dynamic> j) => CharCard(
    char: char,
    pinyin: j['pinyin'] as String,
    radical: j['radical'] as String,
    radicalName: (j['radicalName'] as String?) ?? '',
    strokeCount: j['strokeCount'] as int,
    structure: j['structure'] as String,
    meaning: j['meaning'] as String,
    words: ((j['words'] as List?) ?? const []).cast<String>(),
    workshop: j['workshopQuestion'] is Map
        ? WorkshopBridge.fromJson(
            (j['workshopQuestion'] as Map).cast<String, dynamic>(),
          )
        : null,
    strokes: [
      for (final st in (j['strokes'] as List?) ?? const [])
        [
          for (final pt in st as List)
            [for (final v in pt as List) (v as num).toDouble()],
        ],
    ],
  );
}

/// 一课的学习数据。
class LessonLearn {
  const LessonLearn({
    required this.lesson,
    required this.title,
    required this.screens,
    required this.keyPoints,
    this.goal,
    this.charCards = const {},
    this.writeChars = const [],
  });

  final int lesson;
  final String title;
  final List<LearnScreen> screens;
  final List<String> keyPoints;

  /// CH-76：本课学习目标「学完你能……」（原创短句，数据驱动；缺省不显示）。
  final String? goal;

  /// 本课生字卡（字 → 卡）；没有数据的课为空，学习关回退为原来的字列表。
  final Map<String, CharCard> charCards;

  /// 本课会写字（CH-75 听写字源；只含有生字卡的字，缺省为空即不出听写入口）。
  final List<String> writeChars;

  /// 某一屏的生字卡：该屏每个字都有卡才返回，否则返回空（回退旧样式）。
  List<CharCard> cardsFor(LearnScreen s) {
    if (s.type != 'char' || s.chars.isEmpty) return const [];
    final out = [for (final c in s.chars) charCards[c]];
    return out.contains(null) ? const [] : out.cast<CharCard>();
  }

  factory LessonLearn.fromJson(Map<String, dynamic> j) => LessonLearn(
    lesson: j['lesson'] as int,
    title: (j['title'] as String?) ?? '',
    screens: [
      for (final s in (j['screens'] as List).cast<Map<String, dynamic>>())
        LearnScreen.fromJson(s),
    ],
    keyPoints: ((j['keyPoints'] as List?) ?? const []).cast<String>(),
    goal: _cleanGoal(j['goal']),
    writeChars: ((j['writeChars'] as List?) ?? const []).cast<String>(),
    charCards: {
      for (final e in ((j['charCards'] as Map?) ?? const {}).entries)
        e.key as String: CharCard.fromJson(
          e.key as String,
          (e.value as Map).cast<String, dynamic>(),
        ),
    },
  );
}

String? _cleanGoal(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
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
