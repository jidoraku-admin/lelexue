import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'data/story_loader.dart';
import 'data/unit_loader.dart';
import 'domain/chinese_unit1_adapter.dart';
import 'domain/mastery.dart';
import 'domain/radical_pick_adapter.dart';
import 'domain/sentence_fill_adapter.dart';
import 'domain/word_chain_session.dart';
import 'ui/falling_page.dart';
import 'ui/growth_panel.dart';
import 'ui/match_page.dart';
import 'ui/radical_pick_page.dart';
import 'ui/reading_page.dart';
import 'ui/sentence_fill_page.dart';
import 'ui/story_page.dart';
import 'ui/word_chain_page.dart';

/// 读取经验与星级规则（mastery-rules/chinese.json、chinese-xp.json）。
Future<ChineseMastery> loadChineseMastery() async {
  Future<Map<String, dynamic>> read(String n) async {
    for (final k in [
      'packages/lelexue_chinese/mastery-rules/$n',
      'mastery-rules/$n',
    ]) {
      try {
        return jsonDecode(await rootBundle.loadString(k))
            as Map<String, dynamic>;
      } catch (_) {}
    }
    throw StateError('mastery rule missing: $n');
  }

  return ChineseMastery.fromJson(
      await read('chinese.json'), await read('chinese-xp.json'));
}

/// 当前开放的单元编号（0025：各学科只开发第一单元；其他单元只导入数据）。
const currentChineseUnit = 1;

/// hub 调用的语文入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 当前开放 §6B 第一步「字义与词义」的字音配对与偏旁选字，第二步「句中运用」的选词填空，以及第四步的阅读选择题。
/// [userId] 由入口保存，供学习进度与计分按 UserId 存取（CH-17-b）。
/// [loader] 与 [onAnswer] 仅供测试注入。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  Future<ChineseUnitData> Function()? loader,
  AnswerReporter? onAnswer,
  Future<StoryChapter> Function(int chapter)? storyLoader,
  Future<List<WordChainRound>> Function()? wordChainLoader,
  Future<ChineseMastery> Function()? masteryLoader,
  int totalXp = 0,
  Map<String, int> stars = const {},
}) {
  return ChineseEntry(
    userId: userId,
    onExit: onExit,
    loader: loader ?? () => loadUnitData(currentChineseUnit),
    onAnswer: onAnswer ?? (_) {},
    storyLoader: storyLoader ?? loadStoryChapter,
    wordChainLoader:
        wordChainLoader ?? () => loadWordChainRounds(currentChineseUnit),
    masteryLoader: masteryLoader ?? loadChineseMastery,
    totalXp: totalXp,
    stars: stars,
  );
}

class ChineseEntry extends StatefulWidget {
  const ChineseEntry({
    super.key,
    required this.userId,
    required this.onExit,
    required this.loader,
    required this.onAnswer,
    required this.storyLoader,
    required this.wordChainLoader,
    required this.masteryLoader,
    this.totalXp = 0,
    this.stars = const {},
  });

  final UserId userId;
  final VoidCallback onExit;
  final Future<ChineseUnitData> Function() loader;
  final AnswerReporter onAnswer;
  final Future<StoryChapter> Function(int chapter) storyLoader;
  final Future<List<WordChainRound>> Function() wordChainLoader;
  final Future<ChineseMastery> Function() masteryLoader;
  final int totalXp;
  final Map<String, int> stars;

  @override
  State<ChineseEntry> createState() => _ChineseEntryState();
}

class _ChineseEntryState extends State<ChineseEntry> {
  late final Future<ChineseUnitData> _data = widget.loader();
  late final Future<ChineseMastery> _mastery = widget.masteryLoader();

  Widget _storyButton(BuildContext context, int chapter, String lesson) {
    return ElevatedButton(
      key: ValueKey('story-ch$chapter'),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FutureBuilder<StoryChapter>(
            future: widget.storyLoader(chapter),
            builder: (context, snap) {
              final c = snap.data;
              if (c != null) return StoryPage(chapter: c);
              return Scaffold(
                appBar: AppBar(),
                body: Center(
                  child: snap.hasError
                      ? const Text('剧情加载失败，请稍后再试')
                      : const CircularProgressIndicator(),
                ),
              );
            },
          ),
        ),
      ),
      child: Text('第 $chapter 章 剧情：$lesson'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 由本入口接管返回：先通知 hub，再由 hub 移除本路由。
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) widget.onExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('乐乐学·语文'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: '返回',
            onPressed: widget.onExit,
          ),
        ),
        body: FutureBuilder<ChineseUnitData>(
          future: _data,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(child: Text('题目加载失败，请稍后再试'));
            }
            final data = snap.data;
            if (data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('三年级上册 · 第 ${data.unit} 单元'),
                const SizedBox(height: 12),
                FutureBuilder<ChineseMastery>(
                  future: _mastery,
                  builder: (context, ms) {
                    final m = ms.data;
                    if (m == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GrowthPanel(
                        key: const ValueKey('growth-panel'),
                        mastery: m,
                        totalXp: widget.totalXp,
                        stars: widget.stars,
                      ),
                    );
                  },
                ),
                _storyButton(context, 1, '大青树下的小学'),
                const SizedBox(height: 12),
                _storyButton(context, 2, '花的学校'),
                const SizedBox(height: 12),
                _storyButton(context, 3, '不懂就要问'),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-match'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MatchPage(
                        config: buildMatchConfig(data, widget.onAnswer),
                      ),
                    ),
                  ),
                  child: const Text('第一步 字义与词义：字音配对'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-radical'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RadicalPickPage(
                        config: buildRadicalPickConfig(data, widget.onAnswer),
                      ),
                    ),
                  ),
                  child: const Text('第一步 字义与词义：偏旁选字'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-wordchain'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FutureBuilder<List<WordChainRound>>(
                        future: widget.wordChainLoader(),
                        builder: (context, snap) {
                          final rounds = snap.data;
                          if (rounds != null) {
                            return WordChainPage(
                              rounds: rounds,
                              onAnswer: widget.onAnswer,
                            );
                          }
                          return Scaffold(
                            appBar: AppBar(),
                            body: Center(
                              child: snap.hasError
                                  ? const Text('题目加载失败，请稍后再试')
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  child: const Text('第一步 字义与词义：词语接龙'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-falling'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FallingPage(
                        config: buildFallingConfig(data, widget.onAnswer),
                        question: data.fallingQuestion,
                      ),
                    ),
                  ),
                  child: const Text('限时选择：接住偏旁一致的字'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-reading'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReadingPage(
                        data: data.reading,
                        onAnswer: widget.onAnswer,
                      ),
                    ),
                  ),
                  child: const Text('第四步 分析内容主要意思：阅读选择'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-sentence'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SentenceFillPage(
                        config: buildSentenceFillConfig(data, widget.onAnswer),
                      ),
                    ),
                  ),
                  child: const Text('第二步 句中运用：选词填空'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('step-transfer'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SentenceFillPage(
                        title: '举一反三 · 选词',
                        config: buildTransferConfig(data, widget.onAnswer),
                      ),
                    ),
                  ),
                  child: const Text('第三步 举一反三：选词迁移'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
