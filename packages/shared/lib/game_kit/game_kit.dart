/// 共通玩法框架（game kit）接口草案 v0.1。
///
/// 依据 docs/decisions/0010-shared-game-kit.md。
/// 本文件只定义接口，不含实现。框架不认识学科，不计分，不调用语音与数据加载。
library game_kit;

/// 通用题目条目。学科适配层把自己的内容映射为这个结构。
class GameItem {
  const GameItem({
    required this.id,
    required this.prompt,
    this.hint,
  });

  /// 条目 id。配对玩法中，两段文本共用同一个 id。
  final String id;

  /// 主文本，例如题干或一个配对词。
  final String prompt;

  /// 副文本，例如释义或反馈文本。框架只展示，不解释。
  final String? hint;
}

/// 一次作答的结果。框架只上报对错与用时，不计分。
class GameAnswer {
  const GameAnswer({
    required this.itemId,
    required this.correct,
    required this.durationMs,
  });

  final String itemId;
  final bool correct;
  final int durationMs;
}

/// 作答回调。由学科适配层注入，用于接收结果并决定计分与记录。
typedef AnswerReporter = void Function(GameAnswer answer);

/// 玩法的种类。首批四个；第二批已加入拖拽搭建（S-20）与排序（S-21）。
enum GameMechanicKind {
  match,
  fallingChoice,
  cardPlay,
  guess,
  dragBuild,
  sort,
}

/// 玩法配置的公共部分。每种玩法各有一个子类。
sealed class GameMechanicConfig {
  const GameMechanicConfig({required this.onAnswer});

  final AnswerReporter onAnswer;

  GameMechanicKind get kind;
}

/// 配对：成对的条目共用同一个 id。
class MatchConfig extends GameMechanicConfig {
  const MatchConfig({
    required super.onAnswer,
    required this.pairs,
  });

  /// 每一对包含两个条目，id 相同。
  final List<(GameItem, GameItem)> pairs;

  @override
  GameMechanicKind get kind => GameMechanicKind.match;
}

/// 下落选择：目标条目与干扰条目按规则下落。
class FallingChoiceConfig extends GameMechanicConfig {
  const FallingChoiceConfig({
    required super.onAnswer,
    required this.targets,
    required this.distractors,
    this.lives = 3,
  });

  final List<GameItem> targets;
  final List<GameItem> distractors;

  /// 漏接或误接的容忍次数。具体数值由学科配置。
  final int lives;

  @override
  GameMechanicKind get kind => GameMechanicKind.fallingChoice;
}

/// 卡牌条目。属性的含义由学科定义，框架只做匹配。
class GameCard {
  const GameCard({
    required this.item,
    required this.attribute,
  });

  final GameItem item;

  /// 属性值，例如颜色。框架只判断是否相等。
  final String attribute;
}

/// 出牌：玩家按属性匹配顶牌出牌。
class CardPlayConfig extends GameMechanicConfig {
  const CardPlayConfig({
    required super.onAnswer,
    required this.hand,
    required this.startCard,
  });

  final List<GameCard> hand;
  final GameCard startCard;

  @override
  GameMechanicKind get kind => GameMechanicKind.cardPlay;
}

/// 猜测：通过提问收窄候选集。问题的含义由学科适配层提供。
class GuessConfig extends GameMechanicConfig {
  const GuessConfig({
    required super.onAnswer,
    required this.candidates,
    required this.questions,
  });

  final List<GameItem> candidates;

  /// 学科定义的可问特征。框架只调用，不解释。
  final List<GuessQuestion> questions;

  @override
  GameMechanicKind get kind => GameMechanicKind.guess;
}

/// 一个可问的特征。`matches` 由学科适配层实现。
class GuessQuestion {
  const GuessQuestion({
    required this.id,
    required this.text,
    required this.matches,
  });

  final String id;

  /// 提问文本，由学科提供。
  final String text;

  /// 判断某个候选是否满足该特征。
  final bool Function(GameItem candidate) matches;
}

/// 拖拽搭建的布局：free 为槽位自由摆放，grid 为行列网格。
enum BuildLayout { free, grid }

/// 判定时机：onSubmit 点「检查」才判，onPlace 每次放置即判。
enum CheckMode { onSubmit, onPlace }

/// 搭建槽位。free 布局用 x、y、w、h；grid 布局用 row、col。
class DragSlot {
  const DragSlot({
    required this.id,
    required this.acceptsKind,
    this.x,
    this.y,
    this.w,
    this.h,
    this.row,
    this.col,
    this.label,
  });

  final String id;
  final Set<String> acceptsKind;
  final double? x;
  final double? y;
  final double? w;
  final double? h;
  final int? row;
  final int? col;

  /// 空槽时显示的槽名（可选）。
  final String? label;
}

/// 可拖动的部件。框架不读取 [label] 的含义。
class DragPart {
  const DragPart({
    required this.id,
    required this.kind,
    this.label,
    this.hint,
    this.reusable = false,
  });

  final String id;
  final String kind;
  final String? label;
  final String? hint;

  /// true 时可同时放入多个槽位（方块搭建）。
  final bool reusable;
}

/// 槽位 id → 部件 id；空槽不出现。
typedef Placements = Map<String, String>;

/// 学科自定义判定的返回值。[perSlot] 缺省时只给整体对错。
class JudgeResult {
  const JudgeResult({required this.correct, this.perSlot});

  final bool correct;
  final Map<String, bool>? perSlot;
}

/// 每次判定的详细结果（接口 §10.4）。
class BuildResult {
  const BuildResult({
    required this.attempt,
    required this.perSlot,
    required this.wrongCritical,
    required this.completed,
  });

  final int attempt;
  final Map<String, bool>? perSlot;
  final List<String> wrongCritical;
  final bool completed;
}

typedef BuildResultReporter = void Function(BuildResult r);

/// 拖拽搭建（S-20，接口见 game-kit.md §10）。
class DragBuildConfig extends GameMechanicConfig {
  const DragBuildConfig({
    required super.onAnswer,
    this.onResult,
    required this.id,
    required this.slots,
    required this.parts,
    this.layout = BuildLayout.free,
    this.solution,
    this.judge,
    this.ordered = false,
    this.checkMode = CheckMode.onSubmit,
    this.critical = const [],
    this.lockCorrect = false,
    this.allowHints = true,
    this.shuffleSeed = 0,
  });

  final BuildResultReporter? onResult;
  final String id;
  final List<DragSlot> slots;
  final List<DragPart> parts;
  final BuildLayout layout;

  /// 槽位 id → 部件 id；`ordered` 时 Map 的声明顺序即正确放置顺序。
  final Map<String, String>? solution;
  final JudgeResult Function(Placements placements)? judge;
  final bool ordered;
  final CheckMode checkMode;
  final List<String> critical;
  final bool lockCorrect;

  /// 学科可关闭提示（§10.2 第 6 条）。
  final bool allowHints;
  final int shuffleSeed;

  @override
  GameMechanicKind get kind => GameMechanicKind.dragBuild;
}

/// 排序条目。框架不读取 [label] 的含义。
class SortItem {
  const SortItem({required this.id, required this.label, this.hint});

  final String id;
  final String label;

  /// 连续 3 次未全对后可展示的提示，仍不是答案。
  final String? hint;
}

/// 排序方式：线性，或首尾相接的循环（任意旋转都算对，不接受反向）。
enum SortMode { linear, cyclic }

/// 一次提交的逐项结果。
class SortResult {
  const SortResult({
    required this.attempt,
    required this.inPlace,
    required this.misplacedCritical,
    required this.completed,
  });

  final int attempt;
  final Map<String, bool> inPlace;

  /// 错位的关键条目 id；提示文案由学科适配层负责。
  final List<String> misplacedCritical;
  final bool completed;
}

typedef SortResultReporter = void Function(SortResult result);

/// 排序（docs/architecture/shared/game-kit.md §9）。
class SortConfig extends GameMechanicConfig {
  const SortConfig({
    required super.onAnswer,
    required this.id,
    required this.items,
    required this.expectedOrder,
    required this.shuffleSeed,
    this.mode = SortMode.linear,
    this.groups = const [],
    this.critical = const [],
    this.lockCorrect = false,
    this.allowHints = true,
    this.onResult,
  });

  /// 题目 id，上报 [GameAnswer.itemId] 用。
  final String id;

  /// 3 至 8 项。
  final List<SortItem> items;
  final List<String> expectedOrder;
  final SortMode mode;

  /// 可互换组：组内条目在期望顺序中须连续，组内顺序不计对错（仅 linear）。
  final List<List<String>> groups;
  final List<String> critical;
  final bool lockCorrect;

  /// 学科可关闭连续 3 次未全对后的提示。
  final bool allowHints;
  final int shuffleSeed;
  final SortResultReporter? onResult;

  @override
  GameMechanicKind get kind => GameMechanicKind.sort;
}

/// 玩法入口的抽象契约。框架各玩法实现这个接口。
abstract class GameMechanic {
  /// 开始一局。
  void start(GameMechanicConfig config);

  /// 结束一局并释放资源。
  void dispose();
}
