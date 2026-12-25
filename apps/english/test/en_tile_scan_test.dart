import 'dart:io';

import 'package:lelexue_english/ui/en_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  test('扫描：英语 lib/ui 所有 TextStyle 都带共通字体族（EN-T-402）', () {
    for (final e in Directory('lib/ui').listSync().whereType<File>()) {
      final src = e.readAsStringSync();
      for (final m in RegExp(r'TextStyle\(').allMatches(src)) {
        final tail = src.substring(
          m.start,
          (m.start + 200).clamp(0, src.length),
        );
        if (tail.startsWith('TextStyle()')) continue;
        expect(
          tail.contains('fontFamily'),
          isTrue,
          reason: '${e.path} 有未带字体族的 TextStyle',
        );
      }
    }
  });

  test('牌面文字样式带共通字体族', () {
    expect(enTileStyle().fontFamily, LxTheme.fontFamily);
  });

  test('扫描：牌面类游戏页不再用裸 const TextStyle / OutlinedButton 画牌面', () {
    const pages = [
      'fragment_word_page.dart',
      'crossword_page.dart',
      'match_clear_page.dart',
      'sentence_tap_page.dart',
    ];
    for (final f in pages) {
      final src = File('lib/ui/$f').readAsStringSync();
      expect(
        src.contains('enTileStyle') || src.contains('EnTile'),
        isTrue,
        reason: '$f 未使用 enTileStyle/EnTile',
      );
      expect(
        RegExp(r'const TextStyle\(').hasMatch(src),
        isFalse,
        reason: '$f 仍有未带字体族的 const TextStyle',
      );
      expect(
        src.contains('OutlinedButton('),
        isFalse,
        reason: '$f 仍用 OutlinedButton 画牌面',
      );
    }
  });

  test('扫描：用共通 DragBuildView 的页面都包了 EnDragScope', () {
    final dir = Directory('lib/ui');
    for (final e in dir.listSync().whereType<File>()) {
      final src = e.readAsStringSync();
      if (!src.contains('DragBuildView(')) continue;
      expect(
        RegExp(r'EnDragScope\(\s*child:\s*DragBuildView\(').hasMatch(src),
        isTrue,
        reason: '${e.path} 的 DragBuildView 未包 EnDragScope',
      );
    }
  });

  testWidgets('EnDragScope 给拖拼文字带共通字体族', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EnDragScope(
            child: Builder(
              builder: (c) {
                return Text('x', style: DefaultTextStyle.of(c).style);
              },
            ),
          ),
        ),
      ),
    );
    final t = tester.widget<Text>(find.text('x'));
    expect(t.style!.fontFamily, LxTheme.fontFamily);
  });

  testWidgets('EnTile 显示文字并可点', (tester) async {
    var n = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EnTile(label: 'ap', onTap: () => n++),
        ),
      ),
    );
    expect(find.text('ap'), findsOneWidget);
    await tester.tap(find.text('ap'));
    expect(n, 1);
    final t = tester.widget<Text>(find.text('ap'));
    expect(t.style!.fontFamily, LxTheme.fontFamily);
    expect(t.style!.color, const Color(0xFF1A1A1A));
  });
}
