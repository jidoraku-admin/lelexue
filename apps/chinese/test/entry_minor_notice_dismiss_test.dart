import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/minor_mode.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-60-d：未成年人模式从入口（buildSubjectEntry）可达，读 minor-state 后显示或隐藏提示。
Future<void> pumpEntry(
  WidgetTester tester,
  MinorStateTransport? t, {
  ProgressStorage? storage,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        tocLoader: testTocLoader,
        userId: UserId('s-minor'),
        subject: SubjectCode.chinese,
        onExit: () {},
        loader: () => loadUnitData(1),
        minorStateTransport: t,
        storage: storage ?? InMemoryProgressStorage(),
      ),
    ),
  );
  for (
    var i = 0;
    i < 80 &&
        (i < 20 ||
            find.byKey(const ValueKey('unit-progress')).evaluate().isEmpty);
    i++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CH-162：点知道了后收起，重新进入不再出现，底部留一行说明', (tester) async {
    final st = InMemoryProgressStorage();
    Future<Object?> minor(String _) async => {
      'minor': true,
      'restrictions': ['no_social', 'no_purchase'],
    };
    await pumpEntry(tester, minor, storage: st);
    expect(find.byKey(const ValueKey('minor-notice')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('minor-notice-dismiss')));
    await tester.pump();
    expect(find.byKey(const ValueKey('minor-notice')), findsNothing);
    // 说明行在单元页最底部；单元页顶部有「看故事」卡片时可能还没建出来（列表懒加载）：先滚到。
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('minor-notice-line')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('minor-notice-line')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pumpEntry(tester, minor, storage: st);
    expect(find.byKey(const ValueKey('minor-notice')), findsNothing);
    // 说明行在单元页最底部；单元页顶部有「看故事」卡片时可能还没建出来（列表懒加载）：先滚到。
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('minor-notice-line')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('minor-notice-line')), findsOneWidget);
  });
}
