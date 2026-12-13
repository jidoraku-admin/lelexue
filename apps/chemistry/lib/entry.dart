import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'config.dart';
import 'content/build_loader.dart';
import 'content/chemistry_guide.dart';
import 'content/experiment_models.dart';
import 'content/sort_loader.dart';
import 'content/unit2_experiment_loader.dart';
import 'content/question.dart';
import 'content/unit1_question_loader.dart';
import 'content/unit_manifest.dart';
import 'content/chemistry_unit1_drop_content.dart';
import 'content/chemistry_unit1_drop_level2_content.dart';
import 'scoring/chemistry_scoring.dart';
import 'scoring/progress_repository.dart';
import 'scoring/review_queue.dart';
import 'slices/e1_collect_method/e1_page.dart';
import 'slices/e2_h2o2_oxygen/e2_page.dart';
import 'slices/e3_oxygen_test/e3_page.dart';
import 'slices/e4_charcoal_iron/e4_page.dart';
import 'slices/experiment/prediction_page.dart';
import 'slices/f01_build/build_page.dart';
import 'slices/f02_sort/sort_page.dart';
import 'slices/progress_page.dart';
import 'slices/quiz_page.dart';
import 'slices/review/review_page.dart';
import 'slices/u1_drop_select/u1_drop_select_page.dart';
import 'slices/u1_match/u1_match_page.dart';
import 'slices/unit_animation/unit_animation.dart';

/// hub 调用的学科入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 独立运行的 main.dart 保留，不受影响。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  // 学科进度存储（0031 第 1 条）。未传入时用内存实现（仅开发与测试，不落盘）。
  ProgressStorage? storage,
  // 掌握事件来源（C1-07-b，D-18d）。由平台出口提供后传入；未传入时学习进度页只显示本地计分。
  MasteryEventSource? masteryEvents,
}) {
  return _ChemistryEntry(
    userId: userId,
    onExit: onExit,
    storage: storage,
    masteryEvents: masteryEvents,
  );
}

/// 拉取当前用户的掌握事件。失败时调用方按空列表处理。
typedef MasteryEventSource = Future<List<MasteryChanged>> Function();

class _ChemistryEntry extends StatefulWidget {
  const _ChemistryEntry({
    required this.userId,
    required this.onExit,
    this.storage,
    this.masteryEvents,
  });

  final MasteryEventSource? masteryEvents;

  final UserId userId;
  final VoidCallback onExit;
  final ProgressStorage? storage;

  @override
  State<_ChemistryEntry> createState() => _ChemistryEntryState();
}

class _ChemistryEntryState extends State<_ChemistryEntry> {
  // 复习间隔由后台配置下发（lib/config.dart）；未配置时 3★ 不启用。
  // 进度按 UserId 键读写（C1-10-b）：每次作答后保存，进入时先读取，读完前不显示练习入口。
  late final ChemistryProgressRepository _repo = ChemistryProgressRepository(
    storage: widget.storage ?? InMemoryProgressStorage(),
    userId: widget.userId,
  );
  late final ChemistryScoring _scoring = ChemistryScoring(
    userId: widget.userId,
    reviewInterval: chemistryReviewInterval,
    onChanged: () => _repo.save(_scoring),
  );
  late final Future<bool> _progressLoaded = _repo.load(_scoring);

  // 单元清单与各单元题目从数据文件加载（0024，C2-00）。
  late final Future<_UnitsData> _units = _loadUnits(rootBundle);
  // 第二单元题目（C2-05 起 2★ 来自数据文件，0024）。
  late final Future<UnitQuestionSet> _unit2 = loadUnitQuestions(rootBundle, 2);

  late final Future<_PlayEntries> _play = _loadPlay(rootBundle);

  Widget _playButton(String label, Widget Function() page) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: ElevatedButton(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => page())),
      child: Text(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·化学'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onExit,
        ),
      ),
      body: FutureBuilder<bool>(
        future: _progressLoaded,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildBody(context);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton(
          onPressed: () async {
            var events = const <MasteryChanged>[];
            try {
              events = await widget.masteryEvents?.call() ?? events;
            } catch (_) {
              // 平台出口不可用时退回本地计分，不影响进度页。
            }
            if (!context.mounted) return;
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    ProgressPage(scoring: _scoring, masteryEvents: events),
              ),
            );
          },
          child: const Text('学习进度'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => E1Page(scoring: _scoring))),
          child: const Text('E1 氧气的收集'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => E2Page(scoring: _scoring))),
          child: const Text('E2 过氧化氢制氧'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => E3Page(scoring: _scoring))),
          child: const Text('E3 氧气的检验'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => E4Page(scoring: _scoring))),
          child: const Text('E4 木炭、铁丝在氧气中燃烧'),
        ),
        const SizedBox(height: 24),
        _Unit1Section(future: _units, scoring: _scoring),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () async {
            final questions = await loadU1DropLevel2(rootBundle);
            if (!context.mounted) return;
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => U1DropSelectPage(
                  scoring: _scoring,
                  questions: questions,
                  title: 'U1 下落选择 应用 物理变化与化学变化',
                ),
              ),
            );
          },
          child: const Text('U1 下落选择 应用 物理变化与化学变化（2★）'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => U1MatchLoader(scoring: _scoring)),
          ),
          child: const Text('U1 仪器配对 仪器与用途'),
        ),
        const SizedBox(height: 24),
        // 实验与玩法页入口（C-IN-1）：现象预测、拖拽搭建、步骤排序，题目来自第 2 单元数据文件。
        FutureBuilder<_PlayEntries>(
          future: _play,
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in data.predictions)
                  _playButton(
                    '现象预测 ${e.id}',
                    () => PredictionPage(experiment: e),
                  ),
                for (final q in data.builds)
                  _playButton(
                    '拖拽搭建 ${q.title}',
                    () => BuildPage(scoring: _scoring, question: q),
                  ),
                for (final q in data.sorts)
                  _playButton(
                    '步骤排序 ${q.title}',
                    () => SortPage(scoring: _scoring, question: q),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // 单元动画入口（C-IN-3）：第 2–7 单元各一段动画，可跳过。
        for (final spec in _unitAnimationSpecs) ...[
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(spec.title)),
                  body: UnitAnimation(
                    spec: spec,
                    onFinished: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ),
            child: Text('动画 ${spec.title}'),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 24),
        // 3★ 间隔复习：只有到期且间隔已配置时才出现（config.dart 未配置时为空）。
        // 题池取自第一单元数据文件（0024），与旧的 Dart 常量题池等价。
        FutureBuilder<_UnitsData>(
          future: _units,
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) return const SizedBox.shrink();
            final pool = data.reviewPool();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final question in dueReviewQuestions(
                  scoring: _scoring,
                  pool: pool,
                  now: DateTime.now().toUtc(),
                ))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => ReviewPage(
                                question: question,
                                scoring: _scoring,
                              ),
                            ),
                          )
                          .then((_) => setState(() {})),
                      child: const Text('复查（3★）'),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        FutureBuilder<UnitQuestionSet>(
          future: _unit2,
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: snap.hasError
                      ? const Text('第二单元题目加载失败，请稍后重试')
                      : const CircularProgressIndicator(),
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in _unit2Level2Entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => QuizPage(
                            title: item.title,
                            questions: data
                                .of(unit2SetL2)
                                .where(
                                  (q) =>
                                      q.knowledgePointId ==
                                      item.knowledgePointId,
                                )
                                .toList(),
                            scoring: _scoring,
                            safetyNotice: item.safetyNotice,
                            guideOpening: unit2OpeningLine,
                            guideCleared: unit2ClearedLine,
                          ),
                        ),
                      ),
                      child: Text(item.title),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// 实验与玩法页的题目集合（C-IN-1）。
class _PlayEntries {
  const _PlayEntries(this.predictions, this.builds, this.sorts);
  final List<PredictionExperiment> predictions;
  final List<BuildQuestion> builds;
  final List<SortQuestion> sorts;
}

Future<_PlayEntries> _loadPlay(AssetBundle bundle) async {
  final exp = await loadUnit2Experiments(bundle);
  return _PlayEntries(
    exp.predictions,
    await loadUnit2Builds(bundle),
    await loadUnit2Sorts(bundle),
  );
}

/// 第一单元可用于 3★ 复习的题库（复习题只从第一单元题库取，0035 第 7 条）。

const List<UnitAnimationSpec> _unitAnimationSpecs = [
  u2OxygenSpec,
  u3MoleculeSpec,
  u4WaterSpec,
  u5MassSpec,
  u6CarbonDioxideSpec,
  u7CombustionSpec,
];

/// 第二单元 2★ 入口（每个知识点一页，安全提示按实验设置）。
class _Unit2Entry {
  const _Unit2Entry({
    required this.title,
    required this.knowledgePointId,
    required this.safetyNotice,
  });

  final String title;
  final String knowledgePointId;
  final String safetyNotice;
}

/// 第二单元 3★ 入口由单元清单（chemistry_units.json）生成，不在此处硬编码（C2-08）。

const List<_Unit2Entry> _unit2Level2Entries = [
  _Unit2Entry(
    title: 'U2 应用 氧气的收集（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    safetyNotice: '收集结束后，先移出导管再熄灭热源，防止水倒吸。',
  ),
  _Unit2Entry(
    title: 'U2 应用 过氧化氢制氧（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    safetyNotice: '注意滴加速度，防止冲出。',
  ),
  _Unit2Entry(
    title: 'U2 应用 氧气的检验（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    safetyNotice: '木条用后熄灭，不用明火。',
  ),
  _Unit2Entry(
    title: 'U2 应用 木炭、铁丝在氧气中燃烧（2★）',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    safetyNotice: '铁丝燃烧时瓶底放少量水或细沙，不直视强光。',
  ),
];

/// 单元清单与各单元已加载题组。
class _UnitsData {
  const _UnitsData(this.manifest, this.questions);

  final List<UnitManifestEntry> manifest;
  final Map<int, UnitQuestionSet> questions;

  /// 3★ 复习题池：清单中标记 review 的题组（0035 第 7 条：复习题只从第一单元题库取，由清单决定）。
  List<Question> reviewPool() => [
    for (final unit in manifest)
      for (final entry in unit.questionSets)
        if (entry.review) ...questions[unit.unit]!.of(entry.set),
  ];
}

Future<_UnitsData> _loadUnits(AssetBundle bundle) async {
  final manifest = await loadUnitManifest(bundle);
  final questions = <int, UnitQuestionSet>{
    for (final unit in manifest)
      unit.unit: await loadUnitQuestions(bundle, unit.unit),
  };
  return _UnitsData(manifest, questions);
}

/// 清单驱动的选择题题组按钮区。题目异步加载：加载中显示等待，失败时显示提示，不影响其他入口。
class _Unit1Section extends StatelessWidget {
  const _Unit1Section({required this.future, required this.scoring});

  final Future<_UnitsData> future;
  final ChemistryScoring scoring;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_UnitsData>(
      future: future,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: snap.hasError
                  ? const Text('第一单元题目加载失败，请稍后重试')
                  : const CircularProgressIndicator(),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final unit in data.manifest)
              for (final entry in unit.questionSets) ...[
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => QuizPage(
                        title: entry.quizTitle,
                        questions: data.questions[unit.unit]!.of(entry.set),
                        scoring: scoring,
                        safetyNotice: entry.safetyNotice,
                      ),
                    ),
                  ),
                  child: Text(entry.label),
                ),
                const SizedBox(height: 12),
              ],
            ElevatedButton(
              onPressed: () async {
                final questions = await loadU1Drop(rootBundle);
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => U1DropSelectPage(
                      scoring: scoring,
                      questions: questions,
                    ),
                  ),
                );
              },
              child: const Text('U1 下落选择 物理变化与化学变化'),
            ),
          ],
        );
      },
    );
  }
}
