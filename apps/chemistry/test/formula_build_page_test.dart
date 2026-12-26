import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/formula_build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Future<void> _font() async {
  final l = FontLoader('GoldenCjk');
  for (final f in ['Regular', 'Bold']) {
    l.addFont(
      Future.value(
        ByteData.sublistView(
          File('../../packages/shared/assets/fonts/NotoSansSC-$f-subset.ttf')
              .readAsBytesSync(),
        ),
      ),
    );
  }
  await l.load();
}

/// 搭分子连做：目标常驻、放错出原因、对了看原子拼成分子、点「下一关」直接进下一关，
/// 7 关做完统一结算。
void main() {
  setUpAll(_font);
  final qs = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_unit4_build.json').readAsStringSync(),
  ).where((b) => b.target != null).toList();
  final runs = parseBuildRunSpecs(
    File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
  );

  testWidgets('7 关连做：先错后对，下一关直接进入，最后统一结算', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    expect(qs.length, 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'GoldenCjk'),
        home: FormulaBuildRunPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          questions: qs,
          runs: runs,
        ),
      ),
    );
    await tester.pump();

    Future<void> put(String slot, String part) async {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }

    Future<void> check() async {
      await tester.ensureVisible(find.text('检查'));
      await tester.tap(find.text('检查'));
      await tester.pump();
    }

    for (var i = 0; i < qs.length; i++) {
      final q = qs[i];
      expect(find.text('第 ${i + 1} / 7 关'), findsOneWidget);
      // 目标常驻，不只在标题里。
      expect(find.byKey(const Key('formula-target')), findsOneWidget);
      expect(find.textContaining('目标：搭出 1 个${q.target!.name}'), findsOneWidget);
      if (i == 2) {
        // 水分子：先空着检查，看到「还空着」；再放错（1 个氢），看到化合价依据。
        await check();
        expect(find.textContaining('还空着'), findsWidgets);
        final wrong = q.parts.firstWhere((p) => p.label == '1 个氢原子').id;
        await put('sl1', wrong);
        await check();
        expect(find.textContaining('+1 价'), findsWidgets);
        expect(find.byKey(const Key('molecule-stage-fail')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const ValueKey('slot-sl1')));
        await tester.tap(find.byKey(const ValueKey('slot-sl1')));
        await tester.pump();
      }
      for (final e in q.solution.entries) {
        await put(e.key, e.value);
      }
      await check();
      expect(find.byKey(const Key('molecule-stage-ok')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('formula-next')));
      await tester.tap(find.byKey(const Key('formula-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
