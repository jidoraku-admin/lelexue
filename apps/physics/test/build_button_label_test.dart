// PH-IN-73：搭建类页面的「检查」按钮有字，且字色与底色对比度足够（不再是空胶囊）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/build_button_theme.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('隔音房间搭建：检查按钮有字且对比度够', (t) async {
    final data = parseSoundproofData(
      File('assets/pep/g8a/data/ch02-workshop-soundproof.json')
          .readAsStringSync(),
    );
    final engine = DragBuildEngine()..start(data.buildConfig(onAnswer: (_) {}));
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: LxTheme.theme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BuildButtonTheme(child: DragBuildView(engine: engine)),
          ),
        ),
      ),
    );
    final button = find.byType(FilledButton);
    expect(button, findsOneWidget);
    final text = find.descendant(of: button, matching: find.byType(Text));
    expect(text, findsOneWidget);
    expect((t.widget<Text>(text).data ?? '').trim(), isNotEmpty);

    final style = Theme.of(t.element(button)).filledButtonTheme.style!;
    final fg = style.foregroundColor!.resolve({})!;
    final bg = style.backgroundColor!.resolve({})!;
    expect(fg, isNot(bg));
    expect(buildButtonContrast(fg, bg), greaterThanOrEqualTo(4.5));
  });
}
