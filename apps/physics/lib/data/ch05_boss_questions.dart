// 第五章 Boss 题目读取（PH-504，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch05-boss.json）；备用题以 params.role = reserve 标记。
import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch05_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch05BossAsset => physicsData('ch05-boss.json');

const ch05BossTextKeys = [
  'title',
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

/// 第五章 Boss 的正式题与备用题。
class Ch05BossQuestions {
  const Ch05BossQuestions({
    required this.formal,
    required this.reserve,
    required this.texts,
  });

  final List<Ch05BossQuestion> formal;
  final Map<Ch05BossPoint, Ch05BossQuestion> reserve;

  /// 页面固定文案（PH-IN-24：来自题库文件 texts，键见 ch05BossTextKeys）。
  final Map<String, String> texts;

  factory Ch05BossQuestions.fromBank(QuestionBank bank, KnowledgePointTable table) {
    final formal = <Ch05BossQuestion>[];
    final reserve = <Ch05BossPoint, Ch05BossQuestion>{};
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
    for (final k in ch05BossTextKeys) {
      if (!(bank.texts[k]?.trim().isNotEmpty ?? false)) {
        throw LevelFormatException('${bank.id} 的 texts 缺少 $k');
      }
    }
    return Ch05BossQuestions(
      formal: formal,
      reserve: reserve,
      texts: bank.texts,
    );
  }

  static Ch05BossQuestion _question(BankItem it, KnowledgePointTable table) {
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch05',
      values: Ch05BossPoint.values,
    );
    final index = it.correctIndex;
    if (index == null) throw LevelFormatException('${it.id} 不是选择题');
    return Ch05BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: index,
      explanation: it.explanation,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch05BossLoader extends StatefulWidget {
  const Ch05BossLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch05BossQuestions questions)
      builder;

  @override
  State<Ch05BossLoader> createState() => _Ch05BossLoaderState();
}

class _Ch05BossLoaderState extends State<Ch05BossLoader> {
  Future<Ch05BossQuestions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    _future ??= Future.wait([
      QuestionBankRepository(bundle).load(ch05BossAsset),
      KnowledgePointRepository(bundle).load(),
    ]).then((r) => Ch05BossQuestions.fromBank(
        r[0] as QuestionBank, r[1] as KnowledgePointTable));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch05BossQuestions>(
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
