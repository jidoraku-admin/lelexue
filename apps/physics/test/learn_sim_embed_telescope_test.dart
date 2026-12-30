import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:lelexue_physics/learn/learn_sim_telescope.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌望远镜只读演示。
void main() {
  test('像是否清楚只看目镜位置，读数不写数值和倍数', () {
    expect(telescopeInFocus(40, 4, 44), isTrue);
    expect(telescopeInFocus(40, 4, 20), isFalse);
  });

  testWidgets('ch05_telescope_workshop 只读嵌入：换镜头读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch05_telescope_workshop')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch05_telescope_workshop')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('telescope-readout'))) as Text).data!;
    expect(readout(), '调节两镜距离，直到看清');
    final slider = find.byKey(const Key('telescope-gap'));
    expect(slider, findsOneWidget);
    // 物镜 40、目镜 4：滑块拖到约 44（(44-10)/60 处）才看清
    final box = t.getRect(slider);
    await t.tapAt(Offset(box.left + 24 + (box.width - 48) * (34 / 60), box.center.dy));
    await t.pump();
    expect(readout(), contains('看清了'));
    expect(readout(), isNot(contains('倍')));
    expect(readout(), isNot(contains('cm')));
    expect(find.byKey(const Key('telescope-canvas')), findsOneWidget);
  });
}
