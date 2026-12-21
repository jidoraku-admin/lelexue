// 第二章 Boss 题目读取（PH-204，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch02-boss.json）；备用题以 params.role = reserve 标记。
import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch02_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch02BossAsset => physicsData('ch02-boss.json');

const ch02BossTextKeys = [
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

/// 第二章 Boss 的正式题与备用题。
class Ch02BossQuestions {
  const Ch02BossQuestions({
    required this.formal,
    required this.reserve,
    required this.texts,
  });

  final List<Ch02BossQuestion> formal;
  final Map<Ch02BossPoint, Ch02BossQuestion> reserve;

  /// 页面固定文案（PH-IN-24：来自题库文件 texts，键见 ch02BossTextKeys）。
  final Map<String, String> texts;

  factory Ch02BossQuestions.fromBank(QuestionBank bank, KnowledgePointTable table) {
    final formal = <Ch02BossQuestion>[];
    final reserve = <Ch02BossPoint, Ch02BossQuestion>{};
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
    for (final k in ch02BossTextKeys) {
      if (!(bank.texts[k]?.trim().isNotEmpty ?? false)) {
        throw LevelFormatException('${bank.id} 的 texts 缺少 $k');
      }
    }
    return Ch02BossQuestions(
      formal: formal,
      reserve: reserve,
      texts: bank.texts,
    );
  }

  static Ch02BossQuestion _question(BankItem it, KnowledgePointTable table) {
    // 知识点 k001–k006 对应教材第 1–4 节：
    // k001、k002 产生与传播；k003 特性；k004、k005 声的利用；k006 噪声。
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch02',
      values: Ch02BossPoint.values,
    );
    final index = it.correctIndex;
    if (index == null) throw LevelFormatException('${it.id} 不是选择题');
    return Ch02BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: index,
      explanation: it.explanation,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch02BossLoader extends StatefulWidget {
  const Ch02BossLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch02BossQuestions questions)
      builder;

  @override
  State<Ch02BossLoader> createState() => _Ch02BossLoaderState();
}

class _Ch02BossLoaderState extends State<Ch02BossLoader> {
  Future<Ch02BossQuestions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    _future ??= Future.wait([
      QuestionBankRepository(bundle).load(ch02BossAsset),
      KnowledgePointRepository(bundle).load(),
    ]).then((r) => Ch02BossQuestions.fromBank(
        r[0] as QuestionBank, r[1] as KnowledgePointTable));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch02BossQuestions>(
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
