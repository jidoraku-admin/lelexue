import 'package:shared/widgets/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C2-08：第 2 单元只靠数据即可运行（0025 第 2 条）：清单 + 题目数据 → 入口可见、可进入答题。
Future<void> _waitLoaded(WidgetTester tester) async {
  for (var i = 0; i < 50; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(LxSkeleton).evaluate().isEmpty) break;
  }
  await tester.pumpAndSettle();
}

final Map<String, ProgressStorage> _storage = {};

void main() {
  setUp(() async {
    _storage['u2-import'] = await unlockedStorage(UserId('u2-import'));
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('清单含第 1、2 单元，第 2 单元题组题数充足且 3★ 不进复习池', () async {
    final manifest = await loadUnitManifest(rootBundle);
    expect(manifest.map((u) => u.unit), containsAll([1, 2]));
    final u2 = manifest.firstWhere((u) => u.unit == 2);
    final data = await loadUnitQuestions(rootBundle, 2);
    for (final e in u2.questionSets) {
      expect(data.of(e.set).length, greaterThanOrEqualTo(4), reason: e.set);
      expect(e.review, isFalse, reason: '第二单元不进第一单元复习池（0035 第 7 条）');
    }
  });

  testWidgets('入口显示第 2 单元 2★/3★ 全部入口，点击可进入答题', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u2-import'),
          storage: _storage['u2-import'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await _waitLoaded(tester);
    for (final name in ['氧气的收集', '过氧化氢制氧', '氧气的检验', '木炭、铁丝在氧气中燃烧']) {
      await findInEntry(tester, find.text('应用 2★ · $name'));
      expect(find.text('应用 2★ · $name'), findsOneWidget, reason: name);
      await findInEntry(tester, find.text('迁移 3★ · $name'));
      expect(find.text('迁移 3★ · $name'), findsOneWidget, reason: name);
    }
    await findInEntry(tester, find.text('迁移 3★ · 氧气的收集'));
    await tester.tap(find.text('迁移 3★ · 氧气的收集'));
    await tester.pumpAndSettle();
    expect(find.text('U2 迁移 氧气的收集 · 练'), findsOneWidget);
    expect(find.byKey(const Key('guide-opening')), findsOneWidget);
  });
}
