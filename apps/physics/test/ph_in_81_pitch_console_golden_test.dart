import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-81 ①（决定 0094）：调音台过关考验「下一题」与「下一个」不再重叠，golden 可见。
void main() {
  testWidgets('调音台过关考验 golden：答对后「下一个」与考验题不重叠', (t) async {
    final src = File(
      'assets/pep/g8a/data/pitch_console.json',
    ).readAsStringSync();
    final bank = File(
      'assets/pep/g8a/data/ch02-sound-application.json',
    ).readAsStringSync();
    final mapping = File(
      'assets/pep/g8a/data/check_mapping.json',
    ).readAsStringSync();
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: PitchConsolePage(
          source: src,
          sceneId: 'p1',
          check: const CheckSpec(
            bankId: 'ch02-sound-application',
            count: 2,
            knowledgeIds: ['ch02-l3', 'ch02-l4'],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
        ),
      ),
    );
    final r = t.getRect(find.byKey(const Key('pitch-freq')));
    await t.tapAt(
      Offset(r.left + 24 + (r.width - 48) * (600 - 100) / 900, r.center.dy),
    );
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('pitch-submit')));
    await t.tap(find.byKey(const Key('pitch-submit')));
    await t.pump();
    expect(find.byKey(const Key('pitch-next')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_pitch_console_solved.png'),
    );
    await t.ensureVisible(find.byKey(const Key('pitch-next')));
    await t.tap(find.byKey(const Key('pitch-next')));
    await t.pump(const Duration(milliseconds: 300));
    // 结算页按钮「下一步」，小测在下一步单独一页
    expect(find.text('返回观测区'), findsNothing);
    expect(find.byKey(const Key('checks-option-0')), findsNothing);
    final next = find.descendant(
      of: find.byKey(const Key('pitch-settlement')),
      matching: find.text('下一步'),
    );
    await t.ensureVisible(next);
    await t.tap(next);
    await t.pump(const Duration(milliseconds: 300));
    await t.ensureVisible(find.byKey(const Key('checks-option-0')));
    await t.tap(find.byKey(const Key('checks-option-0')));
    await t.pump();
    expect(find.byKey(const Key('checks-next')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_pitch_console_check.png'),
    );
  });
}
