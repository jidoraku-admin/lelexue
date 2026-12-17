// 第四章 Boss 题目读取（PH-406，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch04-boss.json）；备用题以 params.role = reserve 标记。
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import '../ch04_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'question_bank.dart';

String get ch04BossAsset => physicsData('ch04-boss.json');

/// 第四章 Boss 的正式题与备用题。
class Ch04BossQuestions {
  const Ch04BossQuestions({required this.formal, required this.reserve});

  final List<Ch04BossQuestion> formal;
  final Map<Ch04BossPoint, Ch04BossQuestion> reserve;

  factory Ch04BossQuestions.fromBank(QuestionBank bank) {
    final formal = <Ch04BossQuestion>[];
    final reserve = <Ch04BossPoint, Ch04BossQuestion>{};
    for (final it in bank.items) {
      final q = _question(it);
      if (it.params['role'] == 'reserve') {
        if (reserve.containsKey(q.point)) {
          throw LevelFormatException('${it.id} 的备用题知识点重复');
        }
        reserve[q.point] = q;
      } else {
        formal.add(q);
      }
    }
    return Ch04BossQuestions(formal: formal, reserve: reserve);
  }

  static Ch04BossQuestion _question(BankItem it) {
    final point = switch (it.knowledgePoint) {
      'physics.g8.v1.u04.k001' => Ch04BossPoint.s1,
      'physics.g8.v1.u04.k002' => Ch04BossPoint.s2,
      'physics.g8.v1.u04.k003' => Ch04BossPoint.s3,
      'physics.g8.v1.u04.k004' => Ch04BossPoint.s4,
      'physics.g8.v1.u04.k005' => Ch04BossPoint.s5,
      final kp => throw LevelFormatException('${it.id} 的知识点不属于第四章：$kp'),
    };
    final index = it.correctIndex;
    if (index == null) throw LevelFormatException('${it.id} 不是选择题');
    return Ch04BossQuestion(
      it.stem,
      point: point,
      options: it.options,
      correctIndex: index,
      explanation: it.explanation,
    );
  }
}

/// 读取题库后构建界面；读取中显示进度，失败时提示。
class Ch04BossLoader extends StatefulWidget {
  const Ch04BossLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Ch04BossQuestions questions)
      builder;

  @override
  State<Ch04BossLoader> createState() => _Ch04BossLoaderState();
}

class _Ch04BossLoaderState extends State<Ch04BossLoader> {
  Future<Ch04BossQuestions>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= QuestionBankRepository(DefaultAssetBundle.of(context))
        .load(ch04BossAsset)
        .then(Ch04BossQuestions.fromBank);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch04BossQuestions>(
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
