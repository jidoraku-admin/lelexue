import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss/basket_boss.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';


// 全面自评（0053 第 2 条）脚本化试玩（非真人，0069）：
// 从物理入口开始，第二章起锁定；全对学生击败第一章 Boss 后第二章开放，重进入口保留。
// 记录见 apps/physics/docs/selfassessment-full-2026-12-13.md。

Widget _app(ProgressStorage s) => MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: UserId('playtest-physics'),
        subject: SubjectCode.physics,
        onExit: () {},
        storage: s,
        learnData: Future.value(const {}),
      ),
    );

/// 只认带包前缀的路径：模拟 hub 以包依赖引用物理。
class _HubBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (!key.startsWith('packages/lelexue_physics/')) {
      throw FlutterError('Unable to load asset: $key');
    }
    return ByteData.sublistView(Uint8List.fromList('ok:$key'.codeUnits));
  }
}

void main() {
  testWidgets('全对学生：第一章 Boss 通过 → 第二章开放；重进入口保留', (t) async {
    // 外框改共通 LessonScaffold 后顶栏占高，加高测试屏避免按钮落在屏外。
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final storage = InMemoryProgressStorage();
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('chapter-2')), 200);
    expect(find.text('第二章 声现象（通过上一章 Boss 后开放）'), findsOneWidget);
    expect(find.textContaining('第二章 观测'), findsNothing);

    final boss = find.byKey(const Key('entry-boss-1'));
    await t.scrollUntilVisible(boss, -200);
    await t.ensureVisible(boss); // 左栏整列一次建好，再滚到可点位置
    await t.pumpAndSettle();
    await t.tap(boss);
    await t.pumpAndSettle();
    // PH-IN-110：章 Boss 是归类闯关，按数据里的正确筐逐张答对。
    final bank = parseBasketBoss(
      File('assets/pep/g8a/data/bossbasket-ch01.json').readAsStringSync(),
    );
    final cards = {for (final r in bank.rounds) for (final c in r.cards) c.text: c.basket};
    for (var i = 0; i < bank.total; i++) {
      final text = (t.widget(find.descendant(
        of: find.byKey(const Key('basket-card')),
        matching: find.byType(Text),
      )) as Text).data!;
      await t.tap(find.byKey(Key('basket-${cards[text]}')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('basket-next')));
      await t.tap(find.byKey(const Key('basket-next')));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.textContaining('击败 Boss'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-close')));
    await t.pumpAndSettle();
    debugPrint('[playtest] 第一章 Boss ${bank.total} 张卡全对后返回入口');

    await t.scrollUntilVisible(find.byKey(const Key('chapter-2')), 200);
    expect(find.text('第二章 声现象'), findsOneWidget);
    await t.scrollUntilVisible(find.textContaining('第二章 观测'), 200);
    expect(find.textContaining('第二章 观测'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('chapter-3')), 200);
    expect(find.text('第三章 物态变化（通过上一章 Boss 后开放）'), findsOneWidget);

    // 重进入口
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    expect(find.text('已通过 1 / 6 章 Boss；每章 Boss 通过后开放下一章'), findsOneWidget);
  });

  test('hub 中按包路径读取物理资源', () async {
    final b = PhysicsAssetBundle(_HubBundle());
    expect(await b.loadString('assets/pep/g8a/data/levels.json', cache: false),
        'ok:packages/lelexue_physics/assets/pep/g8a/data/levels.json');
  });
}
