import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/testing/lx_font_expect.dart';
import 'package:shared/widgets/lx_ui.dart';

void main() {
  testWidgets('走主题的汉字文字通过', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: LxTheme.theme(),
      home: const Scaffold(body: Text('氧气装配 H₂O')),
    ));
    expectAllTextUsesLxFont(tester);
  });

  testWidgets('故意用 Roboto 会被查出（证明会红）', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: LxTheme.theme(),
      home: const Scaffold(
        body: Text('氧气', style: TextStyle(fontFamily: 'Roboto')),
      ),
    ));
    final bad = collectLxFontViolations(tester.binding.renderViews.first);
    expect(bad, hasLength(1));
    expect(bad.single.family, 'Roboto');
    expect(() => expectAllTextUsesLxFont(tester), throwsA(isA<TestFailure>()));
  });

  testWidgets('纯 ASCII 不要求，登记例外可放行', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Text('abc')),
    ));
    expectAllTextUsesLxFont(tester);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Text('氧', style: TextStyle(fontFamily: 'Roboto')),
      ),
    ));
    expectAllTextUsesLxFont(tester, allowed: {'Roboto'});
  });

  test('静态检查：缺 fontFamily 的 TextPainter 被找出', () {
    final d = Directory.systemTemp.createTempSync('lxfont');
    addTearDown(() => d.deleteSync(recursive: true));
    File('${d.path}/a.dart').writeAsStringSync(
        'void f() { TextPainter(text: TextSpan(text: "x")); }');
    File('${d.path}/b.dart').writeAsStringSync(
        'void f() { TextPainter(text: TextSpan(style: TextStyle(fontFamily: LxTheme.fontFamily))); }');
    final bad = findTextPainterViolations([d]);
    expect(bad, hasLength(1));
    expect(bad.single, contains('a.dart'));
    expect(findTextPainterViolations([d], baseline: {'a.dart'}), isEmpty);
  });

  test('基线：各科 apps/*/lib 的 TextPainter 都指定了字体', () {
    final apps = Directory('../../apps');
    final dirs = apps.existsSync()
        ? apps
            .listSync()
            .whereType<Directory>()
            .map((a) => Directory('${a.path}/lib'))
            .toList()
        : <Directory>[];
    // 基线例外：只量英文词块宽度、不绘制（english/match_clear_page.dart 的 _boardFont，用 enTileStyle）。
    const baseline = {'apps/english/lib/ui/match_clear_page.dart'};
    expect(findTextPainterViolations(dirs, baseline: baseline), isEmpty);
  });
}
