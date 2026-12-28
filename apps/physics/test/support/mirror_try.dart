// PH-IN-176：平面镜小题先在示意图上试一试，才能作答；测试里统一用这个入口。
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';

/// 若本题要求先试一试，点第一档距离；然后点选项 [choice]。
Future<void> mirrorAnswer(
  WidgetTester tester,
  MirrorQuestion q,
  int choice,
) async {
  if (q.tryDistances.isNotEmpty) {
    final chip = find.byKey(Key('mirror-try-${q.tryDistances.first}'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pump();
  }
  final opt = find.byKey(Key('mirror-opt-$choice'));
  await tester.ensureVisible(opt);
  await tester.tap(opt);
  await tester.pump();
}
