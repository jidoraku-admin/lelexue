import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/exam_hall/exam_hall_page.dart';
import 'package:lelexue_physics/templates/t1_param/frame_window_page.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:lelexue_physics/templates/t2_light/t2_light_page.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge_page.dart';
import 'package:lelexue_physics/templates/t4_curve/state_conveyor_page.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：重做游戏页冒烟——用默认资源数据打开，390 与 1280 宽下不抛异常、不空白。
void main() {
  final pages = <String, Widget Function()>{
    '测速场 SpeedTrackPage': () => const SpeedTrackPage(),
    '相框窗 FrameWindowPage': () => const FrameWindowPage(),
    '音调台 PitchConsolePage': () => const PitchConsolePage(),
    '摄影棚 CameraStudioPage': () => const CameraStudioPage(),
    '光路台 T2LightPathPage': () => const T2LightPathPage(),
    '读数台 T3GaugePage': () => const T3GaugePage(),
    '状态传送带 StateConveyorPage': () => const StateConveyorPage(),
    '热控曲线 T4CurvePage': () => const T4CurvePage(),
    '称量台 T6WeighPage': () => const T6WeighPage(),
    '书院考场 ExamHallPage': () => ExamHallPage(chapter: 1, onPassed: () {}),
  };
  const sizes = {'390': Size(390, 844), '1280': Size(1280, 800)};

  for (final p in pages.entries) {
    for (final s in sizes.entries) {
      testWidgets('${p.key} @${s.key} 能打开且内容不为空', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(MaterialApp(home: p.value()));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        final texts = t
            .widgetList<Text>(find.byType(Text))
            .where((w) => (w.data ?? w.textSpan?.toPlainText() ?? '').trim().isNotEmpty);
        expect(texts, isNotEmpty, reason: '整屏没有任何文字');
        final controls = find.byWidgetPredicate(
          (w) =>
              w is ButtonStyleButton ||
              w is Slider ||
              w is TextField ||
              w is InkWell ||
              w is GestureDetector,
        );
        expect(controls, findsWidgets, reason: '没有可操作控件');
      });
    }
  }
}
