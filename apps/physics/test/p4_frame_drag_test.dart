import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p4_frame_drag_page.dart';
import 'package:material_ui/material_ui.dart';
import 'support/settlement_expect.dart';

// PH-IN-73：P4 选择参照物换成拖小旗操作玩法。
final String _src = File(
  'assets/pep/g8a/data/ch01_p4_frame_drag.json',
).readAsStringSync();

Future<void> _open(WidgetTester tester) => tester.pumpWidget(
  MaterialApp(home: P4FrameDragPage(source: _src)),
);

void main() {
  frameIconGolden();
  test('场景数据：至少 5 题，每题都有可达成任务的参照物，也有不能达成的', () {
    final d = parseP4DragData(_src);
    expect(d.scenes.length, greaterThanOrEqualTo(5));
    for (final s in d.scenes) {
      final r = List.generate(s.objects.length, s.judge);
      expect(r.contains(true), isTrue);
      expect(r.contains(false), isTrue);
    }
    expect(() => parseP4DragData('{"texts":{},"scenes":[]}'),
        throwsFormatException);
  });

  testWidgets('点正确物体：显示参照结论并可进入下一题，全对通关', (tester) async {
    await _open(tester);
    final d = parseP4DragData(_src);
    for (var i = 0; i < d.scenes.length; i++) {
      final s = d.scenes[i];
      final ok = List.generate(s.objects.length, s.judge).indexOf(true);
      await tester.ensureVisible(find.byKey(Key('p4d-obj-$ok')));
      await tester.tap(find.byKey(Key('p4d-obj-$ok')));
      await tester.pump();
      expect(find.byKey(const Key('p4d-rel')), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.ensureVisible(find.byKey(const Key('p4d-next')));
      await tester.tap(find.byKey(const Key('p4d-next')));
      await tester.pump();
    }
    expect(find.textContaining('已通关'), findsOneWidget);
    expectSettlementShown();
  });

  testWidgets('PH-IN-85④：画面不含 emoji，改用名称首字标记', (tester) async {
    await _open(tester);
    final emoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true);
    final texts = tester.widgetList<Text>(find.byType(Text));
    for (final t in texts) {
      expect(emoji.hasMatch(t.data ?? ''), isFalse, reason: '${t.data}');
    }
    expect(find.byKey(const Key('p4d-subject-badge')), findsOneWidget);
  });

  testWidgets('拖小旗到物体上同样生效', (tester) async {
    await _open(tester);
    await tester.drag(
      find.byKey(const Key('p4d-flag')),
      tester.getCenter(find.byKey(const Key('p4d-obj-0'))) -
          tester.getCenter(find.byKey(const Key('p4d-flag'))),
    );
    await tester.pump();
    expect(find.byKey(const Key('p4d-rel')), findsOneWidget);
  });

  testWidgets('全选错：未通关', (tester) async {
    await _open(tester);
    final d = parseP4DragData(_src);
    for (final s in d.scenes) {
      final bad = List.generate(s.objects.length, s.judge).indexOf(false);
      await tester.ensureVisible(find.byKey(Key('p4d-obj-$bad')));
      await tester.tap(find.byKey(Key('p4d-obj-$bad')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.ensureVisible(find.byKey(const Key('p4d-next')));
      await tester.tap(find.byKey(const Key('p4d-next')));
      await tester.pump();
    }
    expect(find.textContaining('未通关'), findsOneWidget);
  });
}

// PH-IN-81⑤ 决定 0094：选择参照物页的参照物、主体、小旗都有图标（golden 截图）。
void frameIconGolden() {
  testWidgets('PH-IN-81⑤ 选择参照物页参照物、主体有名称标记、小旗有图标（golden）',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      for (final fam in ['MaterialIcons', 'GoldenCjk']) {
        final loader = FontLoader(fam);
        final files = fam == 'MaterialIcons'
            ? ['build/unit_test_assets/fonts/MaterialIcons-Regular.otf']
            : [
                '../../packages/shared/assets/fonts/NotoSansSC-Regular-subset.ttf',
                '../../packages/shared/assets/fonts/NotoSansSC-Bold-subset.ttf',
              ];
        for (final f in files) {
          loader.addFont(
            Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
          );
        }
        await loader.load();
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'GoldenCjk'),
        home: P4FrameDragPage(source: _src),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.flag_rounded), findsWidgets);
    expect(find.byType(Icon), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_frame_icons.png'),
    );
  });
}
