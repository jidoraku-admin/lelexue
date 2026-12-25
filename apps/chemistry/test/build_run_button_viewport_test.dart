// C-IN-81：试运行按钮在矮屏上可滚入屏幕内并能点到（重玩批二第 7 项「按钮在屏幕下沿外」）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

void main() {
  final q = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_unit2_build.json').readAsStringSync(),
  ).firstWhere((b) => buildRunKey(b) == 'B2-1');
  final run = parseBuildRunSpecs(
    File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
  )['B2-1']!;

  for (final size in const [Size(360, 640), Size(390, 700)]) {
    testWidgets(
      '矮屏 ${size.width.toInt()}x${size.height.toInt()}：试运行按钮滚入屏内且可点',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: LxTheme.theme(),
            home: BuildRunPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              question: q,
              run: run,
            ),
          ),
        );
        await t.tap(find.text('我读完了'));
        await t.pump();
        final btn = find.text('试运行');
        expect(btn, findsOneWidget);
        await t.ensureVisible(btn);
        await t.pump();
        final r = t.getRect(btn);
        expect(r.bottom, lessThanOrEqualTo(size.height));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(size.width));
        await t.tap(btn);
        await t.pump();
        expect(t.takeException(), isNull);
      },
    );
  }
}
