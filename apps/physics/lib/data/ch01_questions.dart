// 第一章题目读取：P1–P4 与 Boss 全部来自 assets/data 下的题库文件（PH-110-e，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1；本文件把 [BankItem] 转换成各关界面使用的题目对象。
// Dart 常量题库已删除，题目只在 JSON 中维护。
import '../core/common_texts.dart';
import '../core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch01_boss_logic.dart';
import '../first_slice_questions.dart';
import '../p2_speed_questions.dart';
import '../p3_uniform_questions.dart';
import '../p4_frame_questions.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

/// 第一章题库文件路径。
class Ch01Assets {
  static String get p1 => physicsData('ch01-p1-ruler.json');
  static String get p2 => physicsData('ch01-p2-speed.json');
  static String get p3 => physicsData('ch01-p3-uniform.json');
  static String get p4 => physicsData('ch01-p4-frame.json');
  static String get boss => physicsData('ch01-boss.json');
}

/// 第一章全部题目（已从题库文件转换）。
class Ch01Questions {
  const Ch01Questions({
    required this.p1,
    required this.p2,
    required this.p3,
    required this.p4,
    required this.boss,
    required this.bossReserve,
    this.p1KnowledgePointId = '',
    this.p1Texts = const {},
    this.p2Texts = const {},
    this.bossTexts = const {},
  });

  final List<SliceQuestion> p1;
  final List<SpeedQuestion> p2;
  final List<UniformQuestion> p3;
  final List<FrameQuestion> p4;
  final List<BossQuestion> boss;
  final Map<BossPoint, BossQuestion> bossReserve;

  /// 第一关（P1）题目的知识点 id，来自题库数据。
  final String p1KnowledgePointId;

  /// 第一关文案（灯灯鼓励与反馈），来自题库数据。
  final Map<String, String> p1Texts;

  /// P2 页面文案，来自 ch01-p2-speed.json 的 texts。
  final Map<String, String> p2Texts;

  /// 章 Boss 页面文案，来自 ch01-boss.json 的 texts。
  final Map<String, String> bossTexts;

  /// 从五个题库文件的内容构造（测试与资源读取共用）。
  factory Ch01Questions.fromBanks({
    required QuestionBank p1,
    required QuestionBank p2,
    required QuestionBank p3,
    required QuestionBank p4,
    required QuestionBank boss,
    required KnowledgePointTable table,
  }) {
    final formal = <BossQuestion>[];
    final reserve = <BossPoint, BossQuestion>{};
    for (final it in boss.items) {
      final q = _bossQuestion(it, table);
      if (it.params['role'] == 'reserve') {
        if (reserve.containsKey(q.point)) {
          throw LevelFormatException('${it.id} 的备用题知识点重复');
        }
        reserve[q.point] = q;
      } else {
        formal.add(q);
      }
    }
    return Ch01Questions(
      p1: [for (final it in p1.items) _ruler(it)],
      p2: [for (final it in p2.items) _speed(it)],
      p3: [for (final it in p3.items) _uniform(it)],
      p4: [for (final it in p4.items) _frame(it)],
      boss: formal,
      bossReserve: reserve,
      p1KnowledgePointId: p1.items.isEmpty ? '' : p1.items.first.knowledgePoint,
      p1Texts: p1.texts,
      p2Texts: p2.texts,
      bossTexts: boss.texts,
    );
  }

  static double _num(BankItem it, String key) {
    final v = it.params[key];
    if (v is! num) throw LevelFormatException('${it.id} 缺少数值参数 $key');
    return v.toDouble();
  }

  static SliceQuestion _ruler(BankItem it) => RulerQuestion(
    it.stem,
    startCm: _num(it, 'startCm'),
    endCm: _num(it, 'endCm'),
  );

  static SpeedQuestion _speed(BankItem it) => SpeedQuestion(
    it.stem,
    distanceM: _num(it, 'distanceM'),
    timeS: _num(it, 'timeS'),
  );

  static UniformQuestion _uniform(BankItem it) {
    final data = it.params['cumulativeM'];
    if (data is! List) throw LevelFormatException('${it.id} 缺少 cumulativeM');
    return UniformQuestion(
      it.stem,
      intervalS: _num(it, 'intervalS'),
      cumulativeM: [for (final e in data) (e as num).toDouble()],
      explanation: it.explanation,
    );
  }

  static FrameQuestion _frame(BankItem it) => FrameQuestion(
    it.stem,
    options: it.options,
    correctIndex: _choiceIndex(it),
  );

  static int _choiceIndex(BankItem it) {
    final i = it.correctIndex;
    if (i == null) throw LevelFormatException('${it.id} 不是选择题');
    return i;
  }

  static BossQuestion _bossQuestion(BankItem it, KnowledgePointTable table) {
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch01',
      values: BossPoint.values,
    );
    return BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: _choiceIndex(it),
      explanation: it.explanation,
    );
  }
}

/// 从资源包读取第一章全部题目。
class Ch01QuestionRepository {
  const Ch01QuestionRepository(this.bundle);

  final AssetBundle bundle;

  Future<Ch01Questions> load() async {
    final repo = QuestionBankRepository(bundle);
    final table = await KnowledgePointRepository(bundle).load();
    final banks = await Future.wait([
      repo.load(Ch01Assets.p1),
      repo.load(Ch01Assets.p2),
      repo.load(Ch01Assets.p3),
      repo.load(Ch01Assets.p4),
      repo.load(Ch01Assets.boss),
    ]);
    return Ch01Questions.fromBanks(
      p1: banks[0],
      p2: banks[1],
      p3: banks[2],
      p4: banks[3],
      boss: banks[4],
      table: table,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch01Loader extends StatefulWidget {
  const Ch01Loader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch01Questions questions) builder;

  @override
  State<Ch01Loader> createState() => _Ch01LoaderState();
}

class _Ch01LoaderState extends State<Ch01Loader> {
  Future<Ch01Questions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= Ch01QuestionRepository(DefaultAssetBundle.of(context)).load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch01Questions>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) return widget.builder(context, snapshot.data!);
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 2,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snapshot.hasError
                ? const QuestionLoadFailedText()
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
