// MA-32-b：第 2 单元概念动画（u02_order_a、u02_paren_b）与单元清单动画键。
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/unit01/concept_animation.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:shared/animation/animation.dart';

void main() {
  const kinds = [ConceptKind.u02Order, ConceptKind.u02Paren];

  test('第 2 单元清单填两段动画键，且均已注册', () {
    final u2 = mathUnitManifest.firstWhere((u) => u.unitNo == 2);
    expect(u2.conceptKeys, ['u02_order_a', 'u02_paren_b']);
    final service = buildMathAnimationService();
    for (final k in u2.conceptKeys) {
      expect(
        () => service.create(AnimationKey('math.concept.$k')),
        returnsNormally,
      );
    }
  });

  test('每段 4 镜、12 秒，字幕与分镜一致', () {
    for (final k in kinds) {
      expect(conceptShotCount(k), 4);
      expect(conceptDurationOf(k), const Duration(seconds: 12));
      expect(conceptCaptions[k]!.length, 4);
    }
    expect(conceptCaptions[ConceptKind.u02Order]![1], '乘除跑得快，先算它');
    expect(conceptCaptions[ConceptKind.u02Paren]![1], '先算括号里面的');
  });

  testWidgets('跳过只回调一次，首镜字幕正确', (tester) async {
    for (final kind in kinds) {
      var done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ConceptAnimation(
                key: UniqueKey(),
                kind: kind,
                onDone: () => done++,
              ),
            ),
          ),
        ),
      );
      expect(find.text(conceptCaptions[kind]!.first), findsOneWidget);
      await tester.tap(find.byKey(const Key('concept-skip')));
      await tester.tap(find.byKey(const Key('concept-skip')));
      await tester.pump();
      expect(done, 1, reason: kind.name);
    }
  });

  test('每个镜头都能绘制（无异常）', () {
    for (final kind in kinds) {
      for (var i = 0; i < 4; i++) {
        for (final f in [0.01, 0.5, 0.99]) {
          final rec = PictureRecorder();
          ConceptPainter(
            kind,
            (i + f) / 4,
          ).paint(Canvas(rec), const Size(400, 600));
          rec.endRecording();
        }
      }
    }
  });
}
