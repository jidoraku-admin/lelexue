// 换册自动测试（协调者 2026-12-30）：用一份自编假册（1 章 2 课）走通
// 选册（editions.json 解析 → 入口传参）、学、练、闯（章 Boss）、复习、进度分册。
// 单元考：物理还没有考试接入代码，见末尾的 skip（依赖 #8716 / S-82-c 与考试接入）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:flutter/services.dart';
import 'package:lelexue_physics/core/editions.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/review/review_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/fake_volume_assets.dart';

Future<void> _openFakeVolume(
  WidgetTester tester,
  ProgressStorage storage,
) async {
  PhysicsCatalog.resetForTest();
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: UserId('zq7'),
        storage: storage,
        subject: SubjectCode.physics,
        onExit: () {},
        edition: fakeEdition,
        volume: fakeVolume,
        unlockAll: true,
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  final saved = PhysicsCatalog.current;
  // 资源缓存与「包路径优先」是全局状态，每个用例前清掉，避免上一个用例的资源串进来。
  setUp(() {
    rootBundle.clear();
    PhysicsAssetBundle.resetOrder();
  });
  tearDown(() => PhysicsCatalog.current = saved);

  test('editions.json 合契约：有年级层，catalog 相对 assets/，默认册已发布', () {
    final ed = PhysicsEditions.parse(fakeEditionsJson());
    expect(ed.catalogAsset(null, null), 'assets/pep/g8a/data/catalog.json');
    expect(
      ed.catalogAsset(fakeEdition, fakeVolume),
      'assets/$fakeEdition/$fakeVolume/data/catalog.json',
    );
  });

  testWidgets('选册：入口按所选册载入目录，章数、课表来自假册', (tester) async {
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    final c = PhysicsCatalog.current;
    expect(c.edition, fakeEdition);
    expect(c.volume, fakeVolume);
    expect(c.unitCount, 1);
    expect(c.unit(1).lessons.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('选册：未知版本册回落默认册，不白屏', (tester) async {
    installFakeVolumeAssets(tester.binding);
    PhysicsCatalog.resetForTest();
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          expandPractice: true,
          userId: UserId('zq7'),
          storage: InMemoryProgressStorage(),
          subject: SubjectCode.physics,
          onExit: () {},
          edition: 'nope',
          volume: 'g0z',
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(PhysicsCatalog.current.volume, 'g8a');
    expect(PhysicsCatalog.current.edition, 'pep');
    expect(tester.takeException(), isNull);
  });

  testWidgets('学：假册第 1 课进学习屏，内容来自假册 learn/ch07.json', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    await tester.tap(find.byKey(const Key('entry-learn-1-1')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byKey(const Key('learn-next')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('练：假册的数据关卡入口可进，题目来自假册', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    await tester.tap(find.byKey(const Key('entry-level-ch07-force-concept')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.textContaining('第 1 / '), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('复习：只有 1 章的册不再抛 RangeError，题库文件取自目录', (tester) async {
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    final chapters = reviewChapters;
    expect(chapters.length, 1);
    expect(
      chapters.single.asset,
      'assets/$fakeEdition/$fakeVolume/data/ch07-review.json',
    );
    expect(chapters.single.unit, 'ch07');
  });

  testWidgets('闯：目录 boss.asset 的通用归类 Boss 不再认死 ch01～ch06', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    final u = PhysicsCatalog.current.unit(1);
    expect(u.bossPage, 'basket_boss');
    expect(u.bossAsset, 'bossbasket-ch07.json');
    final boss = find.byKey(const Key('entry-boss-1'));
    await tester.tap(boss);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    // 归类 Boss 载入假册的数据，而不是「Boss 暂未开放」。
    expect(find.textContaining('力的单位（假）'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('进度分册：旧键只被默认册继承，假册从空开始且写入互不影响', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('zq7');
    // 旧版（无版本册）进度。
    await ChapterProgressRepository(storage, userId: u)
        .save(const ChapterProgress(bosses: {1, 2}));
    final def = ChapterProgressRepository(storage, userId: u, scopeSuffix: 'pep.g8a');
    final fake = ChapterProgressRepository(
      storage,
      userId: u,
      scopeSuffix: '$fakeEdition.$fakeVolume',
      legacy: false,
    );
    expect((await def.load()).bosses, {1, 2}, reason: '默认册继承旧键，不清空');
    expect((await fake.load()).bosses, isEmpty, reason: '假册不继承旧进度');
    await fake.save(const ChapterProgress(bosses: {1}));
    expect((await def.load()).bosses, {1, 2}, reason: '假册写入不影响默认册');
    expect((await fake.load()).bosses, {1});
  });

  testWidgets('进度分册：入口按所选册设置进度作用域', (tester) async {
    installFakeVolumeAssets(tester.binding);
    await _openFakeVolume(tester, InMemoryProgressStorage());
    final c = PhysicsCatalog.current;
    expect(c.legacyProgress, isFalse);
    expect(c.scopeSuffix, '$fakeEdition.$fakeVolume');
  });

  test('单元考：物理尚未接入考试，待 #8716（S-82-c）与考试接入后补测', () {},
      skip: '物理 lib 里没有读取 exam-rules 与考试题的代码；接入后在此加：假册考完、成绩按册记录');
}
