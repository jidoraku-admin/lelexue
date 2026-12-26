import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/slices/basket/basket_page.dart';
import 'package:lelexue_chemistry/slices/u1_match/instrument_use_animation.dart';
import 'package:lelexue_chemistry/slices/u1_safety/u1_safety_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-2：第一单元动画从应用入口可达（接入测试）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProgressStorage storage;
  setUp(() async {
    storage = await unlockedStorage(UserId('test-user'));
  });

  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> openEntry(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-user'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await settleIo(tester);
  }

  Future<void> openLabel(WidgetTester tester, String label) async {
    await findInEntry(tester, find.text(label));
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await settleIo(tester);
  }

  testWidgets('仪器归位先显示仪器用途动画，开始后进入动手归位页', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '认识 1★ · 仪器归位 按用途放好');
    expect(find.byType(InstrumentUseAnimation), findsOneWidget);
    await tester.tap(find.byKey(const Key('intro-start')));
    await settleIo(tester);
    expect(find.byType(BasketPage), findsOneWidget);
  });

  testWidgets('实验安全讲解页逐张讲解：先显示第一张，带示意画与进度点', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '实验 · 安全讲解');
    expect(find.byType(U1SafetyPage), findsOneWidget);
    expect(find.byKey(const Key('safety-slide-0')), findsOneWidget);
    expect(find.byKey(const Key('safety-art-teacher')), findsOneWidget);
    expect(find.byKey(const Key('safety-dots')), findsOneWidget);
    expect(find.byKey(const Key('safety-next')), findsOneWidget);
  });
}
