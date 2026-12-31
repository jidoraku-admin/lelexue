// 脚本化试玩（非真人，决定 0069）：从入口开始，第一单元 1★ → 第二单元开放；
// 单元内 2★ 在 1★ 达到前不可点。全面自评 2026-12-13。

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/progress_repository.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

Widget _app(ProgressStorage storage) => MaterialApp(
  home: buildSubjectEntry(
    userId: UserId('playtest'),
    subject: SubjectCode.chemistry,
    onExit: () {},
    storage: storage,
  ),
);

void main() {
  setUp(() => rootBundle.clear());

  testWidgets('新学生：只开放第一单元；1★ 全对后第二单元开放，2★ 依序开放，重进保留', (tester) async {
    final storage = InMemoryProgressStorage();
    // 先学后练（C-IN-12）：本用例测单元开放，先把全部课标为已学。
    final learn = LearnProgress(storage: storage, userId: UserId('playtest'));
    for (final lesson in chemistryLessons) {
      await learn.markLearned(lesson.id);
    }
    await tester.pumpWidget(_app(storage));
    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 1 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);

    // 应用、迁移选择题已换成倒水分类（C-IN-109）：第一单元不再有 2★/3★ 选择题入口。
    await findInEntry(tester, find.textContaining('倒水分类：生活中的变化（迁移关）'));
    // C-IN-316：知识点细分后，部分细点玩法作答不足 5 次，2★ 三选一入口保留，补题/补玩法后再撤。
    await findInEntry(tester, find.textContaining('应用 2★ · 物理变化与化学变化'));
    expect(find.textContaining('应用 2★ · 物理变化与化学变化'), findsOneWidget);
    // 「认识 1★」三选一已被动手玩法覆盖，不再单列入口。
    expect(find.text('认识 1★ · 物理变化与化学变化'), findsNothing);
    await findInEntry(tester, find.byKey(const Key('chem-unit-2-hint')));
    expect(find.byKey(const Key('chem-lesson-u02.l1')), findsNothing);

    // C-IN-109：第一单元 1★「认识」三选一已并入课内动手玩法（分类篮、倒水分类等）。
    // 动手玩法按同一知识点记掌握度；这里按它的口径各记 5 题 5 对，再回到入口。
    final seed = ChemistryScoring(userId: UserId('playtest'));
    for (final kp in ['u01.k001', 'u01.k002']) {
      for (var i = 0; i < 5; i++) {
        seed.recordAnswer(
          knowledgePointId: 'chemistry.g9.v1.$kp',
          level: 1,
          correct: true,
          answeredAt: DateTime.now().toUtc(),
        );
      }
    }
    await ChemistryProgressRepository(
      storage: storage,
      userId: UserId('playtest'),
    ).save(seed);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(storage));

    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 2 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);
    await findInEntry(tester, find.textContaining('倒水分类：生活中的变化（迁移关）'));
    // 第三单元仍锁着的提示在科目页；第二单元已开放，能进到单元页看到它的课。
    await findInEntry(tester, find.byKey(const Key('chem-unit-3-hint')));
    expect(find.byKey(const Key('chem-unit-3-hint')), findsOneWidget);
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u02.l1')));
    expect(find.byKey(const Key('chem-lesson-u02.l1')), findsOneWidget);

    // 重进入口：进度保留。
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(storage));
    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 2 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);
  });

  testWidgets('第 3、4、6、7 单元的现象预测已接入入口', (tester) async {
    final storage = await unlockedStorage(UserId('playtest'));
    await tester.pumpWidget(_app(storage));
    // 预测页按课挂载、按序号命名（不再露出内部编号）。
    for (final lesson in ['u03.l1', 'u04.l2', 'u06.l2', 'u07.l1']) {
      await findInEntry(tester, find.byKey(Key('chem-lesson-$lesson')));
      await findInEntry(tester, find.byKey(Key('chem-lesson-$lesson-play-1')));
    }
  });

  test('hub 中按包路径读取化学资源', () async {
    final asked = <String>[];
    final bundle = ChemistryAssetBundle(_FakeBundle(asked));
    final raw = await bundle.loadString(
      'assets/rj/g9a/data/chemistry_units.json',
    );
    expect(raw, 'ok');
    expect(asked, [
      'assets/rj/g9a/data/chemistry_units.json',
      'packages/lelexue_chemistry/assets/rj/g9a/data/chemistry_units.json',
    ]);
  });
}

class _FakeBundle extends AssetBundle {
  _FakeBundle(this.asked);
  final List<String> asked;

  @override
  Future<ByteData> load(String key) async => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    asked.add(key);
    if (key.startsWith('packages/')) return 'ok';
    throw FlutterError('Unable to load asset: $key');
  }
}
