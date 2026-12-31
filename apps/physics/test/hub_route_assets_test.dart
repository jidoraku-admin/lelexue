import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/common_texts.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// S-45-z 真人测试回归：hub 中物理关卡显示「题目数据读取失败」。
// hub 外层的 DefaultAssetBundle 不认物理的原路径（资源在 packages/lelexue_physics/ 下），
// 物理入口 push 出的页面挂在外层 Navigator 下，须由 physicsRoute 再包一层物理资源包。

/// 模拟 hub：外层资源包不认不带包前缀的物理路径。
class _HubOuterBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/')) {
      throw FlutterError('Unable to load asset: $key');
    }
    return rootBundle.load(key);
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

Widget _hub() => DefaultAssetBundle(
  bundle: _HubOuterBundle(),
  child: MaterialApp(
    home: buildSubjectEntry(
      expandPractice: true,
      userId: UserId('hub-route-test'),
      storage: unlockedPhysicsStorage(UserId('hub-route-test')),
      subject: SubjectCode.physics,
      onExit: () {},
      learnData: Future.value(const {}),
    ),
  ),
);

void main() {
  testWidgets('hub 中进入第一章 P1 关卡能读到题目', (tester) async {
    // 课卡变高（UnitTile，PH-IN-101），用高视口让练习入口都建出来。
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_hub());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('赛道测速：刻度尺读数'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('赛道测速：刻度尺读数'));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionLoadFailedText), findsNothing);
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });

  testWidgets('hub 中进入第一章复习页能读到题目', (tester) async {
    await tester.pumpWidget(_hub());
    await tester.pumpAndSettle();
    final btn = find.text('第一章 复习：间隔复习');
    await tester.scrollUntilVisible(
      btn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(btn);
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('review-card-title')), findsOneWidget);
  });
}
