import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/change_animation.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/property_animation.dart';
import 'package:lelexue_chemistry/slices/u1_match/instrument_use_animation.dart';
import 'package:lelexue_chemistry/slices/u1_safety/beaker_fix_animation.dart';
import 'package:lelexue_chemistry/slices/u1_safety/guide_beaker_states.dart';
import 'package:lelexue_chemistry/slices/u1_safety/heat_tube_animation.dart';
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

  testWidgets('下落选择 1★ 先显示变化动画，开始后进入关卡', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '认识 1★ · 下落选择 物理变化与化学变化');
    expect(find.byType(ChangeAnimation), findsOneWidget);
    expect(find.byKey(const Key('bin-chemical')), findsNothing);
    await tester.tap(find.byKey(const Key('intro-start')));
    await settleIo(tester);
    expect(find.byKey(const Key('bin-chemical')), findsOneWidget);
  });

  testWidgets('下落选择 2★ 先显示性质动画', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '应用 2★ · 下落选择 物理变化与化学变化');
    expect(find.byType(PropertyAnimation), findsOneWidget);
  });

  testWidgets('仪器配对先显示仪器用途动画，开始后进入配对页', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '认识 1★ · 仪器配对 仪器与用途');
    expect(find.byType(InstrumentUseAnimation), findsOneWidget);
    await tester.tap(find.byKey(const Key('intro-start')));
    await settleIo(tester);
    expect(find.byKey(const Key('instrument-0')), findsOneWidget);
  });

  testWidgets('实验安全讲解页含烧杯固定、试管加热动画与向导烧杯', (tester) async {
    await openEntry(tester);
    await openLabel(tester, '实验 · 安全讲解');
    expect(find.byType(BeakerFixAnimation), findsOneWidget);
    expect(find.byType(HeatTubeAnimation), findsOneWidget);
    expect(find.byType(GuideBeaker), findsOneWidget);
  });
}
