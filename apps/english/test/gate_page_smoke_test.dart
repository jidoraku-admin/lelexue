import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

import 'dart:convert';
import 'dart:io';

/// EN-T-325 / EN-T-616：机关门冒烟——390、1280 宽能打开、不空白；
/// 六个单元的真实数据都能玩完整局（选对钥匙、点下一扇门）到结算页，不卡住。
void main() {
  final json = File('assets/data/pep/gate_doors.json').readAsStringSync();
  final data = jsonDecode(json) as Map<String, dynamic>;
  for (final width in [390.0, 1280.0]) {
    for (var u = 1; u <= 6; u++) {
      testWidgets('机关门：U$u ${width.toInt()} 宽能打开、玩到结算页', (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: GatePage(
              assetPath: 'assets/data/pep/unit$u.json',
              doorsSource: json,
              seed: u,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final doors =
            (((data['units'] as Map)['unit$u'] as Map)['doors'] as List);
        // 6 扇门里随机抽 4 扇：每扇门按屏上有的正确钥匙来开。
        for (var n = 0; n < 4; n++) {
          expect(tester.takeException(), isNull);
          expect(find.byKey(const Key('gate-pattern')), findsOneWidget);
          final answer =
              [for (final d in doors) (d as Map)['keys'][0] as String]
                  .firstWhere(
                    (k) => find.byKey(Key('gate-key-$k')).evaluate().isNotEmpty,
                  );
          await tester.ensureVisible(find.byKey(Key('gate-key-$answer')));
          await tester.tap(find.byKey(Key('gate-key-$answer')));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byKey(const Key('gate-next')));
          await tester.tap(find.byKey(const Key('gate-next')));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(SettlementPanel), findsOneWidget);
      });
    }
  }

  test('U6 数字门用大字数字，不让孩子数点阵', () {
    final doors = (((data['units'] as Map)['unit6'] as Map)['doors'] as List);
    final badges = [for (final d in doors) (d as Map)['badge']];
    expect(badges.whereType<String>().toSet(), {'5', '10', '3', '8', '7'});
  });

  test('六个单元每单元 6 扇门，三把钥匙互不相同，门上的词有配图', () {
    final units = data['units'] as Map;
    for (var u = 1; u <= 6; u++) {
      final doors = (units['unit$u'] as Map)['doors'] as List;
      expect(doors.length, 6);
      for (final d in doors) {
        final keys = List<String>.from((d as Map)['keys'] as List);
        expect(keys.toSet().length, keys.length);
        expect(keys.length, 3);
        expect(
          File('assets/art/pep/words/${d['word']}.svg').existsSync(),
          isTrue,
          reason: '${d['word']} 没有配图',
        );
      }
    }
  });
}
