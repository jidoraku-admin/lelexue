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

  testWidgets('服务端判定未成年人：显示提示', (tester) async {
    await pumpEntry(
      tester,
      (_) async => {
        'minor': true,
        'restrictions': ['no_social', 'no_purchase'],
      },
    );
    expect(find.byKey(const ValueKey('minor-notice')), findsOneWidget);
    expect(find.textContaining('已开启未成年人模式'), findsOneWidget);
  });

  testWidgets('成年人：不显示提示', (tester) async {
    await pumpEntry(tester, (_) async => {'minor': false});
    expect(find.byKey(const ValueKey('minor-notice')), findsNothing);
  });
}
