import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'ch01_boss_page.dart';
import 'ch01_observation.dart';
import 'ch01_observation_page.dart';
import 'ch03_temperature_page.dart';
import 'ch03_boiling_observation_page.dart';
import 'ch03_boss_page.dart';
import 'ch03_melting_series_page.dart';
import 'ch03_sublimation_page.dart';
import 'ch03_workshop_kitchen_page.dart';
import 'ch04_mirror_image_series_page.dart';
import 'ch04_reflection_observation.dart';
import 'ch04_reflection_observation_page.dart';
import 'ch05_lens_image_observation.dart';
import 'ch05_lens_image_observation_page.dart';
import 'ch06_density_observation_page.dart';
import 'ch04_refraction_series_page.dart';
import 'ch04_straight_light_series_page.dart';
import 'ch02_boss_page.dart';
import 'ch04_boss_page.dart';
import 'ch05_boss_page.dart';
import 'ch06_boss_page.dart';
import 'ch05_lens_concept_page.dart';
import 'data/ch02_boss_questions.dart';
import 'data/ch03_boss_questions.dart';
import 'data/ch04_boss_questions.dart';
import 'data/ch05_boss_questions.dart';
import 'data/ch06_boss_questions.dart';
import 'ch02_pitch_observation_page.dart';
import 'ch05_workshop_telescope.dart';
import 'ch05_workshop_telescope_page.dart';
import 'ch02_workshop_soundproof_page.dart';
import 'story/echo_story.dart';
import 'story/gem_story.dart';
import 'choice_level_page.dart';
import 'core/slice_progress.dart';
import 'data/ch01_questions.dart';
import 'data/choice_level.dart';
import 'data/level_repository.dart';
import 'main.dart' show FirstSlicePage;
import 'p2_speed_page.dart';
import 'p3_uniform_page.dart';
import 'p4_frame_page.dart';
import 'review/review_loader.dart';

/// hub 调用的学科入口（hub 契约第 2 节）。
///
/// 接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示使用物理自身起步学段。
/// 物理当前只覆盖初中（八年级上册第一章，0025），[stage] 暂不改变内容，仅随入口保存。
/// 独立运行的 main.dart 保留，不受影响。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
}) {
  return _PhysicsEntry(userId: userId, onExit: onExit, stage: stage);
}

class _PhysicsEntry extends StatefulWidget {
  const _PhysicsEntry({
    required this.userId,
    required this.onExit,
    this.stage,
  });

  // 掌握度事件接入前暂不使用；保留以符合契约。
  final UserId userId;
  final VoidCallback onExit;
  final Stage? stage;

  @override
  State<_PhysicsEntry> createState() => _PhysicsEntryState();
}

class _PhysicsEntryState extends State<_PhysicsEntry> {
  SliceProgress _progress = const SliceProgress();

  static const _titles = {
    SliceLevel.p1: 'P1 赛道测速：刻度尺读数',
    SliceLevel.p2: 'P2 测量小车的平均速度',
    SliceLevel.p3: 'P3 判断匀速与变速',
    SliceLevel.p4: 'P4 选择参照物',
  };

  Widget _pageFor(SliceLevel level) {
    switch (level) {
      case SliceLevel.p1:
        return Ch01Loader(builder: (_, q) => FirstSlicePage(questions: q.p1));
      case SliceLevel.p2:
        return Ch01Loader(builder: (_, q) => P2SpeedPage(questions: q.p2));
      case SliceLevel.p3:
        return Ch01Loader(builder: (_, q) => P3UniformPage(questions: q.p3));
      case SliceLevel.p4:
        return Ch01Loader(builder: (_, q) => P4FramePage(questions: q.p4));
    }
  }

  late final LevelRepository _repository = LevelRepository(
    DefaultAssetBundle.of(context),
  );
  late final Future<List<LevelIndexEntry>> _dataLevels = _repository
      .loadIndex();

  Future<void> _openDataLevel(LevelIndexEntry entry) async {
    final ChoiceLevel level;
    try {
      level = await _repository.loadLevel(entry);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('「${entry.entryLabel}」数据读取失败。')));
      return;
    }
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ChoiceLevelPage(
              level: level,
              story: switch (level.id) {
                'ch02-sound-concept' => echoStory[0],
                'ch02-sound-application' => echoStory[2],
                'ch06-balance-reading' => gemStory[0],
                'ch06-mass-density' => gemStory[1],
                'ch06-density-calculation' => gemStory[2],
                _ => null,
              },
            )));
  }

  Future<void> _open(SliceLevel level) async {
    final passed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => _pageFor(level)));
    if (passed == true && mounted) {
      setState(() => _progress = _progress.markPassed(level));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·物理'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onExit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final level in SliceLevel.values) ...[
            ElevatedButton(
              onPressed: _progress.isUnlocked(level)
                  ? () => _open(level)
                  : null,
              child: Text(
                _progress.isPassed(level)
                    ? '${_titles[level]}（已通关）'
                    : _progress.isUnlocked(level)
                    ? _titles[level]!
                    : '${_titles[level]}（先通过上一关）',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_progress.badgeEarned) const Text('已获得「机械运动观测区」徽章（本地预览，尚未上报）。'),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch01Loader(
                  builder: (_, q) =>
                      Ch01BossPage(questions: q.boss, reserve: q.bossReserve),
                ),
              ),
            ),
            child: const Text('第一章 章 Boss：机械运动综合挑战'),
          ),
          // 数据关卡：按 assets/data/levels.json 登记的顺序生成入口（决定 0024）。
          FutureBuilder<List<LevelIndexEntry>>(
            future: _dataLevels,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('关卡数据读取失败，请稍后再试。'),
                );
              }
              final entries = snapshot.data ?? const <LevelIndexEntry>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in entries) ...[
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _openDataLevel(entry),
                      child: Text(entry.entryLabel),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('entry-ch01-observation'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _Ch01ObservationLoader()),
            ),
            child: const Text('第一章 观测：速度变化（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('entry-ch03-temperature'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch03TemperaturePage()),
            ),
            child: const Text('第三章 概念：温度与温度计'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch02PitchObservationPage(),
              ),
            ),
            child: const Text('第二章 观测：声音的音调（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch02WorkshopSoundproofPage(),
              ),
            ),
            child: const Text('第二章 工坊：隔音房间模型'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch03BoilingObservationPage(),
              ),
            ),
            child: const Text('第三章 观测：水的沸腾（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch03MeltingSeriesPage()),
            ),
            child: const Text('第三章 观测：熔化和凝固（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch04StraightLightSeriesPage(),
              ),
            ),
            child: const Text('第四章 观测：光的直线传播（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch04MirrorImageSeriesPage(),
              ),
            ),
            child: const Text('第四章 观测：平面镜成像（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const Ch04RefractionSeriesPage(),
              ),
            ),
            child: const Text('第四章 观测：光的折射（先预测再拖拽光路）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch04BossLoader(
                  builder: (_, q) =>
                      Ch04BossPage(questions: q.formal, reserve: q.reserve),
                ),
              ),
            ),
            child: const Text('第四章 章 Boss：光现象综合挑战'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch02BossLoader(
                  builder: (_, q) =>
                      Ch02BossPage(questions: q.formal, reserve: q.reserve),
                ),
              ),
            ),
            child: const Text('第二章 章 Boss：声现象综合挑战'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch03BossLoader(
                  builder: (_, q) =>
                      Ch03BossPage(questions: q.formal, reserve: q.reserve),
                ),
              ),
            ),
            child: const Text('第三章 章 Boss：物态变化综合挑战'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch03SublimationPage()),
            ),
            child: const Text('第三章 概念关：升华和凝华'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch03WorkshopKitchenPage()),
            ),
            child: const Text('第三章 工坊：厨房中的物态变化'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch05LensConceptPage()),
            ),
            child: const Text('第五章 概念关：透镜的会聚与发散'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch05BossLoader(
                  builder: (_, q) =>
                      Ch05BossPage(questions: q.formal, reserve: q.reserve),
                ),
              ),
            ),
            child: const Text('第五章 章 Boss：透镜综合挑战'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _TelescopeLoader()),
            ),
            child: const Text('第五章 工坊：制作望远镜'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _AssetLoader<ReflectionData>(
                asset: 'assets/data/ch04-observation-reflection.json',
                parse: parseReflectionData,
                pageOf: _buildReflection,
              )),
            ),
            child: const Text('第四章 观测：光的反射（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _AssetLoader<LensData>(
                asset: 'assets/data/ch05-observation-lens-image.json',
                parse: parseLensData,
                pageOf: _buildLens,
              )),
            ),
            child: const Text('第五章 观测：凸透镜成像（先预测再对照）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Ch06DensityObservationPage()),
            ),
            child: const Text('第六章 观测：测量液体和固体的密度'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Ch06BossLoader(
                  builder: (_, q) =>
                      Ch06BossPage(questions: q.formal, reserve: q.reserve),
                ),
              ),
            ),
            child: const Text('第六章 章 Boss：宝石称重综合挑战'),
          ),
          for (final chapter in reviewChapters) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReviewLoader(chapter: chapter),
                ),
              ),
              child: Text('${chapter.title}：间隔复习'),
            ),
          ],
        ],
      ),
    );
  }
}

/// 读取望远镜工坊数据后进入页面；读取中显示进度，失败时提示。
class _TelescopeLoader extends StatelessWidget {
  const _TelescopeLoader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TelescopeData>(
      future: DefaultAssetBundle.of(context)
          .loadString('assets/data/ch05-workshop-telescope.json')
          .then(parseTelescopeData),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch05WorkshopTelescopePage(data: snapshot.data!);
        }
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

Widget _buildReflection(ReflectionData d) =>
    Ch04ReflectionObservationPage(data: d);
Widget _buildLens(LensData d) => Ch05LensImageObservationPage(data: d);

/// 读取观测关 JSON 后进入页面；读取中显示进度，失败时提示。
class _AssetLoader<T> extends StatelessWidget {
  const _AssetLoader({
    required this.asset,
    required this.parse,
    required this.pageOf,
  });

  final String asset;
  final T Function(String) parse;
  final Widget Function(T) pageOf;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: DefaultAssetBundle.of(context).loadString(asset).then(parse),
      builder: (context, snapshot) {
        if (snapshot.hasData) return pageOf(snapshot.data as T);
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

/// 读取第一章观测关数据后进入页面（取第一个场景）；读取中显示进度，失败时提示。
class _Ch01ObservationLoader extends StatelessWidget {
  const _Ch01ObservationLoader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ObservationScenario>>(
      future: DefaultAssetBundle.of(context)
          .loadString('assets/data/ch01_observation.json')
          .then(parseObservationScenarios),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch01ObservationPage(scenario: snapshot.data!.first);
        }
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
