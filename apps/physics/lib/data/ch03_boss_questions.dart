// 第三章 Boss 题目读取（PH-306，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch03-boss.json）；备用题以 params.role = reserve 标记。
import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch03_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch03BossAsset => physicsData('ch03-boss.json');

const ch03BossTextKeys = [
  'title',
  'story',
  'hp',
  'progress',
  'hit',
  'miss',
  'result',
  'next',
  'failed',
  'weak',
  'failedHint',
  'startRemedy',
  'remedyDone',
  'retryBoss',
  'remProgress',
  'correct',
  'wrong',
  'retryOne',
  'cleared',
  'back',
];

/// 第三章 Boss 的正式题与备用题。
class Ch03BossQuestions {
  const Ch03BossQuestions({
    required this.formal,
    required this.reserve,
    required this.texts,
  });

  final List<Ch03BossQuestion> formal;
  final Map<Ch03BossPoint, Ch03BossQuestion> reserve;

  /// 页面固定文案（PH-IN-24：来自题库文件 texts，键见 ch03BossTextKeys）。
  final Map<String, String> texts;

  factory Ch03BossQuestions.fromBank(QuestionBank bank, KnowledgePointTable table) {
    final formal = <Ch03BossQuestion>[];
    final reserve = <Ch03BossPoint, Ch03BossQuestion>{};
    for (final it in bank.items) {
      final q = _question(it, table);
      if (it.params['role'] == 'reserve') {
        if (reserve.containsKey(q.point)) {
          throw LevelFormatException('${it.id} 的备用题知识点重复');
        }
        reserve[q.point] = q;
      } else {
        formal.add(q);
      }
    }
    for (final k in ch03BossTextKeys) {
      if (!(bank.texts[k]?.trim().isNotEmpty ?? false)) {
        throw LevelFormatException('${bank.id} 的 texts 缺少 $k');
      }
    }
    return Ch03BossQuestions(
      formal: formal,
      reserve: reserve,
      texts: bank.texts,
    );
  }

  static Ch03BossQuestion _question(BankItem it, KnowledgePointTable table) {
    // 知识点 k001–k004 对应教材第 1–4 节。
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch03',
      values: Ch03BossPoint.values,
    );
    final index = it.correctIndex;
    if (index == null) throw LevelFormatException('${it.id} 不是选择题');
    return Ch03BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: index,
      explanation: it.explanation,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch03BossLoader extends StatefulWidget {
  const Ch03BossLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch03BossQuestions questions)
      builder;

  @override
  State<Ch03BossLoader> createState() => _Ch03BossLoaderState();
}

class _Ch03BossLoaderState extends State<Ch03BossLoader> {
  Future<Ch03BossQuestions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    _future ??= Future.wait([
      QuestionBankRepository(bundle).load(ch03BossAsset),
      KnowledgePointRepository(bundle).load(),
    ]).then((r) => Ch03BossQuestions.fromBank(
        r[0] as QuestionBank, r[1] as KnowledgePointTable));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch03BossQuestions>(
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
