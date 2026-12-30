import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// S-45-z 真人反馈（2026-12-14）：测试阶段先不上锁。
// 打开全部解锁时，第二章起各章与第一章 P2～P4 不再锁定；默认仍按顺序开放。

Widget _app({required bool unlockAll}) => MaterialApp(
  home: buildSubjectEntry(
    expandPractice: true,
    userId: UserId('unlock-all-physics'),
    subject: SubjectCode.physics,
    onExit: () {},
    storage: InMemoryProgressStorage(),
    unlockAll: unlockAll,
  ),
);

void main() {
  testWidgets('全部解锁：各章直接开放，第一章关卡不需先通过上一关', (t) async {
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    expect(find.textContaining('先通过上一关'), findsNothing);
    await t.scrollUntilVisible(find.byKey(const Key('chapter-6')), 300);
    expect(find.text('第六章 质量与密度'), findsOneWidget);
    expect(find.textContaining('通过上一章 Boss 后开放'), findsNothing);
  });

  testWidgets('默认：第二章起仍锁定', (t) async {
    await t.pumpWidget(_app(unlockAll: false));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('chapter-2')), 200);
    expect(find.text('第二章 声现象（通过上一章 Boss 后开放）'), findsOneWidget);
  });
}
