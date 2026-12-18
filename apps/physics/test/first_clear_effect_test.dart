import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/hub_texts.dart';
import 'package:lelexue_physics/effects/first_clear_effect.dart';
import 'package:shared/animation/animation_impl.dart';

void main() {
  test('扩散半径单调、不透明度先缓入后缓出且无突变', () {
    expect(burstRadiusFactor(0), 0);
    expect(burstRadiusFactor(1), 1);
    expect(burstOpacity(0), 0);
    expect(burstOpacity(1), closeTo(0, 1e-9));
    var prevR = -1.0;
    var prevO = 0.0;
    for (var i = 0; i <= 100; i++) {
      final t = i / 100;
      expect(burstRadiusFactor(t), greaterThanOrEqualTo(prevR));
      prevR = burstRadiusFactor(t);
      // 每 1/100（约 20ms）变化不超过 0.06，避免闪烁
      expect((burstOpacity(t) - prevO).abs(), lessThan(0.06));
      prevO = burstOpacity(t);
    }
  });

  testWidgets('播放一次后回调，且徽章名称有文字标注', (tester) async {
    var done = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: FirstClearEffect(onDone: () => done++))));
    expect(find.text(HubTexts.cached!['firstClearBadgeName']), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2100));
    expect(done, 1);
  });

  testWidgets('系统减少动效时直接显示终态', (tester) async {
    var done = 0;
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(body: FirstClearEffect(onDone: () => done++)))));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('经封装服务播放：回调一次，键未登记时回退仍可显示', (tester) async {
    var done = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FirstClearEffectPlayer(
                service: firstClearServiceFor(), onDone: () => done++))));
    await tester.pump(const Duration(milliseconds: 2100));
    expect(done, 1);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FirstClearEffectPlayer(service: DefaultAnimationService()))));
    expect(find.text(HubTexts.cached!['firstClearBadgeName']), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2100));
  });
}
