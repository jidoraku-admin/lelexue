import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-IN-81④：刻度尺读数结算页不露出「草稿，待数据平台发布」与内部 ID 的截图（决定 0094）。
const double _pxPerCm = 73.6;

void main() {
  testWidgets('PH-IN-81④ 刻度尺读数结算页无草稿字样与内部 ID（golden 截图）', (tester) async {
    for (final c in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
    // 首次通关音效在测试环境没有音频插件，忽略由此产生的插件缺失异常，其余照常报错。
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is MissingPluginException) return;
      oldOnError?.call(d);
    };
    addTearDown(() => FlutterError.onError = oldOnError);
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();
    final ruler = find
        .descendant(
          of: find.byType(GestureDetector),
          matching: find.byType(CustomPaint),
        )
        .first;
    for (final q in firstSliceQuestions) {
      final r = q as RulerQuestion;
      final tl = tester.getTopLeft(ruler);
      await tester.tapAt(tl + Offset(r.startCm * _pxPerCm, 45));
      await tester.pump();
      await tester.tapAt(tl + Offset(r.endCm * _pxPerCm, 45));
      await tester.pump();
      await tester.ensureVisible(find.text('确认'));
      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('settlement')), findsOneWidget);
    expect(find.textContaining('草稿'), findsNothing);
    expect(find.textContaining('待数据平台发布'), findsNothing);
    await expectLater(
      find.byKey(const Key('settlement')),
      matchesGoldenFile('goldens/ph_in_81_ruler_settlement.png'),
    );
  });
}
