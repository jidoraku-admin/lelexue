import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

// PH-IN-28：学科页顶部为教材横幅（SceneBanner 场景横幅），课卡为白卡。
void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('学科页横幅（${size.width.toInt()} 宽）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            expandPractice: true,
            userId: UserId('test-student'),
            subject: SubjectCode.physics,
            onExit: () {},
          ),
        ),
      );
      expect(find.byKey(const Key('physics-banner')), findsOneWidget);
      expect(find.byKey(const Key('physics-continue')), findsOneWidget);
      expect(find.byKey(const Key('physics-level')), findsOneWidget);
    });
  }
}
