import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/unit_animation/unit_animation.dart';

void main() {
  test('u2_01：7 个分镜，总 52 秒，落在 30–60 秒，字幕不超 30 字', () {
    expect(u2OxygenSpec.scenes.length, 7);
    expect(u2OxygenSpec.totalSeconds, 52);
    expect(u2OxygenSpec.key.value, 'chemistry.u2_01');
    for (final s in u2OxygenSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  test('u3_01：7 个分镜，总 52 秒，字幕不超 30 字，仅 S3 带安全条', () {
    expect(u3MoleculeSpec.scenes.length, 7);
    expect(u3MoleculeSpec.totalSeconds, 52);
    expect(u3MoleculeSpec.key.value, 'chemistry.u3_01');
    expect(u3MoleculeSpec.safetyStates, {'S3'});
    for (final s in u3MoleculeSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  test('u4_01：7 个分镜，总 54 秒，字幕不超 30 字，仅 S4 带安全条', () {
    expect(u4WaterSpec.scenes.length, 7);
    expect(u4WaterSpec.totalSeconds, 54);
    expect(u4WaterSpec.key.value, 'chemistry.u4_01');
    expect(u4WaterSpec.safetyStates, {'S4'});
    for (final s in u4WaterSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  test('u5_01：7 个分镜，总 52 秒，字幕不超 30 字，仅 S2 带安全条', () {
    expect(u5MassSpec.scenes.length, 7);
    expect(u5MassSpec.totalSeconds, 52);
    expect(u5MassSpec.key.value, 'chemistry.u5_01');
    expect(u5MassSpec.safetyStates, {'S2'});
    for (final s in u5MassSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  test('u6_01：7 个分镜，总 54 秒，字幕不超 30 字，提示条常驻', () {
    expect(u6CarbonDioxideSpec.scenes.length, 7);
    expect(u6CarbonDioxideSpec.totalSeconds, 54);
    expect(u6CarbonDioxideSpec.key.value, 'chemistry.u6_01');
    expect(u6CarbonDioxideSpec.safetyStates.length, 7);
    for (final s in u6CarbonDioxideSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  test('u7_01：7 个分镜，总 54 秒，字幕不超 30 字，提示条常驻', () {
    expect(u7CombustionSpec.scenes.length, 7);
    expect(u7CombustionSpec.totalSeconds, 54);
    expect(u7CombustionSpec.key.value, 'chemistry.u7_01');
    expect(u7CombustionSpec.safetyStates.length, 7);
    for (final s in u7CombustionSpec.scenes) {
      expect(s.caption.length <= 30, isTrue, reason: s.caption);
      expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
    }
  });

  testWidgets('逐步播放、安全条常驻、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitAnimation(
            spec: u2OxygenSpec,
            onFinished: () => finished = true,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('unit-anim-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-next')));
    await tester.pump();
    expect(find.textContaining('带火星的木条'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('再验证一遍'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-replay')));
    await tester.pump();
    expect(find.textContaining('密度和溶解性'), findsOneWidget);
  });
}
