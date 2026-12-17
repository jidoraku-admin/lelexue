// 第六章 Boss 题目读取（PH-605，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch06-boss.json）；备用题以 params.role = reserve 标记。
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import '../ch06_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch06BossAsset => physicsData('ch06-boss.json');

/// 第六章 Boss 的正式题与备用题。
class Ch06BossQuestions {
  const Ch06BossQuestions({required this.formal, required this.reserve});

  final List<Ch06BossQuestion> formal;
  final Map<Ch06BossPoint, Ch06BossQuestion> reserve;

  factory Ch06BossQuestions.fromBank(QuestionBank bank, KnowledgePointTable table) {
    final formal = <Ch06BossQuestion>[];
    final reserve = <Ch06BossPoint, Ch06BossQuestion>{};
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
    return Ch06BossQuestions(formal: formal, reserve: reserve);
  }

  static Ch06BossQuestion _question(BankItem it, KnowledgePointTable table) {
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch06',
      values: Ch06BossPoint.values,
      unitLabel: '第六章',
    );
    final index = it.correctIndex;
    if (index == null) throw LevelFormatException('${it.id} 不是选择题');
    return Ch06BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: index,
      explanation: it.explanation,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch06BossLoader extends StatefulWidget {
  const Ch06BossLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch06BossQuestions questions)
      builder;

  @override
  State<Ch06BossLoader> createState() => _Ch06BossLoaderState();
}

class _Ch06BossLoaderState extends State<Ch06BossLoader> {
  Future<Ch06BossQuestions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    _future ??= Future.wait([
      QuestionBankRepository(bundle).load(ch06BossAsset),
      KnowledgePointRepository(bundle).load(),
    ]).then((r) => Ch06BossQuestions.fromBank(
        r[0] as QuestionBank, r[1] as KnowledgePointTable));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch06BossQuestions>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) return widget.builder(context, snapshot.data!);
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? const Text('题目数据读取失败，请稍后再试。')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
