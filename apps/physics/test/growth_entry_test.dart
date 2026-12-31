import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:lelexue_physics/growth/growth.dart';

void main() {
  testWidgets('入口显示探索员等级与经验条，读取已存经验', (tester) async {
    final user = UserId('growth-student');
    final storage = InMemoryProgressStorage();
    await PhysicsGrowthRepository(storage, userId: user)
        .save(const PhysicsGrowth(xp: 25, granted: {'a#2'}));
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: user,
        storage: storage,
        subject: SubjectCode.physics,
        onExit: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('physics-level')), findsOneWidget);
    expect(find.text('探索员等级 2'), findsOneWidget);
    expect(find.byKey(const Key('physics-xp-bar')), findsOneWidget);
    expect(find.text('经验 5 / 30'), findsOneWidget);
  });
}
