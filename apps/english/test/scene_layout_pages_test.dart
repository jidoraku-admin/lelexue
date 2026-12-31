
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 英语学科页、课页（学）按数学样板铺开：横幅 + 双栏 + 舞台卡，360 与 1280/1905 都不溢出。
void main() {
  setUp(() {
    SpeechPlayer.enabled = false;
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpSubject(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: UnitListPage()));
    for (
      var i = 0;
      i < 300 && find.byKey(const Key('english-banner')).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  // 三个宽度放在同一个用例里依次检查：单元索引等数据读取有进程内缓存，分开跑会拿到上一用例的异步队列。
  testWidgets('学科页 360 / 1280 / 1905：横幅、单元卡、进度卡', (t) async {
    for (final size in const [
      Size(360, 640),
      Size(1280, 800),
      Size(1905, 840),
    ]) {
      await t.pumpWidget(const SizedBox());
      await pumpSubject(t, size);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('english-banner')), findsOneWidget);
      expect(find.byType(SceneBanner), findsOneWidget);
      expect(find.byKey(const Key('english-continue')), findsOneWidget);
      expect(find.byType(UnitTile), findsWidgets);
      expect(find.byType(ProgressRing), findsOneWidget);
      // 题量不给孩子看：横幅与单元卡里没有「题」字样。
      expect(find.textContaining('题'), findsNothing);
      // 宽屏：进度卡在目录右侧；窄屏：在目录下面。
      final card = t.getTopLeft(find.byKey(const Key('english-progress-card')));
      final first = t.getTopLeft(find.byType(UnitTile).first);
      if (size.width >= 1000) {
        expect(card.dx, greaterThan(first.dx + 300));
      } else {
        expect(card.dx, first.dx);
      }
      // 单元卡行高 ≥ 64。
      expect(
        t.getSize(find.byType(UnitTile).first).height,
        greaterThanOrEqualTo(64),
      );
    }
  });
}
