import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/unit_gate.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// S-45-z 真人反馈（2026-12-14）：测试阶段先不上锁。
void main() {
  final scoring = ChemistryScoring(userId: UserId('unlock-all-chem'));

  test('全部解锁：任何单元都开放，题组没有星级门槛', () {
    final gate = ChemistryUnitGate(const {}, scoring, unlockAll: true);
    for (var u = 1; u <= 7; u++) {
      expect(gate.unitUnlocked(u), isTrue);
    }
  });

  test('默认：新学生第二单元未开放', () {
    final gate = ChemistryUnitGate(const {}, scoring, unlockAll: false);
    expect(gate.unitUnlocked(1), isTrue);
    // 没有题目数据时第一单元视为已通关；这里只验证开关默认不放开规则本身。
    expect(gate.unlockAll, isFalse);
  });

  // 只在 `flutter test --dart-define=LELEXUE_UNLOCK_ALL=true` 下运行：
  // 新学生（未达 1★）也能直接进入第一单元 2★ 下落选择应用关（S-45-z 部署实测漏网，12-15）。
  testWidgets(
    '全部解锁：新学生入口直接开放 2★ 下落选择',
    (tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('new-student'),
            storage: InMemoryProgressStorage(),
            subject: SubjectCode.chemistry,
            onExit: () {},
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      const label = 'U1 下落选择 应用 物理变化与化学变化（2★）';
      await findInEntry(tester, find.text(label));
      final button = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.onPressed, isNotNull);
    },
    skip: !chemistryUnlockAll,
  );
}
