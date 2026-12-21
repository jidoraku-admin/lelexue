// 第六章 Boss 题目读取（PH-605，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch06-boss.json）；备用题以 params.role = reserve 标记。
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch06_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch06BossAsset => physicsData('ch06-boss.json');
String get ch06BossTextAsset => physicsData('ch06-boss-page.json');

const ch06BossTextKeys = [
  'title', 'story', 'hp', 'progress', 'hit', 'miss', 'viewResult', 'next',
  'failedTitle', 'weak', 'weakSep', 'remediateIntro', 'remediate', 'remDone',
  'retryBoss', 'remProgress', 'remRight', 'remWrong', 'retry', 'cleared',
  'back',
];

/// 第六章 Boss 页面固定文案（PH-IN-24：移出 Dart；占位符写成花括号包名字）。
class Ch06BossTexts {
  const Ch06BossTexts(this.texts);

  final Map<String, String> texts;

  factory Ch06BossTexts.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final texts = {
      for (final e in (j['texts'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    };
    for (final k in ch06BossTextKeys) {
      if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
    }
    return Ch06BossTexts(texts);
  }

  static Future<Ch06BossTexts> load(AssetBundle bundle) async =>
      Ch06BossTexts.parse(await bundle.loadString(ch06BossTextAsset));

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

/// 第六章 Boss 的正式题与备用题。
class Ch06BossQuestions {
  const Ch06BossQuestions({
    required this.formal,
    required this.reserve,
    this.texts,
  });

  final List<Ch06BossQuestion> formal;
  final Map<Ch06BossPoint, Ch06BossQuestion> reserve;
  final Ch06BossTexts? texts;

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
      Ch06BossTexts.load(bundle),
    ]).then((r) {
      final q = Ch06BossQuestions.fromBank(
          r[0] as QuestionBank, r[1] as KnowledgePointTable);
      return Ch06BossQuestions(
        formal: q.formal,
        reserve: q.reserve,
        texts: r[2] as Ch06BossTexts,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch06BossQuestions>(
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
