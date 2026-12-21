// 第四章 Boss 题目读取（PH-406，决定 0024、0034）。
//
// 题库文件为 S-13 契约 v1（assets/data/ch04-boss.json）；备用题以 params.role = reserve 标记。
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../ch04_boss_logic.dart';
import 'choice_level.dart' show LevelFormatException;
import 'knowledge_points.dart';
import 'question_bank.dart';

String get ch04BossAsset => physicsData('ch04-boss.json');
String get ch04BossTextAsset => physicsData('ch04-boss-page.json');

const ch04BossTextKeys = [
  'title', 'hp', 'progress', 'hit', 'miss', 'viewResult', 'next',
  'failedTitle', 'weak', 'weakSep', 'remediateIntro', 'remediate', 'remDone',
  'retryBoss', 'remProgress', 'remRight', 'remWrong', 'retry', 'cleared',
  'back',
];

/// 第四章 Boss 页面固定文案（PH-IN-24：移出 Dart；占位符写成花括号包名字）。
class Ch04BossTexts {
  const Ch04BossTexts(this.texts);

  final Map<String, String> texts;

  factory Ch04BossTexts.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final texts = {
      for (final e in (j['texts'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    };
    for (final k in ch04BossTextKeys) {
      if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
    }
    return Ch04BossTexts(texts);
  }

  static Future<Ch04BossTexts> load(AssetBundle bundle) async =>
      Ch04BossTexts.parse(await bundle.loadString(ch04BossTextAsset));

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

/// 第四章 Boss 的正式题与备用题。
class Ch04BossQuestions {
  const Ch04BossQuestions({
    required this.formal,
    required this.reserve,
    this.texts,
  });

  final List<Ch04BossQuestion> formal;
  final Map<Ch04BossPoint, Ch04BossQuestion> reserve;
  final Ch04BossTexts? texts;

  factory Ch04BossQuestions.fromBank(QuestionBank bank, KnowledgePointTable table) {
    final formal = <Ch04BossQuestion>[];
    final reserve = <Ch04BossPoint, Ch04BossQuestion>{};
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
    return Ch04BossQuestions(formal: formal, reserve: reserve);
  }

  static Ch04BossQuestion _question(BankItem it, KnowledgePointTable table) {
    final point = table.bossPoint(
      itemId: it.id,
      knowledgePointId: it.knowledgePoint,
      unit: 'ch04',
      values: Ch04BossPoint.values,
    );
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
    final bundle = DefaultAssetBundle.of(context);
    _future ??= Future.wait([
      QuestionBankRepository(bundle).load(ch04BossAsset),
      KnowledgePointRepository(bundle).load(),
      Ch04BossTexts.load(bundle),
    ]).then((r) {
      final q = Ch04BossQuestions.fromBank(
          r[0] as QuestionBank, r[1] as KnowledgePointTable);
      return Ch04BossQuestions(
        formal: q.formal,
        reserve: q.reserve,
        texts: r[2] as Ch04BossTexts,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Ch04BossQuestions>(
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
