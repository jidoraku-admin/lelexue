import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/slices/unit_animation/unit_animation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // C-IN-21（H-8）：动画脚本来自数据文件，期望值从数据读，不手抄。
  test('目录列出的每段单元动画：键与单元一致，总时长 30–60 秒，字幕不超 30 字', () {
    final anims = chemistryCatalog.animations;
    expect(anims.keys.toList()..sort(), [2, 3, 4, 5, 6, 7]);
    for (final e in anims.entries) {
      final spec = e.value;
      expect(spec.animKey, 'u${e.key}_01');
      expect(spec.key.value, 'chemistry.${spec.animKey}');
      expect(spec.scenes.first.state, 'S0');
      expect(spec.scenes.last.state, 'END');
      expect(spec.totalSeconds >= 30 && spec.totalSeconds <= 60, isTrue);
      expect(spec.safetyStates, isNotEmpty);
      expect(spec.safetyText, isNotEmpty);
      for (final s in spec.scenes) {
        expect(s.caption.length <= 30, isTrue, reason: s.caption);
        expect(s.seconds >= 2 && s.seconds >= s.caption.length / 4, isTrue);
      }
    }
  });

  test('animationOf 按动画键取脚本，没有的键返回 null', () {
    expect(chemistryCatalog.animationOf('u3_01')?.animKey, 'u3_01');
    expect(chemistryCatalog.animationOf('nope'), isNull);
    expect(chemistryCatalog.animationOf(null), isNull);
  });

  test('假脚本：只换数据即可得到另一段动画，坏数据抛 FormatException', () {
    final spec = parseUnitAnimationSpec(
      '{"animKey":"x1_01","title":"假","safetyStates":["S0"],'
      '"safetyText":"安","scenes":[{"state":"S0","seconds":6,"caption":"字幕"}]}',
    );
    expect(spec.key.value, 'chemistry.x1_01');
    expect(spec.totalSeconds, 6);
    expect(spec.safetyStates, {'S0'});
    expect(() => parseUnitAnimationSpec('[]'), throwsFormatException);
    expect(
      () => parseUnitAnimationSpec(
        '{"animKey":"a","title":"t","safetyStates":[],"safetyText":"","scenes":[]}',
      ),
      throwsFormatException,
    );
  });

  testWidgets('逐步播放、安全条常驻、可跳过与重看', (tester) async {
    final spec = chemistryCatalog.animations[2]!;
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitAnimation(spec: spec, onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('unit-anim-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-next')));
    await tester.pump();
    expect(find.text(spec.scenes[1].caption), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.text(spec.scenes.last.caption), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-replay')));
    await tester.pump();
    expect(find.text(spec.scenes.first.caption), findsOneWidget);
  });
}
